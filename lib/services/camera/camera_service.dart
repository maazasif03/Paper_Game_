// lib/services/camera/camera_service.dart
//
// Phase 14 — Camera Service
//
// Responsibilities:
//   • Discover available cameras.
//   • Select the front-facing camera (fallback: rear; fallback: any).
//   • Initialize a CameraController with a suitable resolution.
//   • Expose the controller after initialization.
//   • Dispose the controller safely.
//   • Provide stream-readiness hooks for Phase 15 (MediaPipe image stream).
//
// This service has NO knowledge of the Game Screen, game state, or UI.
// It is the single owner of the CameraController.
//
// IMPORTANT: This service does NOT handle permissions.
// Permission handling lives in CameraViewModel, which calls this service
// only after permission is confirmed.

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

// ── Camera error types ─────────────────────────────────────────────────────────

/// Typed camera errors that the ViewModel can translate into user-facing states.
enum CameraServiceErrorKind {
  /// No cameras found on this device.
  noCameraAvailable,

  /// Cameras discovered but no front-facing camera available.
  noFrontCamera,

  /// CameraException caught during initialization.
  initializationFailed,

  /// CameraException caught during operation (e.g., runtime disconnect).
  runtimeError,

  /// The controller was accessed after disposal.
  controllerDisposed,
}

class CameraServiceException implements Exception {
  const CameraServiceException({
    required this.kind,
    required this.message,
    this.cameraException,
  });

  final CameraServiceErrorKind kind;
  final String message;

  /// Original [CameraException] from the plugin, if applicable.
  final CameraException? cameraException;

  @override
  String toString() =>
      'CameraServiceException(${kind.name}): $message'
      '${cameraException != null ? ' — ${cameraException!.code}: ${cameraException!.description}' : ''}';
}

// ── Camera Service ────────────────────────────────────────────────────────────

/// Service that owns and manages the [CameraController] lifecycle.
///
/// Phase 14: provides a stable front-facing live preview.
/// Phase 15: the [controller] can be used to start an image stream.
class CameraService {
  CameraService();

  CameraController? _controller;
  bool _isInitialized = false;
  bool _isDisposed = false;
  bool _isStreaming = false;

  // ── Public API ───────────────────────────────────────────────────────────────

  /// The active [CameraController]. `null` until [initialize] succeeds.
  CameraController? get controller => _controller;

  /// Whether the controller has been initialized and is ready for use.
  bool get isInitialized => _isInitialized && !_isDisposed;

  /// Whether camera frame image streaming is currently active.
  bool get isStreaming => _isStreaming && isInitialized;

  // ── Camera discovery ─────────────────────────────────────────────────────────

