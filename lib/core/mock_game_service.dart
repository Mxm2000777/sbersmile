import 'game_service.dart';
import 'models.dart';

class MockGameService implements GameService {
  final Set<String> _joinedChallenges = {};
  AccountData? _account;
  bool _paymentXpCollected = false;
  bool _streakRewardClaimed = false;
  int _achievementXp = 0;
  final List<Reward> _achievementRewards = [];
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
      450 +
      (_paymentXpCollected ? 150 : 0) +
      (_streakRewardClaimed ? 100 : 0) +
      _achievementXp;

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
    level: _xp >= 1000
        ? 5
        : _xp >= 600
        ? 4
        : 3,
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
    _advancePaymentAchievements(3);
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
    return List.unmodifiable(_achievements);
  }

  late final List<Achievement> _achievements = [
    _achievement(
      'first-smile',
      'Первая улыбка',
      'Первая оплата улыбкой',
      'smile',
      1,
      1,
      claimed: true,
    ),
    _achievement(
      'first-five',
      'Первые пять',
      '5 оплат улыбкой',
      'star',
      5,
      5,
      claimed: true,
    ),
    _achievement(
      'ten-payments',
      'Десять улыбок',
      '10 оплат улыбкой',
      'bolt',
      7,
      10,
      details: 'Оплатите улыбкой 10 покупок в магазине, кафе или на кассе самообслуживания',
      condition: '10 оплат улыбкой, любые суммы',
      reward: '30 дней музыки',
    ),
    _achievement(
      'week-streak',
      'Серия',
      '7 дней подряд',
      'fire',
      7,
      7,
      claimed: true,
      xp: 200,
    ),
    _achievement(
      'missionary',
      'Миссионер',
      'Выполни 5 челленджей',
      'flag',
      2,
      5,
    ),
    _achievement(
      'fifty-payments',
      'Полтинник',
      '50 оплат улыбкой',
      'crown',
      23,
      50,
      xp: 300,
    ),
    _achievement(
      'early-bird',
      'Ранняя пташка',
      'Оплата улыбкой до 9:00',
      'clock',
      0,
      1,
    ),
    _achievement(
      'gourmet',
      'Гурман',
      '3 оплаты в кафе за неделю',
      'cart',
      0,
      3,
    ),
    _achievement(
      'explorer',
      'Исследователь',
      'Оплаты в 3 разных местах',
      'map',
      3,
      3,
      claimed: true,
    ),
    _achievement(
      'loyal',
      'С нами месяц',
      '30 дней со СберУлыбкой',
      'calendar',
      30,
      30,
      claimed: true,
    ),
    _achievement(
      'hundred-payments',
      'Сотня улыбок',
      '100 оплат улыбкой',
      'star',
      0,
      100,
      xp: 300,
    ),
    _achievement(
      'big-spender',
      'Крупная покупка',
      'Покупка от 5 000 ₽',
      'cart',
      0,
      1,
      xp: 300,
    ),
    _achievement(
      'weekend',
      'Выходные с улыбкой',
      'Оплаты в субботу и воскресенье',
      'calendar',
      0,
      2,
    ),
    _achievement(
      'two-weeks',
      'Две недели подряд',
      '14 дней без пропусков',
      'fire',
      0,
      14,
      xp: 200,
    ),
    _achievement(
      'ten-challenges',
      'Покоритель задач',
      'Выполни 10 челленджей',
      'flag',
      0,
      10,
      xp: 200,
    ),
    _achievement(
      'night-owl',
      'Сова',
      'Оплата улыбкой после 21:00',
      'clock',
      0,
      1,
    ),
  ];

  Achievement _achievement(
    String id,
    String title,
    String description,
    String category,
    int current,
    int target, {
    bool claimed = false,
    int xp = 100,
    String details = '',
    String condition = '',
    String reward = '',
  }) => Achievement(
    id: id,
    title: title,
    description: description,
    emoji: '🏅',
    unlocked: current >= target,
    progress: current / target,
    xpReward: xp,
    current: current,
    target: target,
    category: category,
    condition: condition.isEmpty ? description : condition,
    details: details.isEmpty ? description : details,
    rewardTitle: reward,
    claimedAt: claimed
        ? DateTime(_today.year, _today.month, _today.day - 3)
        : null,
  );

  void _advancePaymentAchievements(int count) {
    const paymentIds = {
      'first-smile',
      'first-five',
      'ten-payments',
      'fifty-payments',
      'hundred-payments',
    };
    for (var i = 0; i < _achievements.length; i++) {
      final a = _achievements[i];
      if (paymentIds.contains(a.id)) {
        _achievements[i] = a.withProgress(a.current + count);
      }
    }
  }

  @override
  Future<List<Challenge>> getChallenges() async {
    await _delay();
    final now = DateTime.now();
    return [
      Challenge(
        id: 'ch-3days',
        title: 'Неделя улыбок',
        description: '5 оплат улыбкой за 7 дней',
        emoji: '📅',
        progress: 0.66,
        xpReward: 150,
        expiresAt: now.add(const Duration(days: 2)),
        completed: false,
      ),
      Challenge(
        id: 'ch-cafe',
        title: 'Улыбка на все случаи',
        description: 'Супермаркет, кафе и транспорт за 10 дней',
        emoji: '🛒',
        progress: _joinedChallenges.contains('ch-cafe') ? 0.2 : 0.0,
        xpReward: 300,
        rewardTitle: '+300 XP и промокод',
        expiresAt: now.add(const Duration(days: 10)),
        completed: false,
      ),
      Challenge(
        id: 'ch-friday',
        title: 'Пятница день улыбок',
        description: '2 оплаты улыбкой в пятницу',
        emoji: '⚡',
        progress: 0,
        xpReward: 80,
        expiresAt: now.add(const Duration(days: 1)),
        completed: false,
      ),
      Challenge(
        id: 'ch-level',
        title: 'Покоритель уровня',
        description: 'Достигни 5 уровня за 2 недели',
        emoji: '🚀',
        progress: 0,
        xpReward: 200,
        rewardTitle: '2 месяца музыки',
        expiresAt: now.add(const Duration(days: 14)),
        completed: false,
      ),
      Challenge(
        id: 'ch-first',
        title: 'Первые шаги',
        description: '3 оплаты улыбкой за неделю',
        emoji: '✓',
        progress: 1.0,
        xpReward: 100,
        expiresAt: now.add(const Duration(days: 10)),
        completed: true,
      ),
      Challenge(
        id: 'ch-weekend',
        title: 'Выходные с улыбкой',
        description: 'Оплати улыбкой в субботу и воскресенье',
        emoji: '☆',
        progress: 1,
        xpReward: 120,
        expiresAt: now.add(const Duration(days: 10)),
        completed: true,
      ),
      Challenge(
        id: 'ch-lunch',
        title: 'Обеденный перерыв',
        description: '4 оплаты улыбкой с 12 до 15 часов',
        emoji: '◷',
        progress: 0.5,
        xpReward: 100,
        expiresAt: now.subtract(const Duration(days: 1)),
        completed: false,
        expired: true,
      ),
      Challenge(
        id: 'ch-cash',
        title: 'Кэш больше не нужен',
        description: '7 оплат улыбкой за 7 дней',
        emoji: '♕',
        progress: 1,
        xpReward: 100,
        expiresAt: now.add(const Duration(days: 10)),
        completed: true,
      ),
    ];
  }

  @override
  Future<List<Reward>> getRewards() async {
    await _delay();
    return [
      ..._achievementRewards,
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
  Future<Achievement?> claimAchievement(String id) async {
    await _delay();
    final index = _achievements.indexWhere((a) => a.id == id);
    if (index < 0) throw StateError('Достижение не найдено');
    final a = _achievements[index];
    if (a.claimed) return null;
    if (!a.unlocked) throw StateError('Условие ещё не выполнено');
    final claimed = a.withProgress(a.target, receivedAt: DateTime.now());
    _achievements[index] = claimed;
    _achievementXp += a.xpReward;
    if (a.rewardTitle.isNotEmpty) {
      _achievementRewards.add(
        Reward(
          id: 'achievement-${a.id}',
          title: a.rewardTitle,
          brand: 'Звук',
          description:
              'Награда за достижение «${a.title}». Демонстрационный промокод, не действует в сервисе.',
          pointsCost: 0,
          emoji: '🎵',
          claimed: true,
        ),
      );
    }
    return claimed;
  }

  @override
  Future<void> completeChallenge(String id) async => _delay();

  @override
  Future<void> joinChallenge(String id) async {
    await _delay();
    _joinedChallenges.add(id);
  }

  @override
  Future<String> claimRewardPromocode(String id) async {
    await _delay();
    return 'SMILE2024-MOCK';
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 300));
}
