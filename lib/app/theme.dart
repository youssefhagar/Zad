import 'package:flutter/material.dart';

/// Brand tokens from the product brief.
class ZColors {
  static const deepEmerald = Color(0xFF103D32);
  static const primary = Color(0xFF17634C);
  static const softGreen = Color(0xFFE8F1EB);
  static const warmWhite = Color(0xFFFAFAF7);
  static const gold = Color(0xFFD8B979);
  static const text = Color(0xFF202A25);
  static const textSecondary = Color(0xFF727A75);
}

class ZSpace {
  static const xs = 4.0, s = 8.0, m = 16.0, l = 24.0, xl = 32.0;
}

class ZRadius {
  static const card = 20.0, button = 14.0, chip = 12.0;
}

ThemeData zadTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: ZColors.primary, brightness: b)
      .copyWith(
        primary: dark ? const Color(0xFF7FCFB0) : ZColors.primary,
        onPrimary: dark ? ZColors.deepEmerald : Colors.white,
        secondary: ZColors.gold,
        surface: dark ? const Color(0xFF0F1A16) : ZColors.warmWhite,
        onSurface: dark ? const Color(0xFFE6EDE9) : ZColors.text,
        onSurfaceVariant: dark
            ? const Color(0xFFA8B2AD)
            : ZColors.textSecondary,
        primaryContainer: dark ? const Color(0xFF1B3A30) : ZColors.softGreen,
        onPrimaryContainer: dark
            ? const Color(0xFFD5EDE2)
            : ZColors.deepEmerald,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Cairo',
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF16241F) : Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZRadius.card),
        side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF12201B) : Colors.white,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontFamily: 'Cairo', fontSize: 12, color: scheme.onSurface),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZRadius.button),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZRadius.button),
        ),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}
