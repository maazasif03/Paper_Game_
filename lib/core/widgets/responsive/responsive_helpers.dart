import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Responsive layout helper.
///
/// Breakpoints (logical px width):
///   compact  < 360   — very small Android phones
///   phone    360–599 — normal phones
///   tablet   600+    — tablets / large surfaces
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
  });

  final Widget mobile;
  final Widget? tablet;

  // ── Breakpoint queries ────────────────────────────────────────────────────

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 360;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600;

  static bool isLandscape(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  // ── Spacing helpers ───────────────────────────────────────────────────────

  /// Horizontal screen-edge padding.
  static double horizontalPadding(BuildContext context) {
    if (isTablet(context)) return AppTheme.spacing.xxxl; // 48
    if (isCompact(context)) return AppTheme.spacing.lg;  // 16
    return AppTheme.spacing.xl;                           // 24
  }

  /// Max content width — centres content on wide screens.
  /// Returns [double.infinity] on phones (full width).
  static double contentMaxWidth(BuildContext context) {
    if (isTablet(context)) return 600.0;
    return double.infinity;
  }

  /// Max bottom-sheet content width on tablets.
  static double sheetMaxWidth(BuildContext context) {
    if (isTablet(context)) return 520.0;
    return double.infinity;
  }

  // ── LayoutBuilder variant helpers ─────────────────────────────────────────

  static bool isTabletWidth(double width) => width >= 600;
  static bool isCompactWidth(double width) => width < 360;
  static bool isLandscapeConstraints(BoxConstraints c) =>
      c.maxWidth > c.maxHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600 && tablet != null) {
          return tablet!;
        }
        return mobile;
      },
    );
  }
}
