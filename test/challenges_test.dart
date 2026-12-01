import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/challenge_detail_page.dart';

void main() {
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
      await tester.tap(find.text('Активные'));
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
