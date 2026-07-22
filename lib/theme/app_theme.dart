import 'package:flutter/material.dart';

/// ثيم بنَفَس «نحاسي» دافئ فوق Material 3.
abstract final class AppTheme {
  // Extracted from provided mockups (approx.): copper/gold + dark wood brown.
  static const Color copperGold = Color(0xFFC5A059);
  static const Color darkWoodBrown = Color(0xFF121212);

  static ThemeData light() {
    final cs = ColorScheme.fromSeed(
      seedColor: copperGold,
      brightness: Brightness.light,
    );

    return ThemeData(
      colorScheme: cs,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF7F2ED),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: darkWoodBrown,
        foregroundColor: Color(0xFFF4E5D4),
        elevation: 1.5,
      ),
      iconTheme: const IconThemeData(color: copperGold),
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: darkWoodBrown,
            displayColor: darkWoodBrown,
          ),
      cardTheme: CardThemeData(
        color: const Color(0xFFFFFAF4),
        elevation: 1.2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(
            color: Color(0x33C78A45),
            width: 0.8,
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF5ECE2),
        hintStyle: TextStyle(color: darkWoodBrown.withValues(alpha: 0.75)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x66C78A45)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x66C78A45)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: copperGold, width: 1.4),
        ),
      ),
    );
  }
}
