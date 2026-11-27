import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../indicators/app_loading_indicator.dart';

class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isDisabled = false,
    this.width,
    this.height = 58.0,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isDisabled;
  final double? width;
  final double height;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  bool get _shouldDisable => widget.isDisabled || widget.isLoading;

  void _handleTapDown(_) {
    if (!_shouldDisable) setState(() => _isPressed = true);
  }

  void _handleTapUp(_) {
    if (!_shouldDisable) setState(() => _isPressed = false);
  }

  void _handleTap() {
    if (!_shouldDisable) widget.onPressed();
  }

  void _handleTapCancel() {
    if (!_shouldDisable) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final scale = _isPressed ? 0.96 : (_isHovered ? 1.02 : 1.0);
    
    return MouseRegion(
      onEnter: (_) {
        if (!_shouldDisable) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (!_shouldDisable) setState(() => _isHovered = false);
      },
      cursor: _shouldDisable ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTap: _handleTap,
        onTapCancel: _handleTapCancel,
        child: Semantics(
          button: true,
          label: widget.label,
          enabled: !_shouldDisable,
          child: AnimatedScale(
            scale: scale,
            duration: AppTheme.animations.fast,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _shouldDisable ? 0.5 : 1.0,
              duration: AppTheme.animations.fast,
              child: Container(
                width: widget.width ?? double.infinity,
                height: widget.height,
                decoration: BoxDecoration(
                  color: AppTheme.glass.white4,
                  border: Border.all(color: AppTheme.glass.white10),
                  borderRadius: BorderRadius.circular(AppTheme.radii.buttonRadius),
                ),
                child: Center(
                  child: widget.isLoading
                      ? const AppLoadingIndicator(compact: true)
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, color: AppTheme.colors.textPrimary, size: 20),
                              SizedBox(width: AppTheme.spacing.sm),
                            ],
                            Text(
                              widget.label,
                              style: AppTheme.text.bodyLarge.copyWith(
                                color: AppTheme.colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
