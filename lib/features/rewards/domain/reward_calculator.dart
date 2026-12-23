import 'dart:math';

import '../../levels/domain/level_config.dart';

class LevelReward {
  const LevelReward({
    required this.stars,
    required this.coins,
    required this.earnedBell,
  });

  final int stars;
  final int coins;

  /// Beat the optional move limit for the first time.
  final bool earnedBell;
}

/// Generous by design: every finish earns at least one star.
class RewardCalculator {
  const RewardCalculator();

  static const bellBonus = 20;

  /// Shy sheep cost a few moves of peeking, so mystery levels allow more.
  int starsFor(int moves, LevelConfig level) {
    final par = level.par * (level.isMystery ? 1.25 : 1);
    if (moves <= (par * 1.25).ceil() + 2) return 3;
    if (moves <= (par * 1.75).ceil() + 3) return 2;
    return 1;
  }

  LevelReward rewardFor(
    LevelConfig level,
    int moves, {
    int previousStars = 0,
    bool hadBell = false,
  }) {
    final stars = starsFor(moves, level);
    final limit = level.optionalMoveLimit;
    final bell = limit != null && moves <= limit && !hadBell;
    final base = previousStars == 0 ? 10 : 2;
    return LevelReward(
      stars: stars,
      coins:
          base +
          5 * max<int>(0, stars - previousStars) +
          (bell ? bellBonus : 0),
      earnedBell: bell,
    );
  }
}