  /// Returns all cameras available on the device.
  ///
  /// Throws [CameraServiceException] with [CameraServiceErrorKind.noCameraAvailable]
  /// if the device has no cameras.
  Future<List<CameraDescription>> discoverCameras() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const CameraServiceException(
          kind: CameraServiceErrorKind.noCameraAvailable,
          message: 'No cameras found on this device.',
        );
      }
      return cameras;
    } on CameraException catch (e) {
      throw CameraServiceException(
        kind: CameraServiceErrorKind.initializationFailed,
        message: 'Failed to discover cameras.',
        cameraException: e,
      );
    }
  }

  /// Selects the best camera for hand-gesture detection.
  ///
  /// Priority:
  ///   1. Front-facing camera (preferred for self-facing hand gestures).
  ///   2. External camera (uncommon — tablet/accessory).
  ///   3. Rear camera (fallback — visual label will indicate this).
  ///
  /// Returns a [SelectedCamera] describing which camera was chosen.
  SelectedCamera _selectCamera(List<CameraDescription> cameras) {
    // 1. Front camera
    final front = cameras.where(
      (c) => c.lensDirection == CameraLensDirection.front,
    );
    if (front.isNotEmpty) {
      return SelectedCamera(description: front.first, isFront: true);
    }

    // 2. External camera (unusual but safe fallback)
    final external = cameras.where(
      (c) => c.lensDirection == CameraLensDirection.external,
    );
    if (external.isNotEmpty) {
      return SelectedCamera(description: external.first, isFront: false);
    }

    // 3. Rear camera
    final rear = cameras.where(
      (c) => c.lensDirection == CameraLensDirection.back,
    );
    if (rear.isNotEmpty) {
      return SelectedCamera(description: rear.first, isFront: false);
    }

    // 4. Any camera (should never reach here given cameras.isNotEmpty guard)
    return SelectedCamera(description: cameras.first, isFront: false);
  }

  // ── Initialization ──────────────────────────────────────────────────────────

  /// Discovers cameras, selects the front-facing one, initializes the
  /// [CameraController], and makes it ready for [CameraPreview].
  ///
  /// Resolution: [ResolutionPreset.medium] (640×480 or similar).
  ///   - High enough for MediaPipe hand detection in Phase 15.
  ///   - Low enough to avoid unnecessary GPU/memory pressure.
  ///   - No audio requested (gestures-only app).
  ///
  /// Returns the selected [CameraDescription] so callers can identify
  /// whether a fallback camera was used.
  ///
  /// Throws [CameraServiceException] on any failure.
  Future<SelectedCamera> initialize() async {
    _isDisposed = false;

    // Dispose any existing controller before creating a new one.
    await _disposeController();

    try {
      final cameras = await discoverCameras();
      final selected = _selectCamera(cameras);

      final controller = CameraController(
        selected.description,
        ResolutionPreset.medium,
        enableAudio: false, // Phase 14: no audio needed
        imageFormatGroup: ImageFormatGroup.yuv420, // Ready for Phase 15 MediaPipe
      );

      _controller = controller;
      await controller.initialize();

      _isInitialized = true;
      debugPrint(
        '[CameraService] Initialized: '
        '${selected.isFront ? "front" : "non-front"} camera, '
        'resolution: ${controller.value.previewSize}',
      );

      return selected;
    } on CameraException catch (e) {
      _isInitialized = false;
      await _disposeController();

      throw CameraServiceException(
        kind: CameraServiceErrorKind.initializationFailed,
        message: 'Camera initialization failed.',
        cameraException: e,
      );
    } catch (e) {
      _isInitialized = false;
      await _disposeController();

      throw CameraServiceException(
        kind: CameraServiceErrorKind.initializationFailed,
        message: 'Unexpected error during camera initialization: $e',
      );
    }
  }

  // ── Disposal & Release ──────────────────────────────────────────────────────

  /// Releases the active camera controller without permanently closing the service.
  /// Used when the app goes into the background; [initialize] can be called on resume.
  Future<void> release() async {
    _isInitialized = false;
    _isStreaming = false;
    await _disposeController();
    debugPrint('[CameraService] Controller released.');
  }

  /// Stops the camera and releases all resources permanently.
  ///
  /// Safe to call multiple times — subsequent calls are no-ops.
  Future<void> dispose() async {
    _isDisposed = true;
    _isInitialized = false;
    _isStreaming = false;
    await _disposeController();
    debugPrint('[CameraService] Disposed.');
  }

  Future<void> _disposeController() async {
    final ctrl = _controller;
    _controller = null;
    _isStreaming = false;
    if (ctrl != null) {
      try {
        if (ctrl.value.isStreamingImages) {
          await ctrl.stopImageStream();
        }
        await ctrl.dispose();
      } catch (e) {
        // Swallow disposal errors — controller may already be disposed.
        debugPrint('[CameraService] Error during controller disposal: $e');
      }
    }
  }

  // ── Frame Image Streaming (Phase 15) ──────────────────────────────────────────

  /// Starts camera frame image streaming for MediaPipe processing.
  ///
  /// Invokes [onAvailable] for each raw camera frame.
  /// Guarantees that duplicate stream starts are avoided.
  Future<void> startImageStream(
    void Function(CameraImage image) onAvailable,
  ) async {
    if (_isDisposed) {
      throw const CameraServiceException(
        kind: CameraServiceErrorKind.controllerDisposed,
        message: 'Cannot start image stream on a disposed CameraService.',
      );
    }
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) {
      throw const CameraServiceException(
        kind: CameraServiceErrorKind.initializationFailed,
        message: 'Camera must be initialized before starting image stream.',
      );
    }
    if (_isStreaming) return; // Already streaming — prevent duplicate calls

    try {
      await ctrl.startImageStream(onAvailable);
      _isStreaming = true;
      debugPrint('[CameraService] Image streaming started.');
    } on CameraException catch (e) {
      _isStreaming = false;
      throw CameraServiceException(
        kind: CameraServiceErrorKind.runtimeError,
        message: 'Failed to start camera image stream.',
        cameraException: e,
      );
    } catch (e) {
      _isStreaming = false;
      throw CameraServiceException(
        kind: CameraServiceErrorKind.runtimeError,
        message: 'Unexpected error starting camera image stream: $e',
      );
    }
  }

  /// Stops camera frame image streaming.
  ///
  /// Safe to call even if the camera is not actively streaming.
  Future<void> stopImageStream() async {
    if (!_isStreaming) return;
    _isStreaming = false;
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized && ctrl.value.isStreamingImages) {
      try {
        await ctrl.stopImageStream();
        debugPrint('[CameraService] Image streaming stopped.');
      } catch (e) {
        debugPrint('[CameraService] Error stopping image stream: $e');
      }
    }
  }
}

// ── Selection Result ──────────────────────────────────────────────────────────

/// Result of camera selection — carries the description and whether
/// the chosen camera is front-facing.
class SelectedCamera {
  const SelectedCamera({
    required this.description,
    required this.isFront,
  });

  final CameraDescription description;

  /// `true` if this is the front-facing camera (desired default).
  /// `false` if a fallback camera (rear/external) was selected.
  final bool isFront;
}
