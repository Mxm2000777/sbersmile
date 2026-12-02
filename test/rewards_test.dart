import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ChoiceChip;
import 'package:hti8/core/app_router.dart';
import 'package:hti8/core/game_service.dart';
import 'package:hti8/core/mock_game_service.dart';
import 'package:hti8/core/models.dart';
import 'package:hti8/main.dart';

void main() {
  test(
    'Claiming a reward is idempotent and keeps it in received rewards',
    () async {
      final service = MockGameService();
      const id = 'rw-cinema-month';
      expect((await service.getReward(id))?.status, RewardStatus.available);
      final codes = await Future.wait([
        service.claimRewardPromocode(id),
        service.claimRewardPromocode(id),
      ]);
      expect(codes, ['SMILE-OKKO-7Q2X', 'SMILE-OKKO-7Q2X']);
      final received = (await service.getRewards())
          .where((reward) => reward.id == id)
          .single;
      expect(received.status, RewardStatus.active);
      expect(received.promocode, codes.first);
      expect((await service.getReward('rw-health'))?.status, RewardStatus.used);
      expect(
        (await service.getReward('rw-samokat-expired'))?.status,
        RewardStatus.expired,
      );
      await expectLater(
        service.claimRewardPromocode('rw-samokat-locked'),
        throwsStateError,
      );
      await expectLater(
        service.claimRewardPromocode('unknown'),
        throwsStateError,
      );
    },
  );

  testWidgets('Rewards lets a user claim, copy and reopen the same promocode', (
    tester,
  ) async {
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    _prepare(tester, MockGameService());
    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.rewards);
    await tester.pumpAndSettle();
    expect(find.text('2 награды'), findsOneWidget);
    await tester.tap(find.text('Okko'));
    await tester.pumpAndSettle();
    expect(find.text('Выгода 399 ₽'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Забрать награду').hitTestable(),
      100,
    );
    await tester.tap(find.text('Забрать награду'));
    await tester.pumpAndSettle();
    expect(find.text('SMILE-OKKO-7Q2X'), findsOneWidget);
    await tester.tap(find.text('Скопировать'));
    await tester.pumpAndSettle();
    expect(copied, 'SMILE-OKKO-7Q2X');
    expect(find.text('Промокод скопирован'), findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('1 награда'), findsOneWidget);
    await tester.tap(find.text('Полученные'));
    await tester.pumpAndSettle();
    final receivedCode = find.text('Промокод: SMILE-OKKO-7Q2X');
    await tester.scrollUntilVisible(receivedCode.hitTestable(), 100);
    await tester.tap(receivedCode);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Посмотреть промокод').hitTestable(),
      100,
    );
    await tester.tap(find.text('Посмотреть промокод'));
    await tester.pumpAndSettle();
    expect(find.text('SMILE-OKKO-7Q2X'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New users can open challenges from empty rewards', (
    tester,
  ) async {
    _prepare(tester, MockGameService(isNewUser: true));
    await tester.pumpWidget(const SberSmileApp());
    appRouter.go(Routes.rewards);
    await tester.pumpAndSettle();
    expect(find.text('Наград пока нет'), findsOneWidget);
    await tester.tap(find.text('Смотреть челленджи'));
    await tester.pumpAndSettle();
    final available = find.widgetWithText(ChoiceChip, 'Доступные');
    expect(tester.widget<ChoiceChip>(available).selected, isTrue);
    expect(tester.takeException(), isNull);
  });
}

void _prepare(WidgetTester tester, MockGameService service) {
  final original = GameService.instance;
  GameService.instance = service;
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    GameService.instance = original;
    tester.view.reset();
  });
}
