import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.compact = false,
    this.label,
    this.color,
  });

  final bool compact;
  final String? label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final indicatorColor = color ?? AppTheme.colors.accent;
    final strokeWidth = compact ? 2.0 : 4.0;
    final size = compact ? 24.0 : 48.0;

    final indicator = SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        valueColor: AlwaysStoppedAnimation<Color>(indicatorColor),
      ),
    );

    if (label == null || compact) {
      return indicator;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        indicator,
        SizedBox(height: AppTheme.spacing.md),
        Text(
          label!,
          style: AppTheme.text.bodyMedium.copyWith(
            color: AppTheme.colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
