import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/data/models.dart';
import '../../core/router/app_router.dart';

class ChallengeDetailScreen extends StatelessWidget {
  final Challenge challenge;
  const ChallengeDetailScreen({super.key, required this.challenge});

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    final progressPct = (c.progress * 100).round();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Челлендж',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 17),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            Text(c.emoji, style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 20),
            Text(
              c.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              c.description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                _Stat(
                    label: 'Прогресс',
                    value: '$progressPct%',
                    icon: Icons.trending_up_rounded),
                const SizedBox(width: 12),
                _Stat(
                    label: 'Осталось',
                    value: '${c.daysLeft} дн.',
                    icon: Icons.timer_outlined),
                const SizedBox(width: 12),
                _Stat(
                    label: 'Награда',
                    value: '+${c.xpReward} XP',
                    icon: Icons.bolt_rounded,
                    valueColor: AppColors.accentGreenBright),
              ],
            ),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: c.progress,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation(
                  c.completed
                      ? AppColors.accentGreen
                      : AppColors.accentGreenBright,
                ),
                minHeight: 12,
              ),
            ),
            const Spacer(),
            if (c.completed)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go(
                      Routes.challengeComplete(c.id),
                      extra: c),
                  child: const Text('Получить награду'),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: null,
                  child: const Text('В процессе...'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color valueColor;

  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
