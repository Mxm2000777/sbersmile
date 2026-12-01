import 'game_service.dart';
import 'models.dart';

class MockGameService implements GameService {
  AccountData? _account;
  bool _paymentXpCollected = false;
  bool _streakRewardClaimed = false;
  final DateTime _today = DateTime.now();

  static const _streakReward = Reward(
    id: 'rw-streak-5',
    title: 'Кофе в подарок при заказе от 300 ₽',
    brand: 'Кофе Хауз',
    description:
        'Награда за 5 дней подряд с оплатой улыбкой. '
        'Это демонстрационная награда: реальный промокод пока недоступен.',
    pointsCost: 0,
    emoji: '☕',
    claimed: true,
  );

  int get _xp =>
      450 + (_paymentXpCollected ? 150 : 0) + (_streakRewardClaimed ? 100 : 0);

  static const _levelReward = Reward(
    id: 'rw-level-4',
    title: '−300 ₽ на доставку продуктов',
    brand: 'Самокат',
    description:
        'Награда за достижение уровня 4 «Знаток». '
        'Это демонстрационная награда: реальный промокод пока недоступен.',
    pointsCost: 0,
    emoji: '🛒',
    claimed: true,
  );

  UserProfile get _profile => UserProfile(
    id: 'mock-user-1',
    name: _account?.name ?? 'Алексей',
    level: _xp >= 600 ? 4 : 3,
    xp: _xp,
    xpToNextLevel: _xp >= 600 ? 1000 : 600,
    totalPayments: _paymentXpCollected ? 45 : 42,
    avatarEmoji: '🧑',
    pendingPaymentXp: _paymentXpCollected ? 0 : 150,
  );

  @override
  Future<UserProfile> getProfile() async {
    await _delay();
    return _profile;
  }

  @override
  Future<AccountData?> getAccount() async {
    await _delay();
    return _account;
  }

  @override
  Future<AccountData> saveAccount({
    required String name,
    required String email,
  }) async {
    final error =
        AccountData.validateName(name) ?? AccountData.validateEmail(email);
    if (error != null) throw ArgumentError(error);
    await _delay();
    return _account = AccountData(name: name.trim(), email: email.trim());
  }

  @override
  Future<LevelUpResult?> collectPaymentXp() async {
    await _delay();
    if (_paymentXpCollected) return null;
    // Demo: three recent payments, 50 XP each. XP is cumulative.
    _paymentXpCollected = true;
    return LevelUpResult(
      profile: _profile,
      xpGained: 150,
      reward: _levelReward,
    );
  }

  @override
  Future<StreakData> getStreak() async {
    await _delay();
    return StreakData(
      currentStreak: 5,
      longestStreak: 12,
      paidToday: false,
      rewardAvailable: !_streakRewardClaimed,
      checkpointClaimed: _streakRewardClaimed,
      today: _today,
      paymentDates: [
        for (var daysAgo = 1; daysAgo <= 5; daysAgo++)
          DateTime(_today.year, _today.month, _today.day - daysAgo),
        for (var daysAgo = 12; daysAgo <= 23; daysAgo++)
          DateTime(_today.year, _today.month, _today.day - daysAgo),
      ],
      rewardDates: [
        DateTime(_today.year, _today.month, _today.day - 19),
        if (_streakRewardClaimed)
          DateTime(_today.year, _today.month, _today.day - 1),
      ],
    );
  }

