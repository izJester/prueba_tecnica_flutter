import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Color Palette ──────────────────────────────────────────────────────────
  static const Color _primaryLight = Color(0xFF1A1A2E);
  static const Color _accentLight = Color(0xFFE94560);
  static const Color _surfaceLight = Color(0xFFF5F5F5);

  static const Color _primaryDark = Color(0xFF0F3460);
  static const Color _accentDark = Color(0xFFE94560);
  static const Color _surfaceDark = Color(0xFF16213E);
  static const Color _bgDark = Color(0xFF0A0A1A);

  // ── Typography ─────────────────────────────────────────────────────────────
  static TextTheme _textTheme(Color textColor) {
    final base = GoogleFonts.outfitTextTheme().apply(
      bodyColor: textColor,
      displayColor: textColor,
    );
    return base.copyWith(
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w500),
      bodySmall: base.bodySmall?.copyWith(color: textColor.withValues(alpha: 0.7)),
    );
  }

  // ── Tema Claro ────────────────────────────────────────────────────────────
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: _primaryLight,
          secondary: _accentLight,
          surface: _surfaceLight,
        ),
        scaffoldBackgroundColor: Colors.white,
        textTheme: _textTheme(const Color(0xFF1A1A2E)),
        appBarTheme: const AppBarTheme(
          backgroundColor: _primaryLight,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _primaryLight.withValues(alpha: 0.1),
          labelStyle: const TextStyle(color: _primaryLight, fontSize: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: _primaryLight,
          indicatorColor: _accentLight,
          iconTheme: const WidgetStatePropertyAll(IconThemeData(color: Colors.white)),
          labelTextStyle: WidgetStatePropertyAll(
            GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
          ),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      );

  // ── Tema Oscuro ───────────────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: _primaryDark,
          secondary: _accentDark,
          surface: _surfaceDark,
        ),
        scaffoldBackgroundColor: _bgDark,
        textTheme: _textTheme(Colors.white),
        appBarTheme: const AppBarTheme(
          backgroundColor: _surfaceDark,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: _surfaceDark,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _primaryDark.withAlpha(100),
          labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: _surfaceDark,
          indicatorColor: _accentDark,
          iconTheme: WidgetStateProperty.all(
            const IconThemeData(color: Colors.white70),
          ),
          labelTextStyle: WidgetStateProperty.all(
            GoogleFonts.outfit(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
          ),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      );
}
