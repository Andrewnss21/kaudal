import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'kaudal_colors.dart';

/// Temas oficiales de Kaudal (Modo Claro y Modo Oscuro)
/// combinando el lenguaje visual limpio tipo Magpie con la paleta exacta de Kaudal.
abstract final class AppTheme {
  static const Color sheetBarrierColor = Color(0x8F030B1E);

  static ThemeData get lightTheme {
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
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: KaudalColors.surface,
      fontFamilyFallback: const ['Inter', 'SF Pro Display', 'Roboto'],
      appBarTheme: const AppBarTheme(
        backgroundColor: KaudalColors.surface,
        foregroundColor: KaudalColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          color: KaudalColors.navy,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: KaudalColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: KaudalColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KaudalColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KaudalColors.white,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: sheetBarrierColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KaudalColors.navy,
        contentTextStyle: const TextStyle(
          color: KaudalColors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KaudalColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.electricBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.rose, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.rose, width: 1.6),
        ),
        labelStyle: const TextStyle(
          color: KaudalColors.textSecondary,
          fontSize: 13.5,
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
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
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
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: KaudalColors.border, width: 1.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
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
          fontWeight: FontWeight.w700,
          color: KaudalColors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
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
          fontSize: 36,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        headlineMedium: TextStyle(
          color: KaudalColors.navy,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.55,
        ),
        titleLarge: TextStyle(
          color: KaudalColors.navy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        titleMedium: TextStyle(
          color: KaudalColors.navy,
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        bodyLarge: TextStyle(
          color: KaudalColors.navy,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: KaudalColors.textSecondary,
          fontSize: 13.5,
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

  /// Modo oscuro coherente con Kaudal:
  /// Fondo `#030B1E`, superficies `#0C1730`, bordes `#1E293B`,
  /// primario `#0066FF`, textos `#F8FAFC` / `#94A3B8`, acentos `#10B981` / `#F43F5E`.
  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      primary: KaudalColors.electricBlue,
      onPrimary: KaudalColors.white,
      primaryContainer: Color(0xFF102A5C),
      onPrimaryContainer: KaudalColors.darkTextPrimary,
      secondary: KaudalColors.sky,
      onSecondary: KaudalColors.navy,
      secondaryContainer: KaudalColors.darkSurfaceMuted,
      onSecondaryContainer: KaudalColors.darkTextPrimary,
      tertiary: KaudalColors.emerald,
      onTertiary: KaudalColors.navy,
      error: KaudalColors.rose,
      onError: KaudalColors.white,
      surface: KaudalColors.darkSurface,
      onSurface: KaudalColors.darkTextPrimary,
      surfaceContainerHighest: KaudalColors.darkSurfaceMuted,
      outline: KaudalColors.darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: KaudalColors.darkBackground,
      fontFamilyFallback: const ['Inter', 'SF Pro Display', 'Roboto'],
      appBarTheme: const AppBarTheme(
        backgroundColor: KaudalColors.darkBackground,
        foregroundColor: KaudalColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: KaudalColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: KaudalColors.darkBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KaudalColors.darkSurface,
        titleTextStyle: const TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: KaudalColors.darkTextSecondary,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: KaudalColors.darkBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KaudalColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0xB3000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KaudalColors.darkSurfaceMuted,
        contentTextStyle: const TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KaudalColors.darkSurfaceMuted.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.darkBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.electricBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.rose, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: KaudalColors.rose, width: 1.6),
        ),
        labelStyle: const TextStyle(
          color: KaudalColors.darkTextSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(
          color: KaudalColors.darkTextSecondary,
          fontSize: 14,
        ),
        prefixIconColor: KaudalColors.darkTextSecondary,
        suffixIconColor: KaudalColors.darkTextSecondary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KaudalColors.electricBlue,
          foregroundColor: KaudalColors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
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
          foregroundColor: KaudalColors.darkTextPrimary,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: KaudalColors.darkBorder, width: 1.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: KaudalColors.sky,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: KaudalColors.darkSurfaceMuted,
        selectedColor: KaudalColors.electricBlue,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: KaudalColors.darkTextPrimary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: KaudalColors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        side: const BorderSide(color: KaudalColors.darkBorder),
      ),
      dividerTheme: const DividerThemeData(
        color: KaudalColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 36,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        headlineMedium: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.55,
        ),
        titleLarge: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        titleMedium: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        bodyLarge: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: KaudalColors.darkTextSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: TextStyle(
          color: KaudalColors.darkTextPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
