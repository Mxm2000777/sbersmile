import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:http/http.dart' as http;

import 'game_api_json.dart';
import 'game_service.dart';
import 'models.dart';

enum GameApiFailure { network, timeout, invalidResponse, http }

typedef AdminMetrics = ({
  int mau,
  double? retentionD7,
  double? retentionD30,
  double? smileShare,
  double? engagement,
});

typedef AdminDemoUser = ({String name, String? login, int? level, int? xp});

final class GameApiException implements Exception {
  const GameApiException(this.failure, {this.statusCode, this.code});

  final GameApiFailure failure;
  final int? statusCode;
  final String? code;

  @override
  String toString() =>
      'GameApiException(${failure.name}${statusCode == null ? '' : ', HTTP $statusCode'})';
}

typedef AdminMember = ({String name, String city, String? referralCode});
typedef AdminTeam = ({AdminMember creator, List<AdminMember> members});
typedef AdminCityRating = ({
  String city,
  int users,
  num avgLevel,
  num avgXp,
  int maxStreak,
  int totalXp,
});
typedef AdminCityLeader = ({String name, int xp, int level, int maxStreak});

final class HttpGameService implements GameService {
  HttpGameService({
    required Uri baseUrl,
    http.Client? client,
    this._accessToken,
    this._timeout = const Duration(seconds: 10),
    this.onUnauthorized,
  }) : _baseUrl = _validateBaseUrl(baseUrl),
       _client = client ?? http.Client();

  final Uri _baseUrl;
  final http.Client _client;
  final FutureOr<String?> Function()? _accessToken;
  final Duration _timeout;
  final void Function()? onUnauthorized;
  final _viewedPayments = ValueNotifier<int>(0);
  ValueListenable<int> get viewedPayments => _viewedPayments;
  bool _closed = false;

  static Uri _validateBaseUrl(Uri url) {
    if ((url.scheme != 'https' && url.scheme != 'http') ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasQuery ||
        url.hasFragment) {
      throw ArgumentError('API_BASE_URL must be an absolute HTTP(S) URL.');
    }
    return url;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _client.close();
    _viewedPayments.dispose();
  }

  Future<PaymentResult?> getNextPaymentResult() => _request(
    'GET',
    ['payment-results', 'next'],
    (json) => json == null ? null : GameApiJson.paymentResult(json),
    emptyIsNull: true,
    missingIsNull: true,
  );

  Future<void> markPaymentResultSeen(String id) async {
    await _request('POST', ['payment-results', id, 'seen'], (_) {});
    if (!_closed) _viewedPayments.value++;
  }

  Future<bool> hasUdsLink() => _request('GET', [
    'uds',
    'link',
  ], (json) => (json as Map<String, Object?>)['linked'] as bool);

  Future<void> linkUds(String code) =>
      _request('PUT', ['uds', 'link'], (_) {}, body: {'code': code});

  Future<void> unlinkUds() => _request('DELETE', ['uds', 'link'], (_) {});

  Future<(String, String)> udsBalance(String code) =>
      _request('POST', ['uds', 'balance'], (json) {
        final data = json as Map<String, Object?>;
        return (data['company'] as String, data['points'] as String);
      }, body: {'code': code});

  Future<(String, String)> authenticateGo({
    required String email,
    required String password,
    String? name,
  }) => _request('POST', ['auth', name == null ? 'login' : 'register'], (json) {
    final session = json as Map<String, Object?>;
    return (session['access_token'] as String, session['role'] as String);
  }, body: {'login': email, 'password': password, 'name': ?name});

  Future<Map<String, AdminDemoUser>> getDemoUsers() =>
      _request('GET', ['admin', 'users'], (json) {
        final users = (json as List<Object?>).cast<Map<String, Object?>>();
        return {
          for (final user in users)
            user['id'] as String: (
              name: user['name'] as String,
              login: user['external_id'] as String?,
              level: user['level'] as int?,
              xp: user['xp'] as int?,
            ),
        };
      });

  Future<void> publishDemoChallenge(Map<String, Object?> challenge) =>
      _request('POST', ['admin', 'challenges'], (_) {}, body: challenge);

  Future<List<String>> getAdminCities() =>
      _request('GET', ['admin', 'config'], (json) {
        final data = json as Map<String, Object?>;
        return List<String>.from(data['cities'] as List);
      });

  Future<bool> isAssistantEnabled() => _request(
    'GET',
    ['assistant'],
    (json) => json is Map && json['enabled'] == true,
    missingIsNull: true,
  );

