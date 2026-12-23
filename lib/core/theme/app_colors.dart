import 'package:flutter/material.dart';

import 'palette.dart';

/// Storybook colours for the current brightness. Light values match [Palette].
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.ink,
    required this.inkSoft,
    required this.cream,
    required this.paper,
    required this.sage,
    required this.lightLeaf,
    required this.hedge,
    required this.darkLeaf,
    required this.pink,
    required this.butter,
    required this.sky,
    required this.wood,
    required this.gold,
    required this.gardenPink,
    required this.shuffle,
    required this.tallStone,
    required this.barrier,
    required this.gardenScrim,
    required this.night,
    required this.alarm,
  });

  final Color ink;
  final Color inkSoft;
  final Color cream;
  final Color paper;
  final Color sage;
  final Color lightLeaf;
  final Color hedge;
  final Color darkLeaf;
  final Color pink;
  final Color butter;
  final Color sky;
  final Color wood;
  final Color gold;
  final Color gardenPink;
  final Color shuffle;
  final Color tallStone;
  final Color barrier;
  final Color gardenScrim;

  /// Laid over a scene in full view, so dark mode dims it. Clear in light mode.
  final Color night;

  /// Time running out.
  final Color alarm;

  static const light = AppColors(
    ink: Palette.ink,
    inkSoft: Palette.inkSoft,
    cream: Palette.cream,
    paper: Palette.paper,
    sage: Palette.sage,
    lightLeaf: Palette.lightLeaf,
    hedge: Palette.hedge,
    darkLeaf: Palette.darkLeaf,
    pink: Palette.pink,
    butter: Palette.butter,
    sky: Palette.sky,
    wood: Palette.wood,
    gold: Palette.gold,
    gardenPink: Color(0xFFFBDDE2),
    shuffle: Color(0xFFE2D3F0),
    tallStone: Color(0xFFFBE3C0),
    barrier: Color(0x476B5344),
    gardenScrim: Color(0x61FFF4DF),
    night: Color(0x00000000),
    alarm: Color(0xFFB4413A),
  );

  static const dark = AppColors(
    ink: Color(0xFFF3E6D4),
    inkSoft: Color(0xFFCDB8A4),
    cream: Color(0xFF2A211C),
    paper: Color(0xFF3A2E27),
    sage: Color(0xFF7A9464),
    lightLeaf: Color(0xFF566F40),
    hedge: Color(0xFF7EAB72),
    darkLeaf: Color(0xFFA8C99A),
    pink: Color(0xFFC98494),
    butter: Color(0xFF7D6428),
    sky: Color(0xFF3D5560),
    wood: Color(0xFF8A6A48),
    gold: Color(0xFFD4A03A),
    gardenPink: Color(0xFF6A4450),
    shuffle: Color(0xFF4A3F5C),
    tallStone: Color(0xFF5A4634),
    barrier: Color(0xB31A1410),
    gardenScrim: Color(0x992A211C),
    night: Color(0x8C141B33),
    alarm: Color(0xFFFF9C8C),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  /// Maps a light-theme swatch onto this brightness so existing call sites stay put.
  Color resolve(Color color) {
    if (color == Palette.ink) return ink;
    if (color == Palette.inkSoft) return inkSoft;
    if (color == Palette.cream) return cream;
    if (color == Palette.paper) return paper;
    if (color == Palette.sage) return sage;
    if (color == Palette.lightLeaf) return lightLeaf;
    if (color == Palette.hedge) return hedge;
    if (color == Palette.darkLeaf) return darkLeaf;
    if (color == Palette.pink) return pink;
    if (color == Palette.butter) return butter;
    if (color == Palette.sky) return sky;
    if (color == Palette.wood) return wood;
    if (color == Palette.gold) return gold;
    if (color == light.gardenPink) return gardenPink;
    if (color == light.shuffle) return shuffle;
    if (color == light.tallStone) return tallStone;
    return color;
  }

  @override
  AppColors copyWith({
    Color? ink,
    Color? inkSoft,
    Color? cream,
    Color? paper,
    Color? sage,
    Color? lightLeaf,
    Color? hedge,
    Color? darkLeaf,
    Color? pink,
    Color? butter,
    Color? sky,
    Color? wood,
    Color? gold,
    Color? gardenPink,
    Color? shuffle,
    Color? tallStone,
    Color? barrier,
    Color? gardenScrim,
    Color? night,
    Color? alarm,
  }) => AppColors(
    ink: ink ?? this.ink,
    inkSoft: inkSoft ?? this.inkSoft,
    cream: cream ?? this.cream,
    paper: paper ?? this.paper,
    sage: sage ?? this.sage,
    lightLeaf: lightLeaf ?? this.lightLeaf,
    hedge: hedge ?? this.hedge,
    darkLeaf: darkLeaf ?? this.darkLeaf,
    pink: pink ?? this.pink,
    butter: butter ?? this.butter,
    sky: sky ?? this.sky,
    wood: wood ?? this.wood,
    gold: gold ?? this.gold,
    gardenPink: gardenPink ?? this.gardenPink,
    shuffle: shuffle ?? this.shuffle,
    tallStone: tallStone ?? this.tallStone,
    barrier: barrier ?? this.barrier,
    gardenScrim: gardenScrim ?? this.gardenScrim,
    night: night ?? this.night,
    alarm: alarm ?? this.alarm,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      ink: mix(ink, other.ink),
      inkSoft: mix(inkSoft, other.inkSoft),
      cream: mix(cream, other.cream),
      paper: mix(paper, other.paper),
      sage: mix(sage, other.sage),
      lightLeaf: mix(lightLeaf, other.lightLeaf),
      hedge: mix(hedge, other.hedge),
      darkLeaf: mix(darkLeaf, other.darkLeaf),
      pink: mix(pink, other.pink),
      butter: mix(butter, other.butter),
      sky: mix(sky, other.sky),
      wood: mix(wood, other.wood),
      gold: mix(gold, other.gold),
      gardenPink: mix(gardenPink, other.gardenPink),
      shuffle: mix(shuffle, other.shuffle),
      tallStone: mix(tallStone, other.tallStone),
      barrier: mix(barrier, other.barrier),
      gardenScrim: mix(gardenScrim, other.gardenScrim),
      night: mix(night, other.night),
      alarm: mix(alarm, other.alarm),
    );
  }
}
