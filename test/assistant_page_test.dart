import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/http_game_service.dart';
import 'package:hti8/pages/assistant_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('A player can send a message and see a GigaChat reply', (
    tester,
  ) async {
    final service = HttpGameService(
      baseUrl: Uri.parse('https://example.test/api/v1/game'),
      accessToken: () => 'player-token',
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/game/assistant');
        expect(request.headers['Authorization'], 'Bearer player-token');
        if (request.method == 'GET') {
          return http.Response('{"enabled":true}', 200);
        }
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {
          'messages': [
            {'role': 'user', 'content': 'Что такое стрик?'},
          ],
        });
        return http.Response.bytes(
          utf8.encode('{"reply":"Это серия последовательных оплат."}'),
          200,
        );
      }),
    );
    final previous = GameService.instance;
    GameService.instance = service;
    addTearDown(() {
      GameService.instance = previous;
      service.close();
    });

    await tester.pumpWidget(const MaterialApp(home: AssistantPage()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Что такое стрик?');
    await tester.tap(find.byTooltip('Отправить'));
    await tester.pumpAndSettle();

    expect(find.text('Что такое стрик?'), findsOneWidget);
    expect(find.text('Это серия последовательных оплат.'), findsOneWidget);
  });
}
