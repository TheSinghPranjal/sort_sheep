import '../../powerups/domain/power_up.dart';

/// Difficulty bands, in order.
enum LevelTier {
  tutorial('First Steps', 1),
  easy('Meadow', 6),
  medium('Flower Beds', 21),
  hard('Orchard', 41),
  expert('Rose Walk', 61),
  master('Hedge Maze', 81),
  legend('Moonlit Garden', 501),
  mythic('Secret Garden', 1001),
  immortal('Garden of Legends', 1501);

  const LevelTier(this.title, this.firstLevel);

  static LevelTier of(int level) =>
      values.lastWhere((t) => t.firstLevel <= level);

  final String title;
  final int firstLevel;
}

class LevelConfig {
  const LevelConfig({
    required this.levelId,
    required this.arrangement,
    required this.par,
    this.hedgeCapacity = 4,
    this.isMystery = false,
    this.timeLimitSeconds,
    this.optionalMoveLimit,
    this.availablePowerUps = PowerUp.values,
  });

  /// Reads one entry of `levels.json`: `[hedges, par, capacity, mystery, seconds]`,
  /// with each hedge a string of base-36 colour ids, bottom to top.
  factory LevelConfig.fromEntry(int levelId, List<dynamic> entry) {
    final par = entry[1] as int;
    return LevelConfig(
      levelId: levelId,
      arrangement: [
        for (final hedge in (entry[0] as String).split(','))
          [for (final c in hedge.split('')) int.parse(c, radix: 36)],
      ],
      par: par,
      hedgeCapacity: entry[2] as int,
      isMystery: entry[3] == 1,
      timeLimitSeconds: entry[4] == 0 ? null : entry[4] as int,
      optionalMoveLimit: levelId > 40 ? (par * 1.15).ceil() + 2 : null,
      availablePowerUps: switch (levelId) {
        <= 3 => const [PowerUp.undo],
        <= 5 => const [PowerUp.undo, PowerUp.hint],
        _ => PowerUp.values,
      },
    );
  }

  final int levelId;

  /// Colour ids, bottom to top, one list per hedge.
  final List<List<int>> arrangement;
  final int hedgeCapacity;

  /// Taps in the solution the solver found; stars are measured against it.
  final int par;

  /// Sheep below the top keep their colour secret until they are uncovered.
  final bool isMystery;
  final int? timeLimitSeconds;

  /// Golden bell challenge: finish within this many moves for bonus coins.
  final int? optionalMoveLimit;
  final List<PowerUp> availablePowerUps;

  LevelTier get tier => LevelTier.of(levelId);
  int get hedgeCount => arrangement.length;
  int get spareHedges => arrangement.where((h) => h.isEmpty).length;
  int get colorCount => arrangement.expand((h) => h).toSet().length;

  List<Object> toEntry() => [
    arrangement.map((h) => h.map((c) => c.toRadixString(36)).join()).join(','),
    par,
    hedgeCapacity,
    isMystery ? 1 : 0,
    timeLimitSeconds ?? 0,
  ];
}
