import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

enum BadgeStatusType {
  idle,
  detecting,
  countdown,
  thinking,
  success,
  error,
  warning,
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.statusType = BadgeStatusType.idle,
    this.icon,
    this.showDot = true,
  });

  final String label;
  final BadgeStatusType statusType;
  final IconData? icon;
  final bool showDot;

  Color _getStatusColor() {
    switch (statusType) {
      case BadgeStatusType.success:
        return AppTheme.colors.success;
      case BadgeStatusType.error:
        return AppTheme.colors.error;
      case BadgeStatusType.warning:
        return AppTheme.colors.warning;
      case BadgeStatusType.detecting:
      case BadgeStatusType.thinking:
        return AppTheme.colors.accent;
      case BadgeStatusType.countdown:
        return AppTheme.colors.primary;
      case BadgeStatusType.idle:
        return AppTheme.colors.textSecondary;
    }
  }

  BoxShadow? _getStatusGlow() {
    switch (statusType) {
      case BadgeStatusType.success:
        return AppTheme.shadows.successGlow;
      case BadgeStatusType.error:
        return AppTheme.shadows.errorGlow;
      case BadgeStatusType.warning:
        return AppTheme.shadows.warningGlow;
      case BadgeStatusType.detecting:
      case BadgeStatusType.thinking:
        return AppTheme.shadows.accentGlow;
      case BadgeStatusType.countdown:
        return AppTheme.shadows.primaryGlow;
      case BadgeStatusType.idle:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor();
    final statusGlow = _getStatusGlow();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing.lg,
        vertical: AppTheme.spacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.glass.glassBackground,
        borderRadius: BorderRadius.circular(AppTheme.radii.chipRadius),
        border: Border.all(color: statusColor.withAlpha(76)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor,
                boxShadow: statusGlow != null ? [statusGlow] : null,
              ),
            ),
            SizedBox(width: AppTheme.spacing.sm),
          ],
          if (icon != null && !showDot) ...[
            Icon(icon, size: 14, color: statusColor),
            SizedBox(width: AppTheme.spacing.sm),
          ],
          Text(
            label,
            style: AppTheme.text.bodyMedium.copyWith(
              color: AppTheme.colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
