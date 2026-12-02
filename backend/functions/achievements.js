const DAY = 86400000;
const paymentHour = new Intl.DateTimeFormat('en-GB', {
  timeZone: 'Asia/Yakutsk',
  hour: '2-digit',
  hourCycle: 'h23',
});

const payments = (state) => state.totalPayments;
const streak = (state) => state.longestStreak;
const challenges = (state) => Object.keys(state.progress)
  .filter((id) => Object.hasOwn(state.rewards, id)).length;
const membershipDays = (state, today) => {
  const firstDay = state.memberSince ?? state.paymentDates[0];
  return firstDay ? Math.floor((Date.parse(today) - Date.parse(firstDay)) / DAY) + 1 : 0;
};

const catalog = [
  ['first-smile', 'Первая улыбка', 'Первая оплата улыбкой', 'smile', 1, 50, payments],
  ['first-five', 'Первые пять', '5 оплат улыбкой', 'star', 5, 100, payments],
  ['week-streak', 'Серия', '7 дней подряд', 'fire', 7, 200, streak],
  ['ten-payments', 'Десять улыбок', '10 оплат улыбкой', 'bolt', 10, 100, payments, '30 дней музыки'],
  ['missionary', 'Миссионер', 'Выполни 5 челленджей', 'flag', 5, 100, challenges],
  ['fifty-payments', 'Полтинник', '50 оплат улыбкой', 'crown', 50, 300, payments],
  ['early-bird', 'Ранняя пташка', 'Оплата улыбкой до 9:00', 'clock', 1, 100, (state) => Number(Boolean(state.paidEarly))],
  ['gourmet', 'Гурман', '3 оплаты в кафе за неделю', 'cart', 3, 100, () => 0],
  ['explorer', 'Исследователь', 'Оплаты в 3 разных местах', 'map', 3, 100, () => 0],
  ['loyal', 'С нами месяц', '30 дней со СберУлыбкой', 'calendar', 30, 100, membershipDays],
  ['hundred-payments', 'Сотня улыбок', '100 оплат улыбкой', 'star', 100, 300, payments],
  ['big-spender', 'Крупная покупка', 'Покупка от 5 000 ₽', 'cart', 1, 300, (state) => Number(Boolean(state.madeLargePayment))],
  ['weekend', 'Выходные с улыбкой', 'Оплаты в субботу и воскресенье', 'calendar', 2, 100, (state) => state.weekendProgress ?? 0],
  ['two-weeks', 'Две недели подряд', '14 дней без пропусков', 'fire', 14, 200, streak],
  ['ten-challenges', 'Покоритель задач', 'Выполни 10 челленджей', 'flag', 10, 200, challenges],
  ['night-owl', 'Сова', 'Оплата улыбкой после 21:00', 'clock', 1, 100, (state) => Number(Boolean(state.paidLate))],
];

function achievementViews(state, today) {
  return catalog.map(([id, title, description, category, target, xp, progress, rewardTitle]) => {
    const claimedAt = state.achievementClaims?.[id] ??
      (id === 'first-smile' ? state.achievementClaimedAt : null);
    const current = claimedAt ? target : Math.max(0, Math.min(target, progress(state, today)));
    return {
      id, title, description, category, target, current,
      progress: current / target, xp_reward: xp, unlocked: current === target,
      claimed_at: claimedAt ?? null,
      ...(rewardTitle ? { reward_title: rewardTitle, reward_id: 'achievement-' + id } : {}),
    };
  });
}

function recordAchievementFacts(state, now, today, amountKopecks) {
  const hour = Number(paymentHour.format(now));
  if (hour < 9) state.paidEarly = true;
  if (hour >= 21) state.paidLate = true;
  if (amountKopecks >= 500000) state.madeLargePayment = true;

  const weekday = new Date(today).getUTCDay();
  if (weekday === 0 || weekday === 6) {
    const saturday = new Date(Date.parse(today) - DAY).toISOString().slice(0, 10);
    const completed = weekday === 0 && state.paymentDates.includes(saturday);
    state.weekendProgress = Math.max(state.weekendProgress ?? 0, completed ? 2 : 1);
  }
}

module.exports = { achievementViews, recordAchievementFacts };
