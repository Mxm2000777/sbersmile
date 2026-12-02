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

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: HomeColors.homeTileGradient,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: firstReward == null ? const Color(0xFFCAF2D3) : null,
                gradient: firstReward != null
                    ? const LinearGradient(
                        colors: [Color(0xFF13A7A2), Color(0xFF9CCC58)],
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                      )
                    : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: firstReward != null
                    ? const Icon(
                        Icons.star_border_rounded,
                        color: Colors.white,
                        size: 22,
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
                    firstReward != null ? firstReward.description : 'Платите улыбкой и выполняйте задания\nнаграды от сервисов Сбера придут сюда',
                    style: const TextStyle(
                      color: HomeColors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (firstReward != null) ...[
              const SizedBox(width: 8),
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    'Новая',
                    style: TextStyle(color: Color(0xFF127B25), fontSize: 11),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
