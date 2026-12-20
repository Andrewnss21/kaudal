import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Alias de compatibilidad hacia [AppTheme].
abstract final class KaudalTheme {
  static ThemeData get light => AppTheme.lightTheme;
  static ThemeData get dark => AppTheme.darkTheme;
}
