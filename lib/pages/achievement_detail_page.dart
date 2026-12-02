import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/achievement_badge.dart';

class AchievementDetailPage extends StatefulWidget {
  final String id;
  const AchievementDetailPage({super.key, required this.id});

  @override
  State<AchievementDetailPage> createState() => _AchievementDetailPageState();
}

class _AchievementDetailPageState extends State<AchievementDetailPage> {
  late Future<Achievement?> _future = _load();
  bool _claiming = false;

  Future<Achievement?> _load() async {
    final items = await GameService.instance.getAchievements();
    for (final a in items) {
      if (a.id == widget.id) return a;
    }
    return null;
  }

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      final result = await GameService.instance.claimAchievement(widget.id);
      if (result != null) GameNotifications.refresh();
      if (!mounted) return;
      if (result != null) {
        setState(() {
          _future = Future.value(result);
        });
        await context.push(Routes.achievementClaim(result.id), extra: result);
      } else {
        setState(() {
          _future = _load();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось получить награду. Попробуйте ещё раз.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  Future<void> _share(BuildContext buttonContext) async {
    try {
      final a = await _future;
      if (a == null || !buttonContext.mounted) return;
      final box = buttonContext.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          text:
              'СберУлыбка: «${a.title}». ${a.claimed ? "Достижение получено!" : "Прогресс: ${a.current} из ${a.target}."}',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть меню «Поделиться»')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      appBar: AppBar(
        title: const Text(
          'Достижение',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        leading: IconButton.filledTonal(
          tooltip: 'Назад',
          style: IconButton.styleFrom(backgroundColor: Colors.white),
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.activity),
        ),
        actions: [
          Builder(
            builder: (buttonContext) => IconButton.filledTonal(
              tooltip: 'Поделиться',
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              onPressed: () => _share(buttonContext),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: FutureBuilder<Achievement?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Не удалось загрузить достижение'),
                  TextButton(
                    onPressed: () => setState(() {
                      _future = _load();
                    }),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }
          final a = snapshot.data;
          if (a == null) {
            return const Center(child: Text('Достижение не найдено'));
          }
          final color = achievementColor(a);
          final received = a.claimedAt;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 28),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.25),
                    radius: 0.75,
                    stops: const [0, 0.85],
                    colors: [color.withValues(alpha: 0.25), Colors.white],
                  ),
                ),
                child: Column(
                  children: [
                    AchievementBadge(achievement: a, size: 120),
                    const SizedBox(height: 26),
                    Text(
                      a.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      a.details.isEmpty ? a.description : a.details,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: HomeColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: a.unlocked
                            ? HomeColors.greenSoft
                            : const Color(0xFFE8F1FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            a.unlocked
                                ? Icons.check_rounded
                                : Icons.schedule_rounded,
                            size: 16,
                            color: a.unlocked
                                ? HomeColors.sberGreenDark
                                : HomeColors.blueIcon,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              received != null
                                  ? 'Получено ${achievementDate(received)}'
                                  : a.unlocked
                                  ? 'Выполнено'
                                  : 'В процессе',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: a.unlocked
                                    ? HomeColors.sberGreenDark
                                    : HomeColors.blueIcon,
                                fontSize: 15,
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
              _card(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Прогресс',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          '${a.current} из ${a.target}',
                          style: TextStyle(fontSize: 15, color: color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      label: 'Прогресс ${a.current} из ${a.target}',
                      child: a.target <= 14
                          ? Row(
                              children: [
                                for (var i = 0; i < a.target; i++) ...[
                                  if (i > 0) const SizedBox(width: 4),
                                  Expanded(
                                    child: Container(
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: i < a.current
                                            ? color
                                            : HomeColors.background,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: a.progress,
                                color: color,
                                backgroundColor: HomeColors.background,
                                minHeight: 8,
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      a.unlocked
                          ? 'Условие выполнено'
                          : a.id == 'ten-payments'
                          ? 'Осталось ${a.target - a.current} оплаты улыбкой'
                          : 'Осталось ${a.target - a.current} до цели',
                      style: const TextStyle(
                        fontSize: 13,
                        color: HomeColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                Column(
                  children: [
                    _row(
                      Icons.face_retouching_natural,
                      'Условие',
                      a.condition.isEmpty ? a.description : a.condition,
                      HomeColors.sberGreen,
                      HomeColors.greenSoft,
                    ),
                    const Divider(
                      height: 28,
                      indent: 48,
                      color: Color(0xFFE1E4E9),
                    ),
                    _row(
                      Icons.card_giftcard_outlined,
                      'Награда',
                      a.rewardSummary,
                      color,
                      color.withValues(alpha: 0.1),
                    ),
                    if (received != null) ...[
                      const Divider(
                        height: 28,
                        indent: 48,
                        color: Color(0xFFE1E4E9),
                      ),
                      _row(
                        Icons.calendar_today_outlined,
                        'Дата получения',
                        achievementDate(received),
                        HomeColors.blueIcon,
                        const Color(0xFFE8F1FF),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!a.unlocked)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F1FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: HomeColors.blueIcon,
                        size: 18,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Достижение засчитается автоматически\nничего нажимать не нужно',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                )
              else if (a.canClaim)
                FilledButton.icon(
                  onPressed: _claiming ? null : _claim,
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.card_giftcard_outlined, size: 18),
                  label: Text(
                    _claiming ? 'Получаем награду…' : 'Забрать награду',
                  ),
                )
              else if (a.rewardId case final rewardId?)
                FilledButton.icon(
                  onPressed: () =>
                      context.push(Routes.rewardPromocode(rewardId)),
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(
                    Icons.confirmation_number_outlined,
                    size: 18,
                  ),
                  label: const Text(
                    'Открыть промокод в «Наградах»',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: child,
  );

  Widget _row(
    IconData icon,
    String title,
    String text,
    Color color,
    Color background,
  ) => Row(
    children: [
      Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: HomeColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    ],
  );
}
