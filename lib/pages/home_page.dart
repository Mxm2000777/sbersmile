import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_notifications.dart';
import '../core/game_service.dart';
import '../core/http_game_service.dart';
import '../core/models.dart';
import '../core/profile_avatars.dart';
import '../widgets/home_header.dart';
import '../widgets/home_connect_card.dart';
import '../widgets/home_level_card.dart';
import '../widgets/home_streak_card.dart';
import '../widgets/home_achievement_card.dart';
import '../widgets/home_challenge_card.dart';
import '../widgets/home_rewards_card.dart';
import '../widgets/sber_cat.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  _HomeData? _data;
  Object? _error;
  bool _loading = true;
  bool _petting = false;
  bool _requestingWebPush = false;
  ValueListenable<int>? _viewedPayments;
  Timer? _petTimer;

  void _petCat() {
    _petTimer?.cancel();
    setState(() => _petting = true);
    _petTimer = Timer(SberCat.pettingDuration, () {
      setState(() => _petting = false);
    });
  }

  @override
  void dispose() {
    _viewedPayments?.removeListener(_load);
    _petTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (GameService.instance case final HttpGameService service) {
      _viewedPayments = service.viewedPayments;
      _viewedPayments!.addListener(_load);
    }
    _load(notify: false);
  }

  Future<void> _load({bool notify = true}) async {
    try {
      final svc = GameService.instance;
      final results = await Future.wait([
        svc.getProfile(),
        svc.getStreak(),
        svc.getAchievements(),
        svc.getChallenges(),
        svc.getRewards(),
      ]);
      final profile = results[0] as UserProfile;
      final photo = svc is HttpGameService
          ? profile.avatar
          : await ProfileAvatars.read(ProfileAvatars.keyFor(profile.id));

      if (!mounted) return;
      setState(() {
        _data = _HomeData(
          profile: profile,
          photo: photo,
          streak: results[1] as StreakData,
          achievements: results[2] as List<Achievement>,
          challenges: results[3] as List<Challenge>,
          rewards: results[4] as List<Reward>,
        );
        _error = null;
        _loading = false;
      });
      if (notify) GameNotifications.refresh();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _notifications() async {
    if (kIsWeb) {
      if (_requestingWebPush) return;
      _requestingWebPush = true;
      try {
        final message = await GameNotifications.enableWebPush();
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
      } finally {
        _requestingWebPush = false;
      }
      return;
    }
    final service = GameNotifications.instance;
    final granted = await service?.requestPermission();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (granted) {
          true => 'Уведомления разрешены на устройстве',
          false => 'Разреши уведомления в системных настройках',
          null => 'Новых уведомлений нет',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _data?.profile.totalPayments == 0;
    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        backgroundColor: isNew || _petting
            ? HomeColors.designBackground
            : Colors.white,
        body: SafeArea(bottom: false, child: _buildBody()),
      ),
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
    final activeChallenge = d.challenges
        .where((c) => c.joined && !c.completed && !c.expired)
        .firstOrNull;
    final isNew = d.profile.totalPayments == 0;
    final cat = SberCat(
      message: _petting ? 'Мрр-мрр... Спасибо!' : 'Погладь меня\nя мурлычу',
      pose: _petting ? SberCatPose.petting : SberCatPose.idle,
      onPet: _petCat,
    );

    return RefreshIndicator(
      color: HomeColors.sberGreen,
      backgroundColor: HomeColors.cardWhite,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeHeader(
              name: d.profile.name,
              photo: d.photo,
              onAccountTap: () async {
                await context.push(Routes.account);
                if (mounted) await _load();
              },
              onNotificationTap: _notifications,
            ),
            if (GameService.instance is HttpGameService)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => context.push(Routes.assistant),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: const Text('GigaChat'),
                ),
              ),
            const SizedBox(height: 30),
            Center(child: cat),
            const SizedBox(height: 14),
            if (isNew)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: HomeConnectCard(
                  onConnectTap: () => context.push(Routes.smilePayment),
                ),
              )
            else ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: _petting ? 16 : 0),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    onTap: () => context.push(Routes.storesMap),
                    leading: const SmilePaymentIcon(),
                    title: const Text(
                      'Оплата улыбкой',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Как платить и где принимают',
                      style: TextStyle(color: HomeColors.textSecondary),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: HomeColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 25),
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
            HomeChallengeCard(
              challenge: activeChallenge,
              onTap: () {
                if (activeChallenge == null) {
                  context.go(Routes.activityChallenges);
                } else {
                  unawaited(
                    context.push(
                      Routes.challenge(activeChallenge.id),
                      extra: activeChallenge,
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    claimedRewards.isEmpty ? 'Награды' : 'Последние награды',
                    style: const TextStyle(
                      color: HomeColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(Routes.rewards),
                  style: TextButton.styleFrom(
                    foregroundColor: HomeColors.sberGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(44, 44),
                  ),
                  child: const Text('Все'),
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
  final Uint8List? photo;
  final StreakData streak;
  final List<Achievement> achievements;
  final List<Challenge> challenges;
  final List<Reward> rewards;

  const _HomeData({
    required this.profile,
    required this.photo,
    required this.streak,
    required this.achievements,
    required this.challenges,
    required this.rewards,
  });
}
//распределять. Нет особых подхода.
