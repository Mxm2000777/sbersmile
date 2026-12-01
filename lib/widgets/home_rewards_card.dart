import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';

class HomeRewardsCard extends StatelessWidget {
  final List<Reward> claimedRewards;
  final VoidCallback onTap;

  const HomeRewardsCard({
    super.key,
    required this.claimedRewards,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final firstReward = claimedRewards.isNotEmpty ? claimedRewards.first : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: HomeColors.cardWhite,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: HomeColors.greenSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: firstReward != null
                    ? Text(
                        firstReward.emoji,
                        style: const TextStyle(fontSize: 22),
                      )
                    : const Icon(
                        Icons.card_giftcard_rounded,
                        color: HomeColors.sberGreen,
                        size: 22,
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    firstReward?.title ?? 'Здесь появятся промокоды',
                    style: const TextStyle(
                      color: HomeColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    firstReward != null
                        ? '${firstReward.brand} • ${firstReward.description}'
                        : 'Платите улыбкой и выполняйте задания\nнаграды от сервисов Сбера придут сюда',
                    style: const TextStyle(
                      color: HomeColors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
