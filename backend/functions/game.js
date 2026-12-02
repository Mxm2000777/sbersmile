const { createHash, randomUUID } = require('node:crypto');
const { achievementViews, recordAchievementFacts } = require('./achievements');

const DAY = 86400000;
const PAYMENT_XP = 50;
const LEVELS = ['Новичок', 'Любитель', 'Исследователь', 'Знаток', 'Мастер улыбок'];
const THRESHOLDS = [0, 100, 300, 600, 1000];
const DEMO_REWARD = 'demo-reward';
const rewardTitle = 'Демо-промокод за оплату улыбкой';
const dayFormatter = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Yakutsk' });

class ApiError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
  }
}

function requireValue(condition, status, code) {
  if (!condition) throw new ApiError(status, code);
}

function dateOffset(date, offset) {
  return new Date(Date.parse(date + 'T00:00:00Z') + offset * DAY).toISOString().slice(0, 10);
}

function initialUser() {
  return {
    xp: 0, totalPayments: 0, paymentDates: [], streak: 0, longestStreak: 0,
    progress: {}, rewards: {}, activity: [],
  };
}

function profile(uid, state) {
  const index = THRESHOLDS.findLastIndex((minimum) => state.xp >= minimum);
  return {
    id: uid,
    name: state.account?.name ?? 'Гость',
    level: index + 1,
    xp: state.xp,
    xp_to_next_level: THRESHOLDS[index + 1] ?? THRESHOLDS.at(-1),
    total_payments: state.totalPayments,
    pending_payment_xp: 0,
  };
}

function streak(state, today) {
  const last = state.paymentDates.at(-1);
  const current = last === today || last === dateOffset(today, -1) ? state.streak : 0;
  return {
    current_streak: current,
    longest_streak: state.longestStreak,
    paid_today: last === today,
    reward_available: current >= 5 && !state.streakRewardClaimed,
    checkpoint_claimed: state.streakRewardClaimed ?? false,
    today,
    expires_at: current ? dateOffset(today, last === today ? 2 : 1) + 'T00:00:00+09:00' : null,
    payment_dates: state.paymentDates,
  };
}

function reward(id, entry) {
  return {
    id, title: entry.title, brand: 'СберУлыбка',
    description: 'Награда демонстрационного стенда',
    claimed: Boolean(entry.promocode), promocode: entry.promocode ?? null,
  };
}

function challengeView(id, data, state, now) {
  const count = state.progress[id];
  const completed = count >= data.payment_target;
  return {
    id, ...data, progress: Math.min((count ?? 0) / data.payment_target, 1),
    joined: count !== undefined, completed,
    expired: !completed && Date.parse(data.expires_at) <= now.getTime(),
  };
}

function recordPayment(state, challenges, now, today, amountKopecks) {
  const last = state.paymentDates.at(-1);
  if (last !== today) {
    const consecutive = last === dateOffset(today, -1);
    state.streak = consecutive ? state.streak + 1 : 1;
    if (!consecutive) state.streakRewardClaimed = false;
    state.longestStreak = Math.max(state.longestStreak, state.streak);
    state.paymentDates = [...state.paymentDates, today].slice(-366);
  }
  state.xp += PAYMENT_XP;
  state.totalPayments++;
  recordAchievementFacts(state, now, today, amountKopecks);
  state.activity = [
    { kind: 'smile_payment', at: now.toISOString(), xp: PAYMENT_XP },
    ...state.activity,
  ].slice(0, 20);
  for (const [id, data] of challenges) {
    const view = challengeView(id, data, state, now);
    if (!view.joined || view.expired || view.completed) continue;
    if (++state.progress[id] === data.payment_target) {
      state.xp += data.xp_reward;
      state.rewards[id] = { title: data.reward_title };
    }
  }
}

async function authenticate(req, auth) {
  const match = /^Bearer (\S+)$/i.exec(req.get('Authorization') ?? '');
  requireValue(match, 401, 'unauthenticated');
  try {
    return await auth.verifyIdToken(match[1]);
  } catch {
    throw new ApiError(401, 'unauthenticated');
  }
}

