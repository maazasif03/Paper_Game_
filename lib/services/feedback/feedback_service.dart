// lib/services/feedback/feedback_service.dart
//
// Phase 18 — Audio and Haptic Feedback Service
//
// Manages tactile haptics and audio feedback hooks for game round outcomes
// and lifecycle events.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/game/model/round_result.dart';

/// Riverpod provider for [FeedbackService].
final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  return FeedbackService();
});

/// Service providing haptic and audio feedback during gameplay.
class FeedbackService {
  FeedbackService({
    this.hapticsEnabled = true,
    this.soundEnabled = true,
  });

  /// Whether tactile haptic vibration is enabled.
  bool hapticsEnabled;

  /// Whether audio sound effects are enabled.
  bool soundEnabled;

  /// Tracks the last round for which feedback was emitted to prevent duplicates.
  int _lastFeedbackRound = -1;

  /// Triggers outcome feedback (Win: heavy impact, Lose: vibration, Draw: medium impact).
  Future<void> playOutcomeFeedback(RoundOutcome outcome, [int roundNumber = -1]) async {
    if (roundNumber != -1 && roundNumber == _lastFeedbackRound) {
      return; // Deduplicate feedback for the same round
    }
    if (roundNumber != -1) {
      _lastFeedbackRound = roundNumber;
    }

    if (hapticsEnabled) {
      try {
        switch (outcome) {
          case RoundOutcome.win:
            await HapticFeedback.heavyImpact();
            break;
          case RoundOutcome.lose:
            await HapticFeedback.vibrate();
            break;
          case RoundOutcome.draw:
            await HapticFeedback.mediumImpact();
            break;
        }
      } catch (_) {}
    }

    if (soundEnabled) {
      // Audio playback architecture: Prepared for sound effect assets.
      // Built without third-party audio packages to avoid bundle bloat
      // until actual .mp3/.wav sound assets are provided.
    }
  }

  /// Triggers light haptic feedback when starting a fresh round.
  Future<void> playNewRoundFeedback() async {
    if (hapticsEnabled) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }
  }

  /// Triggers selection feedback when a valid hand gesture is locked in.
  Future<void> playGestureRecognizedFeedback() async {
    if (hapticsEnabled) {
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {}
    }
  }

  /// Resets the deduplication tracker.
  void reset() {
    _lastFeedbackRound = -1;
  }
}

