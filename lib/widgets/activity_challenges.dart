import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/game_service.dart';
import '../core/models.dart';

class ActivityChallenges extends StatefulWidget {
  final int filter;
  final ValueChanged<int> onFilterChanged;

  const ActivityChallenges({
    super.key,
    required this.filter,
    required this.onFilterChanged,
  });

  @override
  State<ActivityChallenges> createState() => _ActivityChallengesState();
}

class _ActivityChallengesState extends State<ActivityChallenges> {
  late Future<List<Challenge>> _future = GameService.instance.getChallenges();

  Future<void> _refresh() async {
    final future = GameService.instance.getChallenges();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      /* FutureBuilder displays the error. */
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < 3; i++)
              ChoiceChip(
                label: Text(['Активные', 'Доступные', 'Завершённые'][i]),
                selected: widget.filter == i,
                showCheckmark: false,
                onSelected: (_) => widget.onFilterChanged(i),
              ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Challenge>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: _refresh,
                  child: const Text('Не удалось загрузить. Повторить'),
                ),
              );
            }
            final items = snapshot.requireData
                .where(
                  (c) => switch (widget.filter) {
                    0 => !c.completed && c.progress > 0,
                    1 => !c.completed && c.progress == 0,
                    _ => c.completed,
                  },
                )
                .toList();
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Здесь пока нет челленджей',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final c in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ChallengeCard(c: c),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}

class _ChallengeCard extends StatelessWidget {
  final Challenge c;
  const _ChallengeCard({required this.c});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(Routes.challenge(c.id), extra: c),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: c.completed
                ? AppColors.accentGreenMuted
                : HomeColors.cardMuted,
            width: c.completed ? 1.5 : 1,
          ),
          boxShadow: [
            if (c.completed)
              BoxShadow(
                color: AppColors.accentGreen.withValues(alpha: 0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: HomeColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(c.emoji, style: const TextStyle(fontSize: 28)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.title,
                    style: const TextStyle(
                      color: HomeColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.description,
                    style: const TextStyle(
                      color: HomeColors.textSecondary,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Stack(
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: HomeColors.background,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: c.progress,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: c.completed
                                  ? [
                                      AppColors.accentGreen,
                                      AppColors.accentGreenBright,
                                    ]
                                  : [
                                      AppColors.accentGreenBright,
                                      const Color(0xFF5AE87A),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+${c.xpReward} XP',
                  style: const TextStyle(
                    color: AppColors.accentGreenBright,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (c.completed)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.accentGreen.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.accentGreen,
                      size: 14,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: HomeColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${c.daysLeft}д',
                      style: const TextStyle(
                        color: HomeColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
