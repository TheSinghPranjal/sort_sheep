import 'dart:ui';

/// Where things sit inside a pen for [capacity] sheep, in the pixels of the pen
/// artwork. Taller pens are longer in the middle; tops and floors are the same.
class PenGeometry {
  const PenGeometry(this.capacity);

  final int capacity;

  static const width = 440.0;
  static const _sheepWidth = 326.0;
  static const _sheepHeight = 290.0;
  static const _slotPitch = 190.0;

  /// Free space the layout keeps above a pen for the raised sheep.
  static const headroom = 100.0;

  double get _extra => _slotPitch * (capacity - 4);
  double get height => 980 + _extra;
  double get aspectRatio => width / height;

  Rect get gate => Rect.fromLTWH(80, 824 + _extra, 280, 146);
  Rect get badge => Rect.fromLTWH(172, 852 + _extra, 96, 96);
  Rect get arch => const Rect.fromLTWH(0, 0, width, 220);

  /// Box of the sheep in [slot], 0 being the lowest.
  Rect slot(int slot) => Rect.fromLTWH(
    (width - _sheepWidth) / 2,
    916 + _extra - _sheepHeight - slot * _slotPitch,
    _sheepWidth,
    _sheepHeight,
  );

  /// Where a chosen sheep waits: lifted right out of the top of the hedge,
  /// whichever slot it came from.
  Rect get raised => const Rect.fromLTWH(
    (width - _sheepWidth) / 2,
    -headroom - 50,
    _sheepWidth,
    _sheepHeight,
  );

  /// Converts artwork pixels to a pen drawn [penWidth] wide.
  static Rect scale(Rect rect, double penWidth) {
    final k = penWidth / width;
    return Rect.fromLTWH(
      rect.left * k,
      rect.top * k,
      rect.width * k,
      rect.height * k,
    );
  }
}
