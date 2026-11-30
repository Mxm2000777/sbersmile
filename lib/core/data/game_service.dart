import 'models.dart';
import 'mock_game_service.dart';

// Abstract contract — implement with a real HTTP/gRPC client when backend is ready.
// Swap the instance in main.dart: GameService.instance = BackendGameService();
abstract class GameService {
  static GameService instance = MockGameService();

  Future<UserProfile> getProfile();
  Future<StreakData> getStreak();
  Future<List<Achievement>> getAchievements();
  Future<List<Challenge>> getChallenges();
  Future<List<Reward>> getRewards();
  Future<List<LeaderboardEntry>> getLeaderboard();
  Future<void> claimStreakReward();
  Future<void> claimAchievement(String id);
  Future<void> completeChallenge(String id);
  Future<String> claimRewardPromocode(String id);
}
