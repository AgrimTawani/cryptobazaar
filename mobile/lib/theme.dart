import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette mirrors frontend/src/app/globals.css.
class CB {
  static const lime = Color(0xFFD4FF00);
  static const limeDark = Color(0xFFC2EB00);
  static const black = Color(0xFF000000);
  static const ink = Color(0xFF111111);
  static const sub = Color(0xFF555555);
  static const muted = Color(0xFF888888);
  static const faint = Color(0xFF999999);
  static const border = Color(0xFFE5E5E5);
  static const surface = Color(0xFFF5F5F5);
  static const purple = Color(0xFF7B3FE4);
  static const purpleBg = Color(0xFFF5F0FF);
  static const red = Color(0xFFD93025);
  static const green = Color(0xFF1E8E3E);

  /// Bebas Neue display style used for headings across the site.
  static TextStyle display(double size, {Color color = ink}) =>
      GoogleFonts.bebasNeue(fontSize: size, letterSpacing: 1, color: color, height: 1);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: CB.lime,
      primary: CB.black,
      onPrimary: Colors.white,
      secondary: CB.lime,
      onSecondary: CB.black,
      surface: Colors.white,
      onSurface: CB.ink,
    ),
    scaffoldBackgroundColor: Colors.white,
  );
  final text = GoogleFonts.manropeTextTheme(base.textTheme).apply(
    bodyColor: CB.ink,
    displayColor: CB.ink,
  );
  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: CB.ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: CB.display(26),
    ),
    dividerTheme: const DividerThemeData(color: CB.border, space: 1, thickness: 1),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CB.border),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Colors.white,
      selectedColor: CB.black,
      labelStyle: GoogleFonts.manrope(fontWeight: FontWeight.w600, fontSize: 13),
      secondaryLabelStyle: GoogleFonts.manrope(
          fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white),
      side: const BorderSide(color: CB.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      showCheckmark: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: CB.black,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: CB.ink,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: CB.ink),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CB.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: CB.lime,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
