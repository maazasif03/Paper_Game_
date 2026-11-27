// lib/features/game/viewmodel/camera_viewmodel.dart
//
// Phase 14 — Camera ViewModel
//
// Manages camera permission handling and lifecycle as a Riverpod Notifier.
//
// Responsibilities:
//   • Check camera permission via permission_handler and the camera plugin.
//   • Delegate camera initialization to CameraService.
//   • Expose CameraState to the UI layer.
//   • Handle app lifecycle (resumed / paused) via WidgetsBindingObserver.
//   • Prevent duplicate initialization, double-disposal, and race conditions.
//   • Release camera resources on disposal.
//
// Does NOT:
//   • Contain UI rendering logic.
//   • Know about the Game Screen's visual phase.
//   • Process camera frames (Phase 15).
//   • Calculate gesture results (Phase 16).

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../model/camera_state.dart';
import '../../../services/camera/camera_service.dart';

// ── Provider ──────────────────────────────────────────────────────────────────

/// Riverpod provider for the [CameraViewModel].
///
/// Scoped to the Game Screen — the ViewModel is created when the screen mounts
/// and disposed when the screen unmounts, releasing the camera automatically.
final cameraViewModelProvider =
    NotifierProvider.autoDispose<CameraViewModel, CameraState>(
  CameraViewModel.new,
);

// ── ViewModel ─────────────────────────────────────────────────────────────────

