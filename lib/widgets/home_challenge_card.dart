import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/challenge_icons.dart';
import '../core/models.dart';

class HomeChallengeCard extends StatelessWidget {
  final VoidCallback onTap;
  final Challenge? challenge;

  const HomeChallengeCard({super.key, required this.onTap, this.challenge});

  @override
  Widget build(BuildContext context) {
    final active = challenge;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: HomeColors.homeCardGradient,
        ),
        child: active != null
            ? _activeCard(active)
            : Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: HomeColors.cardWhite,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.outlined_flag_rounded,
                      color: HomeColors.blueIcon,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Выбери первый челлендж',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Короткие задания на\nнеделю с наградами',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.85),
                    size: 22,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _activeCard(Challenge challenge) {
    final timeLeft = challenge.expiresAt.difference(DateTime.now());
    final days = timeLeft.inDays.clamp(0, 999);
    final hours = timeLeft.inHours.clamp(0, 23999) % 24;
    final progress = challenge.progress.clamp(0.0, 1.0);
    final target = challenge.paymentTarget;
    final progressText = target == null
        ? '${(progress * 100).round()}%'
        : '${(progress * target).round()} из $target оплат';
    const textStyle = TextStyle(color: Colors.white, fontSize: 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          children: [
            _badge(
              challengeIcons[challenge.icon]?.$2 ?? Icons.outlined_flag_rounded,
              'Активный челлендж',
            ),
            _badge(Icons.schedule, '$days д $hours ч'),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          challenge.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(challenge.description, style: textStyle),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
          color: const Color(0xFF31B4EA),
          backgroundColor: const Color(0xFFDFF0FC),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(progressText, style: textStyle),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                challenge.rewardTitle.isEmpty
                    ? '+${challenge.xpReward} XP'
                    : challenge.rewardTitle,
                style: textStyle,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _badge(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(icon, size: 12, color: HomeColors.blueIcon),
          ),
          TextSpan(text: '  $text'),
        ],
      ),
      style: const TextStyle(
        color: Color(0xFF1675C4),
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
