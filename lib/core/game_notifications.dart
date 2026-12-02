import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'game_service.dart';
import 'http_game_service.dart';
import 'models.dart';
import 'web_push.dart';

typedef StreakReminder = ({DateTime? at, DateTime deadline});

StreakReminder? planStreakReminder(StreakData streak, DateTime now) {
  if (streak.currentStreak <= 0) return null;

  final day = streak.today ?? now.toLocal();
  final deadline =
      streak.expiresAt ??
      DateTime(day.year, day.month, day.day + (streak.paidToday ? 2 : 1));
  final soonest = now.add(const Duration(seconds: 2));
  if (!deadline.isAfter(soonest)) return null;

  final reminder = deadline.subtract(const Duration(hours: 3));
  return (at: reminder.isAfter(soonest) ? reminder : null, deadline: deadline);
}

class GameNotifications {
  GameNotifications._(this._platform);

  static GameNotifications? instance;

  static void refresh() => unawaited(instance?.sync());

  static void preferenceChanged(bool enabled) {
    if (kIsWeb) {
      if (!enabled) unawaited(_disableWebPush());
      return;
    }
    if (enabled) {
      unawaited(instance?.requestPermission());
    } else {
      unawaited(instance?.disable());
    }
  }

  static Future<String> enableWebPush() async {
    const publicKey = String.fromEnvironment('WEB_PUSH_PUBLIC_KEY');
    final service = GameService.instance;
    if (publicKey.isEmpty || service is! HttpGameService) {
      return 'Push-уведомления пока не настроены';
    }
    try {
      final result = await subscribeToWebPush(publicKey);
      if (result == null) {
        return 'Push недоступен. На iPhone откройте приложение с экрана «Домой»';
      }
      if (result == 'denied') {
        return 'Разрешите уведомления в настройках браузера';
      }
      if (result == 'dismissed') return 'Разрешение на уведомления не получено';

      final subscription = jsonDecode(result) as Map<String, Object?>;
      await service.registerWebPush(subscription);
      return 'Push-уведомления подключены';
    } on GameApiException catch (error) {
      if (error.code == 'notifications_disabled') {
        return 'Включите уведомления в личном кабинете';
      }
      return 'Не удалось сохранить подписку. Попробуйте ещё раз';
    } catch (error) {
      debugPrint('Web push subscription failed: ${error.runtimeType}');
      return 'Не удалось подключить push. Попробуйте ещё раз';
    }
  }

  static Future<void> _disableWebPush() async {
    try {
      await unsubscribeFromWebPush();
    } catch (error) {
      debugPrint('Web push unsubscribe failed: ${error.runtimeType}');
    }
  }

  static void install() {
    final platform = defaultTargetPlatform;
    if (!kIsWeb &&
        (platform == TargetPlatform.android ||
            platform == TargetPlatform.iOS)) {
      instance = GameNotifications._(platform);
    }
  }

  static const _streakId = 701;
  static const _xpId = 702;
  static const _rankId = 703;
  static const _stateKey = 'game_notification_state';

