// lib/features/game/domain/game_engine.dart
//
// Phase 17 — Game Engine
//
// Pure Dart game engine orchestrating round lifecycle, score tracking,
// duplicate round prevention, and result generation.

import '../model/gesture_result.dart';
import '../model/round_result.dart';
import 'computer_gesture_generator.dart';
import 'game_rules.dart';

/// Lifecycle state of a game round.
enum RoundLifecycle {
  /// Ready to evaluate a new round when a stabilized player gesture is provided.
  ready,

  /// A round has completed and is being presented; duplicate evaluations are blocked.
  completed,
}

/// Pure Dart Game Engine managing Rock-Paper-Scissors gameplay.
class GameEngine {
  GameEngine({ComputerGestureGenerator? computerGenerator})
      : _computerGenerator =
            computerGenerator ?? RandomComputerGestureGenerator();

  final ComputerGestureGenerator _computerGenerator;

  GameScore _score = GameScore.zero;
  int _roundCount = 0;
  RoundLifecycle _lifecycle = RoundLifecycle.ready;
  RoundResult? _lastResult;

  /// Current cumulative game score.
  GameScore get score => _score;

  /// Total number of evaluated rounds.
  int get roundCount => _roundCount;

  /// Current round lifecycle status.
  RoundLifecycle get lifecycle => _lifecycle;

  /// The outcome of the most recent round, if any.
  RoundResult? get lastResult => _lastResult;

  /// True if the engine is ready to accept a player move for a new round.
  bool get isReadyForNewRound => _lifecycle == RoundLifecycle.ready;

  /// Plays a round using the provided [playerGesture].
  ///
  /// - Rejects gestures that are not playable or [GestureType.unknown] (returns null).
  /// - Blocks duplicate execution if current lifecycle is not [RoundLifecycle.ready] (returns null).
  /// - An optional [forcedComputerGesture] can be provided for testing.
  /// - Generates computer move, evaluates rules, updates scores, marks lifecycle as completed.
  RoundResult? playRound({
    required GestureType playerGesture,
    GestureType? forcedComputerGesture,
    DateTime? timestamp,
  }) {
    // 1. Guard against non-ready lifecycle (prevents duplicate execution)
    if (_lifecycle != RoundLifecycle.ready) {
      return null;
    }

    // 2. Reject UNKNOWN or non-playable gestures safely
    if (!playerGesture.isPlayable || playerGesture == GestureType.unknown) {
      return null;
    }

    // 3. Determine computer move
    final computerGesture =
        forcedComputerGesture ?? _computerGenerator.generate();
    if (!computerGesture.isPlayable || computerGesture == GestureType.unknown) {
      throw StateError(
          'Computer generator returned non-playable gesture: $computerGesture');
    }

    // 4. Calculate outcome
    final outcome = GameRules.evaluate(playerGesture, computerGesture);

    // 5. Update round count and score
    _roundCount++;
    _score = _score.record(outcome);

    // 6. Create immutable round result
    final result = RoundResult(
      roundNumber: _roundCount,
      playerGesture: playerGesture,
      computerGesture: computerGesture,
      outcome: outcome,
      timestamp: timestamp ?? DateTime.now(),
    );

    _lastResult = result;
    _lifecycle = RoundLifecycle.completed;

    return result;
  }

  /// Prepares the engine for the next round.
  /// Call this when the user taps "Play Again" or the result overlay is dismissed.
  void startNewRound() {
    _lifecycle = RoundLifecycle.ready;
  }

  /// Resets scores, round count, and lifecycle back to initial state.
  void resetScores() {
    _score = GameScore.zero;
    _roundCount = 0;
    _lifecycle = RoundLifecycle.ready;
    _lastResult = null;
  }
}

