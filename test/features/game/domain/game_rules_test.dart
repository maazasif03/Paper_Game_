// test/features/game/domain/game_rules_test.dart
//
// Phase 17 — Rock-Paper-Scissors Rules Unit Tests

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/domain/game_rules.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';
import 'package:stone_paper/features/game/model/round_result.dart';

void main() {
  group('GameRules — All 9 combinations', () {
    // ── Winning combinations (3) ─────────────────────────────────────────────
    test('ROCK beats SCISSORS -> WIN', () {
      final outcome = GameRules.evaluate(GestureType.rock, GestureType.scissors);
      expect(outcome, RoundOutcome.win);
      expect(outcome.isWin, isTrue);
      expect(outcome.displayName, 'WIN');
    });

    test('PAPER beats ROCK -> WIN', () {
      final outcome = GameRules.evaluate(GestureType.paper, GestureType.rock);
      expect(outcome, RoundOutcome.win);
      expect(outcome.isWin, isTrue);
      expect(outcome.displayName, 'WIN');
    });

    test('SCISSORS beats PAPER -> WIN', () {
      final outcome = GameRules.evaluate(GestureType.scissors, GestureType.paper);
      expect(outcome, RoundOutcome.win);
      expect(outcome.isWin, isTrue);
      expect(outcome.displayName, 'WIN');
    });

    // ── Losing combinations (3) ──────────────────────────────────────────────
    test('ROCK loses to PAPER -> LOSE', () {
      final outcome = GameRules.evaluate(GestureType.rock, GestureType.paper);
      expect(outcome, RoundOutcome.lose);
      expect(outcome.isLose, isTrue);
      expect(outcome.displayName, 'LOSE');
    });

    test('PAPER loses to SCISSORS -> LOSE', () {
      final outcome = GameRules.evaluate(GestureType.paper, GestureType.scissors);
      expect(outcome, RoundOutcome.lose);
      expect(outcome.isLose, isTrue);
      expect(outcome.displayName, 'LOSE');
    });

    test('SCISSORS loses to ROCK -> LOSE', () {
      final outcome = GameRules.evaluate(GestureType.scissors, GestureType.rock);
      expect(outcome, RoundOutcome.lose);
      expect(outcome.isLose, isTrue);
      expect(outcome.displayName, 'LOSE');
    });

    // ── Draw combinations (3) ────────────────────────────────────────────────
    test('ROCK vs ROCK -> DRAW', () {
      final outcome = GameRules.evaluate(GestureType.rock, GestureType.rock);
      expect(outcome, RoundOutcome.draw);
      expect(outcome.isDraw, isTrue);
      expect(outcome.displayName, 'DRAW');
    });

    test('PAPER vs PAPER -> DRAW', () {
      final outcome = GameRules.evaluate(GestureType.paper, GestureType.paper);
      expect(outcome, RoundOutcome.draw);
      expect(outcome.isDraw, isTrue);
      expect(outcome.displayName, 'DRAW');
    });

    test('SCISSORS vs SCISSORS -> DRAW', () {
      final outcome = GameRules.evaluate(GestureType.scissors, GestureType.scissors);
      expect(outcome, RoundOutcome.draw);
      expect(outcome.isDraw, isTrue);
      expect(outcome.displayName, 'DRAW');
    });
  });

  group('GameRules — UNKNOWN & Invalid gesture rejection', () {
    test('throws ArgumentError if player gesture is UNKNOWN', () {
      expect(
        () => GameRules.evaluate(GestureType.unknown, GestureType.rock),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError if computer gesture is UNKNOWN', () {
      expect(
        () => GameRules.evaluate(GestureType.rock, GestureType.unknown),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError if both gestures are UNKNOWN', () {
      expect(
        () => GameRules.evaluate(GestureType.unknown, GestureType.unknown),
        throwsArgumentError,
      );
    });
  });

  group('RoundResult and GameScore models', () {
    test('RoundResult equality and toString', () {
      final now = DateTime(2026, 1, 1, 12, 0);
      final r1 = RoundResult(
        roundNumber: 1,
        playerGesture: GestureType.rock,
        computerGesture: GestureType.scissors,
        outcome: RoundOutcome.win,
        timestamp: now,
      );
      final r2 = RoundResult(
        roundNumber: 1,
        playerGesture: GestureType.rock,
        computerGesture: GestureType.scissors,
        outcome: RoundOutcome.win,
        timestamp: now,
      );

      expect(r1, equals(r2));
      expect(r1.hashCode, equals(r2.hashCode));
      expect(r1.toString(), contains('Player=GestureType.rock'));
      expect(r1.toString(), contains('WIN'));
    });

    test('GameScore correctly accumulates outcomes', () {
      var score = GameScore.zero;
      expect(score.playerWins, 0);
      expect(score.computerWins, 0);
      expect(score.draws, 0);
      expect(score.totalRounds, 0);

      score = score.record(RoundOutcome.win);
      expect(score.playerWins, 1);
      expect(score.totalRounds, 1);

      score = score.record(RoundOutcome.lose);
      expect(score.computerWins, 1);
      expect(score.totalRounds, 2);

      score = score.record(RoundOutcome.draw);
      expect(score.draws, 1);
      expect(score.totalRounds, 3);
      expect(score.playerWins, 1);
      expect(score.computerWins, 1);
    });
  });
}

