import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // --- Colors ---
  static const Color background = Color(0xFF0F1115);
  static const Color surface = Color(0xFF1A1D24);

  // Aurora Gradients
  static const Color auroraTeal = Color(0xFFB8F2E6);
  static const Color auroraLavender = Color(0xFFE0C3FC);
  static const Color auroraAmber = Color(0xFFFFD8A8);

  // Text
  static const Color textPrimary = Color(0xFFF2F4F7);
  static const Color textSecondary = Color(0xFFA0A8B8);

  // Accents
  static const Color primary = Color(0xFFF2F4F7);
  static const Color accent = auroraTeal;

  // --- Theme Data ---
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: accent,
        surface: surface,
        background: background,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme,
      ).apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
      ),
    );
  }

  // --- Glassmorphism Helpers ---
  static BoxDecoration glass({double radius = 16, double opacity = 0.08}) {
    return BoxDecoration(
      color: Colors.white.withOpacity(opacity),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.12), width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration glassLow({double radius = 12}) {
    return glass(radius: radius, opacity: 0.04);
  }
}
