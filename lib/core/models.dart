// Data models shared by the demo and HTTP services.

import 'dart:typed_data';

class AccountData {
  final String name;
  final String email;
  final String? handle;
  final String? city;
  final bool sberIdConnected;
  final bool notificationsEnabled;
  final bool profileVisible;

  const AccountData({
    required this.name,
    required this.email,
    this.handle,
    this.city,
    this.sberIdConnected = false,
    this.notificationsEnabled = true,
    this.profileVisible = true,
  });

  AccountData copyWith({
    String? name,
    String? email,
    bool? notificationsEnabled,
    bool? profileVisible,
  }) => AccountData(
    name: name ?? this.name,
    email: email ?? this.email,
    handle: handle,
    city: city,
    sberIdConnected: sberIdConnected,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    profileVisible: profileVisible ?? this.profileVisible,
  );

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
  final Uint8List? avatar;
  final int pendingPaymentXp;

  const UserProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.xp,
    required this.xpToNextLevel,
    required this.totalPayments,
    required this.avatarEmoji,
    this.avatar,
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

class PaymentResult {
  const PaymentResult({
    required this.id,
    required this.amountKopecks,
    required this.paidAt,
    required this.xpGained,
    required this.xp,
    required this.level,
    required this.xpToNextLevel,
    required this.streak,
    required this.highlights,
  });

  final String id;
  final int amountKopecks;
  final DateTime paidAt;
  final int xpGained;
  final int xp;
  final int level;
  final int xpToNextLevel;
  final int streak;
  final List<PaymentHighlight> highlights;
}

enum PaymentHighlightKind { achievement, challenge, reward }

typedef PaymentHighlight = ({
  PaymentHighlightKind kind,
  String title,
  String? detail,
  int xp,
});

class StreakData {
  final int currentStreak;
  final int longestStreak;
  final bool paidToday;
  final bool rewardAvailable;
  final DateTime? today;
  final DateTime? expiresAt;
  final List<DateTime> paymentDates;
  final List<DateTime> rewardDates;
  final bool checkpointClaimed;

  const StreakData({
    required this.currentStreak,
    required this.longestStreak,
    required this.paidToday,
    required this.rewardAvailable,
    this.today,
    this.expiresAt,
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
  final String? rewardId;
  final String category;
  final DateTime? claimedAt;
  final bool celebrationPending;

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
    this.rewardId,
    this.category = 'smile',
    this.claimedAt,
    this.celebrationPending = false,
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
    rewardId: rewardId,
    category: category,
    claimedAt: receivedAt ?? claimedAt,
    celebrationPending: celebrationPending,
  );
}

class Challenge {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final String? icon;
  final String? iconColor;
  final double progress;
  final bool joined;
  final int xpReward;
  final DateTime expiresAt;
  final bool completed;
  final bool expired;
  final String rewardTitle;
  final int? paymentTarget;

  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    this.icon,
    this.iconColor,
    required this.progress,
    bool? joined,
    required this.xpReward,
    required this.expiresAt,
    required this.completed,
    this.expired = false,
    this.rewardTitle = '',
    this.paymentTarget,
  }) : joined = joined ?? (progress > 0);

  int get daysLeft => expiresAt.difference(DateTime.now()).inDays.clamp(0, 999);
}

enum RewardStatus { available, locked, active, used, expired }

class Reward {
  final String id;
  final String title;
  final String brand;
  final String description;
  final int pointsCost;
  final String emoji;
  final bool claimed;
  final String? logo;
  final String? benefit;
  final String? savings;
  final String? details;
  final String? source;
  final String? sourceDetails;
  final String? terms;
  final DateTime? expiresAt;
  final String? promocode;
  final String? instructions;
  final Uri? serviceUrl;
  final bool locked;
  final bool used;

  const Reward({
    required this.id,
    required this.title,
    required this.brand,
    required this.description,
    required this.pointsCost,
    required this.emoji,
    required this.claimed,
    this.logo,
    this.benefit,
    this.savings,
    this.details,
    this.source,
    this.sourceDetails,
    this.terms,
    this.expiresAt,
    this.promocode,
    this.instructions,
    this.serviceUrl,
    this.locked = false,
    this.used = false,
  });

  RewardStatus get status {
    if (claimed && used) return RewardStatus.used;
    if (expiresAt case final end? when !end.isAfter(DateTime.now())) {
      return RewardStatus.expired;
    }
    if (claimed) return RewardStatus.active;
    return locked ? RewardStatus.locked : RewardStatus.available;
  }

  Reward withPromocode(String code) => Reward(
    id: id,
    title: title,
    brand: brand,
    description: description,
    pointsCost: pointsCost,
    emoji: emoji,
    claimed: true,
    logo: logo,
    benefit: benefit,
    savings: savings,
    details: details,
    source: source,
    sourceDetails: sourceDetails,
    terms: terms,
    expiresAt: expiresAt,
    promocode: code,
    instructions: instructions,
    serviceUrl: serviceUrl,
  );
}

enum AccountActivityKind { smilePayment, streakDay }

class AccountActivity {
  const AccountActivity({
    required this.kind,
    required this.at,
    required this.xp,
  });

  final AccountActivityKind kind;
  final DateTime at;
  final int xp;
}

class AccountOverview {
  const AccountOverview({
    required this.profile,
    required this.streakDays,
    required this.claimedAchievements,
    required this.totalAchievements,
    required this.rank,
    required this.activity,
    required this.canCollectPaymentXp,
  });

  final UserProfile profile;
  final int streakDays;
  final int claimedAchievements;
  final int totalAchievements;
  final int? rank;
  final List<AccountActivity> activity;
  final bool canCollectPaymentXp;
}

class Leaderboard {
  const Leaderboard({
    required this.entries,
    this.currentUser,
    this.handle,
    this.latestPaymentXp = 0,
    this.profileVisible = true,
  });

  final List<LeaderboardEntry> entries;
  final LeaderboardEntry? currentUser;
  final String? handle;
  final int latestPaymentXp;
  final bool profileVisible;
}

class LeaderboardEntry {
  final int rank;
  final String name;
  final int score;
  final String levelTitle;
  final bool isCurrentUser;
  final int positionChange;
  final Uint8List? avatar;

  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.score,
    required this.levelTitle,
    this.isCurrentUser = false,
    this.positionChange = 0,
    this.avatar,
  });
}
