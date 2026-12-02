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

    const accent = Color(0xFFC64F15);
    final untilReward = 5 - streak.currentStreak;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: hasStreak ? 174 : 134),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: HomeColors.homeTileGradient,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(
                  Icons.local_fire_department_outlined,
                  color: accent,
                  size: 18,
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: accent,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _daysLabel(streak.currentStreak),
              style: const TextStyle(
                color: HomeColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              hasStreak
                  ? 'Серия оплат улыбкой'
                  : 'Серия начнётся с первой оплаты',
              style: const TextStyle(
                color: HomeColors.textSecondary,
                fontSize: 12,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (hasStreak) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var day = 1; day <= 7; day++)
                    Expanded(
                      child: Container(
                        height: 6,
                        margin: EdgeInsets.only(right: day == 7 ? 0 : 4),
                        decoration: BoxDecoration(
                          color: day <= streak.currentStreak
                              ? const Color(0xFFFF7528)
                              : day == 5
                              ? const Color(0xFFFFBE19)
                              : const Color(0xFFCED3D6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                untilReward > 0
                    ? 'Награда через ${_daysLabel(untilReward)}'
                    : streak.checkpointClaimed
                    ? 'Награда получена'
                    : 'Награда доступна',
                style: const TextStyle(color: accent, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
