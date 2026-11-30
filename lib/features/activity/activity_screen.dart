import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Активность',
            style: TextStyle(color: AppColors.textPrimary)),
      ),
      body: const Center(
        child: Text('Activity — coming soon',
            style: TextStyle(color: AppColors.textSecondary)),
      ),
    );
  }
}
