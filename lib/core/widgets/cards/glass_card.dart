import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    this.child,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.borderRadius,
    this.backgroundOpacity,
    this.borderOpacity,
    this.shadows,
  });

  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final double? borderRadius;
  final Color? backgroundOpacity;
  final Color? borderOpacity;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final defaultRadius = AppTheme.radii.cardRadius;
    final radius = BorderRadius.circular(borderRadius ?? defaultRadius);

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundOpacity ?? AppTheme.glass.glassBackground,
        borderRadius: radius,
        border: Border.all(
          color: borderOpacity ?? AppTheme.glass.glassBorder,
          width: 1.0,
        ),
        boxShadow: shadows,
      ),
      child: child,
    );
  }
}
