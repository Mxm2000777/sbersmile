import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/models.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/achievement_claim_page.dart';
import 'package:hti8/pages/smile_payment_page.dart';

void main() {
  testWidgets('Activity celebrates an already awarded achievement once', (
    tester,
  ) async {
    final original = GameService.instance;
    final service = _AlreadyAwardedAchievement();
    GameService.instance = service;
    addTearDown(() => GameService.instance = original);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.activityChallenges);
    await tester.pumpAndSettle();
    expect(find.byType(AchievementClaimPage), findsNothing);
    expect(service.seenCount, 0);

    await tester.tap(find.byTooltip('Достижения'));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementClaimPage), findsOneWidget);
    expect(find.text('Новое достижение'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(service.seenCount, 0);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();
    expect(service.seenCount, 1);
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator).first)
        .onRefresh();
    await tester.pumpAndSettle();
    expect(find.byType(AchievementClaimPage), findsNothing);
    expect(service.seenCount, 1);
  });

  testWidgets(
    'Achievement progress, claim, reward and empty-state navigation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = MockGameService();
      GameService.instance = service;
      await tester.pumpWidget(const SberSmileApp());
      appRouter.go(Routes.activity);
      await tester.pumpAndSettle();
      expect(find.text('Первая улыбка'), findsOneWidget);
      await tester.tap(find.text('В процессе'));
      await tester.pumpAndSettle();
      expect(find.text('Первая улыбка'), findsNothing);
      await tester.tap(find.text('Десять улыбок'));
      await tester.pumpAndSettle();
      expect(find.text('7 из 10'), findsOneWidget);
      expect(find.text('Забрать награду'), findsNothing);
      await tester.runAsync(() async {
        await expectLater(
          service.claimAchievement('ten-payments'),
          throwsStateError,
        );
        await service.collectPaymentXp();
      });
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Десять улыбок'));
      await tester.pumpAndSettle();
      expect(find.text('10 из 10'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Забрать награду'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Забрать награду'));
      await tester.pumpAndSettle();
      expect(find.byType(AchievementClaimPage), findsOneWidget);
      expect(find.text('Новое достижение'), findsOneWidget);
      expect(find.text('+100 XP и 30 дней музыки'), findsOneWidget);
      await tester.runAsync(() async {
        expect((await service.getProfile()).xp, 700);
        expect(await service.claimAchievement('ten-payments'), isNull);
        expect((await service.getProfile()).xp, 700);
        expect(
          (await service.getRewards()).where(
            (r) => r.id == 'achievement-ten-payments',
          ),
          hasLength(1),
        );
      });
      await tester.tap(find.text('Посмотреть награду'));
      await tester.pumpAndSettle();
      expect(find.text('SMILE-MUSIC-DEMO'), findsOneWidget);
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^Получено \d')), findsOneWidget);
      expect(find.text('Забрать награду'), findsNothing);
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Десять улыбок'), findsNothing);
      await tester.tap(find.text('Полученные'));
      await tester.pumpAndSettle();
      expect(find.text('Десять улыбок'), findsOneWidget);

      appRouter.go(Routes.home);
      await tester.pumpAndSettle();
      GameService.instance = _NoReceivedAchievements();
      appRouter.go(Routes.activity);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Полученные'));
      await tester.pumpAndSettle();
      expect(find.text('Пока нет полученных достижений'), findsOneWidget);
      await tester.ensureVisible(find.text('Оплатить'));
      await tester.tap(find.text('Оплатить'));
      await tester.pumpAndSettle();
      expect(find.byType(SmilePaymentPage), findsOneWidget);
      await tester.tap(find.byTooltip('Назад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Челленджи'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Доступные'));
      await tester.pumpAndSettle();
      expect(find.text('Улыбка на все случаи'), findsNWidgets(2));
      expect(find.text('Неделя улыбок'), findsNothing);
      final available = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Доступные'),
      );
      expect(available.selected, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}

class _AlreadyAwardedAchievement extends MockGameService {
  int seenCount = 0;

  Achievement get entry => Achievement(
    id: 'first-smile',
    title: 'Первая улыбка',
    description: 'Первая оплата улыбкой',
    emoji: '🏅',
    current: 1,
    unlocked: true,
    progress: 1,
    xpReward: 50,
    claimedAt: DateTime(2026, 12, 3),
    celebrationPending: seenCount == 0,
  );

  @override
  Future<List<Achievement>> getAchievements() async => [entry];

  @override
  Future<Achievement?> claimAchievement(String id) async {
    if (id != entry.id) return null;
    seenCount++;
    return entry;
  }
}

class _NoReceivedAchievements extends MockGameService {
  @override
  Future<List<Achievement>> getAchievements() async =>
      (await super.getAchievements()).where((a) => !a.claimed).toList();
}
