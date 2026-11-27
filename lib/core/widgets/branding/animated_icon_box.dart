import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AnimatedIconBox extends StatefulWidget {
  const AnimatedIconBox({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 48.0,
    this.iconSize = 24.0,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? borderRadius;
  final Color? iconColor;

  @override
  State<AnimatedIconBox> createState() => _AnimatedIconBoxState();
}

class _AnimatedIconBoxState extends State<AnimatedIconBox> {
  bool _isPressed = false;
  bool _isHovered = false;

  void _handleTapDown(_) {
    if (widget.onTap != null) setState(() => _isPressed = true);
  }

  void _handleTapUp(_) {
    if (widget.onTap != null) {
      setState(() => _isPressed = false);
      widget.onTap!();
    }
  }

  void _handleTapCancel() {
    if (widget.onTap != null) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final scale = _isPressed ? 0.92 : (_isHovered ? 1.05 : 1.0);
    final radius = widget.borderRadius ?? AppTheme.radii.iconBoxRadius;

    return MouseRegion(
      onEnter: (_) {
        if (widget.onTap != null) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (widget.onTap != null) setState(() => _isHovered = false);
      },
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        child: AnimatedScale(
          scale: scale,
          duration: AppTheme.animations.fast,
          curve: Curves.easeOutCubic,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? AppTheme.glass.glassBackground,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: widget.borderColor ?? AppTheme.glass.glassBorder,
              ),
            ),
            child: Center(
              child: Icon(
                widget.icon,
                size: widget.iconSize,
                color: widget.iconColor ?? AppTheme.colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
