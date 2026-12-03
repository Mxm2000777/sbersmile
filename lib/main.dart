import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'core/game_notifications.dart';
import 'core/game_service.dart';
import 'core/go_game.dart';
import 'core/http_game_service.dart';
import 'pages/go_sign_in_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GameNotifications.install();
  const app = SberSmileApp();
  runApp(
    kReleaseMode || goApiBaseUrl.isNotEmpty
        ? const GoSignInPage(app: app)
        : app,
  );
}

class SberSmileApp extends StatefulWidget {
  const SberSmileApp({super.key});

  @override
  State<SberSmileApp> createState() => _SberSmileAppState();
}

class _SberSmileAppState extends State<SberSmileApp> {
  AppLifecycleListener? _notificationLifecycle;
  Timer? _paymentTimer;
  bool _checkingPayment = false;
  String? _pendingSeenId;

  @override
  void initState() {
    super.initState();
    if (GameNotifications.instance != null ||
        GameService.instance is HttpGameService) {
      _notificationLifecycle = AppLifecycleListener(
        onResume: () {
          GameNotifications.refresh();
          _startPaymentPolling();
        },
        onStateChange: (state) {
          if (state != AppLifecycleState.resumed) _paymentTimer?.cancel();
        },
      );
      GameNotifications.refresh();
    }
    if (GameService.instance is HttpGameService) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startPaymentPolling();
      });
    }
  }

  void _startPaymentPolling() {
    _paymentTimer?.cancel();
    if (GameService.instance case final HttpGameService service) {
      unawaited(_checkPayment(service));
      _paymentTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        unawaited(_checkPayment(service));
      });
    }
  }

  Future<void> _checkPayment(HttpGameService service) async {
    bool canPresent() =>
        mounted &&
        identical(GameService.instance, service) &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

    if (_checkingPayment || !canPresent()) return;
    _checkingPayment = true;
    try {
      if (_pendingSeenId case final id?) {
        await service.markPaymentResultSeen(id);
        _pendingSeenId = null;
      }
      if (!canPresent()) return;
      final result = await service.getNextPaymentResult();
      if (!canPresent() || result == null) return;
      final showRewards = await appRouter.push<bool>(
        Routes.paymentResult,
        extra: result,
      );
      if (!mounted || !identical(GameService.instance, service)) return;
      _pendingSeenId = result.id;
      if (showRewards == true && canPresent()) {
        unawaited(appRouter.push<void>(Routes.rewards));
      }
      await service.markPaymentResultSeen(result.id);
      _pendingSeenId = null;
    } on GameApiException {
      // The next check retries a failed request without reopening a seen page.
    } finally {
      _checkingPayment = false;
    }
  }

  @override
  void dispose() {
    _paymentTimer?.cancel();
    _notificationLifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Сберсмайл',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}
