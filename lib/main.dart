import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'core/game_notifications.dart';
import 'core/go_game.dart';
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

  @override
  void initState() {
    super.initState();
    if (GameNotifications.instance != null) {
      _notificationLifecycle = AppLifecycleListener(
        onResume: GameNotifications.refresh,
      );
      GameNotifications.refresh();
    }
  }

  @override
  void dispose() {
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
