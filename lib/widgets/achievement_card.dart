import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import 'achievement_badge.dart';

class AchievementCard extends StatelessWidget {
  final Achievement achievement;
  final VoidCallback onTap;

  const AchievementCard({
    super.key,
    required this.achievement,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    return Material(
      color: const Color(0xFFF6F7F8),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 176),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AchievementBadge(achievement: a),
                  const Spacer(),
                  if (a.claimed)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 23,
                      color: HomeColors.sberGreen,
                    ),
                  if (a.canClaim)
                    Icon(
                      Icons.card_giftcard_rounded,
                      size: 22,
                      color: achievementColor(a),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                a.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: a.locked
                      ? HomeColors.textSecondary
                      : HomeColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                a.description,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  color: HomeColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              const Spacer(),
              if (a.claimed || a.canClaim)
                Text(
                  a.claimed ? 'Получено' : 'Забрать награду',
                  style: TextStyle(
                    fontSize: 11,
                    color: a.claimed
                        ? HomeColors.sberGreenDark
                        : achievementColor(a),
                    fontWeight: FontWeight.w500,
                  ),
                )
              else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: a.progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                    color: achievementColor(a),
                    backgroundColor: a.locked
                        ? const Color(0xFFEFF1F4)
                        : const Color(0xFFE5EEFD),
                    semanticsLabel:
                        'Прогресс ${a.title}: ${a.current} из ${a.target}',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${a.current} из ${a.target}',
                  style: TextStyle(
                    fontSize: 11,
                    color: a.locked
                        ? HomeColors.textMuted
                        : HomeColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
