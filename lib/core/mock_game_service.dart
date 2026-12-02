import 'game_service.dart';
import 'models.dart';

class MockGameService implements GameService {
  MockGameService({this.isNewUser = false, bool withDemoAccount = false})
    : _withDemoAccount = withDemoAccount && !isNewUser;

  final bool isNewUser;
  final bool _withDemoAccount;
  final Set<String> _joinedChallenges = {};
  late AccountData? _account = _withDemoAccount
      ? const AccountData(
          name: 'Анна',
          email: 'anna@example.com',
          handle: 'anna_smile',
          city: 'Москва',
          sberIdConnected: true,
        )
      : null;
  int? _scoreBeforeAccountPayment;
  static const _accountPaymentXp = 50;
  bool get _hasAccountPayment => _scoreBeforeAccountPayment != null;
  int get _streakDays =>
      (isNewUser
          ? 0
          : _withDemoAccount
          ? 3
          : 5) +
      (_hasAccountPayment ? 1 : 0);
  bool _paymentXpCollected = false;
  bool _streakRewardClaimed = false;
  int _achievementXp = 0;
  final List<Reward> _achievementRewards = [];
  final Map<String, Reward> _collectedOffers = {};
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
      (isNewUser ? 0 : 450) +
      (_paymentXpCollected ? 150 : 0) +
      (_streakRewardClaimed ? 100 : 0) +
      (_hasAccountPayment ? _accountPaymentXp : 0) +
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
    name: _account?.name ?? (isNewUser ? '' : 'Анна'),
    level: isNewUser
        ? 1
        : _xp >= 1000
        ? 5
        : _xp >= 600
        ? 4
        : 3,
    xp: _xp,
    xpToNextLevel: _xp >= 600 ? 1000 : 600,
    totalPayments:
        (isNewUser ? 0 : (_paymentXpCollected ? 45 : 42)) +
        (_hasAccountPayment ? 1 : 0),
    avatarEmoji: '🧑',
    pendingPaymentXp: isNewUser || _paymentXpCollected ? 0 : 150,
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
    return _account =
        _account?.copyWith(name: name.trim(), email: email.trim()) ??
        AccountData(name: name.trim(), email: email.trim());
  }

  @override
  Future<AccountData> updateAccountPreferences({
    bool? notificationsEnabled,
    bool? profileVisible,
  }) async {
    await _delay();
    final account = _account;
    if (account == null) throw StateError('Нет аккаунта');
    return _account = account.copyWith(
      notificationsEnabled: notificationsEnabled,
      profileVisible: profileVisible,
    );
  }

  @override
  Future<AccountOverview> getAccountOverview() async {
    await _delay();
    final yesterday = DateTime(
      _today.year,
      _today.month,
      _today.day - 1,
      18,
      32,
    );
    return AccountOverview(
      profile: _profile,
      streakDays: _streakDays,
      claimedAchievements: _achievements.where((a) => a.claimed).length,
      totalAchievements: _achievements.length,
      rank: _leaderboard().currentUser?.rank,
      activity: [
        if (_hasAccountPayment)
          AccountActivity(
            kind: AccountActivityKind.smilePayment,
            at: _today,
            xp: _accountPaymentXp,
          ),
        if (!isNewUser) ...[
          AccountActivity(
            kind: AccountActivityKind.smilePayment,
            at: yesterday,
            xp: 50,
          ),
          AccountActivity(
            kind: AccountActivityKind.streakDay,
            at: yesterday,
            xp: 20,
          ),
        ],
      ],
      canCollectPaymentXp: _account != null && !_hasAccountPayment,
    );
  }

  @override
  Future<void> collectAccountPaymentXp() async {
    await _delay();
    if (_account == null) throw StateError('Нет аккаунта');
    if (_hasAccountPayment) return;
    _scoreBeforeAccountPayment = _xp;
    _advancePaymentAchievements(1);
  }

  @override
  Future<LevelUpResult?> collectPaymentXp() async {
    await _delay();
    if (isNewUser || _paymentXpCollected) return null;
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
    if (isNewUser && !_hasAccountPayment) {
      return StreakData(
        currentStreak: 0,
        longestStreak: 0,
        paidToday: false,
        rewardAvailable: false,
        today: _today,
      );
    }
    return StreakData(
      currentStreak: _streakDays,
      longestStreak: isNewUser ? _streakDays : 12,
      paidToday: _hasAccountPayment,
      rewardAvailable: _streakDays >= 5 && !_streakRewardClaimed,
      checkpointClaimed: _streakRewardClaimed,
      today: _today,
      paymentDates: [
        for (
          var daysAgo = _hasAccountPayment ? 0 : 1;
          daysAgo < _streakDays + (_hasAccountPayment ? 0 : 1);
          daysAgo++
        )
          DateTime(_today.year, _today.month, _today.day - daysAgo),
        if (!isNewUser)
          for (var daysAgo = 12; daysAgo <= 23; daysAgo++)
            DateTime(_today.year, _today.month, _today.day - daysAgo),
      ],
      rewardDates: [
        if (!isNewUser) DateTime(_today.year, _today.month, _today.day - 19),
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
    unlocked: !isNewUser && current >= target,
    progress: isNewUser ? 0 : current / target,
    xpReward: xp,
    current: isNewUser ? 0 : current,
    target: target,
    category: category,
    condition: condition.isEmpty ? description : condition,
    details: details.isEmpty ? description : details,
    rewardTitle: reward,
    rewardId: reward.isEmpty ? null : 'achievement-$id',
    claimedAt: claimed && !isNewUser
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
      if (!isNewUser)
        Challenge(
          id: 'ch-3days',
          title: 'Неделя улыбок',
          description: '5 оплат улыбкой за 7 дней',
          emoji: '📅',
          progress: 0.6,
          paymentTarget: 5,
          xpReward: 100,
          rewardTitle: '+100 XP и промокод −20% на такси',
          expiresAt: now.add(const Duration(days: 2, hours: 14)),
          completed: false,
        ),
      if (!isNewUser)
        Challenge(
          id: 'ch-coffee-streak',
          title: 'Кофейный марафон',
          description: 'Оплати улыбкой кофе 3 дня подряд',
          emoji: '☕',
          progress: 1 / 3,
          paymentTarget: 3,
          xpReward: 0,
          rewardTitle: 'Промокод',
          expiresAt: now.add(const Duration(days: 5)),
          completed: false,
        ),
      Challenge(
        id: 'ch-cafe',
        title: 'Улыбка на все случаи',
        description: 'Супермаркет, кафе и транспорт за 10 дней',
        emoji: '🛒',
        progress: 0,
        joined: _joinedChallenges.contains('ch-cafe'),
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
        joined: _joinedChallenges.contains('ch-friday'),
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
        joined: _joinedChallenges.contains('ch-level'),
        xpReward: 200,
        rewardTitle: '2 месяца музыки',
        expiresAt: now.add(const Duration(days: 14)),
        completed: false,
      ),
      if (!isNewUser)
        Challenge(
          id: 'ch-first',
          title: 'Первые шаги',
          description: '3 оплаты улыбкой за неделю',
          paymentTarget: 3,
          emoji: '✓',
          progress: 1.0,
          xpReward: 100,
          expiresAt: now.add(const Duration(days: 10)),
          completed: true,
        ),
      if (!isNewUser)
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
      if (!isNewUser)
        Challenge(
          id: 'ch-lunch',
          title: 'Обеденный перерыв',
          description: '4 оплаты улыбкой с 12 до 15 часов',
          paymentTarget: 4,
          emoji: '◷',
          progress: 0.5,
          xpReward: 100,
          expiresAt: now.subtract(const Duration(days: 1)),
          completed: false,
          expired: true,
        ),
      if (!isNewUser)
        Challenge(
          id: 'ch-cash',
          title: 'Кэш больше не нужен',
          description: '7 оплат улыбкой за 7 дней',
          paymentTarget: 7,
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
    return _rewards();
  }

  @override
  Future<Reward?> getReward(String id) async {
    await _delay();
    return _rewards().where((reward) => reward.id == id).firstOrNull;
  }

  List<Reward> _rewards() {
    return [
      ..._achievementRewards,
      if (_streakRewardClaimed) _streakReward,
      if (_profile.level >= 4) _levelReward,
      if (!isNewUser)
        for (final reward in _demoOffers())
          _collectedOffers[reward.id] ?? reward,
    ];
  }

  List<Reward> _demoOffers() => [
    Reward(
      id: 'rw-cinema-month',
      brand: 'Okko',
      title: '30 дней подписки бесплатно',
      description: 'Новые фильмы и сериалы без рекламы',
      details: 'Полный доступ к фильмам, сериалам и спортивным трансляциям на 30 дней. Автопродление можно отключить в любой момент.',
      terms: 'Для новых и вернувшихся пользователей, 1 раз на аккаунт',
      instructions: 'Введите промокод в приложении Okko в разделе «Промокоды»',
      logo: 'okko',
      benefit: '30 дн.',
      savings: 'Выгода 399 ₽',
      source: 'За уровень 3',
      sourceDetails: 'Уровень 3 «Исследователь»',
      expiresAt: _today.add(const Duration(days: 29)),
      serviceUrl: Uri.https('okko.tv'),
      emoji: '☆',
      pointsCost: 0,
      claimed: false,
    ),
    Reward(
      id: 'rw-drinkit',
      brand: 'Дринкит',
      title: 'Кофе в подарок',
      description: 'При заказе от 300 ₽ в партнёрских кофейнях',
      terms: 'Один напиток в подарок при заказе от 300 ₽',
      instructions: 'Покажите промокод при заказе в кофейне',
      logo: 'drinkit',
      benefit: '0 ₽',
      source: 'За серию 5 дней',
      expiresAt: _today.add(const Duration(days: 13)),
      emoji: '☕',
      pointsCost: 0,
      claimed: false,
    ),
    if (_profile.level < 4)
      Reward(
        id: 'rw-samokat-locked',
        brand: 'Самокат',
        title: '−300 ₽ на доставку продуктов',
        description: 'Награда за достижение уровня 4',
        logo: 'samokat',
        benefit: '−300 ₽',
        source: 'Уровень 4 · ещё ${600 - _xp} XP',
        locked: true,
        emoji: '🛒',
        pointsCost: 0,
        claimed: false,
      ),
    Reward(
      id: 'rw-zvuk',
      brand: 'Звук',
      title: '2 месяца музыки',
      description: 'Доступ к музыке на два месяца',
      logo: 'zvuk',
      benefit: '2 мес.',
      source: 'Уровень 5',
      locked: _profile.level < 5,
      emoji: '🎵',
      pointsCost: 0,
      claimed: false,
    ),
    Reward(
      id: 'rw-taxi',
      brand: 'Яндекс GO',
      title: '−20% на поездку',
      description: 'Скидка на одну поездку',
      logo: 'taxi',
      benefit: '−20%',
      promocode: 'TAXI-SMILE20',
      expiresAt: _today.add(const Duration(days: 5)),
      emoji: '🚕',
      pointsCost: 0,
      claimed: true,
    ),
    const Reward(
      id: 'rw-health',
      brand: 'СберЗдоровье',
      title: 'Онлайн-консультация терапевта',
      description: 'Скидка на онлайн-консультацию',
      logo: 'health',
      benefit: '−50%',
      promocode: 'HEALTH-7Q2X',
      used: true,
      emoji: '✚',
      pointsCost: 0,
      claimed: true,
    ),
    Reward(
      id: 'rw-samokat-expired',
      brand: 'Самокат',
      title: '−200 ₽ на первый заказ',
      description: 'Скидка на первый заказ',
      logo: 'samokat',
      benefit: '−200 ₽',
      promocode: 'SAMOKAT-SMILE200',
      expiresAt: DateTime(_today.year, _today.month - 1, 1),
      emoji: '🛒',
      pointsCost: 0,
      claimed: true,
    ),
  ];

  @override
  Future<Leaderboard> getLeaderboard() async {
    await _delay();
    return _leaderboard();
  }

  static const _otherParticipants = [
    ('Елена', 820),
    ('Павел', 640),
    ('Михаил', 480),
    ('Ольга', 420),
    ('Дмитрий', 360),
  ];

  int _rankFor(int score) =>
      1 + _otherParticipants.where((person) => person.$2 >= score).length;

  Leaderboard _leaderboard() {
    final profile = _profile;
    final showCurrent = profile.name.isNotEmpty;
    final rank = _rankFor(profile.xp);
    final previousScore = _scoreBeforeAccountPayment;
    final trackPayment =
        previousScore != null &&
        profile.xp == previousScore + _accountPaymentXp;
    final previousRank = trackPayment ? _rankFor(previousScore) : rank;
    final current = showCurrent
        ? LeaderboardEntry(
            rank: rank,
            name: profile.name,
            score: profile.xp,
            levelTitle: profile.levelTitle,
            isCurrentUser: true,
            positionChange: previousRank - rank,
          )
        : null;
    final entries = [
      for (final (index, (name, score)) in _otherParticipants.indexed)
        LeaderboardEntry(
          rank: index + 1 + (showCurrent && index + 1 >= rank ? 1 : 0),
          name: name,
          score: score,
          levelTitle: 'Исследователь',
          positionChange:
              showCurrent && index + 1 >= rank && index + 1 < previousRank
              ? -1
              : 0,
        ),
      ?current,
    ]..sort((left, right) => left.rank.compareTo(right.rank));
    return Leaderboard(
      entries: entries,
      currentUser: current,
      handle: _account?.handle,
      latestPaymentXp: trackPayment ? _accountPaymentXp : 0,
      profileVisible: _account?.profileVisible ?? true,
    );
  }

  @override
  Future<StreakRewardResult?> claimStreakReward() async {
    await _delay();
    if (_streakDays < 5 || _streakRewardClaimed) return null;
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
    if (a.rewardId case final rewardId?) {
      _achievementRewards.add(
        Reward(
          id: rewardId,
          title: a.rewardTitle,
          brand: 'Звук',
          description:
              'Награда за достижение «${a.title}». Демонстрационный промокод, не действует в сервисе.',
          pointsCost: 0,
          emoji: '🎵',
          claimed: true,
          logo: 'zvuk',
          promocode: 'SMILE-MUSIC-DEMO',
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
    final reward = _rewards().where((reward) => reward.id == id).firstOrNull;
    if (reward == null) throw StateError('Награда не найдена');
    if (reward.promocode case final code?) return code;
    if (reward.status != RewardStatus.available) {
      throw StateError('Награда недоступна');
    }
    final code = switch (id) {
      'rw-cinema-month' => 'SMILE-OKKO-7Q2X',
      'rw-drinkit' => 'SMILE-DRINKIT-DEMO',
      'rw-zvuk' => 'SMILE-ZVUK-DEMO',
      _ => throw StateError('Промокод недоступен'),
    };
    _collectedOffers[id] = reward.withPromocode(code);
    return code;
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 300));
}
