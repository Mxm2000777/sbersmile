import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';

class HomeAchievementCard extends StatelessWidget {
  final Achievement? achievement;
  final VoidCallback onTap;

  const HomeAchievementCard({
    super.key,
    required this.achievement,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final title = achievement?.title ?? 'Первая улыбка';
    final description = achievement?.description ?? 'Оплати улыбкой 1 раз';
    final progress = (achievement?.progress ?? 0.0).clamp(0.0, 1.0);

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
                    color: HomeColors.purpleSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sentiment_satisfied_alt_rounded,
                    color: HomeColors.purpleAccent,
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
              title,
              style: const TextStyle(
                color: HomeColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                color: HomeColors.textSecondary,
                fontSize: 12,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: const Color(0xFFDADDE4),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  HomeColors.purpleAccent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