  static const _updates = NotificationDetails(
    android: AndroidNotificationDetails(
      'game_updates',
      'Игровой прогресс',
      channelDescription: 'Новый опыт и изменения места в рейтинге',
      importance: Importance.defaultImportance,
    ),
    iOS: DarwinNotificationDetails(),
  );
  static const _streak = NotificationDetails(
    android: AndroidNotificationDetails(
      'streak_reminders',
      'Напоминания о стрике',
      channelDescription: 'Напоминания перед окончанием серии оплат',
      importance: Importance.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final TargetPlatform _platform;
  final _plugin = FlutterLocalNotificationsPlugin();
  final _preferences = SharedPreferencesAsync();
  Future<void> _queue = Future.value();
  Future<void>? _ready;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<void> _initialize() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_smile'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<bool> _isAllowed() async {
    if (_platform == TargetPlatform.android) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    final settings = await _ios?.checkPermissions();
    return settings?.isEnabled == true ||
        settings?.isProvisionalEnabled == true;
  }

  Future<bool> requestPermission() async {
    try {
      await (_ready ??= _initialize());
      final granted =
          await _isAllowed() ||
          (_platform == TargetPlatform.android
              ? await _android?.requestNotificationsPermission() == true
              : await _ios?.requestPermissions(
                      alert: true,
                      sound: true,
                      badge: false,
                    ) ==
                    true);
      if (granted) unawaited(sync());
      return granted;
    } catch (error) {
      debugPrint('Notification permission failed: ${error.runtimeType}');
      _ready = null;
      return false;
    }
  }

  Future<void> sync() => _enqueue(() async {
    final previous = _NotificationState.decode(
      await _preferences.getString(_stateKey),
    );
    if (!await _isAllowed()) {
      if (previous != null) await _clear();
      return;
    }

    final service = GameService.instance;
    if ((await service.getAccount())?.notificationsEnabled == false) {
      if (previous != null) await _clear();
      return;
    }

    final (profile, streak, leaderboard) = await (
      service.getProfile(),
      service.getStreak(),
      _loadLeaderboard(service),
    ).wait;
    if (previous != null && previous.userId != profile.id) await _clear();
    final state = previous?.userId == profile.id ? previous : null;
    final rank = leaderboard == null
        ? state?.rank
        : leaderboard.currentUser?.rank;
    if (state != null) {
      await _showChanges(state, profile.xp, rank);
    }
    final deadline = await _updateReminder(streak, state?.deadline);
    await _preferences.setString(
      _stateKey,
      _NotificationState(
        userId: profile.id,
        xp: profile.xp,
        rank: rank,
        deadline: deadline,
      ).encode(),
    );
  });

  Future<void> disable() => _enqueue(_clear);

  Future<void> _clear() async {
    for (final id in [_streakId, _xpId, _rankId]) {
      await _plugin.cancel(id: id);
    }
    await _preferences.remove(_stateKey);
  }

  Future<void> _enqueue(Future<void> Function() action) {
    return _queue = _queue.then((_) async {
      try {
        await (_ready ??= _initialize());
        await action();
      } catch (error) {
        debugPrint('Notifications sync failed: ${error.runtimeType}');
        _ready = null;
      }
    });
  }

  Future<Leaderboard?> _loadLeaderboard(GameService service) async {
    try {
      return await service.getLeaderboard();
    } catch (_) {
      // Streak and XP updates are independent from the rating endpoint.
      return null;
    }
  }

  Future<void> _showChanges(
    _NotificationState previous,
    int xp,
    int? rank,
  ) async {
    final gained = xp - previous.xp;
    if (gained > 0) {
      await _plugin.show(
        id: _xpId,
        title: '+$gained XP',
        body: 'Твой опыт в СберУлыбке обновился.',
        notificationDetails: _updates,
      );
    }
    final oldRank = previous.rank;
    if (rank != null && oldRank != null && rank < oldRank) {
      await _plugin.show(
        id: _rankId,
        title: 'Ты поднялся в рейтинге!',
        body: 'Было $oldRank-е место, теперь $rank-е.',
        notificationDetails: _updates,
      );
    }
  }

  Future<int?> _updateReminder(StreakData streak, int? previousDeadline) async {
    final plan = planStreakReminder(streak, DateTime.now());
    final deadline = plan?.deadline.millisecondsSinceEpoch;
    if (deadline == previousDeadline) return deadline;
    await _plugin.cancel(id: _streakId);
    const title = 'Стрик скоро закончится';
    const body = 'Оплати улыбкой, чтобы сохранить серию.';
    if (plan?.at case final at?) {
      await _plugin.zonedSchedule(
        id: _streakId,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: _streak,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } else if (plan != null) {
      await _plugin.show(
        id: _streakId,
        title: title,
        body: body,
        notificationDetails: _streak,
      );
    }
    return deadline;
  }
}

class _NotificationState {
  const _NotificationState({
    required this.userId,
    required this.xp,
    this.rank,
    this.deadline,
  });

  final String userId;
  final int xp;
  final int? rank;
  final int? deadline;

  static _NotificationState? decode(String? value) {
    if (value == null) return null;
    try {
      final json = jsonDecode(value) as Map<String, Object?>;
      return _NotificationState(
        userId: json['user'] as String,
        xp: json['xp'] as int,
        rank: json['rank'] as int?,
        deadline: json['deadline'] as int?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  String encode() => jsonEncode({
    'user': userId,
    'xp': xp,
    'rank': rank,
    'deadline': deadline,
  });
}
