import 'dart:convert';
import 'dart:typed_data';

import 'models.dart';

typedef _Json = Map<String, Object?>;

abstract final class GameApiJson {
  static PaymentResult paymentResult(Object? json) {
    final envelope = json as _Json;
    final data = envelope['summary'] as _Json;
    return PaymentResult(
      id: envelope.string('id'),
      amountKopecks: data.integer('amount_kopecks'),
      paidAt: DateTime.parse(data.string('paid_at')),
      xpGained: data.integer('xp_gained'),
      xp: data.integer('xp'),
      level: data.integer('level'),
      xpToNextLevel: data.integer('xp_to_next_level'),
      streak: data.integer('streak'),
      highlights: [
        for (final item in (data['highlights'] as List<Object?>).cast<_Json>())
          if (switch (item.string('kind')) {
                'achievement' => PaymentHighlightKind.achievement,
                'challenge' => PaymentHighlightKind.challenge,
                'reward' => PaymentHighlightKind.reward,
                _ => null,
              }
              case final kind?)
            (
              kind: kind,
              title: item.string('title'),
              detail: item.optionalString('detail'),
              xp: item.integer('xp', fallback: 0),
            ),
      ],
    );
  }

  static AccountData account(Object? json) {
    final data = json as _Json;
    return AccountData(
      name: data.string('name'),
      email: data.string('email'),
      handle: data.optionalString('handle'),
      city: data.optionalString('city'),
      sberIdConnected: data.boolean('sber_id_connected', fallback: false),
      notificationsEnabled: data.boolean(
        'notifications_enabled',
        fallback: true,
      ),
      profileVisible: data.boolean('profile_visible', fallback: true),
    );
  }

  static UserProfile profile(Object? json) {
    final data = json as _Json;
    return UserProfile(
      id: data.string('id'),
      name: data.string('name'),
      level: data.integer('level'),
      xp: data.integer('xp'),
      xpToNextLevel: data.integer('xp_to_next_level'),
      totalPayments: data.integer('total_payments'),
      avatarEmoji: data.optionalString('avatar_emoji') ?? '',
      avatar: avatar(data['avatar']),
      pendingPaymentXp: data.integer('pending_payment_xp', fallback: 0),
    );
  }

  static AccountOverview overview(Object? json) {
    final data = json as _Json;
    return AccountOverview(
      profile: profile(data['profile']),
      streakDays: data.integer('streak_days'),
      claimedAchievements: data.integer('claimed_achievements'),
      totalAchievements: data.integer('total_achievements'),
      rank: data['rank'] as int?,
      activity: (data['activity'] as List<Object?>).map(_activity).toList(),
      canCollectPaymentXp: data.boolean('can_collect_payment_xp'),
    );
  }

  static AccountActivity _activity(Object? json) {
    final data = json as _Json;
    return AccountActivity(
      kind: switch (data.string('kind')) {
        'smile_payment' => AccountActivityKind.smilePayment,
        'streak_day' => AccountActivityKind.streakDay,
        _ => throw const FormatException('Unknown account activity kind'),
      },
      at: DateTime.parse(data.string('at')),
      xp: data.integer('xp'),
    );
  }

  static LevelUpResult levelUp(Object? json) {
    final data = json as _Json;
    return LevelUpResult(
      profile: profile(data['profile']),
      xpGained: data.integer('xp_gained'),
      reward: reward(data['reward']),
    );
  }

  static StreakData streak(Object? json) {
    final data = json as _Json;
    return StreakData(
      currentStreak: data.integer('current_streak'),
      longestStreak: data.integer('longest_streak'),
      paidToday: data.boolean('paid_today'),
      rewardAvailable: data.boolean('reward_available'),
      checkpointClaimed: data.boolean('checkpoint_claimed', fallback: false),
      today: data.date('today'),
      expiresAt: data.date('expires_at'),
      paymentDates: data.dates('payment_dates'),
      rewardDates: data.dates('reward_dates'),
    );
  }

  static StreakRewardResult streakReward(Object? json) {
    final data = json as _Json;
    return StreakRewardResult(
      days: data.integer('days'),
      xpGained: data.integer('xp_gained'),
      reward: reward(data['reward']),
    );
  }

  static List<Achievement> achievements(Object? json) =>
      (json as List<Object?>).map(achievement).toList();

