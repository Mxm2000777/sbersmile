import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/smile_stores.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/smile_payment_page.dart';
import 'package:hti8/pages/stores_map_page.dart';
import 'package:hti8/widgets/sber_cat.dart';
import 'package:hti8/widgets/smile_store_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('A WebView failure keeps demo points selectable', (tester) async {
    SmileStore? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SmileStoreMap(
            stores: smileStores,
            onSelected: (store) => selected = store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Повторить загрузку карты'), findsOneWidget);
    await tester.tap(find.text(smileStores.first.name));
    expect(selected, same(smileStores.first));
  });

  testWidgets('New home opens the smile payment guide and the stores map', (
    tester,
  ) async {
    final originalService = GameService.instance;
    GameService.instance = MockGameService(isNewUser: true);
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
    expect(find.text('Уровень 1'), findsOneWidget);
    expect(find.text('Добро пожаловать!'), findsOneWidget);
    expect(tester.widget<SberCat>(find.byType(SberCat)).pose, SberCatPose.idle);

    await tester.tap(find.text('Погладь меня\nя мурлычу'));
    await tester.pump();
    expect(find.text('Мрр-мрр... Спасибо!'), findsOneWidget);
    expect(
      tester.widget<SberCat>(find.byType(SberCat)).pose,
      SberCatPose.petting,
    );
    await tester.pump(SberCat.pettingDuration);
    expect(find.text('Погладь меня\nя мурлычу'), findsOneWidget);

    await tester.tap(find.text('Подключить'));
    await tester.pumpAndSettle();
    expect(find.byType(SmilePaymentPage), findsOneWidget);
    final storesButton = find.text('Где принимают оплату улыбкой');
    await tester.scrollUntilVisible(storesButton, 160);
    await tester.tap(storesButton);
    await tester.pumpAndSettle();
    expect(find.byType(StoresMapPage), findsOneWidget);
  });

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
    expect(smileStores, hasLength(greaterThanOrEqualTo(15)));
    expect(
      smileStores.map((store) => store.id).toSet(),
      hasLength(smileStores.length),
    );
    expect(
      smileStores.map((store) => (store.latitude, store.longitude)).toSet(),
      hasLength(smileStores.length),
    );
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
    await tester.ensureVisible(find.text('Оплата улыбкой'));
    await tester.tap(find.text('Оплата улыбкой'));
    await tester.pumpAndSettle();
    expect(find.byType(StoresMapPage), findsOneWidget);
    expect(
      find.text('Якутск · Демо-точек: ${smileStores.length}'),
      findsOneWidget,
    );
    expect(
      find.text('Карта доступна в приложении на Android и iOS.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.byType(StoresMapPage), findsNothing);
    expect(find.text('Оплата улыбкой'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
