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

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: progress > 0 ? 174 : 134),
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
                  Icons.workspace_premium_outlined,
                  color: HomeColors.purpleAccent,
                  size: 18,
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: HomeColors.purpleAccent,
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
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: progress == 0
                    ? HomeColors.purpleSoft
                    : Colors.white,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  HomeColors.purpleAccent,
                ),
              ),
            ),
            if (achievement case final item? when progress > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${item.current} из ${item.target}',
                style: const TextStyle(color: Color(0xFF7146DA), fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
