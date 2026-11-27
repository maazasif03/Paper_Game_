/// Phase 11 — Result Card.
///
/// The visual card inside the Result Overlay.
/// Contains: emoji + aura, label, subtitle, gesture comparison, action buttons.
/// Presentation-only. No game logic.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import 'demo_result_config.dart';
import 'result_confetti.dart';
import 'result_gesture_comparison.dart';

class ResultCard extends StatefulWidget {
  const ResultCard({
    super.key,
    required this.config,
    required this.cardEntranceAnimation,
    required this.onPlayAgain,
    required this.onBackToHome,
  });

  final DemoResultConfig config;

  /// Combined scale + slide animation driven by parent (0 → 1).
  final Animation<double> cardEntranceAnimation;

  final VoidCallback onPlayAgain;
  final VoidCallback onBackToHome;

  @override
  State<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<ResultCard> with TickerProviderStateMixin {
  // ── Result emoji animation ─────────────────────────────────────────────────
  late final AnimationController _emojiController;

  // ── Result aura (WIN only) ─────────────────────────────────────────────────
  late final AnimationController _auraController;

  // ── Internal content stagger ───────────────────────────────────────────────
  // label 80ms, subtitle 130ms, comparison 180ms, buttons 240ms
  // Over a 350ms window → fractions of 350ms
  late final AnimationController _contentStaggerController;
  late final Animation<double> _labelAnim;
  late final Animation<double> _subtitleAnim;
  late final Animation<double> _comparisonAnim;
  late final Animation<double> _buttonsAnim;

  @override
  void initState() {
    super.initState();

    // Stagger controller (350ms total)
    _contentStaggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _labelAnim = CurvedAnimation(
      parent: _contentStaggerController,
      curve: const Interval(80 / 350, 1.0, curve: Curves.easeOut),
    );
    _subtitleAnim = CurvedAnimation(
      parent: _contentStaggerController,
      curve: const Interval(130 / 350, 1.0, curve: Curves.easeOut),
    );
    _comparisonAnim = CurvedAnimation(
      parent: _contentStaggerController,
      curve: const Interval(180 / 350, 1.0, curve: Curves.easeOut),
    );
    _buttonsAnim = CurvedAnimation(
      parent: _contentStaggerController,
      curve: const Interval(240 / 350, 1.0, curve: Curves.easeOut),
    );

    // Emoji animation — loop
    _emojiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Aura animation — 1.8s loop
    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _startAnimations();

    // Start content stagger immediately so buttons are rendered
    // at full opacity well before user interaction.
    _contentStaggerController.forward();

    widget.cardEntranceAnimation.addListener(_onCardEntrance);
  }

  void _onCardEntrance() {
    // Kept for potential future use (e.g., chained entrance logic in Phase 17).
  }

  void _startAnimations() {
    switch (widget.config.resultType) {
      case DemoResultType.win:
        // WIN: TweenSequence loop — scale 1.0→1.25, rotate -8°, scale 0.95 rotate +8°, scale 1.1, scale 1.0
        _emojiController.repeat();
        _auraController.repeat(reverse: true);
        break;
      case DemoResultType.lose:
        // LOSE: opacity 1→0.6→1, 2s loop
        _emojiController.repeat(reverse: true);
        break;
      case DemoResultType.draw:
        // DRAW: scale 1.0→1.12→1.0, 2s loop
        _emojiController.repeat(reverse: true);
        break;
    }
  }

  @override
  void dispose() {
    widget.cardEntranceAnimation.removeListener(_onCardEntrance);
    _emojiController.dispose();
    _auraController.dispose();
    _contentStaggerController.dispose();
    super.dispose();
  }

  // ── Emoji animation builder ────────────────────────────────────────────────

  Widget _buildEmoji() {
    switch (widget.config.resultType) {
      case DemoResultType.win:
        return _buildWinEmoji();
      case DemoResultType.lose:
        return _buildLoseEmoji();
      case DemoResultType.draw:
        return _buildDrawEmoji();
    }
  }

  // WIN: scale 1.0→1.25, rotate -8°→+8° loop via TweenSequence
  Widget _buildWinEmoji() {
    final scaleTween = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 0.95), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.1), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.1, end: 1.0), weight: 25),
    ]).animate(_emojiController);

    final rotateTween = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: -8 * math.pi / 180), weight: 25),
      TweenSequenceItem(
          tween: Tween(begin: -8 * math.pi / 180, end: 8 * math.pi / 180),
          weight: 25),
      TweenSequenceItem(
          tween: Tween(begin: 8 * math.pi / 180, end: 0.0), weight: 50),
    ]).animate(_emojiController);

    return AnimatedBuilder(
      animation: _emojiController,
      builder: (context, _) {
        return Transform.rotate(
          angle: rotateTween.value,
          child: Transform.scale(
            scale: scaleTween.value,
            child: _emojiText(),
          ),
        );
      },
    );
  }

  // LOSE: opacity 1→0.6→1
  Widget _buildLoseEmoji() {
    final opacityTween = Tween<double>(begin: 1.0, end: 0.6);
    return AnimatedBuilder(
      animation: _emojiController,
      builder: (context, _) {
        return Opacity(
          opacity: opacityTween.evaluate(_emojiController),
          child: _emojiText(),
        );
      },
    );
  }

  // DRAW: scale 1.0→1.12→1.0
  Widget _buildDrawEmoji() {
    final scaleTween = Tween<double>(begin: 1.0, end: 1.12);
    return AnimatedBuilder(
      animation: _emojiController,
      builder: (context, _) {
        return Transform.scale(
          scale: scaleTween.evaluate(_emojiController),
          child: _emojiText(),
        );
      },
    );
  }

  Widget _emojiText() {
    return Text(
      widget.config.emoji,
      style: const TextStyle(fontSize: 72),
      semanticsLabel: '',
    );
  }

  // ── Aura (WIN only) ────────────────────────────────────────────────────────

  Widget _buildAura() {
    if (widget.config.resultType != DemoResultType.win) return const SizedBox();

    final scaleTween = Tween<double>(begin: 1.0, end: 1.4);
    final opacityTween = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.4, end: 0.7), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 0.7, end: 0.4), weight: 50),
    ]);

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _auraController,
        builder: (context, _) {
          return Transform.scale(
            scale: scaleTween.evaluate(_auraController),
            child: Opacity(
              opacity: opacityTween.evaluate(_auraController),
              child: Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0x4D22C55E), // 30%
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Label ──────────────────────────────────────────────────────────────────

  Widget _buildLabel() {
    return FadeTransition(
      opacity: _labelAnim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(_labelAnim),
        child: ExcludeSemantics(
          child: Text(
            widget.config.label,
            textAlign: TextAlign.center,
            style: AppTheme.text.displaySmall.copyWith(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: widget.config.resultColor,
              letterSpacing: 30 * 0.06,
              shadows: [
                Shadow(
                  color: widget.config.glowColor,
                  blurRadius: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Subtitle ───────────────────────────────────────────────────────────────

  Widget _buildSubtitle() {
    return FadeTransition(
      opacity: _subtitleAnim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(_subtitleAnim),
        child: Text(
          widget.config.subtitle,
          textAlign: TextAlign.center,
          style: AppTheme.text.bodySmall.copyWith(
            fontSize: 12,
            color: const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  // ── Buttons ────────────────────────────────────────────────────────────────

  Widget _buildButtons() {
    return FadeTransition(
      opacity: _buttonsAnim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(_buttonsAnim),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrimaryButton(
              key: const Key('overlay_play_again'),
              label: '↺  Play Again',
              onPressed: widget.onPlayAgain,
              height: 58,
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              key: const Key('overlay_back_to_home'),
              label: 'Back to Home',
              onPressed: widget.onBackToHome,
              height: 58,
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final config = widget.config;

    return AnimatedBuilder(
      animation: widget.cardEntranceAnimation,
      builder: (context, child) {
        final scaleValue = Tween<double>(begin: 0.6, end: 1.0)
            .evaluate(widget.cardEntranceAnimation);
        final slideValue = Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).evaluate(widget.cardEntranceAnimation);

        return Transform.translate(
          offset: Offset(
            0,
            slideValue.dy *
                MediaQuery.sizeOf(context).height *
                0.12,
          ),
          child: Transform.scale(
            scale: scaleValue,
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: config.backgroundGradient,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: config.borderColor),
          boxShadow: [
            // Result glow
            BoxShadow(color: config.glowColor, blurRadius: 60),
            // Dark depth shadow
            const BoxShadow(
              color: Color(0x99000000), // #000 60%
              blurRadius: 64,
              offset: Offset(0, 24),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Confetti layer — WIN only, behind content
              if (config.resultType == DemoResultType.win)
                const Positioned.fill(
                  child: ExcludeSemantics(child: ResultConfetti()),
                ),
              // Card content
              LayoutBuilder(
                builder: (context, constraints) {
                  // Reduce padding on compact screens to avoid overflow
                  final isCompact = constraints.maxWidth < 340;
                  final cardPad = isCompact ? 20.0 : 32.0;
                  final emojiBoxSize = isCompact ? 96.0 : 120.0;
                  final vGap1 = isCompact ? 10.0 : 16.0;
                  final vGap2 = isCompact ? 16.0 : 28.0;
                  final vGap3 = isCompact ? 16.0 : 24.0;

                  return Padding(
                    padding: EdgeInsets.all(cardPad),
                    child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Emoji + aura ───────────────────────────────────────
                    Center(
                      child: SizedBox(
                        width: emojiBoxSize,
                        height: emojiBoxSize,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            _buildAura(),
                            _buildEmoji(),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: vGap1),

                    // ── Result label ───────────────────────────────────────
                    _buildLabel(),

                    const SizedBox(height: 8),

                    // ── Subtitle ───────────────────────────────────────────
                    _buildSubtitle(),

                    SizedBox(height: vGap2),

                    // ── Gesture comparison ─────────────────────────────────
                    ResultGestureComparison(
                      playerGesture: config.playerGesture,
                      aiGesture: config.aiGesture,
                      entranceAnimation: _comparisonAnim,
                    ),

                    SizedBox(height: vGap3),

                    // ── Action buttons ─────────────────────────────────────
                    _buildButtons(),
                  ],
                ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
