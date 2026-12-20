import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'kaudal_colors.dart';

abstract final class KaudalTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: KaudalColors.electricBlue,
      onPrimary: KaudalColors.white,
      primaryContainer: KaudalColors.electricBlueSoft,
      onPrimaryContainer: KaudalColors.navy,
      secondary: KaudalColors.navy,
      onSecondary: KaudalColors.white,
      secondaryContainer: KaudalColors.surfaceMuted,
      onSecondaryContainer: KaudalColors.navy,
      tertiary: KaudalColors.sky,
      onTertiary: KaudalColors.navy,
      error: KaudalColors.rose,
      onError: KaudalColors.white,
      surface: KaudalColors.white,
      onSurface: KaudalColors.textPrimary,
      surfaceContainerHighest: KaudalColors.surfaceMuted,
      outline: KaudalColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: KaudalColors.surface,
      fontFamilyFallback: const ['Inter', 'Roboto', 'SF Pro Display'],
      appBarTheme: const AppBarTheme(
        backgroundColor: KaudalColors.surface,
        foregroundColor: KaudalColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          color: KaudalColors.navy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: KaudalColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: KaudalColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KaudalColors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KaudalColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KaudalColors.electricBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KaudalColors.rose, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KaudalColors.rose, width: 1.6),
        ),
        labelStyle: const TextStyle(
          color: KaudalColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(
          color: KaudalColors.textMuted,
          fontSize: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KaudalColors.electricBlue,
          foregroundColor: KaudalColors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KaudalColors.navy,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: KaudalColors.border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: KaudalColors.surfaceMuted,
        selectedColor: KaudalColors.electricBlue,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: KaudalColors.navy,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: KaudalColors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        side: BorderSide.none,
      ),
      dividerTheme: const DividerThemeData(
        color: KaudalColors.border,
        thickness: 1,
        space: 1,
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          color: KaudalColors.navy,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        headlineMedium: TextStyle(
          color: KaudalColors.navy,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        titleLarge: TextStyle(
          color: KaudalColors.navy,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: KaudalColors.navy,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        bodyLarge: TextStyle(
          color: KaudalColors.navy,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: KaudalColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: TextStyle(
          color: KaudalColors.navy,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
