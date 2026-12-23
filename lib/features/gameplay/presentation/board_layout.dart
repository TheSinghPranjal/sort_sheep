import 'dart:math';
import 'dart:ui';

import '../../hedges/presentation/pen_geometry.dart';

/// Where each pen goes. Pure, so it can be tested for any screen.
class BoardLayout {
  const BoardLayout._(this.pens);

  /// One rectangle per hedge, in hedge order, relative to the board.
  final List<Rect> pens;

  double get penWidth => pens.first.width;

  static const _maxPenWidth = 170.0;
  static const _gapX = .07; // of the pen width
  static const _gapY = .10;

  /// Tries every number of rows and picks the one with the largest pens,
  /// favouring fewer rows when it is close.
  static BoardLayout fit(Size board, int count, {int capacity = 4}) {
    final heightPerWidth = 1 / PenGeometry(capacity).aspectRatio;
    const headroom = PenGeometry.headroom / PenGeometry.width;
    final rowHeight = heightPerWidth + headroom + _gapY;

    var bestRows = 1;
    var width = 0.0;
    for (var rows = 1; rows <= count; rows++) {
      final columns = (count / rows).ceil();
      final fit = min(
        board.width / (columns * (1 + _gapX)),
        board.height / (rows * rowHeight),
      );
      // Another row has to be worth it: short hops read better side by side.
      if (fit > width * 1.12) {
        width = fit;
        bestRows = rows;
      }
    }
    width = min(width, _maxPenWidth);

    final pens = <Rect>[];
    // Spread spare height between rows, but not so far that rows drift apart.
    final rowPitch = min(board.height / bestRows, width * rowHeight * 1.18);
    final top = (board.height - rowPitch * bestRows) / 2;
    var left = count;
    for (var row = 0; row < bestRows; row++) {
      final inRow = (left / (bestRows - row)).ceil();
      left -= inRow;
      final pitch = min(board.width / inRow, width * 1.3);
      final x0 = (board.width - pitch * inRow) / 2 + (pitch - width) / 2;
      final slack = rowPitch - width * (heightPerWidth + headroom);
      final y = top + row * rowPitch + width * headroom + slack / 2;
      for (var i = 0; i < inRow; i++) {
        pens.add(
          Rect.fromLTWH(x0 + i * pitch, y, width, width * heightPerWidth),
        );
      }
    }
    return BoardLayout._(pens);
  }
}
