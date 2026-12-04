import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/challenge_icons.dart';
import '../core/game_service.dart';
import '../core/models.dart';

class ActivityChallenges extends StatefulWidget {
  final int filter;
  final ValueChanged<int> onFilterChanged;

  const ActivityChallenges({
    super.key,
    required this.filter,
    required this.onFilterChanged,
  });

  @override
  State<ActivityChallenges> createState() => _ActivityChallengesState();
}

class _ActivityChallengesState extends State<ActivityChallenges> {
  late Future<List<Challenge>> _future = GameService.instance.getChallenges();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didUpdateWidget(ActivityChallenges oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) {
      _future = GameService.instance.getChallenges();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final f = GameService.instance.getChallenges();
    setState(() {
      _future = f;
    });
    try {
      await f;
    } catch (_) {
      // FutureBuilder displays the error and retry action.
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _ChallengeTabs(filter: widget.filter, onChanged: widget.onFilterChanged),
      Expanded(
        child: FutureBuilder<List<Challenge>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: TextButton(
                  onPressed: _refresh,
                  child: const Text('Не удалось загрузить. Повторить'),
                ),
              );
            }
            final all = snap.requireData;
            final items = all
                .where(
                  (c) => switch (widget.filter) {
                    0 => c.joined && !c.completed && !c.expired,
                    1 => !c.joined && !c.completed && !c.expired,
                    _ => c.completed || c.expired,
                  },
                )
                .toList();
            final availableCount = all
                .where((c) => !c.joined && !c.completed && !c.expired)
                .length;

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // Featured card — only on "Available" tab
                  if (widget.filter == 1 && items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _FeaturedChallenge(
                        items.where((c) => c.icon != null).firstOrNull,
                      ),
                    ),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Здесь пока нет челленджей',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: HomeColors.textSecondary),
                      ),
                    ),
                  for (final c in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ChallengeCard(c: c, onChanged: _refresh),
                    ),
                  // "More available" banner — only on "Active" tab
                  if (widget.filter == 0 && availableCount > 0)
                    _MoreAvailableBanner(
                      count: availableCount,
                      onTap: () => widget.onFilterChanged(1),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}

class _ChallengeTabs extends StatefulWidget {
  final int filter;
  final ValueChanged<int> onChanged;
  const _ChallengeTabs({required this.filter, required this.onChanged});

  @override
  State<_ChallengeTabs> createState() => _ChallengeTabsState();
}

