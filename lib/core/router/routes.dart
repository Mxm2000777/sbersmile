part of 'app_router.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const home = '/home';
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
