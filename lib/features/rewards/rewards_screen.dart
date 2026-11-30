import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Награды',
            style: TextStyle(color: AppColors.textPrimary)),
      ),
      body: const Center(
        child: Text('Rewards — coming soon',
            style: TextStyle(color: AppColors.textSecondary)),
      ),
    );
  }
}
