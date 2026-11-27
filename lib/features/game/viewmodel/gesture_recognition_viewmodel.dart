// lib/features/game/viewmodel/gesture_recognition_viewmodel.dart
//
// Phase 16 — Gesture Recognition ViewModel
//
// Watches [handDetectionViewModelProvider] and runs the gesture classifier +
// temporal stabilizer on every new frame with landmarks.
//
// Architecture:
//   HandDetectionViewModel (Phase 15)
//       ↓  landmarks (21 HandLandmarks)
//   GestureClassifier  (stateless)
//       ↓  raw GestureResult
//   GestureStabilizer  (stateful rolling window)
//       ↓  stable GestureResult
//   gestureResultProvider  →  UI (GameMoveComparison, GameCameraView status bar)

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/mediapipe/gesture_classifier.dart';
import '../../../services/mediapipe/gesture_stabilizer.dart';
import '../model/gesture_result.dart';
import '../model/hand_detection_state.dart';
import 'hand_detection_viewmodel.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

/// Provides the [GestureClassifier] instance (stateless — shared).
final gestureClassifierProvider = Provider<GestureClassifier>((ref) {
  return const GestureClassifier();
});

/// Provides the [GestureStabilizer] instance (stateful — per-session).
final gestureStabilizerProvider = Provider<GestureStabilizer>((ref) {
  final stabilizer = GestureStabilizer();
  ref.onDispose(() => stabilizer.reset());
  return stabilizer;
});

/// Main provider for the recognized, temporally-stabilized gesture.
///
/// Watches [handDetectionViewModelProvider] reactively; no camera frames
/// or image streams are opened here — this provider is purely a downstream
/// consumer of already-processed landmarks.
final gestureResultProvider =
    NotifierProvider.autoDispose<GestureRecognitionViewModel, GestureResult>(
  GestureRecognitionViewModel.new,
);

// ── ViewModel ─────────────────────────────────────────────────────────────────

class GestureRecognitionViewModel extends Notifier<GestureResult> {
  late final GestureClassifier _classifier;
  late final GestureStabilizer _stabilizer;
  bool _disposed = false;
  int _lastDiagLogTime = 0;

  Timer? _unsupportedGestureTimer;
  bool _isUnsupportedGesture = false;

  /// Duration for continuous unsupported gesture detection before feedback is triggered (default 5 seconds).
  Duration unsupportedGestureDuration = const Duration(seconds: 5);

  /// For testing: allows configuring a shorter timeout without waiting 5s.
  void setUnsupportedGestureDurationForTesting(Duration duration) {
    unsupportedGestureDuration = duration;
  }

  @override
  GestureResult build() {
    _classifier = ref.watch(gestureClassifierProvider);
    _stabilizer = ref.watch(gestureStabilizerProvider);
    _disposed = false;
    _isUnsupportedGesture = false;
    _cancelUnsupportedTimer();

    // Watch the hand detection state reactively.
    // Every time HandDetectionViewModel emits a new state, Riverpod will
    // call this listener — no manual subscription needed.
    ref.listen<HandDetectionState>(
      handDetectionViewModelProvider,
      _onHandDetectionStateChanged,
    );

    ref.onDispose(() {
      _disposed = true;
      _cancelUnsupportedTimer();
    });

    return const GestureResult.initial();
  }

  // ── Reactive handler ───────────────────────────────────────────────────────

  void _onHandDetectionStateChanged(
    HandDetectionState? previous,
    HandDetectionState next,
  ) {
    if (_disposed) return;

    if (!next.hasHand) {
      // No hand — reset the stabilizer, cancel timer, and emit noHand.
      _cancelUnsupportedTimer();
      _isUnsupportedGesture = false;
      _stabilizer.reset();
      _safeSetState(const GestureResult.noHand());
      return;
    }

    // Skip identical timestamps (duplicate frame delivery).
    if (next.timestampMs > 0 &&
        next.timestampMs == state.timestampMs &&
        previous != null &&
        previous.hasHand) {
      return;
    }

    // Classify the new frame.
    final raw = _classifier.classify(
      landmarks:      next.landmarks,
      worldLandmarks: next.worldLandmarks.isNotEmpty ? next.worldLandmarks : null,
      handedness:     next.handedness,
      timestampMs:    next.timestampMs,
    );

    // Stabilize over rolling window.
    final stable = _stabilizer.feed(raw);

    // Unsupported gesture tracking (5 continuous seconds):
    // If a hand is continuously detected and gesture remains UNKNOWN for 5 continuous seconds,
    // flag isUnsupported = true. Reset immediately when a valid playable gesture (Rock, Paper, Scissors)
    // is recognized, or when hand leaves the camera frame.
    final bool isRecognizedPlayable = stable.isStable && stable.gesture.isPlayable;

    if (isRecognizedPlayable) {
      _cancelUnsupportedTimer();
      _isUnsupportedGesture = false;
    } else {
      if (!_isUnsupportedGesture && _unsupportedGestureTimer == null) {
        _unsupportedGestureTimer = Timer(unsupportedGestureDuration, () {
          if (_disposed) return;
          _isUnsupportedGesture = true;
          _safeSetState(state.copyWith(isUnsupported: true));
        });
      }
    }

    final stableWithUnsupported = stable.copyWith(isUnsupported: _isUnsupportedGesture);

    // Developer diagnostic logging in debug mode:
    // Logs on every gesture transition immediately, or periodically every 500ms.
    if (kDebugMode && stableWithUnsupported.diagnostics != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final gestureChanged = stableWithUnsupported.gesture != state.gesture || raw.gesture != state.gesture;
      if (gestureChanged || (now - _lastDiagLogTime >= 500)) {
        _lastDiagLogTime = now;
        debugPrint('[GestureDiagnostics] ${stableWithUnsupported.diagnostics!.logSummary}');
      }
    }

    _safeSetState(stableWithUnsupported);
  }

  void _cancelUnsupportedTimer() {
    _unsupportedGestureTimer?.cancel();
    _unsupportedGestureTimer = null;
  }

  // ── Safe state mutation ────────────────────────────────────────────────────

  void _safeSetState(GestureResult newState) {
    if (_disposed) return;

    var defer = false;
    try {
      defer = SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;
    } catch (_) {}

    if (defer) {
      _deferSetState(newState);
      return;
    }

    try {
      state = newState;
    } catch (_) {
      _deferSetState(newState);
    }
  }

  void _deferSetState(GestureResult newState) {
    try {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) {
          try {
            state = newState;
          } catch (_) {}
        }
      });
    } catch (_) {}
  }
}