  Future<String> askAssistant(List<Map<String, String>> messages) => _request(
    'POST',
    ['assistant'],
    (json) {
      final reply = (json as Map)['reply'] as String;
      if (reply.isEmpty) throw const FormatException('Missing GigaChat reply');
      return reply;
    },
    body: {'messages': messages},
    timeout: const Duration(seconds: 21),
  );

  Future<({String id, String name, String? referralCode})> createDemoUser(
    Map<String, String> user,
  ) => _request('POST', ['admin', 'users'], (json) {
    final data = json as Map<String, Object?>;
    return (
      id: data['id'] as String,
      name: data['name'] as String,
      referralCode: data['referral_code'] as String?,
    );
  }, body: user);

  Future<void> createAdminAchievement(Map<String, Object?> achievement) =>
      _request('POST', ['admin', 'achievements'], (_) {}, body: achievement);

  static AdminMember _adminMember(Object? json) {
    final data = json as Map<String, Object?>;
    return (
      name: data['Username'] as String,
      city: data['City'] as String? ?? '',
      referralCode: data['ReferralCode'] as String?,
    );
  }

  Future<List<AdminTeam>> getAdminTeams() => _request(
    'GET',
    ['admin', 'teams'],
    (json) => (json as List<Object?>).map((item) {
      final data = item as Map<String, Object?>;
      return (
        creator: _adminMember(data['Creator']),
        members: (data['Members'] as List<Object?>).map(_adminMember).toList(),
      );
    }).toList(),
  );

  Future<List<AdminCityRating>> getAdminCityRatings() => _request(
    'GET',
    ['admin', 'ratings', 'cities'],
    (json) => (json as List<Object?>).map((item) {
      final data = item as Map<String, Object?>;
      return (
        city: data['City'] as String,
        users: data['Users'] as int,
        avgLevel: data['AvgLevel'] as num,
        avgXp: data['AvgXP'] as num,
        maxStreak: data['MaxStreak'] as int,
        totalXp: data['TotalXP'] as int,
      );
    }).toList(),
  );

  Future<List<AdminCityLeader>> getAdminCityLeaders(String city) => _request(
    'GET',
    ['admin', 'ratings', 'city-users'],
    (json) => (json as List<Object?>).map((item) {
      final data = item as Map<String, Object?>;
      return (
        name: data['username'] as String,
        xp: data['xp'] as int,
        level: data['level'] as int,
        maxStreak: data['max_streak'] as int,
      );
    }).toList(),
    query: {'city': city},
  );

  Future<AdminMetrics> getAdminMetrics({String? userId}) =>
      _request('GET', ['admin', 'metrics', ?userId], (json) {
        final data = json as Map<String, Object?>;
        return (
          mau: data['mau'] as int,
          retentionD7: (data['retention_d7'] as num?)?.toDouble(),
          retentionD30: (data['retention_d30'] as num?)?.toDouble(),
          smileShare: (data['smile_share'] as num?)?.toDouble(),
          engagement: (data['engagement'] as num?)?.toDouble(),
        );
      });

  Future<(int, int, int, String?)> simulateDemoPayment({
    required String userId,
    required String eventId,
    required int amountKopecks,
    bool sendUds = false,
    bool otherPayment = false,
  }) => _request(
    'POST',
    ['admin', 'test-payments'],
    (json) {
      final result = json as Map<String, Object?>;
      final profile = GameApiJson.profile(result['profile']);
      final streak = GameApiJson.streak(result['streak']);
      return (
        result['xp_gained'] as int,
        profile.xp,
        streak.currentStreak,
        result['uds_status'] as String?,
      );
    },
    body: {
      'user_id': userId,
      'event_id': eventId,
      'amount_kopecks': amountKopecks,
      if (sendUds) 'send_uds_gift': true,
      if (otherPayment) 'other_payment': true,
    },
  );

  Future<void> registerWebPush(Map<String, Object?> subscription) =>
      _request<void>(
        'POST',
        ['notifications', 'web-push', 'subscriptions'],
        (_) {},
        body: subscription,
      );

  Future<http.Response> _send(
    String method,
    List<String> path,
    Map<String, Object?>? body,
    Map<String, String>? query,
  ) async {
    final token = await _accessToken?.call();
    final request = http.Request(
      method,
      _baseUrl.replace(
        queryParameters: query,
        pathSegments: [
          ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
          ...path,
        ],
      ),
    )..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    return http.Response.fromStream(await _client.send(request));
  }

