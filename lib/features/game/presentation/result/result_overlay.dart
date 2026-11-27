/// Phase 11 — Result Overlay.
///
/// Full-screen overlay rendered above the GameScreen.
/// Presentation-only: receives a [DemoResultConfig] and renders UI.
///
/// Contract for future phases:
///   Phase 17 (Game Engine) supplies real result data in the same shape.
///   Phase 18 (Riverpod Integration) wires production providers.
///   This widget does NOT calculate results, generate AI moves, or persist stats.
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/routes/app_routes.dart';
import 'demo_result_config.dart';
import 'result_card.dart';

/// Presentation API:
///
/// ```dart
/// ResultOverlay(
///   result: DemoResultType.win,
///   playerGesture: DemoGesture.rock,
///   aiGesture: DemoGesture.scissors,
///   onPlayAgain: () { ... },
///   onBackToHome: () { ... },
/// )
/// ```
///
/// Or use the [DemoResultConfig] factory directly:
///   ResultOverlay(config: DemoResultConfig.fromType(DemoResultType.win), ...)
class ResultOverlay extends StatefulWidget {
  ResultOverlay({
    super.key,
    required DemoResultType result,
    DemoGesture? playerGesture,
    DemoGesture? aiGesture,
    required this.onPlayAgain,
    required this.onBackToHome,
  }) : config = DemoResultConfig(
          resultType: result,
          emoji: DemoResultConfig.fromType(result).emoji,
          label: DemoResultConfig.fromType(result).label,
          subtitle: DemoResultConfig.fromType(result).subtitle,
          resultColor: DemoResultConfig.fromType(result).resultColor,
          glowColor: DemoResultConfig.fromType(result).glowColor,
          borderColor: DemoResultConfig.fromType(result).borderColor,
          backgroundGradient:
              DemoResultConfig.fromType(result).backgroundGradient,
          playerGesture:
              playerGesture ?? DemoResultConfig.fromType(result).playerGesture,
          aiGesture:
              aiGesture ?? DemoResultConfig.fromType(result).aiGesture,
        );

  /// Alternative constructor for pre-built config.
  const ResultOverlay.withConfig({
    super.key,
    required this.config,
    required this.onPlayAgain,
    required this.onBackToHome,
  });

  final DemoResultConfig config;
  final VoidCallback onPlayAgain;
  final VoidCallback onBackToHome;

  @override
  State<ResultOverlay> createState() => _ResultOverlayState();
}

class _ResultOverlayState extends State<ResultOverlay>
    with TickerProviderStateMixin {
  // ── Scrim entrance: opacity 0→1, 300ms easeOut ────────────────────────────
  late final AnimationController _scrimController;
  late final Animation<double> _scrimOpacity;

  // ── Card entrance: scale 0.6→1.0, slide +50→0px, 400ms spring-like ────────
  late final AnimationController _cardController;
  late final Animation<double> _cardEntrance;

  // ── Exit: opacity + scale out ─────────────────────────────────────────────
  late final AnimationController _exitController;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _exitScale;

  bool _isExiting = false;

  @override
  void initState() {
    super.initState();

    // Scrim
    _scrimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scrimOpacity = CurvedAnimation(
      parent: _scrimController,
      curve: Curves.easeOut,
    );

    // Card entrance — elastic/spring feel
    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _cardEntrance = CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutBack,
    );

    // Exit
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeOut),
    );
    _exitScale = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeOut),
    );

    // Entrance: scrim first, then card on next frame.
    _scrimController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cardController.forward();
    });
  }

  @override
  void dispose() {
    _scrimController.dispose();
    _cardController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  // ── Exit logic ─────────────────────────────────────────────────────────────

  /// Starts the exit animation visually, and calls [onComplete] after it ends.
  void _dismiss(VoidCallback onComplete) {
    if (_isExiting) return;
    _isExiting = true;

    // Play the exit animation for visual polish, then call the callback.
    // Using a status listener ensures the callback fires exactly once
    // when the animation controller reaches its end value.
    _exitController.forward();

    // Attach a one-shot status listener that fires when the animation ends.
    late final AnimationStatusListener listener;
    listener = (AnimationStatus status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        _exitController.removeStatusListener(listener);
        if (mounted) onComplete();
      }
    };
    _exitController.addStatusListener(listener);
  }

  void _handlePlayAgain() {
    _dismiss(widget.onPlayAgain);
  }

  void _handleBackToHome() {
    _dismiss(widget.onBackToHome);
  }

  // ── Back-button intercept ──────────────────────────────────────────────────

  // PopScope dismisses the overlay and stays on GameScreen.

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Don't let the OS back button pop the route — we intercept it.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handlePlayAgain();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_scrimOpacity, _exitController]),
        builder: (context, child) {
          final overlayOpacity = _isExiting
              ? _exitOpacity.value
              : _scrimOpacity.value;

          final cardScale =
              _isExiting ? _exitScale.value : 1.0;

          return Opacity(
            opacity: overlayOpacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: cardScale,
              child: child,
            ),
          );
        },
        child: _buildScrim(context),
      ),
    );
  }

  Widget _buildScrim(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Blurred scrim ────────────────────────────────────────────────
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  // #020510 at 88% opacity
                  color: Color(0xE1020510),
                ),
              ),
            ),
          ),
        ),

        // ── Result card ───────────────────────────────────────────────────
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Responsive max width per spec §42
              final isTablet = constraints.maxWidth >= 600;
              final maxWidth = isTablet ? 560.0 : double.infinity;
              const horizontalMargin = 24.0;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: horizontalMargin,
                      vertical: 24,
                    ),
                    child: ResultCard(
                      config: widget.config,
                      cardEntranceAnimation: _cardEntrance,
                      onPlayAgain: _handlePlayAgain,
                      onBackToHome: _handleBackToHome,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Convenience builder helper ────────────────────────────────────────────────

/// Inserts a [ResultOverlay] into the game screen stack.
/// Called from [GameScreen._buildBody] when overlay is visible.
///
/// [onPlayAgain] must dismiss the overlay (set _showOverlay = false).
/// [onBackToHome] must navigate to [AppRoutes.home] via go_router.
class ResultOverlayLayer extends StatelessWidget {
  const ResultOverlayLayer({
    super.key,
    required this.config,
    required this.onPlayAgain,
    required this.onBackToHome,
  });

  final DemoResultConfig config;
  final VoidCallback onPlayAgain;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    return ResultOverlay.withConfig(
      config: config,
      onPlayAgain: onPlayAgain,
      onBackToHome: onBackToHome,
    );
  }
}
