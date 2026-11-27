// lib/features/game/model/game_state.dart
//
// Phase 18 — Battle Game State Model
//
// Strongly-typed immutable state exposed by [GameViewModel].

import 'package:flutter/foundation.dart';
import 'round_result.dart';

/// High-level phases for the Gesture Battle game loop.
enum BattlePhase {
  /// Ready and waiting for the player to present a gesture.
  ready,

  /// Round is evaluating / being processed.
  playing,

  /// Outcome has been calculated; result overlay is displayed.
  result,
}

/// Immutable reactive snapshot of the game session.
@immutable
class BattleGameState {
  const BattleGameState({
    this.phase = BattlePhase.ready,
    this.playerScore = 0,
    this.computerScore = 0,
    this.drawCount = 0,
    this.totalRounds = 0,
    this.currentRoundNumber = 0,
    this.currentRoundResult,
    this.showResultOverlay = false,
    this.currentStreak = 0,
    this.highestStreak = 0,
  });

  /// Current phase of the battle loop.
  final BattlePhase phase;

  /// Player's cumulative score this session.
  final int playerScore;

  /// Computer's cumulative score this session.
  final int computerScore;

  /// Cumulative draws this session.
  final int drawCount;

  /// Total completed rounds this session.
  final int totalRounds;

  /// Sequential number of the current or most recent round.
  final int currentRoundNumber;

  /// Result of the current or most recently completed round.
  final RoundResult? currentRoundResult;

  /// Whether the result overlay (WIN / LOSE / DRAW) should be presented.
  final bool showResultOverlay;

  /// Active consecutive win streak.
  final int currentStreak;

  /// All-time highest win streak.
  final int highestStreak;

  /// True if the game is ready to accept a fresh player gesture.
  bool get isReady => phase == BattlePhase.ready;

  /// Initial idle/ready game state.
  static const BattleGameState initial = BattleGameState();

  BattleGameState copyWith({
    BattlePhase? phase,
    int? playerScore,
    int? computerScore,
    int? drawCount,
    int? totalRounds,
    int? currentRoundNumber,
    RoundResult? currentRoundResult,
    bool? showResultOverlay,
    int? currentStreak,
    int? highestStreak,
  }) {
    return BattleGameState(
      phase: phase ?? this.phase,
      playerScore: playerScore ?? this.playerScore,
      computerScore: computerScore ?? this.computerScore,
      drawCount: drawCount ?? this.drawCount,
      totalRounds: totalRounds ?? this.totalRounds,
      currentRoundNumber: currentRoundNumber ?? this.currentRoundNumber,
      currentRoundResult: currentRoundResult ?? this.currentRoundResult,
      showResultOverlay: showResultOverlay ?? this.showResultOverlay,
      currentStreak: currentStreak ?? this.currentStreak,
      highestStreak: highestStreak ?? this.highestStreak,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BattleGameState &&
          runtimeType == other.runtimeType &&
          phase == other.phase &&
          playerScore == other.playerScore &&
          computerScore == other.computerScore &&
          drawCount == other.drawCount &&
          totalRounds == other.totalRounds &&
          currentRoundNumber == other.currentRoundNumber &&
          currentRoundResult == other.currentRoundResult &&
          showResultOverlay == other.showResultOverlay &&
          currentStreak == other.currentStreak &&
          highestStreak == other.highestStreak;

  @override
  int get hashCode => Object.hash(
        phase,
        playerScore,
        computerScore,
        drawCount,
        totalRounds,
        currentRoundNumber,
        currentRoundResult,
        showResultOverlay,
        currentStreak,
        highestStreak,
      );

  @override
  String toString() =>
      'BattleGameState(phase: ${phase.name}, Player: $playerScore, AI: $computerScore, '
      'Draws: $drawCount, Round: #$currentRoundNumber, Overlay: $showResultOverlay, '
      'Streak: $currentStreak)';
}