  @override
  Future<List<Achievement>> getAchievements() async {
    await _delay();
    return [
      const Achievement(
        id: 'first-smile',
        title: 'Первая улыбка',
        description: 'Оплати улыбкой впервые',
        emoji: '😊',
        unlocked: true,
        progress: 1.0,
        xpReward: 100,
      ),
      const Achievement(
        id: 'week-streak',
        title: 'Неделя подряд',
        description: '7 дней без пропусков',
        emoji: '🔥',
        unlocked: false,
        progress: 0.71,
        xpReward: 200,
      ),
      const Achievement(
        id: 'ten-payments',
        title: '10 оплат',
        description: 'Заплати улыбкой 10 раз',
        emoji: '💫',
        unlocked: true,
        progress: 1.0,
        xpReward: 150,
      ),
      const Achievement(
        id: 'big-spender',
        title: 'Крупная покупка',
        description: 'Оплати покупку от 5 000 ₽',
        emoji: '🏆',
        unlocked: false,
        progress: 0.0,
        xpReward: 300,
      ),
    ];
  }

  @override
  Future<List<Challenge>> getChallenges() async {
    await _delay();
    final now = DateTime.now();
    return [
      Challenge(
        id: 'ch-3days',
        title: '3 дня подряд',
        description: 'Плати улыбкой 3 дня без перерыва',
        emoji: '📅',
        progress: 0.66,
        xpReward: 150,
        expiresAt: now.add(const Duration(days: 2)),
        completed: false,
      ),
      Challenge(
        id: 'ch-cafe',
        title: 'Кофе-улыбка',
        description: 'Оплати в кофейне улыбкой',
        emoji: '☕',
        progress: 0.0,
        xpReward: 80,
        expiresAt: now.add(const Duration(days: 5)),
        completed: false,
      ),
      Challenge(
        id: 'ch-friend',
        title: 'Позови друга',
        description: 'Расскажи другу про оплату улыбкой',
        emoji: '🤝',
        progress: 1.0,
        xpReward: 200,
        expiresAt: now.add(const Duration(days: 10)),
        completed: true,
      ),
    ];
  }

  @override
  Future<List<Reward>> getRewards() async {
    await _delay();
    return [
      if (_streakRewardClaimed) _streakReward,
      if (_paymentXpCollected) _levelReward,
      const Reward(
        id: 'rw-coffee',
        title: 'Кофе бесплатно',
        brand: 'Кофе Хауз',
        description: 'Один американо за наш счёт',
        pointsCost: 500,
        emoji: '☕',
        claimed: false,
      ),
      const Reward(
        id: 'rw-cashback',
        title: 'Кэшбэк 5%',
        brand: 'СберМаркет',
        description: 'На следующие 3 покупки',
        pointsCost: 300,
        emoji: '💰',
        claimed: false,
      ),
      const Reward(
        id: 'rw-cinema',
        title: 'Билет в кино',
        brand: 'Кинопоиск',
        description: 'Один билет на любой сеанс',
        pointsCost: 1200,
        emoji: '🎬',
        claimed: false,
      ),
    ];
  }

  @override
  Future<List<LeaderboardEntry>> getLeaderboard() async {
    await _delay();
    return [
      const LeaderboardEntry(
        rank: 1,
        name: 'Мария К.',
        score: 1840,
        avatarEmoji: '👩',
      ),
      const LeaderboardEntry(
        rank: 2,
        name: 'Иван П.',
        score: 1620,
        avatarEmoji: '👨',
      ),
      const LeaderboardEntry(
        rank: 3,
        name: 'Анна С.',
        score: 1410,
        avatarEmoji: '👩',
      ),
      const LeaderboardEntry(
        rank: 14,
        name: 'Алексей (вы)',
        score: 760,
        avatarEmoji: '🧑',
        isCurrentUser: true,
      ),
    ];
  }

  @override
  Future<StreakRewardResult?> claimStreakReward() async {
    await _delay();
    if (_streakRewardClaimed) return null;
    _streakRewardClaimed = true;
    return const StreakRewardResult(
      days: 5,
      xpGained: 100,
      reward: _streakReward,
    );
  }

  @override
  Future<void> claimAchievement(String id) async => _delay();

  @override
  Future<void> completeChallenge(String id) async => _delay();

  @override
  Future<String> claimRewardPromocode(String id) async {
    await _delay();
    return 'SMILE2024-MOCK';
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 300));
}
