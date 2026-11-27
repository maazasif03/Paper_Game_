import 'dart:async';
import 'package:flutter/foundation.dart';
import 'game_ui_phase.dart';

/// Presentation-only controller for the Phase 10 Game Screen.
///
/// This drives the visual demo sequence:
///   idle → detecting → countdown(3→2→1) → go → thinking → revealed
///
/// It contains NO real game logic, no camera, no AI, no score calculation.
/// Phase 17 replaces this with the real Game Engine.
/// Phase 18 connects it through production Riverpod.
class GamePresentationController extends ChangeNotifier {
  GameUiPhase _phase = GameUiPhase.idle;
  int _countdownValue = 3; // presentation countdown: 3, 2, 1
  bool _disposed = false;
  Timer? _sequenceTimer;

  GameUiPhase get phase => _phase;
  int get countdownValue => _countdownValue;

  /// Starts continuous live hand-detection mode.
  /// Does NOT run automated mock countdown/revealed timers.
  /// Stays in [GameUiPhase.detecting] so real MediaPipe hand landmarks can stream.
  void startLiveDetection() {
    _cancelTimer();
    _setPhase(GameUiPhase.detecting);
  }

  /// Approximate Figma timing (ms):
  /// detecting: 2000 | countdown each: 900 | go: 650 | thinking: 1500
  void startPresentationSequence() {
    _cancelTimer();
    _setPhase(GameUiPhase.detecting);

    _sequenceTimer = Timer(const Duration(milliseconds: 2000), () {
      _countdownValue = 3;
      _setPhase(GameUiPhase.countdown);

      _sequenceTimer = Timer(const Duration(milliseconds: 900), () {
        _countdownValue = 2;
        _setPhase(GameUiPhase.countdown);

        _sequenceTimer = Timer(const Duration(milliseconds: 900), () {
          _countdownValue = 1;
          _setPhase(GameUiPhase.countdown);

          _sequenceTimer = Timer(const Duration(milliseconds: 900), () {
            _setPhase(GameUiPhase.go);

            _sequenceTimer = Timer(const Duration(milliseconds: 650), () {
              _setPhase(GameUiPhase.thinking);

              _sequenceTimer = Timer(const Duration(milliseconds: 1500), () {
                _setPhase(GameUiPhase.revealed);
                // STOP — no ResultOverlay, no winner calculation (Phase 11+)
              });
            });
          });
        });
      });
    });
  }

  /// Resets presentation preview back to idle.
  /// This is NOT a real game reset — no game state exists yet.
  void resetToIdle() {
    _cancelTimer();
    _countdownValue = 3;
    _setPhase(GameUiPhase.idle);
  }

  void _setPhase(GameUiPhase phase) {
    if (_disposed) return;
    _phase = phase;
    notifyListeners();
  }

  void _cancelTimer() {
    _sequenceTimer?.cancel();
    _sequenceTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimer();
    super.dispose();
  }
}
