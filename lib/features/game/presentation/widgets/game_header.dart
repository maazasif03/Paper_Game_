import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/routes/navigation_helpers.dart';
import '../../../../core/theme/app_theme.dart';
import '../game_ui_phase.dart';

class GameHeader extends StatefulWidget {
  const GameHeader({
    super.key,
    required this.phase,
    // Presentation-only scores — always 0 in Phase 10.
    // Real score state belongs to Phase 17/18.
    this.playerScore = 0,
    this.aiScore = 0,
    this.playerScoreFlash = false,
    this.aiScoreFlash = false,
  });

  final GameUiPhase phase;
  final int playerScore;
  final int aiScore;
  final bool playerScoreFlash;
  final bool aiScoreFlash;

  @override
  State<GameHeader> createState() => _GameHeaderState();
}

class _GameHeaderState extends State<GameHeader>
    with TickerProviderStateMixin {
  // Camera icon rotation — only active during detecting/countdown/go/thinking
  late AnimationController _cameraRotationController;

  // Score flash animations — reusable for Phase 17/18
  late AnimationController _playerFlashController;
  late AnimationController _aiFlashController;

  @override
  void initState() {
    super.initState();
    _cameraRotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _playerFlashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _aiFlashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _updateCameraAnimation();
  }

  @override
  void didUpdateWidget(GameHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) {
      _updateCameraAnimation();
    }
    if (!oldWidget.playerScoreFlash && widget.playerScoreFlash) {
      _playerFlashController.forward(from: 0);
    }
    if (!oldWidget.aiScoreFlash && widget.aiScoreFlash) {
      _aiFlashController.forward(from: 0);
    }
  }

  void _updateCameraAnimation() {
    final shouldAnimate = widget.phase == GameUiPhase.detecting ||
        widget.phase == GameUiPhase.countdown ||
        widget.phase == GameUiPhase.go ||
        widget.phase == GameUiPhase.thinking;
    if (shouldAnimate) {
      _cameraRotationController.repeat();
    } else {
      _cameraRotationController.stop();
      _cameraRotationController.reset();
    }
  }

  @override
  void dispose() {
    _cameraRotationController.dispose();
    _playerFlashController.dispose();
    _aiFlashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Top padding: on phones the screen is already inside SafeArea from
    // GameScreen, so we use a modest gap. On compact screens reduce it further.
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 360;
    final isTablet = screenWidth >= 600;
    final topPad = isCompact ? 8.0 : 16.0;
    final hPad = isTablet ? 32.0 : 24.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildExitButton(context),
          // Flexible so the scoreboard never forces the row to overflow
          Flexible(child: _buildScoreboard()),
          _buildCameraIcon(),
        ],
      ),
    );
  }

  // ── Exit button ──────────────────────────────────────────────────────────────

  Widget _buildExitButton(BuildContext context) {
    return Semantics(
      label: 'Exit game',
      button: true,
      child: _PressableIconBox(
        size: 40,
        borderRadius: 12,
        backgroundColor: const Color(0x0DFFFFFF), // white 5%
        borderColor: const Color(0x1AFFFFFF),     // white 10%
        onTap: () => NavigationHelper.returnToHome(context),
        child: const Icon(
          Icons.close_rounded,
          size: 18,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }

  // ── Scoreboard ───────────────────────────────────────────────────────────────

  Widget _buildScoreboard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Reduce gap between score columns when available width is tight
        final gap = constraints.maxWidth < 200 ? 10.0 : 20.0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildScoreColumn(
              label: 'You',
              score: widget.playerScore,
              color: const Color(0xFF67E8F9),
              flashController: _playerFlashController,
              flashColor: const Color(0xFF22C55E),
            ),
            SizedBox(width: gap),
            Text(
              'VS',
              style: AppTheme.text.headingSmall.copyWith(
                fontSize: 11,
                color: const Color(0xFF334155),
              ),
            ),
            SizedBox(width: gap),
            _buildScoreColumn(
              label: 'AI',
              score: widget.aiScore,
              color: const Color(0xFFA78BFA),
              flashController: _aiFlashController,
              flashColor: const Color(0xFFEF4444),
            ),
          ],
        );
      },
    );
  }

  Widget _buildScoreColumn({
    required String label,
    required int score,
    required Color color,
    required AnimationController flashController,
    required Color flashColor,
  }) {
    // Score flash animation: scale 1.0 → 1.5 → 1.0, reusable for Phase 17/18
    final scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.5, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: flashController, curve: Curves.easeInOut));

    final colorAnim = ColorTween(begin: color, end: flashColor)
        .animate(CurvedAnimation(parent: flashController, curve: Curves.easeInOut));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: flashController,
          builder: (context, child) {
            return Transform.scale(
              scale: scaleAnim.value,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$score',
                  style: AppTheme.text.displaySmall.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: colorAnim.value ?? color,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTheme.text.caption.copyWith(
            fontSize: 10,
            color: const Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  // ── Camera icon ──────────────────────────────────────────────────────────────

  Widget _buildCameraIcon() {
    return AnimatedBuilder(
      animation: _cameraRotationController,
      builder: (context, child) {
        final angle = _cameraRotationController.value * 2 * math.pi;
        return Transform.rotate(
          angle: angle,
          child: child,
        );
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0x267C3AED), // #7C3AED 15%
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x4D7C3AED)), // 30%
        ),
        child: const Center(
          child: Icon(
            Icons.videocam_rounded,
            size: 18,
            color: Color(0xFFA78BFA),
          ),
        ),
      ),
    );
  }
}

// ── Reusable pressable icon box ────────────────────────────────────────────────

class _PressableIconBox extends StatefulWidget {
  const _PressableIconBox({
    required this.size,
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
    required this.child,
  });

  final double size;
  final double borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_PressableIconBox> createState() => _PressableIconBoxState();
}

class _PressableIconBoxState extends State<_PressableIconBox> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.9 : (_hovered ? 1.05 : 1.0);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: AppTheme.animations.fast,
          curve: Curves.easeOutCubic,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: widget.borderColor),
            ),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}
