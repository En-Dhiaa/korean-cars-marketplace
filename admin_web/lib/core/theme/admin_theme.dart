import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminTheme {
  static const Color deepNavy = Color(0xFF071024);
  static const Color midnightSurface = Color(0xFF0E1B38);
  static const Color midnightCard = Color(0xFF132347);
  static const Color saudiEmerald = Color(0xFF00B894);
  static const Color metallicSilver = Color(0xFF94A3B8);
  static const Color luxuryGold = Color(0xFFF59E0B);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: deepNavy,
        brightness: Brightness.light,
        primary: deepNavy,
        secondary: saudiEmerald,
        surface: const Color(0xFFF8FAFC),
      ),
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
    );
    final font = GoogleFonts.cairo().fontFamily;
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: font),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: saudiEmerald,
        brightness: Brightness.dark,
        primary: saudiEmerald,
        secondary: luxuryGold,
        surface: midnightSurface,
      ),
      scaffoldBackgroundColor: deepNavy,
    );
    final font = GoogleFonts.cairo().fontFamily;
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: font),
      cardTheme: CardThemeData(
        color: midnightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF1E3463)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: midnightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF264078)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF264078)),
        ),
      ),
    );
  }
}
