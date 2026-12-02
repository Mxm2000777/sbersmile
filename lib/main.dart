import 'package:material_ui/material_ui.dart';

import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'core/firebase_game.dart';
import 'core/game_notifications.dart';
import 'core/game_service.dart';
import 'core/http_game_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (gameApiBaseUrl.isNotEmpty) {
    final session = usesFirebaseGame ? FirebaseGuestSession() : null;
    GameService.instance = HttpGameService(
      baseUrl: Uri.parse(gameApiBaseUrl),
      accessToken: session?.token,
    );
  }
  GameNotifications.install();
  runApp(const SberSmileApp());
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
      title: 'СберУлыбка',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}