function createApi(db, auth, clock = () => new Date()) {
  return async (req, res) => {
    try {
      const { uid, admin } = await authenticate(req, auth);
      const prefix = '/api/v1/';
      requireValue(req.path.startsWith(prefix), 404, 'not_found');
      const [area, id, action, ...extra] = req.path.slice(prefix.length).split('/');
      requireValue(!extra.length, 404, 'not_found');
      const route = [area, id, action].filter((part) => part !== undefined).join('/');
      const key = req.method + ' ' + route;
      const now = clock();
      const today = dayFormatter.format(now);
      const body = req.body ?? {};
      const users = db.collection('users');
      const user = users.doc(uid);
      const challenges = db.collection('challenges');
      const readState = (doc) => doc.data() ?? initialUser();
      const noContent = () => res.status(204).end();
      const update = (operation) => db.runTransaction(async (tx) => {
        const state = readState(await tx.get(user));
        const result = await operation(state, tx);
        tx.set(user, state);
        return result;
      });

      if (area === 'admin') {
        requireValue(admin === true, 403, 'admin_required');
        if (key === 'GET admin/users') {
          const accounts = await users.limit(100).get();
          return res.json(accounts.docs.flatMap((doc) => {
            const name = doc.data().account?.name;
            return name ? [{ id: doc.id, name }] : [];
          }));
        }
        if (key === 'POST admin/challenges') {
          const date = typeof body.expires_at === 'string' ? Date.parse(body.expires_at) : NaN;
          const icon = body.icon ?? '';
          requireValue(typeof body.title === 'string' && body.title.trim().length > 0 && body.title.length <= 100 &&
            ['', 'calendar', 'fire', 'cart', 'bolt', 'rocket', 'clock', 'star', 'medal'].includes(icon) &&
            typeof body.description === 'string' && body.description.length <= 500 &&
            typeof body.reward_title === 'string' && body.reward_title.trim().length > 0 && body.reward_title.length <= 100 &&
            Number.isInteger(body.payment_target) && body.payment_target >= 1 && body.payment_target <= 100 &&
            Number.isInteger(body.xp_reward) && body.xp_reward >= 0 && body.xp_reward <= 1000 &&
            date > now.getTime(), 400, 'invalid_challenge');
          const challengeId = randomUUID();
          await challenges.doc(challengeId).create({
            title: body.title.trim(), description: body.description.trim(), icon,
            reward_title: body.reward_title.trim(), payment_target: body.payment_target,
            xp_reward: body.xp_reward, expires_at: new Date(date).toISOString(),
          });
          return res.status(201).json({ id: challengeId });
        }
        if (key === 'POST admin/test-payments') {
          requireValue(typeof body.user_id === 'string' && /^[\w-]{1,128}$/.test(body.user_id) &&
            typeof body.event_id === 'string' && /^[\w-]{8,100}$/.test(body.event_id) &&
            Number.isSafeInteger(body.amount_kopecks) && body.amount_kopecks > 0,
          400, 'invalid_payment');
          try {
            await auth.getUser(body.user_id);
          } catch (error) {
            if (error.code === 'auth/user-not-found') throw new ApiError(404, 'user_not_found');
            throw error;
          }
          const payer = users.doc(body.user_id);
          const event = payer.collection('test_payments').doc(body.event_id);
          const result = await db.runTransaction(async (tx) => {
            const previous = await tx.get(event);
            if (previous.exists) {
              const saved = previous.data();
              requireValue(saved.amount_kopecks === body.amount_kopecks, 409, 'event_conflict');
              return saved.result;
            }
            const state = readState(await tx.get(payer));
            const previousXp = state.xp;
            const catalog = await tx.get(challenges);
            recordPayment(state, catalog.docs.map((doc) => [doc.id, doc.data()]), now, today, body.amount_kopecks);
            const result = {
              profile: profile(body.user_id, state),
              streak: streak(state, today),
              xp_gained: state.xp - previousXp,
            };
            tx.set(payer, state);
            tx.create(event, { amount_kopecks: body.amount_kopecks, result, at: now.toISOString() });
            return result;
          });
          return res.json(result);
        }
        throw new ApiError(404, 'not_found');
      }

      if (key === 'PUT account' || key === 'PATCH account/preferences') {
        const account = await update((state) => {
          if (key === 'PUT account') {
            requireValue(typeof body.name === 'string' && body.name.trim().length >= 2 && body.name.trim().length <= 80 &&
              typeof body.email === 'string' && body.email.length <= 254 &&
              /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(body.email.trim()), 400, 'invalid_account');
            state.account = { ...state.account, name: body.name.trim(), email: body.email.trim() };
            state.memberSince ??= state.paymentDates[0] ?? today;
          } else {
            requireValue(state.account, 404, 'account_not_found');
            for (const field of ['notifications_enabled', 'profile_visible']) {
              if (!Object.hasOwn(body, field)) continue;
              requireValue(typeof body[field] === 'boolean', 400, 'invalid_preference');
              state.account[field] = body[field];
            }
          }
          return state.account;
        });
        return res.json(account);
      }

      if (key === 'POST profile/payment-xp/collect' || key === 'POST account/payment-xp/collect') {
        return noContent(); // The payment transaction grants XP.
      }
      if (req.method === 'POST' && area === 'challenges' && ['join', 'complete'].includes(action)) {
        requireValue(/^[\w-]+$/.test(id), 404, 'challenge_not_found');
        await update(async (state, tx) => {
          const doc = await tx.get(challenges.doc(id));
          requireValue(doc.exists, 404, 'challenge_not_found');
          const view = challengeView(id, doc.data(), state, now);
          if (action === 'complete') {
            requireValue(view.completed, 409, 'challenge_incomplete');
          } else if (!view.joined) {
            requireValue(!view.expired, 409, 'challenge_expired');
            state.progress[id] = 0;
          }
        });
        return noContent();
      }
      if (req.method === 'POST' && area === 'achievements' && action === 'claim') {
        const claimed = await update((state) => {
          const entry = achievementViews(state, today).find((achievement) => achievement.id === id);
          requireValue(entry, 404, 'achievement_not_found');
          if (!entry.unlocked) return null;
          if (!entry.claimed_at) {
            entry.claimed_at = now.toISOString();
            state.achievementClaims ??= {};
            state.achievementClaims[id] = entry.claimed_at;
            state.xp += entry.xp_reward;
            if (entry.reward_id) state.rewards[entry.reward_id] = { title: entry.reward_title };
          }
          return entry;
        });
        return claimed ? res.json(claimed) : noContent();
      }
      if (key === 'POST streak/reward/claim') {
        const claimed = await update((state) => {
          const data = streak(state, today);
          if (!data.reward_available) return null;
          state.streakRewardClaimed = true;
          state.xp += 100;
          state.rewards[DEMO_REWARD] ??= { title: rewardTitle };
          return { days: data.current_streak, xp_gained: 100, reward: reward(DEMO_REWARD, state.rewards[DEMO_REWARD]) };
        });
        return claimed ? res.json(claimed) : noContent();
      }
      if (req.method === 'POST' && area === 'rewards' && action === 'claim') {
        const promocode = await update((state) => {
          requireValue(Object.hasOwn(state.rewards, id), 404, 'reward_not_found');
          const entry = state.rewards[id];
          entry.promocode ??= 'DEMO-' + createHash('sha256').update(uid + ':' + id).digest('hex').slice(0, 10).toUpperCase();
          return entry.promocode;
        });
        return res.json({ promocode });
      }

      requireValue(req.method === 'GET', 404, 'not_found');
      const state = readState(await user.get());
      if (route === 'profile') return res.json(profile(uid, state));
      if (route === 'account') {
        requireValue(state.account, 404, 'account_not_found');
        return res.json(state.account);
      }
      if (route === 'streak') return res.json(streak(state, today));
      if (route === 'achievements') return res.json(achievementViews(state, today));
      if (route === 'rewards') return res.json(Object.entries(state.rewards).map(([id, entry]) => reward(id, entry)));
      if (area === 'rewards' && id && !action) {
        requireValue(Object.hasOwn(state.rewards, id), 404, 'reward_not_found');
        return res.json(reward(id, state.rewards[id]));
      }
      if (route === 'challenges') {
        const catalog = await challenges.get();
        return res.json(catalog.docs.map((doc) => challengeView(doc.id, doc.data(), state, now)));
      }
      if (route === 'leaderboard' || route === 'account/overview') {
        const snapshots = await users.where('totalPayments', '>', 0).get();
        const entries = snapshots.docs
          .filter((doc) => doc.data().account?.profile_visible !== false)
          .sort((left, right) => right.data().xp - left.data().xp || left.id.localeCompare(right.id))
          .map((doc, index) => {
            const userProfile = profile(doc.id, doc.data());
            return {
              rank: index + 1, name: userProfile.name, score: userProfile.xp,
              level_title: LEVELS[userProfile.level - 1], is_current_user: doc.id === uid,
            };
          });
        const current = entries.find((entry) => entry.is_current_user) ?? null;
        if (route === 'leaderboard') {
          return res.json({
            entries: entries.slice(0, 20), current_user: current,
            profile_visible: state.account?.profile_visible ?? true,
            latest_payment_xp: state.activity[0]?.xp ?? 0,
          });
        }
        const achievements = achievementViews(state, today);
        return res.json({
          profile: profile(uid, state), streak_days: streak(state, today).current_streak,
          claimed_achievements: achievements.filter((entry) => entry.claimed_at).length,
          total_achievements: achievements.length,
          rank: current?.rank ?? null, activity: state.activity, can_collect_payment_xp: false,
        });
      }
      throw new ApiError(404, 'not_found');
    } catch (error) {
      if (!(error instanceof ApiError)) console.error('Game API failure', error);
      const code = error instanceof ApiError ? error.message : 'internal_error';
      return res.status(error instanceof ApiError ? error.status : 500).json({ code, message: code });
    }
  };
}

module.exports = { createApi };