  static Achievement achievement(Object? json) {
    final data = json as _Json;
    return Achievement(
      id: data.string('id'),
      title: data.string('title'),
      description: data.string('description'),
      emoji: data.optionalString('emoji') ?? '🏅',
      unlocked: data.boolean('unlocked'),
      progress: data.progress,
      xpReward: data.integer('xp_reward'),
      current: data.integer('current'),
      target: data.integer('target'),
      condition: data.optionalString('condition') ?? '',
      details: data.optionalString('details') ?? '',
      rewardTitle: data.optionalString('reward_title') ?? '',
      rewardId: data.optionalString('reward_id'),
      category: data.optionalString('category') ?? 'smile',
      claimedAt: data.date('claimed_at'),
      celebrationPending: data.boolean('celebration_pending', fallback: false),
    );
  }

  static List<Challenge> challenges(Object? json) =>
      (json as List<Object?>).map(_challenge).toList();

  static Challenge _challenge(Object? json) {
    final data = json as _Json;
    return Challenge(
      id: data.string('id'),
      title: data.string('title'),
      description: data.string('description'),
      emoji: data.optionalString('emoji') ?? '🏁',
      icon: data.optionalString('icon'),
      iconColor: data.optionalString('icon_color'),
      progress: data.progress,
      joined: data.boolean('joined'),
      xpReward: data.integer('xp_reward'),
      expiresAt: DateTime.parse(data.string('expires_at')),
      completed: data.boolean('completed'),
      expired: data.boolean('expired', fallback: false),
      rewardTitle: data.optionalString('reward_title') ?? '',
      paymentTarget: data['payment_target'] as int?,
    );
  }

  static List<Reward> rewards(Object? json) =>
      (json as List<Object?>).map(reward).toList();

  static Reward reward(Object? json) {
    final data = json as _Json;
    return Reward(
      id: data.string('id'),
      title: data.string('title'),
      brand: data.string('brand'),
      description: data.string('description'),
      pointsCost: data.integer('points_cost', fallback: 0),
      emoji: data.optionalString('emoji') ?? '🎁',
      claimed: data.boolean('claimed'),
      logo: data.optionalString('logo'),
      benefit: data.optionalString('benefit'),
      savings: data.optionalString('savings'),
      details: data.optionalString('details'),
      source: data.optionalString('source'),
      sourceDetails: data.optionalString('source_details'),
      terms: data.optionalString('terms'),
      expiresAt: data.date('expires_at'),
      promocode: data.optionalString('promocode'),
      instructions: data.optionalString('instructions'),
      serviceUrl: switch (data.optionalString('service_url')) {
        final url? => Uri.parse(url),
        null => null,
      },
      locked: data.boolean('locked', fallback: false),
      used: data.boolean('used', fallback: false),
    );
  }

  static Leaderboard leaderboard(Object? json) {
    final data = json as _Json;
    return Leaderboard(
      entries: (data['entries'] as List<Object?>).map(_entry).toList(),
      currentUser: switch (data['current_user']) {
        final _Json entry => _entry(entry),
        null => null,
        _ => throw const FormatException('Invalid current_user'),
      },
      handle: data.optionalString('handle'),
      latestPaymentXp: data.integer('latest_payment_xp', fallback: 0),
      profileVisible: data.boolean('profile_visible', fallback: true),
    );
  }

  static LeaderboardEntry _entry(Object? json) {
    final data = json as _Json;
    return LeaderboardEntry(
      rank: data.integer('rank'),
      name: data.string('name'),
      score: data.integer('score'),
      levelTitle: data.string('level_title'),
      isCurrentUser: data.boolean('is_current_user', fallback: false),
      positionChange: data.integer('position_change', fallback: 0),
      avatar: avatar(data['avatar']),
    );
  }

  static String promocode(Object? json) => (json as _Json).string('promocode');

  static Uint8List? avatar(Object? value) {
    if (value is! String || value.isEmpty) return null;
    try {
      return base64Decode(value);
    } on FormatException {
      return null;
    }
  }
}

extension on _Json {
  String string(String key) => this[key] as String;

  String? optionalString(String key) {
    final value = this[key] as String?;
    return value == '' ? null : value;
  }

  bool boolean(String key, {bool? fallback}) => (this[key] ?? fallback) as bool;

  int integer(String key, {int? fallback}) => (this[key] ?? fallback) as int;

  DateTime? date(String key) {
    final value = optionalString(key);
    return value == null ? null : DateTime.parse(value);
  }

  List<DateTime> dates(String key) =>
      ((this[key] as List<Object?>?) ?? const [])
          .map((value) => DateTime.parse(value as String))
          .toList();

  double get progress {
    final value = (this['progress'] as num).toDouble();
    if (value < 0 || value > 1) {
      throw const FormatException('Progress must be between 0 and 1');
    }
    return value;
  }
}
