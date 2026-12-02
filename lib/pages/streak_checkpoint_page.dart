import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/models.dart';
import '../widgets/falling_confetti.dart';

class StreakCheckpointPage extends StatelessWidget {
  final StreakRewardResult result;

  const StreakCheckpointPage({super.key, required this.result});

  static const _orange = Color(0xFFFF7528);

  void _close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.streakDetails);

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      fontFamily: AppTheme.fontFamily,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(seedColor: _orange),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFFFF4D2D), Color(0xFFFFB53F)],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(child: FallingConfetti()),
                ),
                LayoutBuilder(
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
                                  child: IconButton.filledTonal(
                                    tooltip: 'Закрыть',
                                    onPressed: () => _close(context),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: 168,
                                  height: 168,
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.25),
                                  ),
                                  child: const DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                    ),
                                    child: Icon(
                                      Icons.local_fire_department_outlined,
                                      color: _orange,
                                      size: 52,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '${result.days} дней подряд!',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Контрольная точка серии пройдена.\nТак держать — привычка формируется!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (var day = 0; day < result.days; day++)
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.local_fire_department_outlined,
                                          color: _orange,
                                          size: 20,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFB8794D),
                                              Color(0xFF63391F),
                                            ],
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.local_cafe_outlined,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '+${result.xpGained} XP и промокод',
                                              style: const TextStyle(
                                                color: Colors.black,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              result.reward.title.replaceAll(
                                                '300 ₽',
                                                '300\u00a0₽',
                                              ),
                                              style: const TextStyle(
                                                color: Colors.black,
                                                fontSize: 15,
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
                            Padding(
                              padding: const EdgeInsets.only(top: 32),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  FilledButton(
                                    onPressed: () => _close(context),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: _orange,
                                      minimumSize: const Size.fromHeight(56),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      textStyle: theme.textTheme.labelLarge!
                                          .copyWith(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    child: const Text('Продолжить'),
                                  ),
                                  const SizedBox(height: 12),
                                  TextButton(
                                    onPressed: () => showModalBottomSheet<void>(
                                      context: context,
                                      backgroundColor: Colors.white,
                                      showDragHandle: true,
                                      isScrollControlled: true,
                                      builder: (context) => Theme(
                                        data: theme,
                                        child: SafeArea(
                                          child: SingleChildScrollView(
                                            padding: const EdgeInsets.fromLTRB(
                                              24,
                                              0,
                                              24,
                                              24,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Text(
                                                  result.reward.brand,
                                                  style: theme
                                                      .textTheme
                                                      .titleLarge,
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  result.reward.title,
                                                  style: theme
                                                      .textTheme
                                                      .headlineSmall,
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  result.reward.description,
                                                  style:
                                                      theme.textTheme.bodyLarge,
                                                ),
                                                const SizedBox(height: 24),
                                                FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(context),
                                                  child: const Text('Понятно'),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(48),
                                      textStyle: theme.textTheme.labelLarge!
                                          .copyWith(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    child: const Text('Посмотреть награду'),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
