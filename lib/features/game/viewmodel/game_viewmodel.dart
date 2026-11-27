// lib/features/game/viewmodel/game_viewmodel.dart
//
// Phase 18 — Game ViewModel (Riverpod Notifier)
//
// Coordinates the [GameEngine], [LocalStorageService], and [FeedbackService].
// Exposes the reactive [BattleGameState] to the UI.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/storage/local_storage_service.dart';
import '../../../services/feedback/feedback_service.dart';
import '../domain/game_engine.dart';
import '../model/game_state.dart';
import '../model/gesture_result.dart';
import '../model/round_result.dart';

/// Provider for the [GameEngine] instance.
final gameEngineProvider = Provider<GameEngine>((ref) {
  return GameEngine();
});

/// Main Riverpod provider managing reactive battle game state.
final gameViewModelProvider =
    NotifierProvider.autoDispose<GameViewModel, BattleGameState>(
  GameViewModel.new,
);

/// ViewModel governing battle round flow, scoring, and UI synchronization.
class GameViewModel extends Notifier<BattleGameState> {
  late GameEngine _engine;
  late LocalStorageService _storage;
  late FeedbackService _feedback;

  @override
  BattleGameState build() {
    _engine = ref.watch(gameEngineProvider);
    _storage = LocalStorageService.instance;
    _feedback = ref.watch(feedbackServiceProvider);

    final stats = _storage.currentStats;
    return BattleGameState(
      phase: BattlePhase.ready,
      playerScore: _engine.score.playerWins,
      computerScore: _engine.score.computerWins,
      drawCount: _engine.score.draws,
      totalRounds: _engine.roundCount,
      currentRoundNumber: _engine.roundCount,
      showResultOverlay: false,
      currentStreak: stats.currentStreak,
      highestStreak: stats.highestStreak,
    );
  }

  /// Processes a stabilized player gesture.
  ///
  /// - Guards against duplicate execution if not in [BattlePhase.ready].
  /// - Safely rejects non-playable or [GestureType.unknown] gestures.
  /// - Generates computer move, calculates outcome, updates persistent stats,
  ///   triggers feedback, and presents the result overlay.
  RoundResult? processPlayerGesture(
    GestureType gesture, {
    GestureType? forcedComputerGesture,
  }) {
    // 1. Guard against non-ready phase or engine lock
    if (!state.isReady || !_engine.isReadyForNewRound) {
      return null;
    }

    // 2. Reject UNKNOWN or non-playable gestures
    if (!gesture.isPlayable || gesture == GestureType.unknown) {
      return null;
    }

    // 3. Set phase to playing while resolving
    state = state.copyWith(phase: BattlePhase.playing);

    // 4. Play round via GameEngine
    final result = _engine.playRound(
      playerGesture: gesture,
      forcedComputerGesture: forcedComputerGesture,
    );

    if (result == null) {
      state = state.copyWith(phase: BattlePhase.ready);
      return null;
    }

    // 5. Update local storage statistics and streaks
    _storage.recordRound(result.outcome);
    final stats = _storage.currentStats;

    // 6. Play haptic and audio feedback
    _feedback.playOutcomeFeedback(result.outcome, result.roundNumber);

    // 7. Update reactive state with outcome & show overlay
    state = state.copyWith(
      phase: BattlePhase.result,
      playerScore: _engine.score.playerWins,
      computerScore: _engine.score.computerWins,
      drawCount: _engine.score.draws,
      totalRounds: _engine.roundCount,
      currentRoundNumber: result.roundNumber,
      currentRoundResult: result,
      showResultOverlay: true,
      currentStreak: stats.currentStreak,
      highestStreak: stats.highestStreak,
    );

    return result;
  }

  /// Prepares the game for the next round.
  ///
  /// Resets round lifecycle to ready and dismisses the result overlay.
  void startNewRound() {
    _engine.startNewRound();
    _feedback.playNewRoundFeedback();
    state = state.copyWith(
      phase: BattlePhase.ready,
      showResultOverlay: false,
      currentRoundResult: null,
    );
  }

  /// Dismisses the result overlay and readies the next round.
  void dismissResultOverlay() {
    startNewRound();
  }

  /// Resets scores and round counts for this session.
  void resetScores() {
    _engine.resetScores();
    state = state.copyWith(
      phase: BattlePhase.ready,
      playerScore: 0,
      computerScore: 0,
      drawCount: 0,
      totalRounds: 0,
      currentRoundNumber: 0,
      currentRoundResult: null,
      showResultOverlay: false,
    );
  }

  /// Resets both session scores and persistent local storage stats.
  Future<void> resetAllStats() async {
    resetScores();
    await _storage.resetStats();
    state = state.copyWith(
      currentStreak: 0,
      highestStreak: 0,
    );
  }
}
