import 'models.dart';
import 'mock_game_service.dart';

// Abstract contract — implement with a real HTTP/gRPC client when backend is ready.
// Swap the instance in main.dart: GameService.instance = BackendGameService();
abstract class GameService {
  static GameService instance = MockGameService(
    isNewUser: const bool.fromEnvironment('DEMO_NEW_USER'),
    withDemoAccount: true,
  );

  Future<UserProfile> getProfile();
  Future<AccountData?> getAccount();
  Future<AccountOverview> getAccountOverview();
  Future<AccountData> saveAccount({
    required String name,
    required String email,
  });
  Future<AccountData> updateAccountPreferences({
    bool? notificationsEnabled,
    bool? profileVisible,
  });
  // Collect XP for the confirmed payment once. The mock supplies a demo payment.
  Future<void> collectAccountPaymentXp();
  Future<LevelUpResult?> collectPaymentXp();
  Future<StreakData> getStreak();
  Future<List<Achievement>> getAchievements();
  Future<List<Challenge>> getChallenges();
  Future<List<Reward>> getRewards();
  Future<Reward?> getReward(String id);
  Future<Leaderboard> getLeaderboard();
  Future<StreakRewardResult?> claimStreakReward();
  Future<Achievement?> claimAchievement(String id);
  Future<void> completeChallenge(String id);
  Future<void> joinChallenge(String id);
  // Repeat requests for a claimed reward return its existing code.
  Future<String> claimRewardPromocode(String id);
}
