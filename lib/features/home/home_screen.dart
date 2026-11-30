import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/data/game_service.dart';
import '../../core/data/models.dart';
import '../../core/router/app_router.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HomeData> _load() async {
    final svc = GameService.instance;
    final results = await Future.wait([
      svc.getProfile(),
      svc.getStreak(),
      svc.getAchievements(),
      svc.getChallenges(),
    ]);
    return _HomeData(
      profile: results[0] as UserProfile,
      streak: results[1] as StreakData,
      achievements: results[2] as List<Achievement>,
      challenges: results[3] as List<Challenge>,
    );
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const _HomeShimmer();
          }
          if (snap.hasError) {
            return Center(
              child: Text('Ошибка загрузки',
                  style: TextStyle(color: AppColors.danger)),
            );
          }
          final d = snap.requireData;
          return RefreshIndicator(
            color: AppColors.accentGreen,
            backgroundColor: AppColors.surfaceRaised,
            onRefresh: () async => _refresh(),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _HomeAppBar(profile: d.profile),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LevelCard(profile: d.profile),
                        const SizedBox(height: 12),
                        _StreakCard(streak: d.streak),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                _SectionHeader(
                  title: 'Челленджи',
                  onTap: () => context.go(Routes.activity),
                ),
                SliverToBoxAdapter(
                  child: _ChallengesStrip(challenges: d.challenges),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                _SectionHeader(
                  title: 'Достижения',
                  onTap: () => context.go(Routes.activity),
                ),
                SliverToBoxAdapter(
                  child: _AchievementsStrip(achievements: d.achievements),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HomeData {
  final UserProfile profile;
  final StreakData streak;
  final List<Achievement> achievements;
  final List<Challenge> challenges;

  const _HomeData({
    required this.profile,
    required this.streak,
    required this.achievements,
    required this.challenges,
  });
}

// ── App Bar ───────────────────────────────────────────────────────────────────

class _HomeAppBar extends StatelessWidget {
  final UserProfile profile;
  const _HomeAppBar({required this.profile});

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      backgroundColor: AppColors.background,
      floating: true,
      snap: true,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.surfaceRaised,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(profile.avatarEmoji,
                  style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Привет, ${profile.name}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${profile.totalPayments} оплат улыбкой',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.card_giftcard_rounded,
              color: AppColors.accentGreenBright),
          tooltip: 'Награды',
          onPressed: () => context.go(Routes.rewards),
        ),
      ],
    );
  }
}

// ── Level Card ────────────────────────────────────────────────────────────────

class _LevelCard extends StatelessWidget {
  final UserProfile profile;
  const _LevelCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go(Routes.levelDetails),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A3A25), Color(0xFF0E2018)],
          ),
          border: Border.all(color: AppColors.accentGreenMuted, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accentGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Уровень ${profile.level}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted, size: 20),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${profile.xp} XP',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'до уровня ${profile.level + 1}: ${profile.xpToNextLevel - profile.xp} XP',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: profile.levelProgress,
                backgroundColor: AppColors.border,
                valueColor:
                    const AlwaysStoppedAnimation(AppColors.accentGreenBright),
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Streak Card ───────────────────────────────────────────────────────────────

class _StreakCard extends StatelessWidget {
  final StreakData streak;
  const _StreakCard({required this.streak});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go(Routes.streakDetails),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF2A1A00),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF5A3A00)),
              ),
              child: const Center(
                child: Text('🔥', style: TextStyle(fontSize: 26)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${streak.currentStreak} дней подряд',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    streak.paidToday
                        ? 'Сегодня уже оплачено ✓'
                        : 'Оплати сегодня, чтобы не прервать серию',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (streak.rewardAvailable)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.accentGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Забрать',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  const _SectionHeader({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                )),
            GestureDetector(
              onTap: onTap,
              child: const Text(
                'Все',
                style: TextStyle(
                  color: AppColors.accentGreenBright,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Challenges Strip ──────────────────────────────────────────────────────────

class _ChallengesStrip extends StatelessWidget {
  final List<Challenge> challenges;
  const _ChallengesStrip({required this.challenges});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: challenges.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final c = challenges[i];
          return GestureDetector(
            onTap: () => context.go(Routes.challenge(c.id)),
            child: Container(
              width: 180,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: c.completed
                      ? AppColors.accentGreenMuted
                      : AppColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.emoji, style: const TextStyle(fontSize: 28)),
                      if (c.completed)
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.accentGreen, size: 18)
                      else
                        Text(
                          '${c.daysLeft}д',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    c.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: c.progress,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(
                        c.completed
                            ? AppColors.accentGreen
                            : AppColors.accentGreenBright,
                      ),
                      minHeight: 4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '+${c.xpReward} XP',
                    style: const TextStyle(
                      color: AppColors.accentGreenBright,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Achievements Strip ────────────────────────────────────────────────────────

class _AchievementsStrip extends StatelessWidget {
  final List<Achievement> achievements;
  const _AchievementsStrip({required this.achievements});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 128,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: achievements.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final a = achievements[i];
          return GestureDetector(
            onTap: () => context.go(Routes.achievement(a.id)),
            child: Container(
              width: 100,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: a.unlocked
                      ? AppColors.accentGreenMuted
                      : AppColors.border,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Opacity(
                    opacity: a.unlocked ? 1.0 : 0.35,
                    child: Text(a.emoji,
                        style: const TextStyle(fontSize: 32)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    a.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: a.unlocked
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Shimmer placeholder ───────────────────────────────────────────────────────

class _HomeShimmer extends StatelessWidget {
  const _HomeShimmer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 80, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _shimmerBox(height: 100, radius: 20),
          const SizedBox(height: 12),
          _shimmerBox(height: 72, radius: 16),
          const SizedBox(height: 24),
          _shimmerBox(height: 20, radius: 8, width: 120),
          const SizedBox(height: 12),
          Row(
            children: [
              _shimmerBox(height: 160, radius: 16, width: 180),
              const SizedBox(width: 12),
              _shimmerBox(height: 160, radius: 16, width: 180),
            ],
          ),
        ],
      ),
    );
  }

  Widget _shimmerBox(
      {required double height,
      required double radius,
      double? width}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
