const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

const projectId = 'demo-sbersmile';
const authEmulator = '127.0.0.1:9099';
const baseUrl = `http://127.0.0.1:5001/${projectId}/us-central1/api/api/v1`;
process.env.FIREBASE_AUTH_EMULATOR_HOST = authEmulator;
initializeApp({ projectId });

async function auth(method, body) {
  const url = `http://${authEmulator}/identitytoolkit.googleapis.com/v1/accounts:${method}?key=demo-key`;
  const response = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ...body, returnSecureToken: true }),
  });
  assert.ok(response.ok, await response.clone().text());
  return response.json();
}

async function api(method, route, token, body, status = 200) {
  const response = await fetch(baseUrl + route, {
    method,
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify(body),
  });
  assert.equal(response.status, status, `${method} ${route} ${await response.clone().text()}`);
  return status === 204 ? undefined : response.json();
}

async function main() {
  const email = `admin-${randomUUID()}@example.test`;
  const password = randomUUID();
  const administrator = await auth('signUp', { email, password });
  await getAuth().setCustomUserClaims(administrator.localId, { admin: true });
  const adminToken = (await auth('signInWithPassword', { email, password })).idToken;
  const player = await auth('signUp');
  const playerToken = player.idToken;

  const initialProfile = await api('GET', '/profile', playerToken);
  assert.equal(initialProfile.xp, 0);
  const builtIn = await api('GET', '/achievements', playerToken);
  assert.equal(builtIn.length, 16);
  assert.ok(builtIn.every((entry) => entry.progress === 0 && !entry.unlocked));
  await api('PUT', '/account', playerToken, { name: 'Участник демо', email: 'player@example.test' });
  assert.ok((await api('GET', '/admin/users', adminToken)).some((entry) => entry.id === player.localId));

  const challenge = {
    title: 'Две оплаты', description: 'Оплатите улыбкой дважды',
    payment_target: 2, reward_title: 'Демо-промокод', xp_reward: 25,
    expires_at: new Date(Date.now() + 3600000).toISOString(),
  };
  await api('POST', '/admin/challenges', playerToken, challenge, 403);
  const { id } = await api('POST', '/admin/challenges', adminToken, challenge, 201);
  const currentChallenge = async () => (await api('GET', '/challenges', playerToken)).find((entry) => entry.id === id);
  assert.equal((await currentChallenge()).joined, false);
  await api('POST', `/challenges/${id}/join`, playerToken, undefined, 204);
  assert.equal((await currentChallenge()).progress, 0);
  assert.equal((await currentChallenge()).joined, true);

  const payment = { user_id: player.localId, amount_kopecks: 15000, event_id: randomUUID() };
  const [first, repeated] = await Promise.all([
    api('POST', '/admin/test-payments', adminToken, payment),
    api('POST', '/admin/test-payments', adminToken, payment),
  ]);
  assert.deepEqual(first, repeated);
  assert.equal(first.profile.xp, 50);
  assert.equal(first.streak.current_streak, 1);
  assert.equal((await currentChallenge()).progress, 0.5);
  await api('POST', '/admin/test-payments', adminToken, { ...payment, amount_kopecks: 20000 }, 409);

  const second = await api('POST', '/admin/test-payments', adminToken, { ...payment, event_id: randomUUID() });
  assert.equal(second.profile.xp, 125);
  assert.equal(second.profile.total_payments, 2);
  assert.equal(second.streak.current_streak, 1);
  assert.equal((await currentChallenge()).completed, true);
  assert.equal((await api('GET', '/leaderboard', playerToken)).current_user.score, 125);
  assert.equal((await api('GET', '/rewards', playerToken))[0].id, id);
  const claim = await api('POST', `/rewards/${id}/claim`, playerToken);
  assert.match(claim.promocode, /^DEMO-/);
  assert.deepEqual(await api('POST', `/rewards/${id}/claim`, playerToken), claim);
  const firstAchievement = await api('POST', '/achievements/first-smile/claim', playerToken);
  assert.ok(firstAchievement.claimed_at);
  assert.deepEqual(
    await api('POST', '/achievements/first-smile/claim', playerToken),
    firstAchievement,
  );
  assert.equal((await api('GET', '/profile', playerToken)).xp, 175);
  assert.equal((await api('GET', '/account/overview', playerToken)).claimed_achievements, 1);
  console.log('Firebase demo passed: admin access, publish, join, idempotent payments, streak, ranking and reward');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
