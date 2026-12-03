import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/http_game_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Avatar upload and removal are authenticated and reflected in the rating',
    () async {
      final photo = Uint8List.fromList([1, 2, 3]);
      String? avatar;
      final service = HttpGameService(
        baseUrl: Uri.parse('https://example.test/api/v1/game'),
        accessToken: () => 'session-token',
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer session-token');
          switch ((request.method, request.url.path)) {
            case ('PUT', '/api/v1/game/account/avatar'):
              avatar = base64Encode(photo);
              expect(jsonDecode(request.body), {'avatar': avatar});
              return http.Response(jsonEncode({'avatar': avatar}), 200);
            case ('DELETE', '/api/v1/game/account/avatar'):
              avatar = null;
              return http.Response('', 204);
            case ('GET', '/api/v1/game/leaderboard'):
              return http.Response(
                jsonEncode({
                  'entries': [
                    {
                      'rank': 1,
                      'name': 'Alice',
                      'score': 450,
                      'level_title': 'Explorer',
                      'avatar': avatar,
                    },
                  ],
                }),
                200,
              );
            default:
              throw StateError('Unexpected endpoint');
          }
        }),
      );
      addTearDown(service.close);

      expect(await service.saveAvatar(photo), photo);
      expect((await service.getLeaderboard()).entries.single.avatar, photo);
      expect(await service.saveAvatar(null), isNull);
      expect((await service.getLeaderboard()).entries.single.avatar, isNull);
    },
  );

  test('Web Push subscription uses authenticated game API', () async {
    final subscription = {
      'endpoint': 'https://push.example.test/device',
      'expirationTime': null,
      'keys': {'p256dh': 'public-key', 'auth': 'auth-secret'},
    };
    final service = HttpGameService(
      baseUrl: Uri.parse('https://example.test/api/v1'),
      accessToken: () => 'session-token',
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.path,
          '/api/v1/notifications/web-push/subscriptions',
        );
        expect(request.headers['Authorization'], 'Bearer session-token');
        expect(jsonDecode(request.body), subscription);
        return http.Response('', 204);
      }),
    );
    addTearDown(service.close);
    await service.registerWebPush(subscription);
  });

  test(
    'HTTP service implements the JSON contract under the API prefix',
    () async {
      final requests = <String>[];
      final client = MockClient((request) async {
        expect(request.url.host, 'example.test');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers['Authorization'], 'Bearer session-token');
        final path = request.url.path;
        expect(path, startsWith('/api/v1/'));
        final method = '${request.method} ${path.substring('/api/v1'.length)}';
        requests.add(method);
        if (request.method == 'PUT') {
          expect(jsonDecode(request.body), {
            'name': 'Анна',
            'email': 'anna@example.test',
          });
        }
        if (request.method == 'PATCH') {
          expect(jsonDecode(request.body), {'profile_visible': false});
        }
        if (method == 'POST /admin/challenges') {
          expect(jsonDecode(request.body), {'title': 'Демо', 'icon': 'rocket'});
        }

        final response = switch (method) {
          'GET /profile' => _profile,
          'GET /account' || 'PUT /account' || 'PATCH /account/preferences' => {
            'name': 'Анна',
            'email': 'anna@example.test',
            'profile_visible': false,
          },
          'GET /account/overview' => {
            'profile': _profile,
            'streak_days': 3,
            'claimed_achievements': 4,
            'total_achievements': 12,
            'rank': 4,
            'activity': [
              {
                'kind': 'smile_payment',
                'at': '2026-12-01T18:32:00+09:00',
                'xp': 50,
              },
            ],
            'can_collect_payment_xp': true,
          },
          'POST /profile/payment-xp/collect' => {
            'profile': {..._profile, 'level': 4, 'xp': 600},
            'xp_gained': 150,
            'reward': _reward,
          },
          'GET /streak' => {
            'current_streak': 3,
            'longest_streak': 5,
            'paid_today': false,
            'reward_available': true,
            'today': '2026-12-02',
            'expires_at': '2026-12-03T00:00:00+09:00',
            'payment_dates': ['2026-12-01'],
          },
          'POST /streak/reward/claim' => {
            'days': 5,
            'xp_gained': 100,
            'reward': _reward,
          },
          'GET /achievements' => [_achievement],
          'POST /achievements/a-1/claim' => _achievement,
          'GET /challenges' => [
            {
              'id': 'ch-1',
              'title': 'Неделя улыбок',
              'description': '5 оплат',
              'icon': 'rocket',
              'progress': 0,
              'joined': true,
              'xp_reward': 100,
              'expires_at': '2026-12-11T00:00:00Z',
              'completed': false,
            },
          ],
          'GET /rewards' => [_reward],
          'GET /rewards/offer-42' => _reward,
          'POST /rewards/offer-42/claim' => {'promocode': 'DEMO-42'},
          'GET /leaderboard' => {
            'entries': [],
            'current_user': {
              'rank': 4,
              'name': 'Анна',
              'score': 450,
              'level_title': 'Исследователь',
            },
          },
          'POST /admin/challenges' => {'id': 'ch-1'},
          'POST /account/payment-xp/collect' ||
          'POST /challenges/ch-1/join' ||
          'POST /challenges/ch-1/complete' => null,
          _ => throw StateError('Unexpected endpoint $method'),
        };
        return response == null
            ? http.Response('', 204)
            : http.Response.bytes(utf8.encode(jsonEncode(response)), 200);
      });
      final service = HttpGameService(
        baseUrl: Uri.parse('https://example.test/api/v1/'),
        client: client,
        accessToken: () async => 'session-token',
      );
      addTearDown(service.close);

      expect((await service.getProfile()).name, 'Анна');
      expect((await service.getAccount())!.profileVisible, isFalse);
      expect(
        (await service.saveAccount(
          name: ' Анна ',
          email: ' anna@example.test ',
        )).name,
        'Анна',
      );
      expect(
        (await service.updateAccountPreferences(profileVisible: false))
            .profileVisible,
        isFalse,
      );
      final activity = (await service.getAccountOverview()).activity.single;
      expect(activity.at.toUtc(), DateTime.utc(2026, 12, 1, 9, 32));
      await service.collectAccountPaymentXp();
      expect((await service.collectPaymentXp())!.xpGained, 150);
      final streak = await service.getStreak();
      expect(streak.paymentDates.single, DateTime(2026, 12, 1));
      expect(streak.expiresAt, DateTime.utc(2026, 12, 2, 15));
      expect((await service.claimStreakReward())!.reward.id, 'offer-42');
      expect((await service.getAchievements()).single.rewardId, 'offer-42');
      expect((await service.claimAchievement('a-1'))!.claimed, isTrue);
      await service.publishDemoChallenge({'title': 'Демо', 'icon': 'rocket'});
      final challenge = (await service.getChallenges()).single;
      expect(challenge.joined, isTrue);
      expect(challenge.progress, 0);
      expect(challenge.icon, 'rocket');
      await service.joinChallenge('ch-1');
      await service.completeChallenge('ch-1');
      expect(
        (await service.getRewards()).single.serviceUrl?.host,
        'example.test',
      );
      expect((await service.getReward('offer-42'))?.id, 'offer-42');
      expect(await service.claimRewardPromocode('offer-42'), 'DEMO-42');
      expect((await service.getLeaderboard()).currentUser?.rank, 4);
      expect(requests, hasLength(19));
    },
  );

  test(
    'Missing entities and already collected results are distinct from errors',
    () async {
      final service = HttpGameService(
        baseUrl: Uri.parse('http://localhost:8080/api/v1'),
        client: MockClient(
          (request) async => switch (request.url.path) {
            '/api/v1/account' ||
            '/api/v1/rewards/missing' => http.Response('', 404),
            '/api/v1/streak/reward/claim' ||
            '/api/v1/profile/payment-xp/collect' ||
            '/api/v1/achievements/a-1/claim' => http.Response('', 204),
            '/api/v1/rewards/offer-42/claim' => http.Response(
              '{"code":"REWARD_LOCKED"}',
              409,
            ),
            '/api/v1/profile' => http.Response('{"xp":"450"}', 200),
            _ => throw http.ClientException('Network error'),
          },
        ),
      );
      addTearDown(service.close);

      expect(await service.getAccount(), isNull);
      expect(await service.getReward('missing'), isNull);
      expect(await service.claimStreakReward(), isNull);
      expect(await service.claimAchievement('a-1'), isNull);
      expect(await service.collectPaymentXp(), isNull);
      await expectLater(
        service.claimRewardPromocode('offer-42'),
        throwsA(
          isA<GameApiException>()
              .having((error) => error.statusCode, 'status', 409)
              .having((error) => error.code, 'code', 'REWARD_LOCKED'),
        ),
      );
      await expectLater(
        service.getProfile(),
        _failure(GameApiFailure.invalidResponse),
      );
      await expectLater(
        service.getChallenges(),
        _failure(GameApiFailure.network),
      );
    },
  );

  test('The HTTP request has a deadline', () async {
    final service = HttpGameService(
      baseUrl: Uri.parse('https://example.test'),
      client: MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 10),
    );
    addTearDown(service.close);
    await expectLater(service.getProfile(), _failure(GameApiFailure.timeout));
  });
}

Matcher _failure(GameApiFailure expected) => throwsA(
  isA<GameApiException>().having((error) => error.failure, 'failure', expected),
);

const _profile = {
  'id': 'user-1',
  'name': 'Анна',
  'level': 3,
  'xp': 450,
  'xp_to_next_level': 600,
  'total_payments': 42,
};

const _reward = {
  'id': 'offer-42',
  'title': 'Подписка',
  'brand': 'Сервис',
  'description': 'Подписка на 30 дней',
  'claimed': true,
  'service_url': 'https://example.test/redeem',
};

const _achievement = {
  'id': 'a-1',
  'title': 'Первая улыбка',
  'description': 'Оплатите улыбкой',
  'unlocked': true,
  'progress': 1,
  'xp_reward': 50,
  'current': 1,
  'target': 1,
  'reward_id': 'offer-42',
  'claimed_at': '2026-12-02T00:00:00Z',
};
