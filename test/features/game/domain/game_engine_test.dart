// test/features/game/domain/game_engine_test.dart
//
// Phase 17 — Game Engine Unit Tests

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/domain/computer_gesture_generator.dart';
import 'package:stone_paper/features/game/domain/game_engine.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';
import 'package:stone_paper/features/game/model/round_result.dart';

void main() {
  group('GameEngine — Round Lifecycle & Duplicate Prevention', () {
    test('initial state is ready with 0 score', () {
      final engine = GameEngine();
      expect(engine.lifecycle, RoundLifecycle.ready);
      expect(engine.isReadyForNewRound, isTrue);
      expect(engine.roundCount, 0);
      expect(engine.score, GameScore.zero);
      expect(engine.lastResult, isNull);
    });

    test('rejects UNKNOWN player gesture without advancing score or round', () {
      final engine = GameEngine();

      final result = engine.playRound(playerGesture: GestureType.unknown);

      expect(result, isNull);
      expect(engine.roundCount, 0);
      expect(engine.score, GameScore.zero);
      expect(engine.lifecycle, RoundLifecycle.ready);
      expect(engine.isReadyForNewRound, isTrue);
      expect(engine.lastResult, isNull);
    });

    test('evaluates valid round, updates score, and transitions to completed', () {
      final generator = DeterministicComputerGestureGenerator([GestureType.scissors]);
      final engine = GameEngine(computerGenerator: generator);

      final result = engine.playRound(playerGesture: GestureType.rock);

      expect(result, isNotNull);
      expect(result!.roundNumber, 1);
      expect(result.playerGesture, GestureType.rock);
      expect(result.computerGesture, GestureType.scissors);
      expect(result.outcome, RoundOutcome.win);

      expect(engine.roundCount, 1);
      expect(engine.score.playerWins, 1);
      expect(engine.score.computerWins, 0);
      expect(engine.score.draws, 0);
      expect(engine.lifecycle, RoundLifecycle.completed);
      expect(engine.isReadyForNewRound, isFalse);
      expect(engine.lastResult, equals(result));
    });

    test('prevents duplicate round evaluation while in completed state', () {
      final generator = DeterministicComputerGestureGenerator([GestureType.scissors]);
      final engine = GameEngine(computerGenerator: generator);

      // First evaluation completes round 1
      final result1 = engine.playRound(playerGesture: GestureType.rock);
      expect(result1, isNotNull);
      expect(engine.roundCount, 1);
      expect(engine.score.playerWins, 1);

      // Subsequent call with same or different gesture is blocked
      final result2 = engine.playRound(playerGesture: GestureType.rock);
      expect(result2, isNull);
      expect(engine.roundCount, 1);
      expect(engine.score.playerWins, 1);

      final result3 = engine.playRound(playerGesture: GestureType.paper);
      expect(result3, isNull);
      expect(engine.roundCount, 1);
    });

    test('startNewRound transitions from completed to ready allowing next round', () {
      final generator = DeterministicComputerGestureGenerator([
        GestureType.scissors, // Round 1: Rock beats Scissors (Win)
        GestureType.scissors, // Round 2: Paper loses to Scissors (Lose)
      ]);
      final engine = GameEngine(computerGenerator: generator);

      // Round 1
      final r1 = engine.playRound(playerGesture: GestureType.rock);
      expect(r1!.outcome, RoundOutcome.win);
      expect(engine.score.playerWins, 1);

      // Attempt without startNewRound is blocked
      expect(engine.playRound(playerGesture: GestureType.paper), isNull);

      // User initiates new round
      engine.startNewRound();
      expect(engine.isReadyForNewRound, isTrue);

      // Round 2
      final r2 = engine.playRound(playerGesture: GestureType.paper);
      expect(r2, isNotNull);
      expect(r2!.roundNumber, 2);
      expect(r2.outcome, RoundOutcome.lose);
      expect(engine.roundCount, 2);
      expect(engine.score.playerWins, 1);
      expect(engine.score.computerWins, 1);
      expect(engine.score.draws, 0);
    });

    test('draw round updates draws count correctly', () {
      final generator = DeterministicComputerGestureGenerator([GestureType.rock]);
      final engine = GameEngine(computerGenerator: generator);

      final result = engine.playRound(playerGesture: GestureType.rock);
      expect(result!.outcome, RoundOutcome.draw);
      expect(engine.score.playerWins, 0);
      expect(engine.score.computerWins, 0);
      expect(engine.score.draws, 1);
      expect(engine.score.totalRounds, 1);
    });

    test('resetScores resets all scores, count, and lifecycle back to initial', () {
      final generator = DeterministicComputerGestureGenerator([GestureType.scissors]);
      final engine = GameEngine(computerGenerator: generator);

      engine.playRound(playerGesture: GestureType.rock);
      expect(engine.score.playerWins, 1);
      expect(engine.roundCount, 1);

      engine.resetScores();

      expect(engine.score, GameScore.zero);
      expect(engine.roundCount, 0);
      expect(engine.isReadyForNewRound, isTrue);
      expect(engine.lifecycle, RoundLifecycle.ready);
      expect(engine.lastResult, isNull);
    });

    test('forcedComputerGesture overrides generator for testability', () {
      final engine = GameEngine();

      final result = engine.playRound(
        playerGesture: GestureType.paper,
        forcedComputerGesture: GestureType.rock,
      );

      expect(result!.computerGesture, GestureType.rock);
      expect(result.outcome, RoundOutcome.win);
    });
  });
}

