import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import 'achievement_card.dart';

class AchievementsCatalog extends StatefulWidget {
  final VoidCallback onAvailableActivities;
  final bool visible;

  const AchievementsCatalog({
    super.key,
    required this.onAvailableActivities,
    this.visible = true,
  });

  @override
  State<AchievementsCatalog> createState() => _AchievementsCatalogState();
}

class _AchievementsCatalogState extends State<AchievementsCatalog> {
  List<Achievement>? _items;
  bool _loading = true;
  bool _error = false;
  bool _celebrating = false;
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AchievementsCatalog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible && !_loading) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    List<Achievement>? loaded;
    try {
      final items = await GameService.instance.getAchievements();
      loaded = items;
      if (mounted) setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (loaded != null) await _celebrate(loaded);
  }

  Future<void> _celebrate(List<Achievement> items) async {
    if (_celebrating) return;
    _celebrating = true;
    final service = GameService.instance;
    try {
      for (final item in items) {
        if (!item.claimed || !item.celebrationPending) continue;
        if (!mounted ||
            !widget.visible ||
            ModalRoute.of(context)?.isCurrent != true) {
          break;
        }
        await context.push(Routes.achievementClaim(item.id), extra: item);
        final seen = await service.claimAchievement(item.id);
        if (!mounted || seen == null) continue;
        setState(() {
          _items = _items?.map((a) => a.id == seen.id ? seen : a).toList();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      _celebrating = false;
    }
  }

  Future<void> _open(Achievement a) async {
    await context.push(Routes.achievement(a.id));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_items == null && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items == null && _error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Не удалось загрузить достижения'),
            TextButton(onPressed: _load, child: const Text('Повторить')),
          ],
        ),
      );
    }
    final items = _items ?? [];
    final received = items.where((a) => a.claimed).length;
    final filtered = items
        .where(
          (a) => switch (_filter) {
            1 => !a.claimed && !a.locked,
            2 => a.claimed,
            _ => true,
          },
        )
        .toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth < 350 ||
                MediaQuery.textScalerOf(context).scale(14) > 20
            ? 1
            : constraints.maxWidth > 650
            ? 3
            : 2;
        return RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            key: const PageStorageKey('achievements-catalog'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              if (_error)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextButton(
                    onPressed: _load,
                    child: const Text('Не удалось обновить. Повторить'),
                  ),
                ),
              if (filtered.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: [Color(0xFF0BA5A7), Color(0xFFA0CE62)],
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Получено',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$received ',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'из ${items.length} достижений',
                                  ),
                                ],
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: items.isEmpty
                                    ? 0
                                    : received / items.length,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(4),
                                color: Colors.white,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFDF5A),
                          border: Border.all(
                            color: const Color(0xFFFFC71B),
                            width: 8,
                          ),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_outlined,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < 3; i++)
                    ChoiceChip(
                      label: Text(['Все', 'В процессе', 'Полученные'][i]),
                      selected: _filter == i,
                      showCheckmark: false,
                      selectedColor: HomeColors.sberGreen,
                      backgroundColor: Colors.white,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      labelStyle: TextStyle(
                        color: _filter == i
                            ? Colors.white
                            : HomeColors.textPrimary,
                        fontSize: 15,
                      ),
                      onSelected: (_) => setState(() => _filter = i),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 52),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/achievements_empty.png',
                        width: 180,
                        height: 170,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _filter == 2
                            ? 'Пока нет полученных достижений'
                            : 'Пока нет достижений в этом списке',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          _filter == 2
                              ? 'Первое достижение «Первая улыбка».\nОплатите покупку улыбкой, и оно появится здесь.'
                              : 'Выберите доступную активность, чтобы начать новый путь к наградам.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: HomeColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: FilledButton(
                          onPressed: _filter == 2
                              ? () => context.push(Routes.smilePayment)
                              : widget.onAvailableActivities,
                          style: FilledButton.styleFrom(
                            backgroundColor: HomeColors.sberGreen,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            _filter == 2 ? 'Оплатить' : 'Смотреть челленджи',
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (var start = 0; start < filtered.length; start += columns)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var col = 0; col < columns; col++) ...[
                            if (col > 0) const SizedBox(width: 12),
                            Expanded(
                              child: start + col < filtered.length
                                  ? AchievementCard(
                                      achievement: filtered[start + col],
                                      onTap: () => _open(filtered[start + col]),
                                    )
                                  : const SizedBox(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
