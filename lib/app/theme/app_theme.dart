import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF06131D);
  static const panel = Color(0xFF0A202D);
  static const secondaryPanel = Color(0xFF0B1B27);
  static const accent = Color(0xFF1689A8);
  static const secondaryAccent = Color(0xFF1C5269);
  static const border = Color(0xFF365565);
  static const primaryText = Color(0xFFFFFFFF);
  static const secondaryText = Color(0xFFAFC1CC);
  static const active = Color(0xFF35D69A);
  static const disabled = Color(0xFF253946);
  static const error = Color(0xFFFF7886);
}

abstract final class AppTheme {
  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accent,
          secondary: AppColors.secondaryAccent,
          surface: AppColors.panel,
          error: AppColors.error,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
        splashFactory: InkRipple.splashFactory,
      );
}
