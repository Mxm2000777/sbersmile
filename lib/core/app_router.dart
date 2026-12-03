import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/app_shell.dart';
import '../pages/home_page.dart';
import '../pages/account_page.dart';
import '../pages/account_form_page.dart';
import '../pages/assistant_page.dart';
import '../pages/level_page.dart';
import '../pages/level_up_page.dart';
import '../pages/payment_result_page.dart';
import '../pages/streak_page.dart';
import '../pages/streak_checkpoint_page.dart';
import '../pages/activity_page.dart';
import '../pages/rating_page.dart';
import '../pages/rewards_page.dart';
import '../pages/reward_detail_page.dart';
import '../pages/achievement_detail_page.dart';
import '../pages/achievement_claim_page.dart';
import '../pages/challenge_detail_page.dart';
import '../pages/challenge_complete_page.dart';
import '../pages/stores_map_page.dart';
import '../pages/smile_payment_page.dart';
import 'models.dart';

final appRouter = GoRouter(
  debugLogDiagnostics: false,
  initialLocation: Routes.home,
  routes: [
    GoRoute(
      path: Routes.paymentResult,
      redirect: (context, state) =>
          state.extra is PaymentResult ? null : Routes.home,
      builder: (context, state) =>
          PaymentResultPage(result: state.extra as PaymentResult),
    ),
    GoRoute(
      path: Routes.assistant,
      builder: (context, state) => const AssistantPage(),
    ),
    GoRoute(path: Routes.splash, redirect: (context, state) => Routes.home),
    GoRoute(
      path: Routes.storesMap,
      builder: (context, state) => const StoresMapPage(),
    ),
    GoRoute(
      path: Routes.accountEdit,
      builder: (context, state) => const AccountFormPage(),
    ),
    GoRoute(
      path: Routes.streakClaimReward,
      redirect: (context, state) =>
          state.extra is StreakRewardResult ? null : Routes.streakDetails,
      builder: (context, state) =>
          StreakCheckpointPage(result: state.extra as StreakRewardResult),
    ),
    GoRoute(
      path: Routes.levelUp,
      redirect: (context, state) =>
          state.extra is LevelUpResult ? null : Routes.levelDetails,
      builder: (context, state) =>
          LevelUpPage(result: state.extra as LevelUpResult),
    ),
    GoRoute(
      path: '/achievements/:id/claim',
      redirect: (context, state) =>
          state.extra is Achievement && (state.extra as Achievement).claimed
          ? null
          : Routes.achievement(state.pathParameters['id']!),
      pageBuilder: (context, state) {
        final a = state.extra as Achievement;
        return MaterialPage(child: AchievementClaimPage(achievement: a));
      },
    ),
    // Open above both the full-screen celebration and regular shell pages.
    GoRoute(
      path: '/rewards/:id/promocode',
      builder: (context, state) => AppShell(
        child: RewardDetailPage(
          id: state.pathParameters['id']!,
          showPromocode: true,
        ),
      ),
    ),
    GoRoute(
      path: '/rewards/:id',
      builder: (context, state) =>
          AppShell(child: RewardDetailPage(id: state.pathParameters['id']!)),
    ),
    // Challenge detail — outside shell
    GoRoute(
      path: '/challenges/:id',
      pageBuilder: (context, state) {
        final c = state.extra as Challenge;
        return MaterialPage(
          child: AppShell(child: ChallengeDetailPage(challenge: c)),
        );
      },
    ),
    GoRoute(
      path: '/challenges/:id/complete',
      pageBuilder: (context, state) {
        final c = state.extra as Challenge;
        return MaterialPage(child: ChallengeCompletePage(challenge: c));
      },
    ),
    ShellRoute(
      // The account page shows the tab bar only after sign-in.
      builder: (context, state, child) => AppShell(
        showNavigation: state.topRoute?.path != Routes.account,
        child: child,
      ),
      routes: [
        GoRoute(
          path: Routes.home,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: HomePage()),
        ),
        GoRoute(
          path: Routes.account,
          builder: (context, state) => const AccountPage(),
        ),
        GoRoute(
          path: Routes.smilePayment,
          builder: (context, state) => const SmilePaymentPage(),
        ),
        GoRoute(
          path: Routes.levelDetails,
          builder: (context, state) => const LevelPage(),
        ),
        GoRoute(
          path: Routes.streakDetails,
          builder: (context, state) => const StreakPage(),
        ),
        GoRoute(
          path: Routes.activity,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ActivityPage()),
        ),
        GoRoute(
          path: Routes.activityChallenges,
          pageBuilder: (context, state) => NoTransitionPage(
            key: state.pageKey,
            child: const ActivityPage(showAvailable: true),
          ),
        ),
        GoRoute(
          path: '/achievements/:id',
          builder: (context, state) =>
              AchievementDetailPage(id: state.pathParameters['id']!),
        ),
        GoRoute(
          path: Routes.rating,
          pageBuilder: (context, state) => NoTransitionPage(
            key: state.pageKey,
            child: RatingPage(fromAccount: state.extra == true),
          ),
        ),
        GoRoute(
          path: Routes.rewards,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: RewardsPage()),
        ),
      ],
    ),
  ],
);

abstract final class Routes {
  static const splash = '/splash';
  static const home = '/home';
  static const storesMap = '/stores-map';
  static const smilePayment = '/home/smile-payment';
  static const account = '/account';
  static const accountEdit = '/account/edit';
  static const assistant = '/assistant';
  static const paymentResult = '/payment-result';
  static const rating = '/rating';
  static const activity = '/activity';
  static const activityAchievements = '/activity/achievements';
  static const activityChallenges = '/activity/challenges';
  static const levelDetails = '/level-details';
  static const levelUp = '/level-details/level-up';
  static const streakDetails = '/streak-details';
  static const streakClaimReward = '/streak-details/claim-reward';
  static const rewards = '/rewards';

  static String achievement(String id) => '/achievements/$id';
  static String achievementClaim(String id) => '/achievements/$id/claim';
  static String challenge(String id) => '/challenges/$id';
  static String challengeComplete(String id) => '/challenges/$id/complete';
  static String reward(String id) => '/rewards/$id';
  static String rewardPromocode(String id) => '/rewards/$id/promocode';
}
