import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../cards/glass_card.dart';

class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.icon,
    this.accentColor,
  });

  final String? title;
  final Widget? content;
  final List<Widget>? actions;
  final IconData? icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final activeAccent = accentColor ?? AppTheme.colors.primary;
    final glow = accentColor == AppTheme.colors.accent
        ? AppTheme.shadows.accentGlow
        : AppTheme.shadows.primaryGlow;

    // On tablets constrain dialog width so it doesn't stretch too wide.
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogMaxWidth = screenWidth >= 600 ? 480.0 : double.infinity;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: AppTheme.spacing.xl),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: dialogMaxWidth),
        child: GlassCard(
          padding: EdgeInsets.all(AppTheme.spacing.xxl),
          borderRadius: AppTheme.radii.sheetRadius,
          borderOpacity: activeAccent.withAlpha(76),
          shadows: [glow],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 48, color: activeAccent),
                SizedBox(height: AppTheme.spacing.lg),
              ],
              if (title != null) ...[
                Text(
                  title!,
                  style: AppTheme.text.displaySmall,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppTheme.spacing.lg),
              ],
              if (content != null) ...[
                content!,
                SizedBox(height: AppTheme.spacing.xl),
              ],
              if (actions != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: actions!
                      .map((action) => Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacing.xs),
                              child: action,
                            ),
                          ))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
