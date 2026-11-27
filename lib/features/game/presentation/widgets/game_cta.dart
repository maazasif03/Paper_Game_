import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../game_ui_phase.dart';

/// CTA button area for the Game Screen.
/// Uses AnimatedSwitcher for label changes between phases.
/// Reuses the project's PrimaryButton design without creating a new widget.
class GameCta extends StatelessWidget {
  const GameCta({
    super.key,
    required this.phase,
    required this.onStartDetection,
    required this.onPlayAgain,
  });

  final GameUiPhase phase;
  final VoidCallback onStartDetection;
  final VoidCallback onPlayAgain;

  bool get _isEnabled =>
      phase == GameUiPhase.idle || phase == GameUiPhase.revealed;

  String get _label {
    switch (phase) {
      case GameUiPhase.idle:      return 'Start Detection';
      case GameUiPhase.detecting: return 'Detecting...';
      case GameUiPhase.countdown: return 'Get Ready...';
      case GameUiPhase.go:        return 'Show Gesture';
      case GameUiPhase.thinking:  return 'AI thinking...';
      case GameUiPhase.revealed:  return 'Play Again';
    }
  }

  IconData? get _icon {
    if (phase == GameUiPhase.idle) return Icons.play_arrow_rounded;
    if (phase == GameUiPhase.revealed) return Icons.replay_rounded;
    return null;
  }

  void _handleTap() {
    if (phase == GameUiPhase.idle) onStartDetection();
    if (phase == GameUiPhase.revealed) onPlayAgain();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 360;
    final isTablet = screenWidth >= 600;
    final hPad = isTablet ? 32.0 : 24.0;
    final bottomPad = isCompact ? 24.0 : 32.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, bottomPad),
      child: Semantics(
        label: _semanticLabel,
        button: true,
        enabled: _isEnabled,
        excludeSemantics: true,
        child: AnimatedSwitcher(
          duration: AppTheme.animations.normal,
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeOut,
          child: KeyedSubtree(
            key: ValueKey(phase),
            child: _GamePrimaryButton(
              label: _label,
              icon: _icon,
              isEnabled: _isEnabled,
              onTap: _handleTap,
            ),
          ),
        ),
      ),
    );
  }

  String get _semanticLabel {
    if (phase == GameUiPhase.idle) return 'Start detection';
    if (phase == GameUiPhase.revealed) return 'Play again';
    return _label;
  }
}

/// Inline primary button styled to match Phase 4 PrimaryButton
/// but with a disabled state that dims the gradient.
/// Does NOT duplicate PrimaryButton — it adapts the same visual system
/// without requiring isDisabled prop changes to the shared widget.
class _GamePrimaryButton extends StatefulWidget {
  const _GamePrimaryButton({
    required this.label,
    required this.isEnabled,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isEnabled;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  State<_GamePrimaryButton> createState() => _GamePrimaryButtonState();
}

class _GamePrimaryButtonState extends State<_GamePrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = (_pressed && widget.isEnabled) ? 0.96 : 1.0;

    return GestureDetector(
      onTapDown: widget.isEnabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.isEnabled ? (_) => setState(() => _pressed = false) : null,
      onTap: widget.isEnabled ? widget.onTap : null,
      onTapCancel: widget.isEnabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: scale,
        duration: AppTheme.animations.fast,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: widget.isEnabled ? 1.0 : 1.0, // opacity handled via gradient
          duration: AppTheme.animations.fast,
          child: Container(
            width: double.infinity,
            height: 58,
            decoration: BoxDecoration(
              // Disabled: gradient at 25% opacity
              gradient: LinearGradient(
                colors: widget.isEnabled
                    ? const [Color(0xFF7C3AED), Color(0xFF2563EB)]
                    : [
                        const Color(0xFF7C3AED).withAlpha(64),
                        const Color(0xFF2563EB).withAlpha(64),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radii.buttonRadius),
              boxShadow: widget.isEnabled
                  ? [AppTheme.shadows.primaryGlow]
                  : null, // No glow when disabled
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: Colors.white, size: 20),
                    SizedBox(width: AppTheme.spacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      style: AppTheme.text.buttonText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
