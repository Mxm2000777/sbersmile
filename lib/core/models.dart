// Data models — shared between mock service and future backend service.
// When the backend is ready, implement [GameService] and swap the injection point in main.dart.

class AccountData {
  final String name;
  final String email;

  const AccountData({required this.name, required this.email});

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Введите имя';
    if (name.runes.length > 50) return 'Не больше 50 символов';
    return null;
  }

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Введите email';
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(email)) {
      return 'Введите email в формате name@example.ru';
    }
    return null;
  }
}

class UserProfile {
  final String id;
  final String name;
  final int level;
  final int xp;
  final int xpToNextLevel;
  final int totalPayments;
  final String avatarEmoji;
  final int pendingPaymentXp;

  const UserProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.xp,
    required this.xpToNextLevel,
    required this.totalPayments,
    required this.avatarEmoji,
    this.pendingPaymentXp = 0,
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

class LevelUpResult {
  final UserProfile profile;
  final int xpGained;
  final Reward reward;

  const LevelUpResult({
    required this.profile,
    required this.xpGained,
    required this.reward,
  });
}

class StreakData {
  final int currentStreak;
  final int longestStreak;
  final bool paidToday;
  final bool rewardAvailable;
  final DateTime? today;
  final List<DateTime> paymentDates;
  final List<DateTime> rewardDates;
  final bool checkpointClaimed;

  const StreakData({
    required this.currentStreak,
    required this.longestStreak,
    required this.paidToday,
    required this.rewardAvailable,
    this.today,
    this.paymentDates = const [],
    this.rewardDates = const [],
    this.checkpointClaimed = false,
  });
}

class StreakRewardResult {
  final int days;
  final int xpGained;
  final Reward reward;

  const StreakRewardResult({
    required this.days,
    required this.xpGained,
    required this.reward,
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
  final int current;
  final int target;
  final String condition;
  final String details;
  final String rewardTitle;
  final String category;
  final DateTime? claimedAt;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.unlocked,
    required this.progress,
    required this.xpReward,
    this.current = 0,
    this.target = 1,
    this.condition = '',
    this.details = '',
    this.rewardTitle = '',
    this.category = 'smile',
    this.claimedAt,
  });

  bool get claimed => claimedAt != null;
  bool get canClaim => unlocked && !claimed;
  bool get locked => !unlocked && progress <= 0;
  String get rewardSummary =>
      '+$xpReward XP${rewardTitle.isEmpty ? "" : " и $rewardTitle"}';

  Achievement withProgress(int value, {DateTime? receivedAt}) => Achievement(
    id: id,
    title: title,
    description: description,
    emoji: emoji,
    unlocked: value >= target,
    progress: target <= 0 ? 1 : (value / target).clamp(0.0, 1.0),
    xpReward: xpReward,
    current: value.clamp(0, target),
    target: target,
    condition: condition,
    details: details,
    rewardTitle: rewardTitle,
    category: category,
    claimedAt: receivedAt ?? claimedAt,
  );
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
  final bool expired;
  final String rewardTitle;

  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.progress,
    required this.xpReward,
    required this.expiresAt,
    required this.completed,
    this.expired = false,
    this.rewardTitle = '',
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
