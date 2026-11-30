import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class RatingScreen extends StatelessWidget {
  const RatingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Таблица лидеров',
            style: TextStyle(color: AppColors.textPrimary)),
      ),
      body: const Center(
        child: Text('Rating — coming soon',
            style: TextStyle(color: AppColors.textSecondary)),
      ),
    );
  }
}
