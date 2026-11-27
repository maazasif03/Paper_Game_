// lib/features/game/domain/game_rules.dart
//
// Phase 17 — Rock-Paper-Scissors Game Rules
//
// Pure winner-calculation logic independent of UI widgets and state.

import '../model/gesture_result.dart';
import '../model/round_result.dart';

/// Pure Rock-Paper-Scissors game rules evaluator.
class GameRules {
  const GameRules();

  /// Evaluates the outcome for [player] against [computer].
  ///
  /// Game Rules:
  /// | Player   | Computer | Outcome |
  /// |----------|----------|---------|
  /// | ROCK     | SCISSORS | WIN     |
  /// | ROCK     | PAPER    | LOSE    |
  /// | ROCK     | ROCK     | DRAW    |
  /// | PAPER    | ROCK     | WIN     |
  /// | PAPER    | SCISSORS | LOSE    |
  /// | PAPER    | PAPER    | DRAW    |
  /// | SCISSORS | PAPER    | WIN     |
  /// | SCISSORS | ROCK     | LOSE    |
  /// | SCISSORS | SCISSORS | DRAW    |
  ///
  /// Throws [ArgumentError] if either gesture is not playable (e.g. [GestureType.unknown]).
  static RoundOutcome evaluate(GestureType player, GestureType computer) {
    if (!player.isPlayable || player == GestureType.unknown) {
      throw ArgumentError('Player gesture must be playable (got $player)');
    }
    if (!computer.isPlayable || computer == GestureType.unknown) {
      throw ArgumentError('Computer gesture must be playable (got $computer)');
    }

    if (player == computer) {
      return RoundOutcome.draw;
    }

    switch (player) {
      case GestureType.rock:
        return (computer == GestureType.scissors)
            ? RoundOutcome.win
            : RoundOutcome.lose;

      case GestureType.paper:
        return (computer == GestureType.rock)
            ? RoundOutcome.win
            : RoundOutcome.lose;

      case GestureType.scissors:
        return (computer == GestureType.paper)
            ? RoundOutcome.win
            : RoundOutcome.lose;

      case GestureType.unknown:
        throw ArgumentError('Unexpected unknown gesture');
    }
  }
}

