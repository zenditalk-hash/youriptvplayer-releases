import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const canvas = Color(0xFF080A0F);
  static const surface = Color(0xFF11141C);
  static const surfaceRaised = Color(0xFF191D28);
  static const accent = Color(0xFF7C5CFF);
  static const textPrimary = Color(0xFFF5F7FA);
  static const textMuted = Color(0xFF9CA4B5);

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: canvas,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          surface: surface,
          onSurface: textPrimary,
        ),
        textTheme: const TextTheme(
          displaySmall: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
          headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(fontSize: 14, color: textMuted),
        ),
        cardTheme: const CardThemeData(color: surfaceRaised, elevation: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
