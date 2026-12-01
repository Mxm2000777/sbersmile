import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/models.dart';

class LevelProgressCard extends StatelessWidget {
  final UserProfile profile;

  const LevelProgressCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final remaining = (profile.xpToNextLevel - profile.xp).clamp(0, 999999);
    final maxLevel = profile.level >= UserProfile.levelNames.length;
    final payments = (remaining / 50).ceil();
    final paymentWord = payments % 100 >= 11 && payments % 100 <= 14
        ? 'оплат'
        : switch (payments % 10) {
            1 => 'оплата',
            2 || 3 || 4 => 'оплаты',
            _ => 'оплат',
          };
    final nextTitle = UserProfile
        .levelNames[profile.level.clamp(0, UserProfile.levelNames.length - 1)];

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const RadialGradient(
          center: Alignment(0, -0.3),
          radius: 0.85,
          colors: [Color(0xFFBBDD8F), Color(0xFFE9F7EF), Colors.white],
        ),
      ),
      child: Column(
        children: [
          Semantics(
            label:
                'Уровень ${profile.level}, ${profile.xp} из ${profile.xpToNextLevel} XP',
            child: ExcludeSemantics(
              child: SizedBox.square(
                dimension: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: 1,
                        strokeWidth: 16,
                        strokeAlign: -1,
                        color: const Color(0xFFE4F5E8),
                      ),
                    ),
                    Positioned.fill(
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF1BA537), Color(0xFF33D5AE)],
                        ).createShader(bounds),
                        child: CircularProgressIndicator(
                          value: profile.levelProgress,
                          strokeWidth: 16,
                          strokeAlign: -1,
                          strokeCap: StrokeCap.round,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${profile.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'уровень',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            profile.levelTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${profile.xp}',
                  style: const TextStyle(
                    color: HomeColors.sberGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' / ${profile.xpToNextLevel} XP',
                  style: const TextStyle(color: HomeColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.rocket_launch_outlined,
                  color: HomeColors.sberGreen,
                  size: 20,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        maxLevel
                            ? 'Вы достигли высшего уровня'
                            : 'До уровня ${profile.level + 1} «$nextTitle» $remaining XP',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        maxLevel
                            ? 'Продолжайте получать XP и награды'
                            : 'Это примерно $payments $paymentWord улыбкой',
                        style: const TextStyle(
                          color: HomeColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
