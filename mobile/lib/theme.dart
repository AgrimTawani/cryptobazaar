import 'package:flutter/material.dart';

/// Brand tokens, mirroring frontend/src/app/globals.css.
/// Fonts are bundled (assets/fonts) so headings never fall back to a wider
/// system font when the network is slow.
class CB {
  // Colours
  static const lime = Color(0xFFD4FF00);
  static const limeDark = Color(0xFFC2EB00);
  static const limeSoft = Color(0xFFF4FFC2);
  static const black = Color(0xFF000000);
  static const ink = Color(0xFF111111);
  static const sub = Color(0xFF555555);
  static const muted = Color(0xFF777777);
  static const faint = Color(0xFF999999);
  static const border = Color(0xFFE5E5E5);
  static const borderDark = Color(0xFFCCCCCC);
  static const surface = Color(0xFFF5F5F5);
  static const page = Color(0xFFF6F6F4);
  static const white = Color(0xFFFFFFFF);
  static const purple = Color(0xFF7B3FE4);
  static const purpleBg = Color(0xFFF2ECFF);
  static const red = Color(0xFFD93025);
  static const redBg = Color(0xFFFCE8E6);
  static const green = Color(0xFF1E8E3E);
  static const greenBg = Color(0xFFE6F4EA);

  // Type
  static const sans = 'Manrope';
  static const condensed = 'BebasNeue';

  // Shape and spacing
  static const radius = 16.0;
  static const radiusSm = 12.0;
  static const gutter = 16.0;

  /// Max content width; wider screens (tablets, landscape) centre the content.
  static const maxWidth = 640.0;

  /// Bebas Neue display style used for headings across the site.
  static TextStyle display(double size, {Color color = ink}) => TextStyle(
    fontFamily: condensed,
    fontSize: size,
    letterSpacing: 0.8,
    color: color,
    height: 1.05,
    fontWeight: FontWeight.w400,
  );

  /// Small uppercase label ("PRICE", "AVAILABLE").
  static const label = TextStyle(
    fontFamily: sans,
    fontSize: 10.5,
    letterSpacing: 1.4,
    fontWeight: FontWeight.w700,
    color: faint,
  );
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: CB.black,
    onPrimary: CB.white,
    primaryContainer: CB.lime,
    onPrimaryContainer: CB.black,
    secondary: CB.lime,
    onSecondary: CB.black,
    secondaryContainer: CB.lime,
    onSecondaryContainer: CB.black,
    tertiary: CB.purple,
    onTertiary: CB.white,
    error: CB.red,
    onError: CB.white,
    errorContainer: CB.redBg,
    onErrorContainer: CB.red,
    surface: CB.white,
    onSurface: CB.ink,
    onSurfaceVariant: CB.sub,
    surfaceDim: CB.surface,
    surfaceBright: CB.white,
    surfaceContainerLowest: CB.white,
    surfaceContainerLow: CB.white,
    surfaceContainer: CB.white,
    surfaceContainerHigh: CB.white,
    surfaceContainerHighest: CB.surface,
    outline: CB.borderDark,
    outlineVariant: CB.border,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: CB.ink,
    onInverseSurface: CB.white,
    inversePrimary: CB.lime,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: CB.sans,
    scaffoldBackgroundColor: CB.page,
    splashFactory: InkSparkle.splashFactory,
  );
  final text = base.textTheme.apply(
    fontFamily: CB.sans,
    bodyColor: CB.ink,
    displayColor: CB.ink,
  );
  const btnText = TextStyle(
    fontFamily: CB.sans,
    fontWeight: FontWeight.w700,
    fontSize: 15,
  );
  final roundedSm = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(CB.radiusSm),
  );

  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: CB.white,
      foregroundColor: CB.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: CB.display(26),
      shape: const Border(bottom: BorderSide(color: CB.border)),
    ),
    dividerTheme: const DividerThemeData(
      color: CB.border,
      space: 1,
      thickness: 1,
    ),
    cardTheme: CardThemeData(
      color: CB.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CB.radius),
        side: const BorderSide(color: CB.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: CB.black,
        foregroundColor: CB.white,
        disabledBackgroundColor: CB.border,
        disabledForegroundColor: CB.muted,
        minimumSize: const Size.fromHeight(52),
        shape: roundedSm,
        textStyle: btnText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: CB.ink,
        backgroundColor: CB.white,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: CB.ink, width: 1.2),
        shape: roundedSm,
        textStyle: btnText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: CB.ink,
        textStyle: const TextStyle(
          fontFamily: CB.sans,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: CB.ink),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: CB.black,
      foregroundColor: CB.lime,
      elevation: 2,
      shape: StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CB.surface,
      hintStyle: const TextStyle(color: CB.faint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: CB.black,
      linearTrackColor: CB.border,
      refreshBackgroundColor: CB.white,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CB.ink,
      contentTextStyle: const TextStyle(
        fontFamily: CB.sans,
        color: CB.white,
        fontWeight: FontWeight.w600,
      ),
      behavior: SnackBarBehavior.floating,
      shape: roundedSm,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: CB.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: CB.borderDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: CB.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: CB.display(28),
      contentTextStyle: const TextStyle(
        fontFamily: CB.sans,
        color: CB.sub,
        fontSize: 15,
        height: 1.45,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: CB.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: CB.lime,
      elevation: 0,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? CB.black : CB.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: CB.sans,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: s.contains(WidgetState.selected) ? CB.ink : CB.muted,
        ),
      ),
    ),
  );
}
