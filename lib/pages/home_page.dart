import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';
import '../widgets/home_header.dart';
import '../widgets/home_connect_card.dart';
import '../widgets/home_level_card.dart';
import '../widgets/home_streak_card.dart';
import '../widgets/home_achievement_card.dart';
import '../widgets/home_challenge_card.dart';
import '../widgets/home_rewards_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  _HomeData? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final svc = GameService.instance;
      final results = await Future.wait([
        svc.getProfile(),
        svc.getStreak(),
        svc.getAchievements(),
        svc.getChallenges(),
        svc.getRewards(),
      ]);

      if (!mounted) return;
      setState(() {
        _data = _HomeData(
          profile: results[0] as UserProfile,
          streak: results[1] as StreakData,
          achievements: results[2] as List<Achievement>,
          challenges: results[3] as List<Challenge>,
          rewards: results[4] as List<Reward>,
        );
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(bottom: false, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading && _data == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: HomeColors.sberGreen,
          strokeWidth: 2.5,
        ),
      );
    }

    if (_error != null && _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Не удалось загрузить данные',
                style: TextStyle(
                  color: HomeColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: HomeColors.sberGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(160, 44),
                ),
                onPressed: () {
                  setState(() => _loading = true);
                  _load();
                },
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    final d = _data!;
    final featuredAchievement = _pickFeaturedAchievement(d.achievements);
    final claimedRewards = d.rewards.where((r) => r.claimed).toList();

    return RefreshIndicator(
      color: HomeColors.sberGreen,
      backgroundColor: HomeColors.cardWhite,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          HomeHeader(
            name: d.profile.name,
            onAccountTap: () async {
              await context.push(Routes.account);
              if (mounted) await _load();
            },
            hasUnreadNotifications: true,
            onNotificationTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Новых уведомлений нет')),
              );
            },
          ),
          const SizedBox(height: 16),
          HomeConnectCard(
            onConnectTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Переход к подключению оплаты улыбкой...'),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => context.push(Routes.storesMap),
              leading: const Icon(
                Icons.map_outlined,
                color: HomeColors.sberGreen,
              ),
              title: const Text(
                'Где платить улыбкой',
                style: TextStyle(
                  color: HomeColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Магазины Якутска на карте 2ГИС',
                style: TextStyle(color: HomeColors.textSecondary),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: HomeColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          HomeLevelCard(
            profile: d.profile,
            onTap: () async {
              await context.push(Routes.levelDetails);
              if (mounted) await _load();
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: HomeStreakCard(
                  streak: d.streak,
                  onTap: () async {
                    await context.push(Routes.streakDetails);
                    if (mounted) await _load();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeAchievementCard(
                  achievement: featuredAchievement,
                  onTap: () async {
                    if (featuredAchievement != null) {
                      await context.push(
                        Routes.achievement(featuredAchievement.id),
                        extra: featuredAchievement,
                      );
                      if (mounted) await _load();
                    } else {
                      context.go(Routes.activity);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          HomeChallengeCard(onTap: () => context.go(Routes.activity)),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Награды',
                style: TextStyle(
                  color: HomeColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () => context.go(Routes.rewards),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Text(
                    'Все',
                    style: TextStyle(
                      color: HomeColors.sberGreen,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          HomeRewardsCard(
            claimedRewards: claimedRewards,
            onTap: () => context.go(Routes.rewards),
          ),
        ],
      ),
    );
  }

  Achievement? _pickFeaturedAchievement(List<Achievement> items) {
    if (items.isEmpty) return null;
    for (final item in items) {
      if (!item.unlocked) return item;
    }
    return items.first;
  }
}

class _HomeData {
  final UserProfile profile;
  final StreakData streak;
  final List<Achievement> achievements;
  final List<Challenge> challenges;
  final List<Reward> rewards;

  const _HomeData({
    required this.profile,
    required this.streak,
    required this.achievements,
    required this.challenges,
    required this.rewards,
  });
}
//распределять. Нет особых подхода.
