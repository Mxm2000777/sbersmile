import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/streak_calendar.dart';

class StreakPage extends StatefulWidget {
  const StreakPage({super.key});

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> {
  static const _orange = Color(0xFFFF7528);
  late Future<StreakData> _streak = GameService.instance.getStreak();
  bool _claiming = false;

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      final result = await GameService.instance.claimStreakReward();
      if (result != null) GameNotifications.refresh();
      if (!mounted) return;
      setState(() {
        _streak = GameService.instance.getStreak();
      });
      if (result != null) {
        await context.push(Routes.streakClaimReward, extra: result);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось получить награду. Попробуйте ещё раз.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  String _days(int value) =>
      '$value ${value % 100 >= 11 && value % 100 <= 14 ? "дней" : switch (value % 10) {
              1 => "день",
              2 || 3 || 4 => "дня",
              _ => "дней",
            }}';

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      fontFamily: AppTheme.fontFamily,
      brightness: Brightness.light,
      scaffoldBackgroundColor: HomeColors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: _orange),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: HomeColors.background,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          title: const Text(
            'Стрик',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          leading: IconButton.filledTonal(
            tooltip: 'Назад',
            style: IconButton.styleFrom(backgroundColor: Colors.white),
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
          ),
          actions: [
            IconButton.filledTonal(
              tooltip: 'О серии',
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              icon: const Icon(Icons.info_outline_rounded, size: 20),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => Theme(
                  data: theme,
                  child: AlertDialog(
                    title: const Text('Как работает серия'),
                    content: const Text(
                      'Оплачивайте улыбкой каждый день. Несколько оплат за день считаются одним днём серии. За 5 дней подряд — +100 XP и кофе в подарок. Если пропустить день, новая серия начнётся со следующей оплаты. XP и полученные награды сохранятся.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Понятно'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: FutureBuilder<StreakData>(
          future: _streak,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _orange),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Не удалось загрузить серию'),
                    TextButton(
                      onPressed: () => setState(() {
                        _streak = GameService.instance.getStreak();
                      }),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              );
            }
            final streak = snapshot.requireData;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: [Color(0xFFFF592B), Color(0xFFFFA337)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Твоя серия',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '${streak.currentStreak} ',
                                        style: const TextStyle(
                                          fontSize: 48,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      TextSpan(
                                        text:
                                            '${_days(streak.currentStreak).split(" ").last} подряд',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            child: const Icon(
                              Icons.local_fire_department_outlined,
                              size: 36,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_border_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Лучший результат ${_days(streak.longestStreak)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _goal(streak),
                const SizedBox(height: 12),
                StreakCalendar(streak: streak),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: HomeColors.greenSoft,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.favorite_border_rounded,
                          color: HomeColors.sberGreen,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Пропуск не страшно',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'XP и полученные награды сохраняются. Новая серия начнётся со следующей оплаты.',
                              style: TextStyle(
                                fontSize: 13,
                                color: HomeColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _goal(StreakData streak) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.card_giftcard_outlined,
                color: _orange,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    streak.checkpointClaimed
                        ? 'Награда за 5 дней получена'
                        : streak.rewardAvailable
                        ? 'Цель 5 дней достигнута'
                        : 'Следующая цель 5 дней',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Награда: +100 XP и промокод на кофе',
                    style: TextStyle(
                      fontSize: 13,
                      color: HomeColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var day = 1; day <= 7; day++)
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: day <= streak.currentStreak
                            ? _orange
                            : const Color(0xFFFFF0E6),
                        border: Border.all(color: _orange, width: 1.5),
                      ),
                      child: Icon(
                        day == 5
                            ? Icons.card_giftcard_outlined
                            : Icons.local_fire_department_outlined,
                        size: 16,
                        color: day <= streak.currentStreak
                            ? Colors.white
                            : _orange,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$day д',
                      style: TextStyle(
                        fontSize: 11,
                        color: day <= streak.currentStreak
                            ? _orange
                            : HomeColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (streak.rewardAvailable) ...[
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _claiming ? null : _claim,
            style: FilledButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
            ),
            child: Text(_claiming ? 'Получаем награду…' : 'Получить награду'),
          ),
        ],
      ],
    ),
  );
}
