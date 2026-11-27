// lib/services/mediapipe/hand_landmarker_service.dart
//
// Phase 15 — Hand Landmarker Service
//
// Client service that interfaces with the native Android MediaPipe Tasks Vision
// bridge via MethodChannel.
//
// Responsibilities:
//   • Initialize native MediaPipe HandLandmarker with the bundled .task model.
//   • Stream YUV420 camera frames across the platform channel with backpressure.
//   • Throttle frame rate using single-flight execution (drop frame if busy).
//   • Parse and validate the 21 normalized 3D hand landmarks, world landmarks,
//     and handedness metadata.
//   • Cleanly release MediaPipe native resources upon disposal.

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../features/game/model/hand_detection_state.dart';
import '../../features/game/model/hand_landmark.dart';

class HandLandmarkerService {
  HandLandmarkerService({
    MethodChannel? channel,
  }) : _channel = channel ??
            const MethodChannel('com.example.stone_paper/mediapipe');

  final MethodChannel _channel;

  bool _isInitialized = false;
  bool _isDisposed = false;
  bool _isProcessing = false;
  String? _lastInitError;

  /// Whether the MediaPipe runtime has been successfully initialized.
  bool get isInitialized => _isInitialized && !_isDisposed;

  /// Whether a frame is currently being processed by the native model.
  bool get isProcessing => _isProcessing;

  /// Detailed error message from the most recent failed [initialize] call, if any.
  String? get lastInitError => _lastInitError;

  // ── Initialization ──────────────────────────────────────────────────────────

  /// Initializes the native MediaPipe HandLandmarker.
  ///
  /// Loads [modelAsset] from the bundled Flutter assets.
  /// Defaults to `assets/models/hand_landmarker.task`.
  ///
  /// [runningMode] defaults to `'LIVE_STREAM'` for continuous asynchronous
  /// camera detection. Can also be set to `'IMAGE'` for synchronous test/benchmark runs.
  Future<bool> initialize({
    String modelAsset = 'assets/models/hand_landmarker.task',
    int numHands = 1,
    double minDetectionConfidence = 0.5,
    double minTrackingConfidence = 0.5,
    double minPresenceConfidence = 0.5,
    String runningMode = 'LIVE_STREAM',
  }) async {
    if (_isDisposed) {
      _lastInitError = 'Cannot initialize a disposed service.';
      debugPrint('[HandLandmarkerService] $_lastInitError');
      return false;
    }

    if (kIsWeb) {
      _isInitialized = false;
      _lastInitError =
          'MediaPipe Hand Detection requires an Android device or emulator. Web/Chrome is not supported.';
      debugPrint('[HandLandmarkerService] $_lastInitError');
      return false;
    }

    _lastInitError = null;

    try {
      final success = await _channel.invokeMethod<bool>('init', {
        'modelAsset': modelAsset,
        'numHands': numHands,
        'minDetectionConfidence': minDetectionConfidence,
        'minTrackingConfidence': minTrackingConfidence,
        'minPresenceConfidence': minPresenceConfidence,
        'runningMode': runningMode,
      });

      _isInitialized = success ?? false;
      if (!_isInitialized) {
        _lastInitError = 'Native MediaPipe init returned false.';
      }
      debugPrint(
        '[HandLandmarkerService] MediaPipe initialized: $_isInitialized '
        '(mode: $runningMode, model: $modelAsset)',
      );
      return _isInitialized;
    } on MissingPluginException catch (e) {
      _isInitialized = false;
      _lastInitError =
          'MediaPipe native plugin is only available on Android. Please run the app on an Android device or emulator.';
      debugPrint('[HandLandmarkerService] MissingPluginException: $e');
      return false;
    } on PlatformException catch (e) {
      _isInitialized = false;
      _lastInitError = e.message ?? e.code;
      debugPrint('[HandLandmarkerService] PlatformException during init: $e');
      return false;
    } catch (e) {
      _isInitialized = false;
      _lastInitError = e.toString();
      debugPrint('[HandLandmarkerService] Unexpected error during init: $e');
      return false;
    }
  }

  // ── Frame Processing ────────────────────────────────────────────────────────

