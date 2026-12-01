import 'game_service.dart';
import 'models.dart';

class MockGameService implements GameService {
  @override
  Future<UserProfile> getProfile() async {
    await _delay();
    return const UserProfile(
      id: 'mock-user-1',
      name: 'Алексей',
      level: 3,
      xp: 450,
      xpToNextLevel: 600,
      totalPayments: 42,
      avatarEmoji: '🧑',
    );
  }

  @override
  Future<StreakData> getStreak() async {
    await _delay();
    return const StreakData(
      currentStreak: 5,
      longestStreak: 12,
      paidToday: false,
      rewardAvailable: true,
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
  Future<void> claimStreakReward() async => _delay();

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
