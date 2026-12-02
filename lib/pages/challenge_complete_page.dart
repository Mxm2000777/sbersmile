import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/models.dart';
import '../core/challenge_icons.dart';
import '../widgets/achievement_badge.dart';
import '../widgets/falling_confetti.dart';

class ChallengeCompletePage extends StatelessWidget {
  const ChallengeCompletePage({super.key, required this.challenge});

  final Challenge challenge;

  void _close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.activity);

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF11B3A7), Color(0xFF24A033)],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(child: FallingConfetti()),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: IconButton(
                                    tooltip: 'Закрыть',
                                    onPressed: () => _close(context),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white24,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.close),
                                  ),
                                ),
                                SizedBox(
                                  height: 224,
                                  child: AchievementSpotlight(
                                    icon:
                                        challengeIcons[challenge.icon]?.$2 ??
                                        Icons.outlined_flag_rounded,
                                  ),
                                ),
                                Text(
                                  challenge.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 36,
                                    height: 1.1,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _panel(
                                  const Text(
                                    '✓ Челлендж выполнен',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    if (challenge.paymentTarget
                                        case final target? when target > 0) ...[
                                      Expanded(
                                        child: _metric(
                                          '$target/$target',
                                          'оплат',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Expanded(
                                      child: _metric(
                                        '+${challenge.xpReward}',
                                        'XP',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _panel(
                                  Row(
                                    children: [
                                      const CircleAvatar(
                                        backgroundColor: Color(0xFFF0EAFF),
                                        foregroundColor:
                                            HomeColors.purpleAccent,
                                        child: Icon(Icons.star_outline_rounded),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Награда начислена\n${challenge.rewardTitle.isEmpty ? '+${challenge.xpReward} XP' : challenge.rewardTitle}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 28),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _button(
                                    'Продолжить',
                                    () => _close(context),
                                    primary: true,
                                  ),
                                  const SizedBox(height: 8),
                                  _button(
                                    'Посмотреть награду',
                                    () => context.go(Routes.rewards),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _metric(String value, String label) => _panel(
    Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    ),
  );

  Widget _panel(
    Widget child, {
    EdgeInsets padding = const EdgeInsets.all(14),
  }) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .18),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );

  Widget _button(String label, VoidCallback action, {bool primary = false}) =>
      FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: primary
              ? Colors.white
              : Colors.white.withValues(alpha: .18),
          foregroundColor: primary ? HomeColors.sberGreenDark : Colors.white,
        ),
        child: Text(label),
      );
}
