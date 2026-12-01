import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/models.dart';
import 'package:hti8/main.dart';
import 'package:hti8/pages/level_page.dart';
import 'package:hti8/pages/level_up_page.dart';
import 'package:hti8/pages/streak_page.dart';
import 'package:hti8/pages/streak_checkpoint_page.dart';
import 'package:hti8/widgets/home_level_card.dart';
import 'package:hti8/widgets/home_streak_card.dart';

void main() {
  setUp(() => GameService.instance = MockGameService());

  test('Recent payment XP and reward are collected only once', () async {
    final service = GameService.instance;
    final before = await service.getProfile();
    final results = await Future.wait([
      service.collectPaymentXp(),
      service.collectPaymentXp(),
    ]);
    expect(results.whereType<LevelUpResult>(), hasLength(1));
    final result = results.whereType<LevelUpResult>().single;
    expect(result.xpGained, 150);
    final after = await service.getProfile();
    expect(after.xp, before.xp + 150);
    expect(after.level, 4);
    expect(after.xpToNextLevel, 1000);
    expect(after.pendingPaymentXp, 0);
    expect(after.totalPayments, before.totalPayments + 3);
    expect(
      (await service.getRewards()).where(
        (r) => r.id == result.reward.id && r.claimed,
      ),
      hasLength(1),
    );
    expect(await service.collectPaymentXp(), isNull);
    final claims = await Future.wait([
      service.claimStreakReward(),
      service.claimStreakReward(),
    ]);
    expect(claims.whereType<StreakRewardResult>(), hasLength(1));
    expect((await service.getProfile()).xp, 700);
    expect((await service.getStreak()).rewardAvailable, isFalse);
    expect(
      (await service.getRewards()).where(
        (r) => r.id == 'rw-streak-5' && r.claimed,
      ),
      hasLength(1),
    );

    final reverseOrder = MockGameService();
    await reverseOrder.claimStreakReward();
    expect((await reverseOrder.getProfile()).xp, 550);
    final levelUp = await reverseOrder.collectPaymentXp();
    expect(levelUp!.profile.level, 4);
    expect(levelUp.profile.xp, 700);
  });

  testWidgets('Level and streak rewards refresh the home page', (tester) async {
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
    await tester.ensureVisible(find.textContaining('Учесть последние оплаты'));
    await tester.tap(find.textContaining('Учесть последние оплаты'));
    await tester.pumpAndSettle();

    expect(find.byType(LevelUpPage), findsOneWidget);
    expect(find.text('Уровень 4 · Знаток'), findsOneWidget);
    expect(find.textContaining('+150 XP за последние оплаты'), findsOneWidget);
    expect(find.text('Главная'), findsNothing);
    await tester.tap(find.text('Посмотреть награду'));
    await tester.pumpAndSettle();
    expect(find.text('Самокат'), findsOneWidget);
    expect(
      find.textContaining('реальный промокод пока недоступен'),
      findsOneWidget,
    );
    await tester.tap(find.text('Понятно'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();
    expect(find.byType(LevelPage), findsOneWidget);
    expect(find.textContaining('Учесть последние оплаты'), findsNothing);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final card = tester.widget<HomeLevelCard>(find.byType(HomeLevelCard));
    expect(card.profile.level, 4);
    expect(card.profile.xp, 600);
    await tester.scrollUntilVisible(
      find.text('−300 ₽ на доставку продуктов'),
      200,
    );
    expect(find.text('−300 ₽ на доставку продуктов'), findsOneWidget);
    await tester.ensureVisible(find.byType(HomeStreakCard));
    await tester.tap(find.byType(HomeStreakCard));
    await tester.pumpAndSettle();
    expect(find.byType(StreakPage), findsOneWidget);
    expect(find.text('Цель 5 дней достигнута'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Предыдущий месяц'));
    await tester.tap(find.byTooltip('Предыдущий месяц'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Следующий месяц',
            ),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byTooltip('Следующий месяц'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Следующий месяц',
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(find.text('Получить награду'));
    await tester.tap(find.text('Получить награду'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byType(StreakCheckpointPage), findsOneWidget);
    expect(find.text('5 дней подряд!'), findsOneWidget);
    await tester.tap(find.text('Посмотреть награду'));
    await tester.pumpAndSettle();
    expect(find.text('Кофе Хауз'), findsOneWidget);
    await tester.tap(find.text('Понятно'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();
    expect(find.text('Получить награду'), findsNothing);
    expect(find.text('Награда за 5 дней получена'), findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(
      tester.widget<HomeLevelCard>(find.byType(HomeLevelCard)).profile.xp,
      700,
    );
    await tester.scrollUntilVisible(
      find.text('Кофе в подарок при заказе от 300 ₽'),
      200,
    );
    expect(find.text('Кофе в подарок при заказе от 300 ₽'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Failed XP collection can be retried', (tester) async {
    GameService.instance = _FailOnceService();
    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.levelDetails);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('Учесть последние оплаты'));
    await tester.tap(find.textContaining('Учесть последние оплаты'));
    await tester.pumpAndSettle();
    expect(
      find.text('Не удалось учесть оплаты. Попробуйте ещё раз.'),
      findsOneWidget,
    );
    expect((await tester.runAsync(GameService.instance.getProfile))!.level, 3);
    await tester.tap(find.textContaining('Учесть последние оплаты'));
    await tester.pumpAndSettle();
    expect(find.byType(LevelUpPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    GameService.instance = _FailOnceService();
    appRouter.go(Routes.streakDetails);
    await tester.pumpAndSettle();
    expect(find.text('Не удалось загрузить серию'), findsOneWidget);
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Получить награду'));
    await tester.tap(find.text('Получить награду'));
    await tester.pumpAndSettle();
    expect(
      find.text('Не удалось получить награду. Попробуйте ещё раз.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Получить награду'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byType(StreakCheckpointPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FailOnceService extends MockGameService {
  bool _failed = false;
  bool _streakLoadFailed = false;
  bool _streakClaimFailed = false;

  @override
  Future<StreakData> getStreak() async {
    if (!_streakLoadFailed) {
      _streakLoadFailed = true;
      throw StateError('Unavailable');
    }
    return super.getStreak();
  }

  @override
  Future<StreakRewardResult?> claimStreakReward() async {
    if (!_streakClaimFailed) {
      _streakClaimFailed = true;
      throw StateError('Unavailable');
    }
    return super.claimStreakReward();
  }

  @override
  Future<LevelUpResult?> collectPaymentXp() async {
    if (!_failed) {
      _failed = true;
      throw StateError('Unavailable');
    }
    return super.collectPaymentXp();
  }
}
