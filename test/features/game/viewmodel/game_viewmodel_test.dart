// test/features/game/viewmodel/game_viewmodel_test.dart
//
// Phase 18 — Game ViewModel Unit Tests

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stone_paper/features/game/domain/computer_gesture_generator.dart';
import 'package:stone_paper/features/game/domain/game_engine.dart';
import 'package:stone_paper/features/game/model/game_state.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';
import 'package:stone_paper/features/game/model/round_result.dart';
import 'package:stone_paper/features/game/viewmodel/game_viewmodel.dart';
import 'package:stone_paper/features/home/model/user_stats.dart';
import 'package:stone_paper/services/storage/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorageService.instance.resetForTesting(UserStats.zero, true);
  });

  group('GameViewModel — State & Lifecycle', () {
    test('initial state is ready with 0 scores and no overlay', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(gameViewModelProvider);

      expect(state.phase, BattlePhase.ready);
      expect(state.isReady, isTrue);
      expect(state.playerScore, 0);
      expect(state.computerScore, 0);
      expect(state.drawCount, 0);
      expect(state.totalRounds, 0);
      expect(state.currentRoundNumber, 0);
      expect(state.currentRoundResult, isNull);
      expect(state.showResultOverlay, isFalse);
    });

    test('rejects UNKNOWN gesture safely without altering state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final result = container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.unknown);

      expect(result, isNull);
      final state = container.read(gameViewModelProvider);
      expect(state.phase, BattlePhase.ready);
      expect(state.playerScore, 0);
      expect(state.totalRounds, 0);
      expect(state.showResultOverlay, isFalse);
    });

    test('valid gesture evaluates round, updates scores and exposes result overlay', () {
      final deterministicEngine = GameEngine(
        computerGenerator: DeterministicComputerGestureGenerator([GestureType.scissors]),
      );

      final container = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(deterministicEngine),
        ],
      );
      addTearDown(container.dispose);

      // Player Rock vs AI Scissors -> Win
      final result = container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.rock);

      expect(result, isNotNull);
      expect(result!.outcome, RoundOutcome.win);
      expect(result.playerGesture, GestureType.rock);
      expect(result.computerGesture, GestureType.scissors);

      final state = container.read(gameViewModelProvider);
      expect(state.phase, BattlePhase.result);
      expect(state.isReady, isFalse);
      expect(state.playerScore, 1);
      expect(state.computerScore, 0);
      expect(state.drawCount, 0);
      expect(state.totalRounds, 1);
      expect(state.currentRoundNumber, 1);
      expect(state.currentRoundResult, equals(result));
      expect(state.showResultOverlay, isTrue);
      expect(state.currentStreak, 1);
      expect(state.highestStreak, 1);
    });

    test('prevents duplicate round execution while overlay is displayed', () {
      final deterministicEngine = GameEngine(
        computerGenerator: DeterministicComputerGestureGenerator([GestureType.scissors]),
      );

      final container = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(deterministicEngine),
        ],
      );
      addTearDown(container.dispose);

      // First evaluation completes round 1
      final r1 = container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.rock);
      expect(r1, isNotNull);

      // Subsequent call from streaming camera frame is blocked
      final r2 = container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.rock);
      expect(r2, isNull);

      final r3 = container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.paper);
      expect(r3, isNull);

      final state = container.read(gameViewModelProvider);
      expect(state.totalRounds, 1);
      expect(state.playerScore, 1);
    });

    test('startNewRound readies state and allows next round to proceed', () {
      final deterministicEngine = GameEngine(
        computerGenerator: DeterministicComputerGestureGenerator([
          GestureType.scissors, // R1: Rock beats Scissors (Win)
          GestureType.paper,    // R2: Rock loses to Paper (Lose)
        ]),
      );

      final container = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(deterministicEngine),
        ],
      );
      addTearDown(container.dispose);

      // Round 1
      container.read(gameViewModelProvider.notifier).processPlayerGesture(GestureType.rock);
      expect(container.read(gameViewModelProvider).playerScore, 1);

      // User chooses Play Again
      container.read(gameViewModelProvider.notifier).startNewRound();
      final readyState = container.read(gameViewModelProvider);
      expect(readyState.phase, BattlePhase.ready);
      expect(readyState.isReady, isTrue);
      expect(readyState.showResultOverlay, isFalse);

      // Round 2
      final r2 = container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.rock);
      expect(r2!.outcome, RoundOutcome.lose);

      final state2 = container.read(gameViewModelProvider);
      expect(state2.playerScore, 1);
      expect(state2.computerScore, 1);
      expect(state2.totalRounds, 2);
      expect(state2.currentRoundNumber, 2);
      expect(state2.showResultOverlay, isTrue);
      expect(state2.currentStreak, 0); // Reset on loss
      expect(state2.highestStreak, 1); // Best preserved
    });

    test('resetScores resets session scores to 0', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(gameViewModelProvider.notifier)
          .processPlayerGesture(GestureType.rock, forcedComputerGesture: GestureType.scissors);
      expect(container.read(gameViewModelProvider).playerScore, 1);

      container.read(gameViewModelProvider.notifier).resetScores();

      final state = container.read(gameViewModelProvider);
      expect(state.playerScore, 0);
      expect(state.computerScore, 0);
      expect(state.drawCount, 0);
      expect(state.totalRounds, 0);
      expect(state.phase, BattlePhase.ready);
      expect(state.showResultOverlay, isFalse);
    });
  });
}

