import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/go_game.dart';
import 'package:hti8/pages/go_sign_in_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('Configured PIN gates the saved session after restart', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final key = 'sbersmile.player-session.v1:${goApiUri()}';
    final expiry = DateTime.now().add(const Duration(minutes: 10));
    final claims = base64Url.encode(
      utf8.encode(jsonEncode({'exp': expiry.millisecondsSinceEpoch ~/ 1000})),
    );
    FlutterSecureStorage.setMockInitialValues({
      key: 'header.$claims.signature',
    });
    final app = GoSignInPage(
      app: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: GoSignInPage.configurePin(context, 'Анна'),
              child: const Text('Настроить PIN'),
            ),
          ),
        ),
      ),
    );
    Future<void> digits(String code) async {
      for (final digit in code.split('')) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настроить PIN'));
    await tester.pumpAndSettle();
    await digits('01234');
    expect(find.text('Повторите PIN-код'), findsOneWidget);
    await digits('01234');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('Настроить PIN'), findsNothing);
    await tester.tap(find.text('Войти\nпо номеру карты'));
    await tester.pumpAndSettle();
    expect(find.text('Добрый день,\nАнна'), findsOneWidget);
    await digits('99999');
    expect(find.textContaining('Осталось попыток: 4'), findsOneWidget);
    await digits('01234');
    expect(find.text('Настроить PIN'), findsOneWidget);
  });

  testWidgets('A valid stored session reopens the app and logout clears it', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final key = 'sbersmile.player-session.v1:${goApiUri()}';
    final expiry = DateTime.now().add(const Duration(minutes: 10));
    final claims = base64Url.encode(
      utf8.encode(jsonEncode({'exp': expiry.millisecondsSinceEpoch ~/ 1000})),
    );
    FlutterSecureStorage.setMockInitialValues({
      key: 'header.$claims.signature',
    });
    await tester.pumpWidget(
      GoSignInPage(
        app: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: GoSignInPage.signOutAction(context),
                child: const Text('Выйти из аккаунта'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Выйти из аккаунта'), findsOneWidget);
    await tester.tap(find.text('Выйти из аккаунта'));
    await tester.pumpAndSettle();
    expect(await const FlutterSecureStorage().read(key: key), isNull);
    expect(find.text('Войти\nпо логину'), findsOneWidget);
  });

  test(
    'Missing Go API URL fails before resolving against the current page',
    () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(
        goApiUri,
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('GO_API_BASE_URL'),
          ),
        ),
      );
    },
  );

  testWidgets('Go startup lets users choose before showing the sign-in form', (
    tester,
  ) async {
    await tester.pumpWidget(const GoSignInPage(app: SizedBox.shrink()));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Выбери способ входа'), findsOneWidget);
    final mascot = tester.widget<Image>(find.byType(Image));
    expect((mascot.image as AssetImage).assetName, 'assets/cats/sign-in.webp');

    await tester.tap(find.text('Войти\nпо номеру карты'));
    await tester.pumpAndSettle();
    expect(find.textContaining('задайте PIN-код'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Войти\nпо логину'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.ensureVisible(find.text('Регистрация'));
    await tester.tap(find.text('Регистрация'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Создать аккаунт'), findsOneWidget);

    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Войти\nпо логину'), findsOneWidget);
  });

  testWidgets('Registration remains usable with the keyboard open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GoSignInPage(app: SizedBox.shrink()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Войти\nпо логину'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Регистрация'));
    await tester.tap(find.text('Регистрация'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(3));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    final submit = find.text('Зарегистрироваться');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Введите email'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
