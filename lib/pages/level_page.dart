import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/level_progress_card.dart';

class LevelPage extends StatefulWidget {
  const LevelPage({super.key});

  @override
  State<LevelPage> createState() => _LevelPageState();
}

class _LevelPageState extends State<LevelPage> {
  late Future<UserProfile> _profile;
  bool _collecting = false;

  Future<void> _collectPaymentXp() async {
    if (_collecting) return;
    setState(() => _collecting = true);
    try {
      final result = await GameService.instance.collectPaymentXp();
      GameNotifications.refresh();
      if (!mounted) return;
      setState(() {
        _profile = result == null
            ? GameService.instance.getProfile()
            : Future.value(result.profile);
      });
      if (result != null) {
        await context.push(Routes.levelUp, extra: result);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось учесть оплаты. Попробуйте ещё раз.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _collecting = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _profile = GameService.instance.getProfile();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      fontFamily: AppTheme.fontFamily,
      brightness: Brightness.light,
      scaffoldBackgroundColor: HomeColors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: HomeColors.sberGreen),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: HomeColors.background,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          title: const Text(
            'Уровень',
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
              tooltip: 'Об уровнях',
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              icon: const Icon(Icons.info_outline_rounded, size: 20),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => Theme(
                  data: theme,
                  child: AlertDialog(
                    title: const Text('Как растёт уровень'),
                    content: const Text(
                      'Получайте XP за оплату улыбкой, серии, достижения и челленджи. Прогресс и награды следующего уровня показаны на этой странице.',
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
        body: FutureBuilder<UserProfile>(
          future: _profile,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: HomeColors.sberGreen),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Не удалось загрузить уровень'),
                    TextButton(
                      onPressed: () => setState(() {
                        _profile = GameService.instance.getProfile();
                      }),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              );
            }
            final profile = snapshot.requireData;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              children: [
                LevelProgressCard(profile: profile),
                if (profile.pendingPaymentXp > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: FilledButton.icon(
                      onPressed: _collecting ? null : _collectPaymentXp,
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(
                        _collecting
                            ? 'Учитываем оплаты…'
                            : 'Учесть последние оплаты · +${profile.pendingPaymentXp} XP',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 18, 4, 12),
                  child: Text(
                    'Как получить опыт',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                const _ExperienceList(),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 18, 4, 12),
                  child: Text(
                    'Путь уровней',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                _LevelList(profile: profile),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExperienceList extends StatelessWidget {
  const _ExperienceList();

  static const _items = [
    (
      Icons.face_retouching_natural,
      'Оплата улыбкой',
      '+50 XP',
      HomeColors.sberGreen,
      Color(0xFFFFF1E8),
    ),
    (
      Icons.local_fire_department_outlined,
      'Каждый день серии',
      '+20 XP',
      Color(0xFFFF6B23),
      Color(0xFFFFF1E8),
    ),
    (
      Icons.workspace_premium_outlined,
      'Новое достижение',
      '+100 XP',
      Color(0xFF9657FF),
      Color(0xFFF2EBFF),
    ),
    (
      Icons.flag_outlined,
      'Выполненный челлендж',
      'до +300 XP',
      Color(0xFF3280FF),
      Color(0xFFEAF2FF),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _items[i].$5,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_items[i].$1, size: 20, color: _items[i].$4),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _items[i].$2,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _items[i].$3,
                    style: TextStyle(
                      color: _items[i].$4,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (i < _items.length - 1)
              const Divider(height: 1, color: Color(0xFFE1E4E9), indent: 40),
          ],
        ],
      ),
    );
  }
}

class _LevelList extends StatelessWidget {
  final UserProfile profile;

  const _LevelList({required this.profile});

  // shortcut: пороги и награды из макета, заменить при подключении правил backend.
  static const _details = [
    '0 XP',
    '200 XP',
    '400 XP',
    '600 XP · промокод Самокат',
    '1000 XP · 2 месяца музыки',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          for (var i = 0; i < UserProfile.levelNames.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: i + 1 < profile.level
                        ? HomeColors.sberGreen
                        : i + 1 == profile.level
                        ? HomeColors.greenSoft
                        : HomeColors.background,
                    child: i + 1 < profile.level
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 16,
                          )
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 14,
                              color: i + 1 == profile.level
                                  ? HomeColors.sberGreenDark
                                  : HomeColors.textSecondary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          UserProfile.levelNames[i],
                          style: TextStyle(
                            fontSize: 15,
                            color: i + 1 > profile.level
                                ? HomeColors.textSecondary
                                : HomeColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _details[i],
                          style: const TextStyle(
                            fontSize: 13,
                            color: HomeColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i + 1 == profile.level)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HomeColors.greenSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Сейчас',
                        style: TextStyle(
                          color: HomeColors.sberGreenDark,
                          fontSize: 11,
                        ),
                      ),
                    )
                  else if (i >= 3 && i + 1 > profile.level)
                    Icon(
                      i == 3
                          ? Icons.card_giftcard_outlined
                          : Icons.lock_outline,
                      color: HomeColors.textSecondary,
                      size: 16,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
