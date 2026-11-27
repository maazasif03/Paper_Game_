import 'package:flutter/material.dart';
import 'app_theme.dart';

final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  primaryColor: AppTheme.colors.primary,
  scaffoldBackgroundColor: AppTheme.colors.background,
  textTheme: TextTheme(
    displayLarge: AppTheme.text.displayLarge,
    displayMedium: AppTheme.text.displayMedium,
    displaySmall: AppTheme.text.displaySmall,
    headlineMedium: AppTheme.text.headingMedium,
    headlineSmall: AppTheme.text.headingSmall,
    labelSmall: AppTheme.text.labelOrbitron,
    bodyLarge: AppTheme.text.bodyLarge,
    bodyMedium: AppTheme.text.bodyMedium,
    bodySmall: AppTheme.text.bodySmall,
    labelLarge: AppTheme.text.buttonText,
  ),
  cardTheme: CardThemeData(
    color: AppTheme.colors.surfaceCard,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radii.cardRadius),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppTheme.colors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radii.buttonRadius),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing.xl,
        vertical: AppTheme.spacing.md,
      ),
      textStyle: AppTheme.text.buttonText,
    ),
  ),
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: AppTheme.colors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.radii.sheetRadius),
      ),
    ),
  ),
  dividerTheme: DividerThemeData(
    color: AppTheme.colors.textDisabled,
    thickness: 1,
    space: AppTheme.spacing.md,
  ),
  iconTheme: const IconThemeData(
    color: Colors.white,
  ),
  useMaterial3: true,
);
