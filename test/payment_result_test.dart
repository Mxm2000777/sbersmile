import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_api_json.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/http_game_service.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/payment_result_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('A pending payment opens its receipt and confirms dismissal', (
    tester,
  ) async {
    var seen = false;
    final service = HttpGameService(
      baseUrl: Uri.parse('https://example.test/api/v1/game'),
      client: MockClient((request) async {
        switch ((request.method, request.url.path)) {
          case ('GET', '/api/v1/game/payment-results/next'):
            return seen
                ? http.Response('', 204)
                : http.Response.bytes(utf8.encode(jsonEncode(_response)), 200);
          case ('POST', '/api/v1/game/payment-results/19/seen'):
            seen = true;
            return http.Response('', 204);
          default:
            return http.Response('', 503);
        }
      }),
    );
    final previous = GameService.instance;
    GameService.instance = service;
    addTearDown(() {
      GameService.instance = previous;
      service.close();
    });
    appRouter.go(Routes.home);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SberSmileApp());
    await tester.pumpAndSettle();
    expect(find.byType(PaymentResultPage), findsOneWidget);
    expect(seen, isFalse);
    final continueButton = find.text('Продолжить');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(seen, isTrue);
    expect(find.byType(PaymentResultPage), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Receipt shows the paid amount and actual payment outcomes', (
    tester,
  ) async {
    final payment = GameApiJson.paymentResult(_response);

    await tester.pumpWidget(
      MaterialApp(home: PaymentResultPage(result: payment)),
    );
    double? progress() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value;
    expect(progress(), closeTo(450 / 900, .001));
    expect(find.textContaining('456,50 ₽'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Продолжить'))
          .onPressed,
      isNotNull,
    );
    await tester.pump(const Duration(milliseconds: 160));
    expect(progress(), inExclusiveRange(450 / 900, 500 / 900));
    await tester.pumpAndSettle();
    expect(progress(), closeTo(500 / 900, .001));

    expect(find.textContaining('456,50 ₽'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('Стрик · 4 дн.'), findsOneWidget);
    expect(find.text('Достижение «Десять улыбок»'), findsOneWidget);
    expect(find.text('10 оплат улыбкой · +50 XP'), findsOneWidget);
    expect(find.text('Челлендж «Неделя улыбок»'), findsOneWidget);
    expect(find.text('Промокод на такси'), findsOneWidget);
    expect(find.text('Посмотреть награду'), findsOneWidget);
  });

  testWidgets('Reduced motion immediately shows the final XP and highlights', (
    tester,
  ) async {
    final payment = GameApiJson.paymentResult(_response);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: PaymentResultPage(result: payment),
        ),
      ),
    );
    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, closeTo(500 / 900, .001));
    expect(find.text('Достижение «Десять улыбок»'), findsOneWidget);
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
  });
}

const _response = {
  'id': '19',
  'summary': {
    'amount_kopecks': 45650,
    'paid_at': '2026-12-04T09:40:00+09:00',
    'xp_gained': 50,
    'xp': 500,
    'level': 3,
    'xp_to_next_level': 900,
    'streak': 4,
    'highlights': [
      {
        'kind': 'achievement',
        'title': 'Десять улыбок',
        'detail': '10 оплат улыбкой',
        'xp': 50,
      },
      {'kind': 'challenge', 'title': 'Неделя улыбок'},
      {'kind': 'reward', 'title': 'Промокод на такси'},
    ],
  },
};