  /// Processes a single [CameraImage] frame from the camera stream.
  ///
  /// Implements single-flight throttling: if another frame is already in flight,
  /// this frame is dropped immediately with [HandDetectionState.noHandDetected]
  /// and `statusNote = 'FRAME_DROPPED_BUSY'`.
  Future<HandDetectionState> processFrame(
    CameraImage image, {
    required int rotation,
    required bool isFrontCamera,
  }) async {
    if (!_isInitialized || _isDisposed) {
      return const HandDetectionState.initial();
    }

    // Backpressure guard: drop incoming frame if previous inference is active
    if (_isProcessing) {
      return const HandDetectionState.noHandDetected(
        statusNote: 'FRAME_DROPPED_BUSY',
      );
    }

    if (image.planes.length < 3) {
      return const HandDetectionState.error(
        'Expected 3 YUV420 image planes but received fewer.',
      );
    }

    _isProcessing = true;

    try {
      final yPlane = image.planes[0];
      final uPlane = image.planes[1];
      final vPlane = image.planes[2];

      final response = await _channel.invokeMapMethod<dynamic, dynamic>(
        'processFrame',
        {
          'yPlane': yPlane.bytes,
          'uPlane': uPlane.bytes,
          'vPlane': vPlane.bytes,
          'width': image.width,
          'height': image.height,
          'yRowStride': yPlane.bytesPerRow,
          'uvRowStride': uPlane.bytesPerRow,
          'uRowStride': uPlane.bytesPerRow,
          'vRowStride': vPlane.bytesPerRow,
          'uvPixelStride': uPlane.bytesPerPixel ?? 1,
          'uPixelStride': uPlane.bytesPerPixel ?? 1,
          'vPixelStride': vPlane.bytesPerPixel ?? 1,
          'rotation': rotation,
          'isFrontCamera': isFrontCamera,
        },
      ).timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () {
          debugPrint('[HandLandmarkerService] Frame invocation timed out (600ms watchdog)');
          return {
            'hasHand': false,
            'landmarks': <dynamic>[],
            'statusNote': 'TIMEOUT',
          };
        },
      );

      if (response == null) {
        return const HandDetectionState.noHandDetected();
      }

      final hasHand = response['hasHand'] == true;
      final rawLandmarks = response['landmarks'] as List?;
      final rawWorld = response['worldLandmarks'] as List?;
      final handedness = response['handedness'] as String?;
      final confidence = (response['confidence'] as num?)?.toDouble() ?? 0.0;
      final timestampMs = (response['timestampMs'] as num?)?.toInt() ?? 0;
      final statusNote = response['statusNote'] as String?;

      if (!hasHand || rawLandmarks == null || rawLandmarks.isEmpty) {
        return HandDetectionState.noHandDetected(
          timestampMs: timestampMs,
          statusNote: statusNote,
        );
      }

      final landmarks = rawLandmarks
          .whereType<Map<dynamic, dynamic>>()
          .map(HandLandmark.fromMap)
          .toList(growable: false);

      final worldLandmarks = (rawWorld ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(HandLandmark.fromMap)
          .toList(growable: false);

      return HandDetectionState.handDetected(
        landmarks: landmarks,
        worldLandmarks: worldLandmarks,
        handedness: handedness,
        confidence: confidence,
        timestampMs: timestampMs,
      );
    } on PlatformException catch (e) {
      debugPrint('[HandLandmarkerService] Inference PlatformException: $e');
      return HandDetectionState.error('Inference error: ${e.message}');
    } catch (e) {
      debugPrint('[HandLandmarkerService] Unexpected inference error: $e');
      return HandDetectionState.error('Unexpected error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  // ── Disposal ─────────────────────────────────────────────────────────────────

  /// Closes the native MediaPipe HandLandmarker and releases native resources.
  Future<void> dispose() async {
    _isDisposed = true;
    _isInitialized = false;
    _isProcessing = false;

    try {
      await _channel.invokeMethod<bool>('close');
      debugPrint('[HandLandmarkerService] Native MediaPipe closed.');
    } catch (e) {
      debugPrint('[HandLandmarkerService] Error closing native MediaPipe: $e');
    }
  }
}
