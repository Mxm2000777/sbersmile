// Data models — shared between mock service and future backend service.
// When the backend is ready, implement [GameService] and swap the injection point in main.dart.

class UserProfile {
  final String id;
  final String name;
  final int level;
  final int xp;
  final int xpToNextLevel;
  final int totalPayments;
  final String avatarEmoji;

  const UserProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.xp,
    required this.xpToNextLevel,
    required this.totalPayments,
    required this.avatarEmoji,
  });

  static const levelNames = [
    'Новичок',
    'Любитель',
    'Исследователь',
    'Знаток',
    'Мастер улыбок',
  ];

  String get levelTitle =>
      levelNames[(level - 1).clamp(0, levelNames.length - 1)];

  double get levelProgress =>
      xpToNextLevel <= 0 ? 1.0 : (xp / xpToNextLevel).clamp(0.0, 1.0);
}

class StreakData {
  final int currentStreak;
  final int longestStreak;
  final bool paidToday;
  final bool rewardAvailable;

  const StreakData({
    required this.currentStreak,
    required this.longestStreak,
    required this.paidToday,
    required this.rewardAvailable,
  });
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final bool unlocked;
  final double progress;
  final int xpReward;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.unlocked,
    required this.progress,
    required this.xpReward,
  });
}

class Challenge {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final double progress;
  final int xpReward;
  final DateTime expiresAt;
  final bool completed;

  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.progress,
    required this.xpReward,
    required this.expiresAt,
    required this.completed,
  });

  int get daysLeft => expiresAt.difference(DateTime.now()).inDays.clamp(0, 999);
}

class Reward {
  final String id;
  final String title;
  final String brand;
  final String description;
  final int pointsCost;
  final String emoji;
  final bool claimed;

  const Reward({
    required this.id,
    required this.title,
    required this.brand,
    required this.description,
    required this.pointsCost,
    required this.emoji,
    required this.claimed,
  });
}

class LeaderboardEntry {
  final int rank;
  final String name;
  final int score;
  final String avatarEmoji;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.score,
    required this.avatarEmoji,
    this.isCurrentUser = false,
  });
}
