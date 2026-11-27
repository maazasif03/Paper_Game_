/// Phase 11 — Gesture comparison box inside the Result Card.
///
/// Displays You vs AI gesture emojis + labels.
/// Presentation-only: no real gesture data, no comparison logic.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'demo_result_config.dart';

class ResultGestureComparison extends StatefulWidget {
  const ResultGestureComparison({
    super.key,
    required this.playerGesture,
    required this.aiGesture,
    required this.entranceAnimation,
  });

  final DemoGesture playerGesture;
  final DemoGesture aiGesture;

  /// Driven by the parent's stagger controller (0–1).
  /// Opacity + slide fade tied to this value.
  final Animation<double> entranceAnimation;

  @override
  State<ResultGestureComparison> createState() =>
      _ResultGestureComparisonState();
}

class _ResultGestureComparisonState extends State<ResultGestureComparison>
    with TickerProviderStateMixin {
  // Player emoji: scale 1.0 → 1.1 → 1.0, 2s, delay 0ms
  late final AnimationController _playerPulseController;
  // AI emoji:     scale 1.0 → 1.1 → 1.0, 2s, delay ~400ms (controller offset)
  late final AnimationController _aiPulseController;

  @override
  void initState() {
    super.initState();

    _playerPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    // Offset AI by 400ms using AnimationController value offset
    _aiPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    // Start at value 0.2 (≈ 400ms into a 2000ms cycle) so it's offset from player
    _aiPulseController.value = 0.2;
    _aiPulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _playerPulseController.dispose();
    _aiPulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: widget.entranceAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(widget.entranceAnimation),
        child: _buildBox(),
      ),
    );
  }

  Widget _buildBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.glass.white4,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: _buildGestureSide(
              gesture: widget.aiGesture,
              label: 'AI',
              pulseController: _aiPulseController,
              shadowColor: const Color(0x997C3AED),
            ),
          ),
          const SizedBox(width: 24),
          _buildVsLabel(),
          const SizedBox(width: 24),
          Flexible(
            child: _buildGestureSide(
              gesture: widget.playerGesture,
              label: 'You',
              pulseController: _playerPulseController,
              shadowColor: const Color(0x9906B6D4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGestureSide({
    required DemoGesture gesture,
    required String label,
    required AnimationController pulseController,
    required Color shadowColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: pulseController,
          builder: (context, _) {
            final scale = 1.0 + (0.1 * pulseController.value);
            return Transform.scale(
              scale: scale,
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(color: shadowColor, blurRadius: 14),
                  ],
                ),
                child: Text(
                  gesture.emoji,
                  style: const TextStyle(fontSize: 48),
                  semanticsLabel: '',
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          '$label — ${gesture.displayName}',
          style: AppTheme.text.bodySmall.copyWith(
            fontSize: 11,
            color: const Color(0xFF475569),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildVsLabel() {
    return Text(
      'VS',
      style: AppTheme.text.labelOrbitron.copyWith(
        fontSize: 10,
        color: const Color(0xFF1E293B),
      ),
    );
  }
}
