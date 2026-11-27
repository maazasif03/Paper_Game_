import 'package:flutter/material.dart';

import '../constants/app_animations.dart';
import '../constants/app_colors.dart';
import '../constants/app_gradients.dart';
import '../constants/app_shadows.dart';
import '../constants/app_sizes.dart';
import '../constants/app_typography.dart';

import 'dark_theme.dart';
import 'light_theme.dart';

class AppTheme {
  AppTheme._();

  static const colors = AppColors();
  static const glass = AppGlassTokens();
  static const gradients = AppGradients();
  static final text = AppTypography();
  static const spacing = AppSpacing();
  static const radii = AppRadii();
  static const shadows = AppShadows();
  static const animations = AppAnimations();

  static ThemeData get lightThemeData => lightTheme;
  static ThemeData get darkThemeData => darkTheme;
}
