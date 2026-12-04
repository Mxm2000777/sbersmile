import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/models.dart';

class PaymentResultPage extends StatelessWidget {
  const PaymentResultPage({super.key, required this.result});

  final PaymentResult result;

  void _close(BuildContext context, {bool showRewards = false}) {
    if (context.canPop()) {
      context.pop(showRewards);
    } else {
      context.go(showRewards ? Routes.rewards : Routes.home);
    }
  }

  String get _amount {
    final rubles = result.amountKopecks ~/ 100;
    final kopecks = result.amountKopecks % 100;
    final fraction = kopecks == 0 ? '' : ',${'$kopecks'.padLeft(2, '0')}';
    return '$rubles$fraction ₽';
  }

  @override
  Widget build(BuildContext context) {
    final hasReward = result.highlights.any(
      (item) => item.kind == PaymentHighlightKind.reward,
    );
    final paidAt = result.paidAt.toLocal();
    final time = '${paidAt.hour}:${'${paidAt.minute}'.padLeft(2, '0')}';
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: HomeColors.background,
          body: Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 300,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: [Color(0xFF13B5A7), HomeColors.sberGreen],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 58),
                                  const Center(child: _SuccessIcon()),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Оплата улыбкой прошла!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$_amount · $time',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  _XpCard(result: result),
                                  const SizedBox(height: 10),
                                  _ResultCard(result: result),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 24,
                                  bottom: 20,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 54),
                                        backgroundColor: HomeColors.sberGreen,
                                      ),
                                      onPressed: () => _close(context),
                                      child: const Text('Продолжить'),
                                    ),
                                    if (hasReward) ...[
                                      const SizedBox(height: 8),
                                      FilledButton.tonal(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 54),
                                          backgroundColor: const Color(
                                            0xFFC9E5D2,
                                          ),
                                          foregroundColor: const Color(
                                            0xFF126C29,
                                          ),
                                        ),
                                        onPressed: () =>
                                            _close(context, showRewards: true),
                                        child: const Text('Посмотреть награду'),
                                      ),
                                    ],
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessIcon extends StatelessWidget {
  const _SuccessIcon();

  @override
  Widget build(BuildContext context) => const CircleAvatar(
    radius: 36,
    backgroundColor: Colors.white,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.crop_free_rounded, color: HomeColors.sberGreen, size: 40),
        Icon(
          Icons.sentiment_satisfied_alt_outlined,
          color: HomeColors.sberGreen,
          size: 24,
        ),
      ],
    ),
  );
}

class _XpCard extends StatelessWidget {
  const _XpCard({required this.result});

  final PaymentResult result;

  @override
  Widget build(BuildContext context) {
    final targetXp = result.xpToNextLevel.clamp(1, double.infinity);
    final progress = (result.xp / targetXp).clamp(0.0, 1.0);
    final previousProgress = ((result.xp - result.xpGained) / targetXp).clamp(
      0.0,
      1.0,
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _Badge(Icons.bolt_outlined, HomeColors.sberGreen),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '+${result.xpGained} XP',
                      style: const TextStyle(
                        color: HomeColors.sberGreen,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Уровень ${result.level} · ${result.xp} / '
                      '${result.xpToNextLevel} XP',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (reduceMotion || previousProgress == progress)
            _progressIndicator(progress)
          else
            TweenAnimationBuilder<double>(
              tween: Tween(begin: previousProgress, end: progress),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => _progressIndicator(value),
            ),
        ],
      ),
    );
  }

  Widget _progressIndicator(double value) => LinearProgressIndicator(
    value: value,
    color: HomeColors.sberGreen,
    backgroundColor: const Color(0xFFE0F3E4),
    borderRadius: BorderRadius.circular(8),
    minHeight: 8,
    semanticsLabel: 'Прогресс уровня',
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final PaymentResult result;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final rows = [
      (
        icon: Icons.local_fire_department_outlined,
        color: const Color(0xFFFF7528),
        title: 'Стрик · ${result.streak} дн.',
        subtitle: 'Дни с оплатой улыбкой подряд',
      ),
      for (final item in result.highlights) _highlight(item),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const Divider(height: 1),
            _RevealResult(
              animated: index > 0 && !reduceMotion,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _Badge(row.icon, row.color),
                title: Text(
                  row.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(row.subtitle),
                trailing: const Icon(
                  Icons.check_circle,
                  color: HomeColors.sberGreen,
                  size: 22,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  ({IconData icon, Color color, String title, String subtitle}) _highlight(
    PaymentHighlight item,
  ) {
    final xp = item.xp > 0 ? ' · +${item.xp} XP' : '';
    return switch (item.kind) {
      PaymentHighlightKind.achievement => (
        icon: Icons.workspace_premium_outlined,
        color: const Color(0xFF8859FF),
        title: 'Достижение «${item.title}»',
        subtitle: '${item.detail ?? 'Получено'}$xp',
      ),
      PaymentHighlightKind.challenge => (
        icon: Icons.flag_outlined,
        color: const Color(0xFF3B72FF),
        title: 'Челлендж «${item.title}»',
        subtitle: 'Выполнен$xp',
      ),
      PaymentHighlightKind.reward => (
        icon: Icons.card_giftcard_outlined,
        color: const Color(0xFF8859FF),
        title: 'Новая награда',
        subtitle: item.title,
      ),
    };
  }
}

class _RevealResult extends StatelessWidget {
  const _RevealResult({required this.animated, required this.child});

  final bool animated;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!animated) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 380),
      curve: const Interval(.2, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        alwaysIncludeSemantics: true,
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, size: 20, color: color),
  );
}
