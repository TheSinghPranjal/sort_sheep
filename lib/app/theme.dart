import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

const titleFont = 'FrederickaTheGreat';

ThemeData buildTheme([Brightness brightness = Brightness.light]) {
  final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'PatrickHand',
    scaffoldBackgroundColor: colors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.hedge,
      brightness: brightness,
      surface: colors.paper,
      onSurface: colors.ink,
    ),
    splashFactory: NoSplash.splashFactory,
    extensions: [colors],
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontFamily: titleFont,
        fontSize: 60,
        height: .95,
        color: colors.ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: titleFont,
        fontSize: 34,
        color: colors.ink,
      ),
      titleLarge: TextStyle(fontSize: 26, color: colors.ink),
      titleMedium: TextStyle(fontSize: 21, color: colors.ink),
      bodyLarge: TextStyle(fontSize: 19, height: 1.2, color: colors.ink),
      bodyMedium: TextStyle(fontSize: 17, color: colors.ink),
      labelLarge: TextStyle(fontSize: 22, color: colors.ink),
    ),
  );
}
