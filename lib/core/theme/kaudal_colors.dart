import 'package:flutter/material.dart';

/// Paleta oficial de identidad visual Kaudal (Modo Claro y Modo Oscuro).
abstract final class KaudalColors {
  // Primarios
  static const Color navy = Color(0xFF030B1E);
  static const Color navySoft = Color(0xFF0C1730);
  static const Color navyElevated = Color(0xFF132245);
  static const Color electricBlue = Color(0xFF0066FF);
  static const Color electricBlueSoft = Color(0xFFE6F0FF);

  // Superficies y neutros (Light)
  static const Color white = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF8FAFC);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF030B1E);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Superficies y neutros (Dark)
  static const Color darkBackground = Color(0xFF030B1E);
  static const Color darkSurface = Color(0xFF0C1730);
  static const Color darkSurfaceMuted = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF1E293B);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Acentos semánticos
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFD1FAE5);
  static const Color rose = Color(0xFFF43F5E);
  static const Color roseSoft = Color(0xFFFFE4E6);
  static const Color sky = Color(0xFF38BDF8);
  static const Color skySoft = Color(0xFFE0F2FE);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoft = Color(0xFFFEF3C7);
}

/// Extensión de contexto para resolver colores coherentes en modo claro y oscuro.
extension KaudalThemeContext on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get kdScaffold =>
      isDarkMode ? KaudalColors.darkBackground : KaudalColors.surface;

  Color get kdCard =>
      isDarkMode ? KaudalColors.darkSurface : KaudalColors.white;

  Color get kdSurfaceMuted =>
      isDarkMode ? KaudalColors.darkSurfaceMuted : KaudalColors.surfaceMuted;

  Color get kdBorder =>
      isDarkMode ? KaudalColors.darkBorder : KaudalColors.border;

  Color get kdTextPrimary =>
      isDarkMode ? KaudalColors.darkTextPrimary : KaudalColors.textPrimary;

  Color get kdTextSecondary =>
      isDarkMode ? KaudalColors.darkTextSecondary : KaudalColors.textSecondary;

  Color get kdTextMuted =>
      isDarkMode ? KaudalColors.darkTextSecondary : KaudalColors.textMuted;

  Color get kdPrimarySoft => isDarkMode
      ? KaudalColors.electricBlue.withValues(alpha: 0.18)
      : KaudalColors.electricBlueSoft;

  Color get kdEmeraldSoft => isDarkMode
      ? KaudalColors.emerald.withValues(alpha: 0.18)
      : KaudalColors.emeraldSoft;

  Color get kdRoseSoft => isDarkMode
      ? KaudalColors.rose.withValues(alpha: 0.18)
      : KaudalColors.roseSoft;

  Color get kdAmberSoft => isDarkMode
      ? KaudalColors.amber.withValues(alpha: 0.18)
      : KaudalColors.amberSoft;
}
