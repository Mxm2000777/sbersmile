import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/smile_stores.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/stores_map_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Store coordinates keep latitude and longitude in separate fields', () {
    const store = SmileStore(
      id: 'test',
      name: 'Тестовый магазин',
      address: 'Якутск, тестовый адрес',
      latitude: 62.0272,
      longitude: 129.7322,
    );
    expect(store.toJson()['latitude'], 62.0272);
    expect(store.toJson()['longitude'], 129.7322);
    expect(smileStores, isEmpty);
  });

  testWidgets('Home opens stores page and back returns home on desktop', (
    tester,
  ) async {
    final originalService = GameService.instance;
    GameService.instance = MockGameService();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() {
      GameService.instance = originalService;
      debugDefaultTargetPlatformOverride = null;
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.home);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Где платить улыбкой'));
    await tester.tap(find.text('Где платить улыбкой'));
    await tester.pumpAndSettle();
    expect(find.byType(StoresMapPage), findsOneWidget);
    expect(
      find.text('Якутск · Список магазинов пока пополняется'),
      findsOneWidget,
    );
    expect(
      find.text('Карта доступна в приложении на Android и iOS.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.byType(StoresMapPage), findsNothing);
    expect(find.text('Где платить улыбкой'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
