// lib/features/game/presentation/widgets/game_move_comparison.dart
//
// Phase 16 — Move Comparison Row with Real Gesture Recognition
//
// Displays the AI move card (placeholder) and the Player move card.
// In Phase 16 the Player card shows the gesture recognized by
// GestureRecognitionViewModel — ROCK, PAPER, SCISSORS, or "Show your hand".
// No gesture is ever picked at random.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cards/move_card.dart';
import '../../model/gesture_result.dart';
import '../../viewmodel/gesture_recognition_viewmodel.dart';
import '../game_ui_phase.dart';

/// Move comparison row — reuses the Phase 4 MoveCard.
/// Watches [gestureResultProvider] to show the real recognized gesture.
class GameMoveComparison extends ConsumerWidget {
  const GameMoveComparison({
    super.key,
    required this.phase,
    this.handDetected = false,
  });

  final GameUiPhase phase;

  /// Whether a hand is currently present (used to clear the card when hand leaves).
  final bool handDetected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDetecting = phase == GameUiPhase.detecting;

    // Watch the stable gesture result.
    GestureResult gestureResult;
    try {
      gestureResult = ref.watch(gestureResultProvider);
    } catch (_) {
      gestureResult = const GestureResult.initial();
    }

    // Player card content:
    //  • During detection: show recognized gesture if stable, else show hand emoji.
    //  • When no hand: show nothing (? placeholder).
    //  • Other phases: empty (? placeholder).
    String? playerEmoji;
    String? playerName;

    if (isDetecting && handDetected) {
      if (gestureResult.isStable &&
          gestureResult.gesture.isPlayable) {
        playerEmoji = gestureResult.gesture.emoji;
        playerName  = gestureResult.gesture.displayName;
      } else if (gestureResult.isUnsupported) {
        playerEmoji = '❓';
        playerName  = 'Unsupported';
      } else {
        // Hand present but gesture is unknown or stabilizing.
        // Keep neutral placeholder — NEVER show an open hand emoji when unknown!
        playerEmoji = null;
        playerName  = 'Recognizing...';
      }
    } else if (phase == GameUiPhase.revealed) {
      if (gestureResult.gesture.isPlayable) {
        playerEmoji = gestureResult.gesture.emoji;
        playerName  = gestureResult.gesture.displayName;
      } else {
        playerEmoji = null;
        playerName  = 'UNKNOWN';
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          // AI Move card — placeholder until Phase 17.
          Expanded(
            child: _AnimatedMoveCard(
              isAI: true,
              gestureEmoji: null,
              gestureName: null,
            ),
          ),
          const SizedBox(width: 12),
          // VS label
          Text(
            'VS',
            style: AppTheme.text.headingSmall.copyWith(
              fontSize: 11,
              color: const Color(0xFF334155),
            ),
          ),
          const SizedBox(width: 12),
          // Player Move card
          Expanded(
            child: _AnimatedMoveCard(
              isAI: false,
              gestureEmoji: playerEmoji,
              gestureName: playerName,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps MoveCard with AnimatedSwitcher for gesture-change transitions.
/// Entrance: scale 0.3→1, rotation -10°→0°, 300ms spring-like.
/// Exit: scale 1→0.3, fade 1→0.
class _AnimatedMoveCard extends StatelessWidget {
  const _AnimatedMoveCard({
    required this.isAI,
    this.gestureEmoji,
    this.gestureName,
  });

  final bool isAI;
  final String? gestureEmoji;
  final String? gestureName;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.linear,
      switchOutCurve: Curves.linear,
      transitionBuilder: (child, animation) {
        final opacityAnim = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
          reverseCurve: Curves.easeIn,
        );
        final springAnim = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        );
        final rotationAnim = Tween<double>(
          begin: -10 * 3.14159 / 180,
          end: 0,
        ).animate(springAnim);
        final scaleAnim = Tween<double>(
          begin: 0.3,
          end: 1.0,
        ).animate(springAnim);
        return FadeTransition(
          opacity: opacityAnim,
          child: RotationTransition(
            turns: rotationAnim,
            child: ScaleTransition(scale: scaleAnim, child: child),
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey('${isAI}_${gestureEmoji ?? 'empty'}'),
        child: MoveCard(
          isAI: isAI,
          gestureEmoji: gestureEmoji,
          gestureName: gestureName,
        ),
      ),
    );
  }
}
