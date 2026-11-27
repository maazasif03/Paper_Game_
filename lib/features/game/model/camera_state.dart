// lib/features/game/model/camera_state.dart
//
// Phase 14 — Camera State Model
//
// Immutable value object representing the camera's current state.
// Consumed by CameraViewModel and rendered by GameCameraView.

import 'package:camera/camera.dart';
import '../../../services/camera/camera_service.dart';

// ── Camera status ─────────────────────────────────────────────────────────────

/// The camera's lifecycle status.
///
/// Maps directly to the states described in Phase 14 spec §12.
enum CameraStatus {
  /// Camera has not started; no initialization attempted yet.
  initial,

  /// Camera permission check or initialization is in progress.
  loading,

  /// Camera is initialized and the preview is live.
  ready,

  /// Camera permission was denied by the user.
  permissionDenied,

  /// Camera permission permanently denied (user must go to settings).
  permissionPermanentlyDenied,

  /// No suitable camera is available on this device.
  unavailable,

  /// An unexpected error occurred.
  error,
}

// ── Camera State ──────────────────────────────────────────────────────────────

/// Immutable state snapshot for the camera integration.
///
/// Used by [CameraViewModel] and consumed by [GameCameraView].
class CameraState {
  const CameraState({
    required this.status,
    this.controller,
    this.isUsingFrontCamera = true,
    this.errorMessage,
    this.errorKind,
  });

  /// Current camera status.
  final CameraStatus status;

  /// Initialized [CameraController]. `null` unless [status] is [CameraStatus.ready].
  final CameraController? controller;

  /// Whether the active camera is the front-facing one.
  /// `false` means a fallback (rear/external) camera is in use.
  final bool isUsingFrontCamera;

  /// Human-readable error message. Non-null when [status] is
  /// [CameraStatus.error] or [CameraStatus.unavailable].
  final String? errorMessage;

  /// The specific error kind from [CameraServiceException.kind].
  /// Allows the UI to render targeted help text.
  final CameraServiceErrorKind? errorKind;

  // ── Named constructors ──────────────────────────────────────────────────────

  /// Initial state — camera not yet started.
  const CameraState.initial()
      : status = CameraStatus.initial,
        controller = null,
        isUsingFrontCamera = true,
        errorMessage = null,
        errorKind = null;

  /// Camera permission check or initialization in progress.
  const CameraState.loading()
      : status = CameraStatus.loading,
        controller = null,
        isUsingFrontCamera = true,
        errorMessage = null,
        errorKind = null;

  /// Camera is ready and the preview is live.
  const CameraState.ready({
    required this.controller,
    required this.isUsingFrontCamera,
  })  : status = CameraStatus.ready,
        errorMessage = null,
        errorKind = null;

  /// User denied camera permission.
  const CameraState.permissionDenied()
      : status = CameraStatus.permissionDenied,
        controller = null,
        isUsingFrontCamera = true,
        errorMessage = null,
        errorKind = null;

  /// User permanently denied camera permission.
  const CameraState.permissionPermanentlyDenied()
      : status = CameraStatus.permissionPermanentlyDenied,
        controller = null,
        isUsingFrontCamera = true,
        errorMessage = null,
        errorKind = null;

  /// No camera hardware available on the device.
  const CameraState.unavailable()
      : status = CameraStatus.unavailable,
        controller = null,
        isUsingFrontCamera = false,
        errorMessage = 'No camera is available on this device.',
        errorKind = CameraServiceErrorKind.noCameraAvailable;

  /// A camera error occurred.
  const CameraState.error({
    required String message,
    CameraServiceErrorKind? kind,
  })  : status = CameraStatus.error,
        controller = null,
        isUsingFrontCamera = true,
        errorMessage = message,
        errorKind = kind;

  // ── Convenience getters ─────────────────────────────────────────────────────

  bool get isInitial => status == CameraStatus.initial;
  bool get isLoading => status == CameraStatus.loading;
  bool get isReady => status == CameraStatus.ready;
  bool get isPermissionDenied => status == CameraStatus.permissionDenied;
  bool get isPermissionPermanentlyDenied =>
      status == CameraStatus.permissionPermanentlyDenied;
  bool get isUnavailable => status == CameraStatus.unavailable;
  bool get isError => status == CameraStatus.error;

  bool get hasError =>
      status == CameraStatus.error || status == CameraStatus.unavailable;

  bool get showPermissionUI =>
      status == CameraStatus.permissionDenied ||
      status == CameraStatus.permissionPermanentlyDenied;

  @override
  String toString() =>
      'CameraState(status: ${status.name}, '
      'isReady: $isReady, '
      'isUsingFrontCamera: $isUsingFrontCamera, '
      'errorMessage: $errorMessage)';
}
