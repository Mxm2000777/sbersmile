import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hti8/main.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/models.dart';
import 'package:hti8/pages/account_page.dart';
import 'package:hti8/pages/home_page.dart';
import 'package:hti8/pages/splash_page.dart';
import 'package:hti8/widgets/home_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Home opens account creation, validation and editing', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final originalService = GameService.instance;
    final service = _AccountService();
    GameService.instance = service;
    addTearDown(() => GameService.instance = originalService);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(service.collectPaymentXp);
    await tester.pumpWidget(const SberSmileApp());
    await tester.pumpAndSettle();
    expect(find.byType(SberSmileApp), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);

    await tester.tap(find.byTooltip('Аккаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Не удалось загрузить аккаунт'), findsOneWidget);
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Создать демо-профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Создать аккаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Введите имя'), findsOneWidget);
    expect(find.text('Введите email'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '  Мария  ');
    await tester.enterText(find.byType(TextFormField).at(1), 'invalid');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      find.text('Введите email в формате name@example.ru'),
      findsOneWidget,
    );
    expect(service.saveCalls, 0);
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'maria@example.ru',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      find.text('Не удалось сохранить аккаунт. Попробуйте ещё раз.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Создать аккаунт'));
    await tester.tap(find.text('Создать аккаунт'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.text('Мария'), findsOneWidget);
    expect(find.text('maria@example.ru'), findsOneWidget);
    expect((await tester.runAsync(service.getProfile))!.xp, 600);

    await tester.tap(find.byTooltip('Настройки аккаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Редактировать'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Не сохранять');
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Мария'), findsOneWidget);
    await tester.tap(find.byTooltip('Настройки аккаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Редактировать'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Анна');
    await tester.ensureVisible(find.text('Сохранить изменения'));
    await tester.tap(find.text('Сохранить изменения'));
    await tester.pumpAndSettle();
    expect(find.text('Анна'), findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(tester.widget<HomeHeader>(find.byType(HomeHeader)).name, 'Анна');
    expect(tester.takeException(), isNull);
  });
}

class _AccountService extends MockGameService {
  bool _loadFailed = false;
  int saveCalls = 0;

  @override
  Future<AccountData?> getAccount() async {
    if (!_loadFailed) {
      _loadFailed = true;
      throw StateError('Unavailable');
    }
    return super.getAccount();
  }

  @override
  Future<AccountData> saveAccount({
    required String name,
    required String email,
  }) async {
    saveCalls++;
    if (saveCalls == 1) throw StateError('Unavailable');
    return super.saveAccount(name: name, email: email);
  }
}
