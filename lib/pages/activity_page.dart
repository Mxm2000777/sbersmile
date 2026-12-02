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
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Text(
                'Активность',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8EBEF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < 2; i++)
                    Expanded(
                      child: Semantics(
                        selected: _tab == i,
                        child: TextButton(
                          onPressed: () => setState(() => _tab = i),
                          style: TextButton.styleFrom(
                            backgroundColor: _tab == i
                                ? Colors.white
                                : Colors.transparent,
                            foregroundColor: _tab == i
                                ? HomeColors.textPrimary
                                : HomeColors.textSecondary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            ['Достижения', 'Челленджи'][i],
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  AchievementsCatalog(
                    onAvailableActivities: _availableActivities,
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
