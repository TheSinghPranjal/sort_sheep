/// Frames of a sheep sheet, in the order `tool/art/sheep_art.py` draws them.
enum SheepPose {
  idle,
  blink,
  lookLeft,
  lookRight,
  happy,
  surprised,
  selected,
  hopStart,
  midAir,
  landing,
  bouncing,
  sleeping,
  celebrating,
}

/// What an undisturbed sheep does. A pure function of time and sheep, so a whole
/// flock shares one clock and still looks alive.
SheepPose idlePose(double seconds, int seed, {double sinceTouch = 0}) {
  if (sinceTouch > 18 + seed % 5 && seed % 3 == 0) return SheepPose.sleeping;
  final cycle = 5.0 + (seed * 37 % 23) / 10;
  final at = (seconds + seed * 1.7) % cycle;
  final turn = ((seconds + seed * 1.7) ~/ cycle + seed) % 4;
  if (at < .13 || (at > 2.6 && at < 2.73)) return SheepPose.blink;
  if (at > 3.4 && at < 4.5) {
    if (turn == 0) return SheepPose.lookLeft;
    if (turn == 2) return SheepPose.lookRight;
  }
  return SheepPose.idle;
}
