// lib/features/game/viewmodel/hand_detection_viewmodel.dart
//
// Phase 15 — Hand Detection ViewModel
//
// Manages real-time hand detection state as an auto-disposing Riverpod Notifier.
//
// Responsibilities:
//   • Initialize HandLandmarkerService with bundled .task model.
//   • Bind camera frame image stream to the MediaPipe processing pipeline.
//   • Enforce single-flight frame processing to eliminate memory accumulation.
//   • Track detection FPS and inference latency.
//   • Expose immutable HandDetectionState to the UI layer.
//   • Safely stop streaming and deallocate native resources upon disposal.

import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/camera/camera_service.dart';
import '../../../services/mediapipe/hand_landmarker_service.dart';
import '../model/hand_detection_state.dart';

/// Provider for [HandLandmarkerService].
final handLandmarkerServiceProvider = Provider<HandLandmarkerService>((ref) {
  final service = HandLandmarkerService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Riverpod provider for [HandDetectionViewModel].
///
/// Auto-disposed when the consumer unmounts (e.g. leaving Game Screen).
final handDetectionViewModelProvider =
    NotifierProvider.autoDispose<HandDetectionViewModel, HandDetectionState>(
  HandDetectionViewModel.new,
);

class HandDetectionViewModel extends Notifier<HandDetectionState> {
  late final HandLandmarkerService _landmarkerService;
  bool _disposed = false;
  bool _isStreaming = false;

  // ── 45-Second No-Hand Timeout Tracking ───────────────────────────────────────
  Duration noHandTimeoutDuration = const Duration(seconds: 45);
  Timer? _noHandTimeoutTimer;
  CameraService? _activeCameraService;
  VoidCallback? onNoHandTimeout;

  /// Allows tests to configure a short timeout (e.g. 50ms) without waiting 45s.
  void setNoHandTimeoutDurationForTesting(Duration duration) {
    noHandTimeoutDuration = duration;
  }

  // ── Metrics ─────────────────────────────────────────────────────────────────
  int _cameraFramesIngested = 0;
  int _framesDropped = 0;
  int _inferencesCompleted = 0;
  int _lastMetricResetTime = 0;
  double _cameraFps = 0.0;
  double _inferenceFps = 0.0;
  double _lastLatencyMs = 0.0;

  double get currentFps => _inferenceFps > 0 ? _inferenceFps : _cameraFps;
  double get cameraFps => _cameraFps;
  double get inferenceFps => _inferenceFps;
  double get lastLatencyMs => _lastLatencyMs;

  @override
  HandDetectionState build() {
    _landmarkerService = ref.watch(handLandmarkerServiceProvider);
    _disposed = false;
    _isStreaming = false;
    _activeCameraService = null;
    _noHandTimeoutTimer?.cancel();
    _noHandTimeoutTimer = null;
    _cameraFramesIngested = 0;
    _framesDropped = 0;
    _inferencesCompleted = 0;
    _cameraFps = 0.0;
    _inferenceFps = 0.0;
    _lastLatencyMs = 0.0;
    _lastMetricResetTime = DateTime.now().millisecondsSinceEpoch;

    ref.onDispose(() {
      _disposed = true;
      _isStreaming = false;
      _activeCameraService = null;
      _noHandTimeoutTimer?.cancel();
      _noHandTimeoutTimer = null;
    });

    return const HandDetectionState.initial();
  }

  // ── Initialization ──────────────────────────────────────────────────────────

  /// Initializes the MediaPipe Hand Landmarker model.
  Future<bool> initializeDetector({
    String runningMode = 'LIVE_STREAM',
  }) async {
    if (_disposed) return false;
    _safeSetState(const HandDetectionState.initializing());

    try {
      final success = await _landmarkerService.initialize(
        runningMode: runningMode,
      );

      if (_disposed) return false;

      if (success) {
        _safeSetState(const HandDetectionState.ready());
        return true;
      } else {
        _safeSetState(HandDetectionState.error(
          _landmarkerService.lastInitError ??
              'Failed to initialize MediaPipe Hand Landmarker.',
        ));
        return false;
      }
    } catch (e) {
      if (_disposed) return false;
      _safeSetState(HandDetectionState.error('Detector init exception: $e'));
      return false;
    }
  }

  // ── Start / Stop Detection ──────────────────────────────────────────────────

  /// Starts streaming camera frames from [cameraService] into the MediaPipe detector.
  Future<void> startDetection({
    required CameraService cameraService,
    required int sensorOrientation,
    required bool isFrontCamera,
  }) async {
    if (_disposed) return;
    if (_isStreaming) {
      if (state.hasError) {
        await stopDetection(cameraService: cameraService);
      } else {
        return;
      }
    }

    if (!state.isReady) {
      final ok = await initializeDetector();
      if (!ok) return;
    }

    _activeCameraService = cameraService;
    _isStreaming = true;
    _safeSetState(const HandDetectionState.detecting());
    _startNoHandTimer();

    try {
      await cameraService.startImageStream((CameraImage image) {
        _onCameraFrame(
          image,
          sensorOrientation: sensorOrientation,
          isFrontCamera: isFrontCamera,
        );
      });
      debugPrint('[HandDetectionViewModel] Detection stream started.');
    } catch (e) {
      _isStreaming = false;
      _activeCameraService = null;
      _resetNoHandTimer();
      _safeSetState(HandDetectionState.error('Failed to start frame stream: $e'));
    }
  }

  /// Stops streaming camera frames.
  Future<void> stopDetection({CameraService? cameraService}) async {
    _resetNoHandTimer();
    if (!_isStreaming) return;
    _isStreaming = false;

    final service = cameraService ?? _activeCameraService;
    if (service != null) {
      await service.stopImageStream();
    }
    _activeCameraService = null;

    if (!_disposed && (state.hasHand || state.isDetecting || state.isNoHand)) {
      _safeSetState(const HandDetectionState.ready());
    }
    debugPrint('[HandDetectionViewModel] Detection stream stopped.');
  }

  // ── No-Hand Continuous Timeout Timer ────────────────────────────────────────

  void _startNoHandTimer() {
    if (_noHandTimeoutTimer != null || !_isStreaming || _disposed) return;
    debugPrint(
      '[HandDetectionViewModel] Starting continuous no-hand timer (${noHandTimeoutDuration.inSeconds}s).',
    );
    _noHandTimeoutTimer = Timer(noHandTimeoutDuration, _onNoHandTimeoutFired);
  }

  void _resetNoHandTimer() {
    if (_noHandTimeoutTimer != null) {
      _noHandTimeoutTimer?.cancel();
      _noHandTimeoutTimer = null;
    }
  }

  void _onNoHandTimeoutFired() {
    if (_disposed || !_isStreaming) return;
    debugPrint(
      '[HandDetectionViewModel] No hand detected for ${noHandTimeoutDuration.inSeconds} continuous seconds — firing timeout.',
    );
    final service = _activeCameraService;
    stopDetection(cameraService: service);
    _safeSetState(const HandDetectionState.timedOut());
    onNoHandTimeout?.call();
  }

  // ── Frame Ingestion ─────────────────────────────────────────────────────────

  void _onCameraFrame(
    CameraImage image, {
    required int sensorOrientation,
    required bool isFrontCamera,
  }) async {
    if (_disposed || !_isStreaming) return;

    _cameraFramesIngested++;

    // Strict backpressure guard: If MediaPipe is currently processing a frame,
    // drop incoming camera frame immediately. DO NOT invoke MethodChannel.
    // DO NOT overwrite active hand detection state.
    if (_landmarkerService.isProcessing) {
      _framesDropped++;
      return;
    }

    final stopwatch = Stopwatch()..start();
    try {
      final result = await _landmarkerService.processFrame(
        image,
        rotation: sensorOrientation,
        isFrontCamera: isFrontCamera,
      );

      stopwatch.stop();

      // If native bridge dropped the frame due to internal lock, ignore and don't count
      if (result.statusNote == 'FRAME_DROPPED_BUSY') {
        _framesDropped++;
        return;
      }

      _inferencesCompleted++;
      _lastLatencyMs = stopwatch.elapsedMilliseconds.toDouble();

      // Periodic diagnostic reporting every 2 seconds
      final now = DateTime.now().millisecondsSinceEpoch;
      final elapsedSec = (now - _lastMetricResetTime) / 1000.0;
      if (elapsedSec >= 2.0) {
        _cameraFps = _cameraFramesIngested / elapsedSec;
        _inferenceFps = _inferencesCompleted / elapsedSec;
        final droppedFps = _framesDropped / elapsedSec;

        debugPrint(
          '[Pipeline Diagnostics] Ingested: ${_cameraFps.toStringAsFixed(1)} FPS | '
          'Inferences: ${_inferenceFps.toStringAsFixed(1)} FPS (dropped: ${droppedFps.toStringAsFixed(1)}) | '
          'Latency: ${_lastLatencyMs.toStringAsFixed(1)}ms | '
          'Hand Present: ${result.hasHand}',
        );

        _cameraFramesIngested = 0;
        _framesDropped = 0;
        _inferencesCompleted = 0;
        _lastMetricResetTime = now;
      }

      if (_disposed || !_isStreaming) return;

      // Log transitions between Hand Detected and No Hand Detected
      if (result.hasHand != state.hasHand) {
        debugPrint(
          '[HandDetectionViewModel] Presence Changed -> '
          '${result.hasHand ? "HAND DETECTED (${result.landmarks.length} landmarks, ${(result.confidence * 100).toInt()}% conf)" : "NO HAND DETECTED"}',
        );
      }

      // Continuous 45-Second Absence Tracker:
      // If a hand is detected, reset the timer.
      // If no hand is detected, ensure the continuous timer is counting.
      if (result.hasHand) {
        _resetNoHandTimer();
      } else {
        _startNoHandTimer();
      }

      _safeSetState(result);
    } catch (e) {
      if (_disposed) return;
      debugPrint('[HandDetectionViewModel] Frame processing error: $e');
    }
  }

  /// Emits a mock HandDetectionState for testing downstream view models.
  void emitStateForTesting(HandDetectionState newState) {
    _safeSetState(newState);
  }

  // ── Safe State Mutation ─────────────────────────────────────────────────────

  void _safeSetState(HandDetectionState newState) {
    if (_disposed) return;
    var deferToPostFrame = false;
    try {
      deferToPostFrame = SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;
    } catch (_) {
      // No binding initialized (pure Dart ProviderContainer tests).
    }

    if (deferToPostFrame) {
      _deferSetState(newState);
      return;
    }

    try {
      state = newState;
    } catch (_) {
      _deferSetState(newState);
    }
  }

  void _deferSetState(HandDetectionState newState) {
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