class _ChallengeTabsState extends State<_ChallengeTabs>
    with TickerProviderStateMixin {
  static const _tabs = [(1, 'Доступные'), (0, 'Активные'), (2, 'Завершённые')];
  TabController? _controller;

  int get _index => _tabs.indexWhere((tab) => tab.$1 == widget.filter);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    if (_controller?.animationDuration == duration) return;
    _controller?.dispose();
    _controller = TabController(
      length: _tabs.length,
      initialIndex: _index,
      animationDuration: duration,
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(_ChallengeTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter != oldWidget.filter) _controller!.animateTo(_index);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrollable = MediaQuery.textScalerOf(context).scale(14) > 18;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TabBar(
        controller: _controller,
        isScrollable: scrollable,
        tabAlignment: scrollable ? TabAlignment.start : TabAlignment.fill,
        dividerHeight: 0,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorAnimation: TabIndicatorAnimation.linear,
        indicatorPadding: const EdgeInsets.symmetric(
          horizontal: 2,
          vertical: 4,
        ),
        indicator: const ShapeDecoration(
          color: HomeColors.sberGreen,
          shape: StadiumBorder(),
        ),
        splashBorderRadius: BorderRadius.circular(24),
        labelPadding: EdgeInsets.symmetric(horizontal: scrollable ? 16 : 4),
        labelStyle: const TextStyle(
          fontSize: 14,
          height: 1.1,
          fontWeight: FontWeight.w600,
        ),
        labelColor: Colors.white,
        unselectedLabelColor: HomeColors.textPrimary,
        tabs: [
          for (final (_, label) in _tabs)
            Tab(
              height: scrollable ? null : 48,
              child: Text(
                label,
                maxLines: scrollable ? 1 : 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onTap: (index) {
          final filter = _tabs[index].$1;
          if (filter != widget.filter) widget.onChanged(filter);
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Challenge card
// ─────────────────────────────────────────────────

class _ChallengeCard extends StatelessWidget {
  final Challenge c;
  final VoidCallback onChanged;
  const _ChallengeCard({required this.c, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final expired = c.expired;
    final completed = c.completed;
    final active = !completed && !expired && c.joined;
    final accent = expired
        ? const Color(0xFFADB4BC)
        : completed
        ? const Color(0xFF20B86A)
        : challengePalette(c)?.$2 ?? const Color(0xFF3785FF);

    return Material(
      color: completed || expired ? Colors.white : const Color(0xFFF6F7F8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: completed || expired
            ? const BorderSide(color: Color(0xFFD4D5D6), width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          if (c.completed && !c.expired) {
            await context.push<void>(Routes.challengeComplete(c.id), extra: c);
          } else {
            await context.push<bool>(Routes.challenge(c.id), extra: c);
          }
          if (context.mounted) onChanged();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChallengeIcon(c: c, accent: accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          style: TextStyle(
                            color: expired
                                ? HomeColors.textSecondary
                                : HomeColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.description,
                          style: const TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Icon(
                      Icons.chevron_right,
                      color: Color(0xFF666666),
                      size: 20,
                    ),
                  ),
                ],
              ),
              if (active || expired) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: c.progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  color: accent,
                  backgroundColor: expired
                      ? const Color(0xFFF0F2F5)
                      : const Color(0xFFE5EEFD),
                ),
              ],
              const SizedBox(height: 10),
              _CardTags(c: c, accent: accent, active: active),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChallengeIcon extends StatelessWidget {
  final Challenge c;
  final Color accent;
  const _ChallengeIcon({required this.c, required this.accent});

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          c.expired ? accent : challengePalette(c)?.$2 ?? accent,
          c.expired
              ? Color.lerp(accent, Colors.white, .4)!
              : challengePalette(c)?.$3 ??
                    (c.completed
                        ? Color.lerp(accent, Colors.white, .4)!
                        : const Color(0xFF60B2FF)),
        ],
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: ExcludeSemantics(
      child: Center(
        child: Icon(challengeIcon(c), color: Colors.white, size: 25),
      ),
    ),
  );
}

class _CardTags extends StatelessWidget {
  final Challenge c;
  final Color accent;
  final bool active;
  const _CardTags({
    required this.c,
    required this.accent,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final expired = c.expired;
    final completed = c.completed;
    final target = c.paymentTarget ?? 5;
    final progressCount = (c.progress.clamp(0, 1) * target).round();

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (active) ...[
          _Tag(
            icon: Icons.check_circle_outline,
            label: '$progressCount из $target',
            color: HomeColors.textSecondary,
          ),
          _Tag(
            icon: Icons.access_time_outlined,
            label: 'Осталось ${c.daysLeft} д ${_hoursLeft(c)}',
            color: HomeColors.textSecondary,
          ),
          _Tag(
            icon: Icons.card_giftcard_outlined,
            label: c.xpReward > 0 ? '+${c.xpReward} XP' : c.rewardTitle,
            color: const Color(0xFF8759FF),
          ),
        ] else if (completed) ...[
          _Tag(
            icon: Icons.check_circle_outline,
            label: 'Выполнен',
            color: accent,
          ),
          _Tag(
            icon: Icons.card_giftcard_outlined,
            label: c.id == 'ch-first'
                ? 'Награда получена'
                : c.rewardTitle.isNotEmpty
                ? c.rewardTitle
                : '+${c.xpReward} XP',
            color: const Color(0xFF8759FF),
          ),
        ] else if (expired) ...[
          _Tag(
            icon: Icons.access_time_outlined,
            label: 'Время истекло',
            color: HomeColors.textSecondary,
          ),
          _Tag(
            label: 'Итог: $progressCount из $target',
            color: HomeColors.textSecondary,
          ),
        ] else ...[
          // Available
          _Tag(
            icon: Icons.access_time_outlined,
            label: _availableDuration(c),
            color: HomeColors.textSecondary,
          ),
          _Tag(
            icon: Icons.card_giftcard_outlined,
            label: c.rewardTitle.isEmpty ? '+${c.xpReward} XP' : c.rewardTitle,
            color: const Color(0xFF10AF25),
            backgroundColor: const Color(0xFFF1EBFF),
          ),
        ],
      ],
    );
  }
}

String _hoursLeft(Challenge c) {
  final diff = c.expiresAt.difference(DateTime.now());
  final h = diff.inHours % 24;
  return h > 0 ? '$h ч' : '';
}

String _availableDuration(Challenge c) {
  final days = (c.expiresAt.difference(DateTime.now()).inSeconds / 86400)
      .ceil()
      .clamp(0, 999);
  final ending = days % 100 >= 11 && days % 100 <= 14
      ? 'дней'
      : switch (days % 10) {
          1 => 'день',
          2 || 3 || 4 => 'дня',
          _ => 'дней',
        };
  return '$days $ending';
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final Color? backgroundColor;
  const _Tag({
    required this.label,
    required this.color,
    this.icon,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: backgroundColor ?? color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
        ],
        Flexible(
          child: Text(label, style: TextStyle(color: color, fontSize: 11)),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────
// "More available" banner
// ─────────────────────────────────────────────────

class _MoreAvailableBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _MoreAvailableBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFF0BA5A7), Color(0xFFA0CE62)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Ещё заданий во вкладке «Доступные»: $count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.white),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────
// Featured "Challenge of the week" card
// ─────────────────────────────────────────────────

class _FeaturedChallenge extends StatelessWidget {
  const _FeaturedChallenge(this.challenge);
  final Challenge? challenge;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [Color(0xFF12A9B0), Color(0xFF2779EE)],
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Задание недели',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
              const SizedBox(height: 6),
              Text(
                challenge?.title ?? 'Улыбка на все случаи',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                challenge?.description ??
                    'Оплати улыбкой в 3 разных категориях',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            challengeIcons[challenge?.icon]?.$2 ?? Icons.star_border_rounded,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}
