import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/home/home_screen.dart';
import '../../features/activity/activity_screen.dart';
import '../../features/rating/rating_screen.dart';
import '../../features/rewards/rewards_screen.dart';
import '../../features/achievements/achievement_detail_screen.dart';
import '../../features/achievements/achievement_claim_screen.dart';
import '../../features/challenges/challenge_detail_screen.dart';
import '../../features/challenges/challenge_complete_screen.dart';
import '../../core/data/models.dart';

part 'routes.dart';

final appRouter = GoRouter(
  debugLogDiagnostics: false,
  initialLocation: Routes.splash,
  routes: [
    GoRoute(
      path: Routes.splash,
      pageBuilder: (context, state) => const NoTransitionPage(
        child: SplashScreen(),
      ),
    ),
    // Achievement detail — outside shell (full-screen push)
    GoRoute(
      path: '/achievements/:id',
      pageBuilder: (context, state) {
        final a = state.extra as Achievement;
        return MaterialPage(child: AchievementDetailScreen(achievement: a));
      },
    ),
    GoRoute(
      path: '/achievements/:id/claim',
      pageBuilder: (context, state) {
        final a = state.extra as Achievement;
        return MaterialPage(
            child: AchievementClaimScreen(achievement: a));
      },
    ),
    // Challenge detail — outside shell
    GoRoute(
      path: '/challenges/:id',
      pageBuilder: (context, state) {
        final c = state.extra as Challenge;
        return MaterialPage(
            child: ChallengeDetailScreen(challenge: c));
      },
    ),
    GoRoute(
      path: '/challenges/:id/complete',
      pageBuilder: (context, state) {
        final c = state.extra as Challenge;
        return MaterialPage(
            child: ChallengeCompleteScreen(challenge: c));
      },
    ),
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: Routes.home,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomeScreen(),
          ),
        ),
        GoRoute(
          path: Routes.activity,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ActivityScreen(),
          ),
        ),
        GoRoute(
          path: Routes.rating,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: RatingScreen(),
          ),
        ),
        GoRoute(
          path: Routes.rewards,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: RewardsScreen(),
          ),
        ),
      ],
    ),
  ],
);
