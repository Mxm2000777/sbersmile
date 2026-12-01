import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';

class HomeStreakCard extends StatelessWidget {
  final StreakData streak;
  final VoidCallback onTap;

  const HomeStreakCard({super.key, required this.streak, required this.onTap});

  String _daysLabel(int count) {
    final mod100 = count % 100;
    if (mod100 >= 11 && mod100 <= 14) return '$count дней';
    return switch (count % 10) {
      1 => '$count день',
      2 || 3 || 4 => '$count дня',
      _ => '$count дней',
    };
  }

  @override
  Widget build(BuildContext context) {
    final hasStreak = streak.currentStreak > 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 152,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HomeColors.cardMuted,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: HomeColors.cardWhite,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.local_fire_department_outlined,
                    color: hasStreak
                        ? HomeColors.sberGreen
                        : HomeColors.textMuted,
                    size: 20,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: HomeColors.textMuted,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _daysLabel(streak.currentStreak),
              style: const TextStyle(
                color: HomeColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasStreak
                  ? 'Рекорд: ${_daysLabel(streak.longestStreak)}'
                  : 'Серия начнётся с первой оплаты',
              style: const TextStyle(
                color: HomeColors.textSecondary,
                fontSize: 12,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
