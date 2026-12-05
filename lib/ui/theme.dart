import 'package:flutter/material.dart';

class GlimmerColors {
  static const cyanBright = Color(0xFF1DD1E7);
  static const oceanMid = Color(0xFF0186B7);
  static const oceanBlue = Color(0xFF0170CE);
  static const oceanDeep = Color(0xFF015196);
  static const trench = Color(0xFF043C78);
  static const abyss = Color(0xFF173064);
  static const violet = Color(0xFF8E59F8);
  static const magenta = Color(0xFFCD51CF);
  static const coral = Color(0xFFFB7869);
  static const amber = Color(0xFFF9945E);
  static const gold = Color(0xFFFCD153);
  static const ice = Color(0xFFEDF9FC);
  static const foam = Color(0xFFBBF5F9);
  static const sky = Color(0xFFA1CEF8);
}

ThemeData buildGlimmerTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: GlimmerColors.abyss,
    colorScheme: const ColorScheme.dark(
      primary: GlimmerColors.cyanBright,
      secondary: GlimmerColors.gold,
      surface: GlimmerColors.trench,
      error: GlimmerColors.coral,
      onPrimary: GlimmerColors.abyss,
      onSecondary: GlimmerColors.abyss,
      onSurface: GlimmerColors.ice,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Nunito',
      bodyColor: GlimmerColors.ice,
      displayColor: GlimmerColors.ice,
    ).copyWith(
      headlineLarge: const TextStyle(
        fontFamily: 'Fredoka',
        fontWeight: FontWeight.w700,
        color: GlimmerColors.ice,
      ),
      headlineMedium: const TextStyle(
        fontFamily: 'Fredoka',
        fontWeight: FontWeight.w700,
        color: GlimmerColors.ice,
      ),
      headlineSmall: const TextStyle(
        fontFamily: 'Fredoka',
        fontWeight: FontWeight.w600,
        color: GlimmerColors.ice,
      ),
      titleLarge: const TextStyle(
        fontFamily: 'Fredoka',
        fontWeight: FontWeight.w600,
        color: GlimmerColors.ice,
      ),
      titleMedium: const TextStyle(
        fontFamily: 'Fredoka',
        fontWeight: FontWeight.w600,
        color: GlimmerColors.ice,
      ),
    ),
    cardTheme: CardThemeData(
      color: GlimmerColors.trench.withValues(alpha: 0.85),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: GlimmerColors.cyanBright.withValues(alpha: 0.25),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: GlimmerColors.cyanBright,
        foregroundColor: GlimmerColors.abyss,
        textStyle: const TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
  );
}
