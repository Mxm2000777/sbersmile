import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../core/app_router.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  late Future<_ActivityData> _future;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _future = _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<_ActivityData> _load() async {
    final svc = GameService.instance;
    final results = await Future.wait([
      svc.getAchievements(),
      svc.getChallenges(),
    ]);
    return _ActivityData(
      achievements: results[0] as List<Achievement>,
      challenges: results[1] as List<Challenge>,
    );
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            backgroundColor: AppColors.background,
            floating: true,
            snap: true,
            forceElevated: innerBoxIsScrolled,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: const Text(
              'Активность',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(44),
              child: _TabBar(controller: _tab),
            ),
          ),
        ],
        body: FutureBuilder<_ActivityData>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.accentGreen,
                  strokeWidth: 2,
                ),
              );
            }
            if (snap.hasError) {
              return Center(
                child: Text(
                  'Ошибка загрузки',
                  style: TextStyle(color: AppColors.danger),
                ),
              );
            }
            final d = snap.requireData;
            return TabBarView(
              controller: _tab,
              children: [
                _AchievementsTab(
                  achievements: d.achievements,
                  onRefresh: _refresh,
                ),
                _ChallengesTab(challenges: d.challenges, onRefresh: _refresh),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ActivityData {
  final List<Achievement> achievements;
  final List<Challenge> challenges;
  const _ActivityData({required this.achievements, required this.challenges});
}

// ── Tab Bar ───────────────────────────────────────────────────────────────────

class _TabBar extends StatelessWidget {
  final TabController controller;
  const _TabBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: TabBar(
        controller: controller,
        indicator: BoxDecoration(
          color: AppColors.accentGreen,
          borderRadius: BorderRadius.circular(8),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        tabs: const [
          Tab(text: 'Достижения'),
          Tab(text: 'Челленджи'),
        ],
      ),
    );
  }
}

// ── Achievements Tab ──────────────────────────────────────────────────────────

class _AchievementsTab extends StatelessWidget {
  final List<Achievement> achievements;
  final VoidCallback onRefresh;
  const _AchievementsTab({required this.achievements, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final unlocked = achievements.where((a) => a.unlocked).toList();
    final locked = achievements.where((a) => !a.unlocked).toList();
    final all = [...unlocked, ...locked];

    return RefreshIndicator(
      color: AppColors.accentGreen,
      backgroundColor: AppColors.surfaceRaised,
      onRefresh: () async => onRefresh(),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemCount: all.length,
        itemBuilder: (context, i) => _AchievementCard(a: all[i]),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final Achievement a;
  const _AchievementCard({required this.a});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(Routes.achievement(a.id), extra: a),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: a.unlocked ? AppColors.accentGreenMuted : AppColors.border,
            width: a.unlocked ? 1.5 : 1,
          ),
          boxShadow: [
            if (a.unlocked)
              BoxShadow(
                color: AppColors.accentGreen.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Opacity(
                  opacity: a.unlocked ? 1.0 : 0.25,
                  child: Text(a.emoji, style: const TextStyle(fontSize: 36)),
                ),
                if (a.unlocked)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.accentGreen.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.accentGreen,
                      size: 12,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              a.title,
              style: TextStyle(
                color: a.unlocked
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            if (!a.unlocked && a.progress > 0) ...[
              Stack(
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: a.progress,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.accentGreenBright,
                            Color(0xFF5AE87A),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${(a.progress * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ] else if (a.unlocked)
              Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    color: AppColors.accentGreen,
                    size: 14,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '+${a.xpReward} XP',
                    style: const TextStyle(
                      color: AppColors.accentGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              )
            else
              Text(
                '+${a.xpReward} XP',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Challenges Tab ────────────────────────────────────────────────────────────

class _ChallengesTab extends StatelessWidget {
  final List<Challenge> challenges;
  final VoidCallback onRefresh;
  const _ChallengesTab({required this.challenges, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final active = challenges.where((c) => !c.completed).toList();
    final done = challenges.where((c) => c.completed).toList();

    return RefreshIndicator(
      color: AppColors.accentGreen,
      backgroundColor: AppColors.surfaceRaised,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (active.isNotEmpty) ...[
            const _ListLabel(text: 'Активные'),
            const SizedBox(height: 10),
            ...active.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ChallengeCard(c: c),
              ),
            ),
          ],
          if (done.isNotEmpty) ...[
            const SizedBox(height: 8),
            const _ListLabel(text: 'Выполнены'),
            const SizedBox(height: 10),
            ...done.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ChallengeCard(c: c),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListLabel extends StatelessWidget {
  final String text;
  const _ListLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final Challenge c;
  const _ChallengeCard({required this.c});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(Routes.challenge(c.id), extra: c),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: c.completed ? AppColors.accentGreenMuted : AppColors.border,
            width: c.completed ? 1.5 : 1,
          ),
          boxShadow: [
            if (c.completed)
              BoxShadow(
                color: AppColors.accentGreen.withValues(alpha: 0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(c.emoji, style: const TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Stack(
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: c.progress,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: c.completed
                                  ? [
                                      AppColors.accentGreen,
                                      AppColors.accentGreenBright,
                                    ]
                                  : [
                                      AppColors.accentGreenBright,
                                      const Color(0xFF5AE87A),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+${c.xpReward} XP',
                  style: const TextStyle(
                    color: AppColors.accentGreenBright,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (c.completed)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.accentGreen.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.accentGreen,
                      size: 14,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${c.daysLeft}д',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
