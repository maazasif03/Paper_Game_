import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'glass_card.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.symmetric(
        vertical: AppTheme.spacing.md,
        horizontal: AppTheme.spacing.sm,
      ),
      borderRadius: AppTheme.radii.statCardRadius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: AppTheme.colors.textSecondary),
            SizedBox(height: AppTheme.spacing.xs),
          ],
          // FittedBox prevents overflow on very narrow cards (e.g. 320px phone
          // with 4 cards in a row — each card can be < 70px wide).
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTheme.text.displaySmall.copyWith(
                color: valueColor ?? AppTheme.colors.textPrimary,
              ),
              maxLines: 1,
            ),
          ),
          SizedBox(height: AppTheme.spacing.xs),
          Text(
            label,
            style: AppTheme.text.caption.copyWith(
              color: AppTheme.colors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
