import 'package:material_ui/material_ui.dart';

import 'core/app_router.dart';
import 'core/app_theme.dart';

void main() {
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
