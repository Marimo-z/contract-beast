import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, AppColors.light);

  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.canvas,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.accentClass,
        onPrimary: colors.textOnHeader,
        secondary: colors.accentSeal,
        onSecondary: colors.textOnHeader,
        error: colors.accentSeal,
        onError: colors.textOnHeader,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
      dividerColor: colors.borderRule,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.header,
        foregroundColor: colors.textOnHeader,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.ibmPlexMono(
          color: colors.textOnHeader,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surface,
        selectedItemColor: colors.accentSeal,
        unselectedItemColor: colors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: colors.borderRule),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: colors.borderRule),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: colors.borderRule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: colors.accentClass, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.accentClass,
          foregroundColor: colors.textOnHeader,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          side: BorderSide(color: colors.borderRule),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.header,
        contentTextStyle: TextStyle(color: colors.textOnHeader),
        behavior: SnackBarBehavior.floating,
      ),
      extensions: [colors],
    );

    final textTheme = GoogleFonts.sourceSans3TextTheme(base.textTheme).apply(
      bodyColor: colors.textPrimary,
      displayColor: colors.textPrimary,
    );

    return base.copyWith(
      textTheme: textTheme.copyWith(
        titleLarge: GoogleFonts.libreBaskerville(
          textStyle: textTheme.titleLarge,
          fontWeight: FontWeight.w600,
          color: colors.textPrimary,
        ),
        titleMedium: GoogleFonts.libreBaskerville(
          textStyle: textTheme.titleMedium,
          fontWeight: FontWeight.w600,
          color: colors.textPrimary,
        ),
        labelLarge: GoogleFonts.ibmPlexMono(
          textStyle: textTheme.labelLarge,
          letterSpacing: 0.4,
          color: colors.textPrimary,
        ),
        labelSmall: GoogleFonts.ibmPlexMono(
          textStyle: textTheme.labelSmall,
          letterSpacing: 0.8,
          color: colors.textMuted,
        ),
      ),
    );
  }
}
