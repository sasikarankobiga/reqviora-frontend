import 'package:flutter/material.dart';

/// REQVIORA shell tokens, intentionally separate from generated-project tokens.
abstract final class AppColors {
  static const ink = Color(0xFF17182E);
  static const muted = Color(0xFF74768C);
  static const purple = Color(0xFF7134DE);
  static const violet = Color(0xFF9964F4);
  static const blue = Color(0xFF4775DF);
  static const background = Color(0xFFF9F8FF);
  static const line = Color(0xFFE5E3F1);
  static const green = Color(0xFF179F7A);
  static const deepPurple = Color(0xFF211B53);
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.purple, surface: Colors.white,
    brightness: Brightness.light,
  );
  const rounded = BorderRadius.all(Radius.circular(13));
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Segoe UI',
    scaffoldBackgroundColor: AppColors.background,
    dividerColor: AppColors.line,
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w900,
        color: AppColors.ink, letterSpacing: -1),
      headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800,
        color: AppColors.ink, letterSpacing: -.5),
      titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w800,
        color: AppColors.ink),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
        color: AppColors.ink),
      bodyMedium: TextStyle(fontSize: 14, color: AppColors.ink, height: 1.55),
    ),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white,
      foregroundColor: AppColors.ink, elevation: 0),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: Color(0xFFFDFDFF),
      contentPadding: EdgeInsets.symmetric(horizontal: 17, vertical: 17),
      border: OutlineInputBorder(borderSide: BorderSide(color: AppColors.line),
        borderRadius: rounded),
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.line),
        borderRadius: rounded),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.purple, width: 1.6),
        borderRadius: rounded),
    ),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: AppColors.purple, foregroundColor: Colors.white,
      minimumSize: const Size(0, 49),
      padding: const EdgeInsets.symmetric(horizontal: 21),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.purple, minimumSize: const Size(0, 47),
      side: const BorderSide(color: AppColors.line),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFF4F1FF),
      selectedColor: const Color(0xFFE8DAFF),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
