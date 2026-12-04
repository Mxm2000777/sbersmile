import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/activity_page.dart';
import 'package:hti8/pages/challenge_detail_page.dart';

void main() {
  testWidgets('Challenge tabs move immediately with reduced motion', (
    tester,
  ) async {
    final previous = GameService.instance;
    GameService.instance = MockGameService();
    addTearDown(() => GameService.instance = previous);

    Widget activity({required bool reduceMotion}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: const ActivityPage(showAvailable: true),
      ),
    );

    await tester.pumpWidget(activity(reduceMotion: false));
    await tester.pumpAndSettle();
    await tester.pumpWidget(activity(reduceMotion: true));
    await tester.tap(find.widgetWithText(Tab, 'Завершённые'));
    await tester.pump();

    final tabs = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabs.controller!.animation!.value, 2);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Joining and returning refreshes challenges without setState errors',
    (tester) async {
      final originalService = GameService.instance;
      GameService.instance = MockGameService();
      addTearDown(() => GameService.instance = originalService);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SberSmileApp());
      appRouter.go(Routes.activity);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Челленджи'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Доступные'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Улыбка на все случаи').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Участвовать'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Вернуться к челленджам'));
      await tester.pumpAndSettle();
      expect(find.byType(ChallengeDetailPage), findsNothing);
      expect(find.text('Пятница день улыбок'), findsOneWidget);
      // Only the featured banner remains; the joined card is now active.
      expect(find.text('Улыбка на все случаи'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final tabs = tester.widget<TabBar>(find.byType(TabBar));
      await tester.tap(find.widgetWithText(Tab, 'Завершённые'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      expect(tabs.controller!.animation!.value, inExclusiveRange(0, 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Первые шаги'));
      await tester.pumpAndSettle();
      expect(find.text('✓ Челлендж выполнен'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();
      final expired = find.text('Обеденный перерыв');
      await tester.scrollUntilVisible(expired.hitTestable(), 100);
      await tester.tap(expired);
      await tester.pumpAndSettle();
      expect(find.text('2 из 4'), findsOneWidget);
      await tester.tap(find.text('Смотреть доступные челленджи'));
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 0);
      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(Tab, 'Активные'));
      await tester.pumpAndSettle();
      expect(find.text('Улыбка на все случаи'), findsOneWidget);
      await tester.tap(find.text('Улыбка на все случаи'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      expect(find.byType(ChallengeDetailPage), findsNothing);
      expect(find.text('Улыбка на все случаи'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final list = find.descendant(
        of: find.byType(RefreshIndicator).last,
        matching: find.byType(ListView),
      );
      await tester.drag(list, const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.text('Улыбка на все случаи'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
