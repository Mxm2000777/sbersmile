import 'package:go_router/go_router.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/home/home_screen.dart';
import '../../features/activity/activity_screen.dart';
import '../../features/rating/rating_screen.dart';
import '../../features/rewards/rewards_screen.dart';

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