/// Controls camera lifecycle for the Game Screen.
///
/// Lifecycle:
///   1. [initializeCamera] — called when the Game Screen mounts.
///   2. [pauseCamera]      — called when the app goes to background.
///   3. [resumeCamera]     — called when the app returns to foreground.
///   4. [disposeCamera]    — called when the Game Screen unmounts (via provider disposal).
class CameraViewModel extends Notifier<CameraState>
    with WidgetsBindingObserver {
  late final CameraService _cameraService;
  bool _disposed = false;
  bool _initInProgress = false;

  /// The underlying [CameraService] instance.
  CameraService get cameraService => _cameraService;

  @override
  CameraState build() {
    _cameraService = CameraService();
    _disposed = false;
    _initInProgress = false;
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      _onProviderDispose();
    });
    return const CameraState.initial();
  }

  // ── Initialization ──────────────────────────────────────────────────────────

  /// Requests camera permission (if not already granted) and initializes
  /// the camera.
  ///
  /// Safe to call multiple times — concurrent calls are ignored while one
  /// is already in progress.
  Future<void> initializeCamera() async {
    if (_disposed || _initInProgress) return;
    if (state.isReady) return; // Already initialized.

    _initInProgress = true;
    _safeSetState(const CameraState.loading());

    try {
      // ── 1. Check / request permission ─────────────────────────────────────
      final permissionResult = await _checkCameraPermission();
      if (permissionResult != null) {
        // Non-null means a denied/permanent state was set; stop here.
        _initInProgress = false;
        return;
      }

      // ── 2. Initialize camera via service ──────────────────────────────────
      if (_disposed) {
        _initInProgress = false;
        return;
      }

      final selected = await _cameraService.initialize();

      if (_disposed) {
        // ViewModel was disposed while awaiting — release the controller.
        await _cameraService.dispose();
        _initInProgress = false;
        return;
      }

      final controller = _cameraService.controller;
      if (controller == null || !controller.value.isInitialized) {
        _safeSetState(const CameraState.error(
          message: 'Camera initialized but controller is unavailable.',
        ));
        _initInProgress = false;
        return;
      }

      _safeSetState(CameraState.ready(
        controller: controller,
        isUsingFrontCamera: selected.isFront,
      ));

      debugPrint(
        '[CameraViewModel] Camera ready. '
        'Front: ${selected.isFront}',
      );
    } on CameraServiceException catch (e) {
      debugPrint('[CameraViewModel] CameraServiceException: $e');
      _handleCameraServiceError(e);
    } on CameraException catch (e) {
      debugPrint('[CameraViewModel] CameraException: ${e.code} ${e.description}');
      _handleCameraException(e);
    } catch (e) {
      debugPrint('[CameraViewModel] Unexpected error: $e');
      _safeSetState(const CameraState.error(
        message: 'An unexpected error occurred while accessing the camera.',
      ));
    } finally {
      _initInProgress = false;
    }
  }

  // ── Permission ──────────────────────────────────────────────────────────────

  /// Checks and requests camera permission using permission_handler.
  ///
  /// Returns `null` if permission is granted (caller should proceed).
  /// Returns a [CameraState] describing the denial and sets it if denied.
  Future<CameraState?> _checkCameraPermission() async {
    try {
      var status = await ph.Permission.camera.status;

      if (status.isGranted) return null;

      if (status.isPermanentlyDenied) {
        final denied = const CameraState.permissionPermanentlyDenied();
        _safeSetState(denied);
        return denied;
      }

      // Request permission
      status = await ph.Permission.camera.request();

      if (status.isGranted) return null;

      if (status.isPermanentlyDenied) {
        final denied = const CameraState.permissionPermanentlyDenied();
        _safeSetState(denied);
        return denied;
      }

      // Denied (not permanently)
      final denied = const CameraState.permissionDenied();
      _safeSetState(denied);
      return denied;
    } catch (e) {
      // Permission_handler threw — fall through and attempt camera init anyway.
      // The camera plugin will surface its own permission error if blocked.
      debugPrint('[CameraViewModel] Permission check error: $e');
      return null;
    }
  }

  // ── Retry ───────────────────────────────────────────────────────────────────

  /// Retries camera initialization after permission denial.
  ///
  /// Called by the UI when the user taps the retry button after granting
  /// permission in system settings.
  Future<void> retryInitialization() async {
    if (_disposed) return;
    // Reset state and re-attempt full initialization.
    _safeSetState(const CameraState.initial());
    await initializeCamera();
  }

  // ── Lifecycle ───────────────────────────────────────────────────────────────

  /// Called by the Game Screen when the app goes to background.
  ///
  /// Releases the camera controller so the OS can reclaim camera resources.
  Future<void> pauseCamera() async {
    if (_disposed) return;
    if (!state.isReady) return;

    debugPrint('[CameraViewModel] Pausing camera.');
    await _cameraService.release();
  }

  /// Called by the Game Screen when the app returns to foreground.
  ///
  /// Re-initializes the camera if it was previously ready.
  Future<void> resumeCamera() async {
    if (_disposed) return;

    debugPrint('[CameraViewModel] Resuming camera.');
    // Reset to initial so initializeCamera doesn't see isReady == true.
    _safeSetState(const CameraState.initial());
    await initializeCamera();
  }

  // ── WidgetsBindingObserver ──────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (_disposed) return;

    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('[CameraViewModel] App resumed.');
        resumeCamera();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        debugPrint('[CameraViewModel] App paused/inactive/detached.');
        pauseCamera();
        break;
    }
  }

  // ── Error handling ──────────────────────────────────────────────────────────

  void _handleCameraServiceError(CameraServiceException e) {
    switch (e.kind) {
      case CameraServiceErrorKind.noCameraAvailable:
        _safeSetState(const CameraState.unavailable());
        break;
      case CameraServiceErrorKind.noFrontCamera:
        _safeSetState(const CameraState.unavailable());
        break;
      case CameraServiceErrorKind.initializationFailed:
        _handleCameraException(e.cameraException);
        break;
      case CameraServiceErrorKind.runtimeError:
        _safeSetState(CameraState.error(
          message: 'The camera encountered a runtime error. Please try again.',
          kind: e.kind,
        ));
        break;
      case CameraServiceErrorKind.controllerDisposed:
        break;
    }
  }

  void _handleCameraException(CameraException? e) {
    if (e == null) {
      _safeSetState(const CameraState.error(
        message: 'An unknown camera error occurred.',
      ));
      return;
    }

    switch (e.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
        _safeSetState(const CameraState.permissionDenied());
        break;
      case 'CameraAccessRestricted':
        _safeSetState(const CameraState.permissionPermanentlyDenied());
        break;
      case 'CameraNotFound':
        _safeSetState(const CameraState.unavailable());
        break;
      case 'cameraPermission':
        _safeSetState(const CameraState.permissionDenied());
        break;
      default:
        _safeSetState(CameraState.error(
          message: 'Camera error: ${e.description ?? e.code}. Please try again.',
          kind: CameraServiceErrorKind.initializationFailed,
        ));
    }
  }

  // ── Open app settings ───────────────────────────────────────────────────────

  /// Opens the application's system settings page.
  ///
  /// Called from the UI when permission is permanently denied.
  Future<void> openAppSettings() async {
    await ph.openAppSettings();
  }

  // ── Safe state mutation ─────────────────────────────────────────────────────

  void _safeSetState(CameraState newState) {
    if (_disposed) return;
    state = newState;
  }

  // ── Disposal ─────────────────────────────────────────────────────────────────

  /// Called by the Riverpod provider's onDispose callback.
  void _onProviderDispose() {
    if (_disposed) return;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _cameraService.dispose();
    debugPrint('[CameraViewModel] Provider disposed — camera released.');
  }
}
