import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/models.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/level_page.dart';
import 'package:hti8/widgets/home_level_card.dart';
import 'package:hti8/widgets/level_progress_card.dart';

void main() {
  testWidgets('Home opens level details and returns through navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.home);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(HomeLevelCard));
    await tester.tap(find.byType(HomeLevelCard));
    await tester.pumpAndSettle();

    expect(find.byType(LevelPage), findsOneWidget);
    expect(find.text('Исследователь'), findsOneWidget);
    expect(find.text('До уровня 4 «Знаток» 150 XP'), findsOneWidget);
    expect(find.text('Это примерно 3 оплаты улыбкой'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Об уровнях'));
    await tester.pumpAndSettle();
    expect(find.text('Как растёт уровень'), findsOneWidget);
    await tester.tap(find.text('Понятно'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.byType(LevelPage), findsNothing);

    appRouter.go(Routes.levelDetails);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Главная'));
    await tester.pumpAndSettle();
    expect(find.byType(LevelPage), findsNothing);
  });

  testWidgets('Failed profile load can be retried', (tester) async {
    final service = GameService.instance;
    addTearDown(() => GameService.instance = service);
    GameService.instance = _FailingProfileService();

    await tester.pumpWidget(const MaterialApp(home: LevelPage()));
    await tester.pumpAndSettle();
    expect(find.text('Не удалось загрузить уровень'), findsOneWidget);

    GameService.instance = MockGameService();
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('До уровня 4 «Знаток» 150 XP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Level progress stays in range and handles a missing XP target', () {
    UserProfile profile(int xp, int target) => UserProfile(
      id: 'test',
      name: 'Тест',
      level: 3,
      xp: xp,
      xpToNextLevel: target,
      totalPayments: 0,
      avatarEmoji: '',
    );

    expect(profile(450, 600).levelProgress, 0.75);
    expect(profile(0, 600).levelProgress, 0);
    expect(profile(-10, 600).levelProgress, 0);
    expect(profile(700, 600).levelProgress, 1);
    expect(profile(100, 0).levelProgress, 1);
    expect(profile(450, 600).levelTitle, 'Исследователь');
  });

  testWidgets('Maximum level does not promise a sixth level', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LevelProgressCard(
              profile: UserProfile(
                id: 'max',
                name: 'Тест',
                level: 5,
                xp: 1000,
                xpToNextLevel: 1000,
                totalPayments: 0,
                avatarEmoji: '',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Вы достигли высшего уровня'), findsOneWidget);
    expect(find.textContaining('До уровня 6'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _FailingProfileService extends MockGameService {
  @override
  Future<UserProfile> getProfile() => Future.error(StateError('Unavailable'));
}
