import 'package:material_ui/material_ui.dart';

import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'core/game_service.dart';
import 'core/http_game_service.dart';

void main() {
  const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  if (apiBaseUrl.isNotEmpty) {
    GameService.instance = HttpGameService(baseUrl: Uri.parse(apiBaseUrl));
  }
  runApp(const SberSmileApp());
}

class SberSmileApp extends StatelessWidget {
  const SberSmileApp({super.key});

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
