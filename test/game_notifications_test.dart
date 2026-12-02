import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/game_notifications.dart';
import 'package:hti8/core/models.dart';

void main() {
  test('Reminder uses the server cutoff with its timezone', () {
    final cutoff = DateTime.parse('2026-12-03T00:00:00+09:00');
    final plan = planStreakReminder(
      _streak(expiresAt: cutoff),
      DateTime.utc(2026, 12, 2, 9),
    );

    expect(plan?.deadline, DateTime.utc(2026, 12, 2, 15));
    expect(plan?.at, DateTime.utc(2026, 12, 2, 12));
  });

  test('Payment moves the local-calendar reminder to the next day', () {
    final now = DateTime(2026, 12, 31, 12);
    final before = planStreakReminder(_streak(), now);
    final after = planStreakReminder(_streak(paidToday: true), now);

    expect(before?.at, DateTime(2026, 12, 31, 21));
    expect(after?.at, DateTime(2027, 1, 1, 21));
  });

  test(
    'Late reminders are immediate, and expired or absent streaks are skipped',
    () {
      final now = DateTime(2026, 12, 2, 23);
      final late = planStreakReminder(_streak(), now);
      expect(late?.deadline, DateTime(2026, 12, 3));
      expect(late?.at, isNull);
      expect(planStreakReminder(_streak(days: 0), now), isNull);
      expect(planStreakReminder(_streak(expiresAt: now), now), isNull);
      expect(
        planStreakReminder(_streak(today: DateTime(2026, 12, 1)), now),
        isNull,
      );
    },
  );
}

StreakData _streak({
  int days = 3,
  bool paidToday = false,
  DateTime? expiresAt,
  DateTime? today,
}) => StreakData(
  currentStreak: days,
  longestStreak: 5,
  paidToday: paidToday,
  rewardAvailable: false,
  expiresAt: expiresAt,
  today: today,
);