  Future<T> _request<T>(
    String method,
    List<String> path,
    T Function(Object?) decode, {
    Map<String, Object?>? body,
    Map<String, String>? query,
    bool missingIsNull = false,
    bool emptyIsNull = false,
    Duration? timeout,
  }) async {
    final http.Response response;
    try {
      response = await _send(
        method,
        path,
        body,
        query,
      ).timeout(timeout ?? _timeout);
    } on TimeoutException {
      throw const GameApiException(GameApiFailure.timeout);
    } on http.ClientException {
      throw const GameApiException(GameApiFailure.network);
    }

    final status = response.statusCode;
    if (status == 401) onUnauthorized?.call();
    if ((missingIsNull && status == 404) || (emptyIsNull && status == 204)) {
      return decode(null);
    }
    if (status < 200 || status >= 300) {
      throw GameApiException(
        GameApiFailure.http,
        statusCode: status,
        code: _errorCode(response),
      );
    }

    try {
      return decode(
        response.bodyBytes.isEmpty
            ? null
            : jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on FormatException {
      throw GameApiException(
        GameApiFailure.invalidResponse,
        statusCode: status,
      );
    } on TypeError {
      throw GameApiException(
        GameApiFailure.invalidResponse,
        statusCode: status,
      );
    }
  }

  String? _errorCode(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['code'] is String) return body['code'] as String;
    } on FormatException {
      // Fiber or an upstream proxy can return a non-JSON error.
    }
    return null;
  }

  @override
  Future<UserProfile> getProfile() =>
      _request('GET', ['profile'], GameApiJson.profile);

  @override
  Future<AccountData?> getAccount() => _request(
    'GET',
    ['account'],
    (json) => json == null ? null : GameApiJson.account(json),
    missingIsNull: true,
  );

  @override
  Future<AccountOverview> getAccountOverview() =>
      _request('GET', ['account', 'overview'], GameApiJson.overview);

  Future<Uint8List?> saveAvatar(Uint8List? photo) => photo == null
      ? _request('DELETE', ['account', 'avatar'], (_) => null)
      : _request(
          'PUT',
          ['account', 'avatar'],
          (json) => GameApiJson.avatar((json as Map)['avatar']),
          body: {'avatar': base64Encode(photo)},
        );

  @override
  Future<AccountData> saveAccount({
    required String name,
    required String email,
  }) {
    final error =
        AccountData.validateName(name) ?? AccountData.validateEmail(email);
    if (error != null) throw ArgumentError(error);
    return _request(
      'PUT',
      ['account'],
      GameApiJson.account,
      body: {'name': name.trim(), 'email': email.trim()},
    );
  }

  @override
  Future<AccountData> updateAccountPreferences({
    bool? notificationsEnabled,
    bool? profileVisible,
  }) => _request(
    'PATCH',
    ['account', 'preferences'],
    GameApiJson.account,
    body: {
      'notifications_enabled': ?notificationsEnabled,
      'profile_visible': ?profileVisible,
    },
  );

  @override
  Future<void> collectAccountPaymentXp() =>
      _request('POST', ['account', 'payment-xp', 'collect'], (_) {});

  @override
  Future<LevelUpResult?> collectPaymentXp() => _request(
    'POST',
    ['profile', 'payment-xp', 'collect'],
    (json) => json == null ? null : GameApiJson.levelUp(json),
    emptyIsNull: true,
  );

  @override
  Future<StreakData> getStreak() =>
      _request('GET', ['streak'], GameApiJson.streak);

  @override
  Future<List<Achievement>> getAchievements() =>
      _request('GET', ['achievements'], GameApiJson.achievements);

  @override
  Future<List<Challenge>> getChallenges() =>
      _request('GET', ['challenges'], GameApiJson.challenges);

  @override
  Future<List<Reward>> getRewards() =>
      _request('GET', ['rewards'], GameApiJson.rewards);

  @override
  Future<Reward?> getReward(String id) => _request(
    'GET',
    ['rewards', id],
    (json) => json == null ? null : GameApiJson.reward(json),
    missingIsNull: true,
  );

  @override
  Future<Leaderboard> getLeaderboard() =>
      _request('GET', ['leaderboard'], GameApiJson.leaderboard);

  @override
  Future<StreakRewardResult?> claimStreakReward() => _request(
    'POST',
    ['streak', 'reward', 'claim'],
    (json) => json == null ? null : GameApiJson.streakReward(json),
    emptyIsNull: true,
  );

  @override
  Future<Achievement?> claimAchievement(String id) => _request(
    'POST',
    ['achievements', id, 'claim'],
    (json) => json == null ? null : GameApiJson.achievement(json),
    emptyIsNull: true,
  );

  @override
  Future<void> completeChallenge(String id) =>
      _request('POST', ['challenges', id, 'complete'], (_) {});

  @override
  Future<void> joinChallenge(String id) =>
      _request('POST', ['challenges', id, 'join'], (_) {});

  @override
  Future<String> claimRewardPromocode(String id) =>
      _request('POST', ['rewards', id, 'claim'], GameApiJson.promocode);
}
