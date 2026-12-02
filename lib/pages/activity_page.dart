import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../widgets/achievements_catalog.dart';
import '../widgets/activity_challenges.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key, this.showAvailable = false});

  final bool showAvailable;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  late int _tab = widget.showAvailable ? 1 : 0;
  late int _challengeFilter = widget.showAvailable ? 1 : 0;

  void _availableActivities() => setState(() {
    _tab = 1;
    _challengeFilter = 1;
  });

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _tab == 0
                          ? 'Активность'
                          : [
                              'Активные',
                              'Доступные',
                              'Завершённые',
                            ][_challengeFilter],
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_tab == 0)
                    TextButton(
                      onPressed: () => setState(() => _tab = 1),
                      child: const Text('Челленджи'),
                    ),
                  if (_tab == 1)
                    IconButton(
                      tooltip: 'Достижения',
                      onPressed: () => setState(() => _tab = 0),
                      icon: const Icon(Icons.workspace_premium_outlined),
                    ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  AchievementsCatalog(
                    onAvailableActivities: _availableActivities,
                    visible: _tab == 0,
                  ),
                  ActivityChallenges(
                    filter: _challengeFilter,
                    onFilterChanged: (value) =>
                        setState(() => _challengeFilter = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
