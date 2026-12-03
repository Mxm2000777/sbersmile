import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/profile_avatars.dart';
import 'package:hti8/main.dart';
import 'package:hti8/widgets/home_level_card.dart';
import 'package:hti8/widgets/profile_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('A saved avatar appears on home and profile and can be removed', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = MockGameService(withDemoAccount: true);
    final original = GameService.instance;
    GameService.instance = service;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      GameService.instance = original;
      tester.view.reset();
    });
    final profileId = (await tester.runAsync(service.getProfile))!.id;
    final key = ProfileAvatars.keyFor(profileId);
    await tester.runAsync(() async {
      final thumbnail = await ProfileAvatars.thumbnail(
        await File('assets/achievements_empty.png').readAsBytes(),
      );
      await ProfileAvatars.save(key, thumbnail);
      expect(await ProfileAvatars.read(key), thumbnail);
      expect(await ProfileAvatars.read(ProfileAvatars.keyFor('other')), isNull);
    });

    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.home);
    await tester.pumpAndSettle();
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).photo,
      isNotNull,
    );

    await tester.tap(find.byTooltip('Аккаунт'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).photo,
      isNotNull,
    );
    await tester.tap(find.byTooltip('Изменить фото'));
    await tester.pumpAndSettle();
    expect(find.text('Выбрать фото'), findsOneWidget);
    await tester.tap(find.text('Удалить фото'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).photo,
      isNull,
    );
    expect(await ProfileAvatars.read(key), isNull);

    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).photo,
      isNull,
    );
  });

  test(
    'Demo payment updates the profile, history and leaderboard only once',
    () async {
      final service = MockGameService(withDemoAccount: true);
      final initial = await service.getAccountOverview();
      expect(initial.rank, 4);
      expect(initial.profile.xp, 450);
      await Future.wait([
        service.collectAccountPaymentXp(),
        service.collectAccountPaymentXp(),
      ]);
      final overview = await service.getAccountOverview();
      final rating = await service.getLeaderboard();
      expect(overview.profile.xp, 500);
      expect(overview.rank, 3);
      expect(overview.streakDays, 4);
      expect(overview.activity.length, initial.activity.length + 1);
      expect(overview.canCollectPaymentXp, isFalse);
      expect(rating.currentUser!.positionChange, 1);
      expect(
        rating.entries
            .singleWhere((entry) => entry.name == 'Михаил')
            .positionChange,
        -1,
      );
      expect(rating.latestPaymentXp, 50);
    },
  );

  testWidgets('Home opens the account, payment opens rating, and back works', (
    tester,
  ) async {
    final service = MockGameService(withDemoAccount: true);
    final original = GameService.instance;
    GameService.instance = service;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      GameService.instance = original;
      tester.view.reset();
    });
    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.home);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Аккаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Личный кабинет'), findsOneWidget);
    expect(find.text('4 место в рейтинге'), findsOneWidget);
    expect(find.text('Главная'), findsOneWidget);
    await tester.tap(find.byTooltip('Настройки аккаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Видимость профиля').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить настройки'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    final payment = find.text('Оплата +50 XP');
    await tester.scrollUntilVisible(payment.hitTestable(), 160);
    await tester.tap(payment);
    await tester.pumpAndSettle();
    expect(find.text('500 XP Исследователь'), findsOneWidget);
    expect(find.text('Анна · Ты'), findsOneWidget);
    final update = find.textContaining(
      'Твой профиль скрыт для других участников.',
    );
    await tester.scrollUntilVisible(update.hitTestable(), 160);
    final account = find.textContaining('В личный кабинет');
    await tester.scrollUntilVisible(account.hitTestable(), 120);
    await tester.tap(account);
    await tester.pumpAndSettle();
    expect(find.text('Личный кабинет'), findsOneWidget);
    final rank = find.text('3 место в рейтинге');
    await tester.ensureVisible(rank);
    expect(rank, findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Аккаунт'), findsOneWidget);
    expect(
      tester.widget<HomeLevelCard>(find.byType(HomeLevelCard)).profile.xp,
      500,
    );
    expect(tester.takeException(), isNull);
  });
}
