import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/http_game_service.dart';
import 'package:hti8/widgets/uds_balance_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('A linked UDS card can be reset and linked with a fresh code', (
    tester,
  ) async {
    var linked = true;
    var deleteCalls = 0;
    final api = HttpGameService(
      baseUrl: Uri.parse('https://example.test/api/v1/game'),
      accessToken: () => 'player-token',
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/game/uds/link');
        expect(request.headers['Authorization'], 'Bearer player-token');
        switch (request.method) {
          case 'GET':
            return http.Response(jsonEncode({'linked': linked}), 200);
          case 'DELETE':
            if (++deleteCalls == 1) return http.Response('', 503);
            linked = false;
            return http.Response('', 204);
          case 'PUT':
            expect(linked, isFalse);
            expect(jsonDecode(request.body), {'code': '987654'});
            linked = true;
            return http.Response('{}', 200);
          default:
            throw StateError('Unexpected method: ${request.method}');
        }
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: UdsBalanceCard(api: api, profile: true)),
      ),
    );
    await tester.pumpAndSettle();
    final resetButton = find.text('Сбросить привязку UDS');

    await tester.tap(resetButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(deleteCalls, 0);

    for (final attempt in [1, 2]) {
      await tester.tap(resetButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сбросить'));
      await tester.pumpAndSettle();
      expect(deleteCalls, attempt);
      if (attempt == 1) {
        expect(find.text('Карта UDS привязана к профилю'), findsOneWidget);
        expect(find.textContaining('Не удалось сбросить'), findsOneWidget);
      }
    }

    expect(find.textContaining('Привязка сброшена'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '987654');
    await tester.pump();
    await tester.tap(find.text('Привязать карту для начислений'));
    await tester.pumpAndSettle();
    expect(find.text('Карта UDS привязана к профилю'), findsOneWidget);
    expect(linked, isTrue);
  });

  testWidgets('Fresh UDS code replaces an expired code and shows balance', (
    tester,
  ) async {
    final api = HttpGameService(
      baseUrl: Uri.parse('https://example.test/api/v1/game'),
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/game/uds/balance');
        final code = jsonDecode(request.body)['code'];
        if (code == '000001') return http.Response('{}', 422);
        expect(code, '000002');
        return http.Response('{"company":"Cafe","points":"125.50"}', 200);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: UdsBalanceCard(api: api)),
      ),
    );
    for (final code in ['000001', '000002']) {
      await tester.enterText(find.byType(TextField), code);
      await tester.pump();
      await tester.tap(find.text('Проверить баланс'));
      await tester.pumpAndSettle();
      expect(find.text(code), findsNothing);
      if (code == '000001') {
        expect(find.textContaining('Карта не найдена'), findsOneWidget);
      }
    }
    expect(find.text('Cafe · Баланс: 125.50'), findsOneWidget);
  });
}
