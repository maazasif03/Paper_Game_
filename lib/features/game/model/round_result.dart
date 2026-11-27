// lib/features/game/model/round_result.dart
//
// Phase 17 — Game Engine Models & Enums
//
// Strongly-typed domain models for round outcomes, round results, and score tracking.

import 'package:flutter/foundation.dart';
import 'gesture_result.dart';

/// The three possible outcomes of a Rock-Paper-Scissors round.
enum RoundOutcome {
  /// The player's gesture beats the computer's gesture.
  win,

  /// The computer's gesture beats the player's gesture.
  lose,

  /// Both player and computer chose identical gestures.
  draw;

  bool get isWin => this == RoundOutcome.win;
  bool get isLose => this == RoundOutcome.lose;
  bool get isDraw => this == RoundOutcome.draw;

  String get displayName {
    switch (this) {
      case RoundOutcome.win:  return 'WIN';
      case RoundOutcome.lose: return 'LOSE';
      case RoundOutcome.draw: return 'DRAW';
    }
  }
}

/// Immutable record of a completed round.
@immutable
class RoundResult {
  const RoundResult({
    required this.roundNumber,
    required this.playerGesture,
    required this.computerGesture,
    required this.outcome,
    required this.timestamp,
  });

  /// Sequential round number (1, 2, 3...).
  final int roundNumber;

  /// The player's valid gesture (ROCK, PAPER, or SCISSORS).
  final GestureType playerGesture;

  /// The computer's generated gesture (ROCK, PAPER, or SCISSORS).
  final GestureType computerGesture;

  /// The calculated round outcome (WIN, LOSE, or DRAW).
  final RoundOutcome outcome;

  /// Wall-clock timestamp when the round was evaluated.
  final DateTime timestamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoundResult &&
          runtimeType == other.runtimeType &&
          roundNumber == other.roundNumber &&
          playerGesture == other.playerGesture &&
          computerGesture == other.computerGesture &&
          outcome == other.outcome &&
          timestamp == other.timestamp;

  @override
  int get hashCode => Object.hash(
        roundNumber,
        playerGesture,
        computerGesture,
        outcome,
        timestamp,
      );

  @override
  String toString() =>
      'RoundResult(#$roundNumber: Player=$playerGesture vs AI=$computerGesture -> ${outcome.displayName})';
}

/// Immutable score tracker for player wins, computer wins, and draws.
@immutable
class GameScore {
  const GameScore({
    this.playerWins = 0,
    this.computerWins = 0,
    this.draws = 0,
  });

  /// Total rounds won by the player.
  final int playerWins;

  /// Total rounds won by the computer.
  final int computerWins;

  /// Total rounds that ended in a draw.
  final int draws;

  /// Total completed rounds.
  int get totalRounds => playerWins + computerWins + draws;

  /// Returns a new [GameScore] with the score updated for the given [outcome].
  GameScore record(RoundOutcome outcome) {
    switch (outcome) {
      case RoundOutcome.win:
        return copyWith(playerWins: playerWins + 1);
      case RoundOutcome.lose:
        return copyWith(computerWins: computerWins + 1);
      case RoundOutcome.draw:
        return copyWith(draws: draws + 1);
    }
  }

  /// Initial score with all zeros.
  static const GameScore zero = GameScore();

  GameScore copyWith({
    int? playerWins,
    int? computerWins,
    int? draws,
  }) {
    return GameScore(
      playerWins: playerWins ?? this.playerWins,
      computerWins: computerWins ?? this.computerWins,
      draws: draws ?? this.draws,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameScore &&
          runtimeType == other.runtimeType &&
          playerWins == other.playerWins &&
          computerWins == other.computerWins &&
          draws == other.draws;

  @override
  int get hashCode => Object.hash(playerWins, computerWins, draws);

  @override
  String toString() =>
      'GameScore(Player: $playerWins, AI: $computerWins, Draws: $draws, Total: $totalRounds)';
}

