import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/wool.dart';
import 'sheep_pose.dart';

/// Overridden in `main` once the sheets are decoded.
final sheepSpritesProvider = Provider<SheepSprites>(
  (ref) => const SheepSprites.empty(),
);

/// The brighter, glossier sheep of the home screen. Overridden in `main` too.
final homeSheepSpritesProvider = Provider<SheepSprites>(
  (ref) => const SheepSprites.empty(),
);

/// The decoded sprite sheets, one per wool colour.
class SheepSprites {
  const SheepSprites(this._sheets, this._shy);
  const SheepSprites.empty() : _sheets = const {}, _shy = null;

  static const aspectRatio = 288 / 256;
  static const _columns = 4;

  final Map<Wool, ui.Image> _sheets;

  /// The same sheep hiding its colour; a single frame.
  final ui.Image? _shy;

  /// Colours with a home screen sheet.
  static const homeWools = [
    Wool.purple,
    Wool.yellow,
    Wool.cyan,
    Wool.pink,
    Wool.white,
  ];

  static Future<ui.Image> _decode(String file) async {
    final bytes = await rootBundle.load('assets/images/$file.webp');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  /// Has only the poses an idling or celebrating sheep takes.
  static Future<SheepSprites> loadHome() async {
    final sheets = await Future.wait(
      homeWools.map((w) => _decode('home/sheep/${w.name}')),
    );
    return SheepSprites(Map.fromIterables(homeWools, sheets), null);
  }

  static Future<SheepSprites> load() async {
    final (sheets, shy) = await (
      Future.wait(Wool.values.map((w) => _decode('sheep/${w.name}'))),
      _decode('sheep/shy'),
    ).wait;
    return SheepSprites(Map.fromIterables(Wool.values, sheets), shy);
  }

  void draw(ui.Canvas canvas, ui.Rect target, Wool wool, SheepPose pose) =>
      _draw(
        canvas,
        target,
        _sheets[wool],
        pose.index % _columns,
        pose.index ~/ _columns,
      );

  void drawShy(ui.Canvas canvas, ui.Rect target) =>
      _draw(canvas, target, _shy, 0, 0, columns: 1);

  void _draw(
    ui.Canvas canvas,
    ui.Rect target,
    ui.Image? sheet,
    int x,
    int y, {
    int columns = _columns,
  }) {
    if (sheet == null) return;
    // Sheets may be drawn at any resolution.
    final width = sheet.width / columns, height = width / aspectRatio;
    canvas.drawImageRect(
      sheet,
      ui.Rect.fromLTWH(x * width, y * height, width, height),
      target,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
}
