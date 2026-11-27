// lib/features/game/presentation/widgets/game_camera_view.dart
//
// Phase 14 — Real Camera Preview Widget
//
// Replaces the GameCameraPlaceholder camera viewport with the real camera preview.
//
// This widget:
//   • Watches the cameraViewModelProvider for state changes.
//   • Renders the real live CameraPreview inside the camera viewport when ready.
//   • Overlays the Figma-designed corner brackets, status bar, and phase animations
//     (Idle "Tap start to begin", Detecting "Scanning for hand...", Countdown 3-2-1,
//      GO, Thinking "AI is thinking...", Revealed "ROCK LOCKED") on top of the live feed.
//   • Renders polite, accessible permission denied and error states with retry & settings actions.
//   • Preserves 100% of the existing container design (border, glow, corner radius, aspect ratio).
//   • Does NOT contain camera business logic — all logic is in CameraViewModel.
//   • Does NOT process camera frames (Phase 15).

import 'dart:math' as math;
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/responsive/responsive_helpers.dart';
import '../../model/camera_state.dart' as model;
import '../../model/hand_detection_state.dart';
import '../../viewmodel/camera_viewmodel.dart';
import '../../model/gesture_result.dart';
import '../../viewmodel/hand_detection_viewmodel.dart';
import '../../viewmodel/gesture_recognition_viewmodel.dart';
import '../game_ui_phase.dart';
import 'hand_landmarks_painter.dart';

// ── Public widget ─────────────────────────────────────────────────────────────

/// Camera viewport widget for Phase 14.
///
/// Integrates the live camera feed into the Gesture Battle Game Screen.
class GameCameraView extends ConsumerStatefulWidget {
  const GameCameraView({
    super.key,
    required this.phase,
    required this.countdownValue,
  });

  /// Current game UI phase — drives overlaid phase indicators.
  final GameUiPhase phase;

  /// Countdown value shown over the preview during countdown phase.
  final int countdownValue;

  @override
  ConsumerState<GameCameraView> createState() => _GameCameraViewState();
}

class _GameCameraViewState extends ConsumerState<GameCameraView>
    with TickerProviderStateMixin {
  // ── Overlay animations ──────────────────────────────────────────────────────
  late final AnimationController _glowController;
  late final AnimationController _bracketController;
  late final AnimationController _idlePulseController;
  late final AnimationController _detectingController;
  late final AnimationController _countdownController;
  late final AnimationController _goController;
  late final AnimationController _thinkingController;
  late final AnimationController _thinkingInnerController;
  late final AnimationController _revealedController;

  int _prevCountdownValue = -1;
  bool _showDevDiagnostics = false;

  @override
  void initState() {
    super.initState();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _bracketController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _idlePulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _detectingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _countdownController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _goController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _thinkingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _thinkingInnerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _revealedController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    // Initialize camera on mount
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          ref.read(cameraViewModelProvider.notifier).initializeCamera();
          ref.read(handDetectionViewModelProvider.notifier).initializeDetector();
        } catch (e) {
          debugPrint('[GameCameraView] Camera/Detector init deferred: $e');
        }
      }
    });
  }

  @override
  void didUpdateWidget(GameCameraView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.phase == GameUiPhase.detecting &&
        oldWidget.phase != GameUiPhase.detecting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startHandDetection();
      });
    } else if (widget.phase == GameUiPhase.idle &&
        oldWidget.phase != GameUiPhase.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _stopHandDetection();
      });
    }

    if (widget.phase == GameUiPhase.go && oldWidget.phase != GameUiPhase.go) {
      _goController.forward(from: 0);
    }

    if (widget.phase == GameUiPhase.countdown &&
        widget.countdownValue != _prevCountdownValue) {
      _countdownController.forward(from: 0);
      _prevCountdownValue = widget.countdownValue;
    }
  }

  void _startHandDetection() {
    try {
      final cameraVm = ref.read(cameraViewModelProvider.notifier);
      final cameraState = ref.read(cameraViewModelProvider);
      if (cameraState.isReady && cameraState.controller != null) {
        ref.read(handDetectionViewModelProvider.notifier).startDetection(
              cameraService: cameraVm.cameraService,
              sensorOrientation:
                  cameraState.controller!.description.sensorOrientation,
              isFrontCamera: cameraState.isUsingFrontCamera,
            );
      }
    } catch (e) {
      debugPrint('[GameCameraView] Could not start hand detection: $e');
    }
  }

  void _stopHandDetection() {
    try {
      final cameraVm = ref.read(cameraViewModelProvider.notifier);
      ref.read(handDetectionViewModelProvider.notifier).stopDetection(
            cameraService: cameraVm.cameraService,
          );
    } catch (e) {
      debugPrint('[GameCameraView] Could not stop hand detection: $e');
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _bracketController.dispose();
    _idlePulseController.dispose();
    _detectingController.dispose();
    _countdownController.dispose();
    _goController.dispose();
    _thinkingController.dispose();
    _thinkingInnerController.dispose();
    _revealedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    model.CameraState cameraState;
    try {
      cameraState = ref.watch(cameraViewModelProvider);
      ref.listen(cameraViewModelProvider, (previous, next) {
        if (next.isReady && !(previous?.isReady ?? false)) {
          if (widget.phase == GameUiPhase.detecting) {
            _startHandDetection();
          }
        }
      });
    } catch (_) {
      cameraState = const model.CameraState.initial();
    }

    HandDetectionState handDetectionState;
    try {
      handDetectionState = ref.watch(handDetectionViewModelProvider);
    } catch (_) {
      handDetectionState = const HandDetectionState.initial();
    }

    GestureResult gestureResult;
    try {
      gestureResult = ref.watch(gestureResultProvider);
    } catch (_) {
      gestureResult = const GestureResult.initial();
    }

    final size = MediaQuery.sizeOf(context);
    final isLandscape = size.width > size.height;
    final ratio = isLandscape ? (4 / 3) : (3 / 4);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.isTablet(context) ? 32.0 : 24.0,
      ),
      child: AspectRatio(
        aspectRatio: ratio,
        child: AnimatedBuilder(
          animation: _glowController,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular(AppTheme.radii.cameraRadius),
                gradient: const LinearGradient(
                  colors: [Color(0xFF080E1E), Color(0xFF0D1428)],
                  begin: Alignment(-0.5, -1.0),
                  end: Alignment(0.5, 1.0),
                ),
                border: Border.all(color: const Color(0x4D7C3AED)),
                boxShadow: _buildBorderGlow(),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppTheme.radii.cameraRadius - 1,
                ),
                child: child,
              ),
            );
          },
          child: _buildContent(cameraState, handDetectionState, gestureResult),
        ),
      ),
    );
  }

  Widget _buildContent(
    model.CameraState cameraState,
    HandDetectionState handDetectionState,
    GestureResult gestureResult,
  ) {
    // If camera permission is denied, render permission screen
    if (cameraState.isPermissionDenied ||
        cameraState.isPermissionPermanentlyDenied) {
      return _CameraPermissionView(
        isPermanentlyDenied: cameraState.isPermissionPermanentlyDenied,
        onRetry: _handleRetry,
        onOpenSettings: _handleOpenSettings,
      );
    }

    // If camera has a fatal error or is unavailable on this device
    if (cameraState.isUnavailable) {
      return const _CameraErrorView(
        icon: Icons.videocam_off_rounded,
        title: 'No Camera Available',
        message: 'This device does not have a camera available for the game.',
        showRetry: false,
      );
    }

    if (cameraState.isError) {
      return _CameraErrorView(
        icon: Icons.error_outline_rounded,
        title: 'Camera Error',
        message: cameraState.errorMessage ??
            'An unexpected error occurred while accessing the camera.',
        showRetry: true,
        onRetry: _handleRetry,
      );
    }

    // Live preview or warming-up background container
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Layer 1: Background Feed (Live CameraPreview + Landmarks Overlay) ──
        if (cameraState.isReady && cameraState.controller != null)
          _buildLivePreview(
            cameraState.controller!,
            handDetectionState,
            cameraState,
          )
        else
          CustomPaint(painter: _GridPainter()),

        // ── Layer 2: Camera Status Badge & Dev Diagnostics Toggle (Top Right) ──
        Positioned(
          top: 14,
          right: 14,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    _showDevDiagnostics = !_showDevDiagnostics;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: _showDevDiagnostics
                        ? const Color(0xE606B6D4)
                        : const Color(0xCC050915),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0x8006B6D4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bug_report_rounded,
                        size: 11,
                        color: _showDevDiagnostics ? Colors.black : const Color(0xFF67E8F9),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'DIAG',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: _showDevDiagnostics ? Colors.black : const Color(0xFF67E8F9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildCameraBadge(cameraState),
            ],
          ),
        ),

        // ── Layer 3: Corner Brackets (HUD) ──────────────────────────────────
        _buildCornerBrackets(),

        // ── Layer 4: Game Phase Interactive Overlay ─────────────────────────
        Center(
          child: _buildPhaseContent(handDetectionState, gestureResult),
        ),

        // ── Layer 5: Bottom Status Bar ──────────────────────────────────────
        Positioned(
          bottom: 12,
          left: 0,
          right: 0,
          child: _buildStatusBar(handDetectionState, gestureResult),
        ),

        // ── Layer 6: Temporary Developer Diagnostics Overlay (toggleable) ───
        if (_showDevDiagnostics && gestureResult.diagnostics != null)
          Positioned(
            top: 48,
            left: 16,
            right: 16,
            child: _buildDevDiagnosticsOverlay(gestureResult.diagnostics!),
          ),
      ],
    );
  }

  // ── Camera Preview & Live Skeleton Layer ───────────────────────────────────

  Widget _buildLivePreview(
    CameraController controller,
    HandDetectionState handDetectionState,
    model.CameraState cameraState,
  ) {
    if (!controller.value.isInitialized) {
      return CustomPaint(painter: _GridPainter());
    }

    final previewW = controller.value.previewSize?.height ?? 480.0;
    final previewH = controller.value.previewSize?.width ?? 640.0;

    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: previewW,
        height: previewH,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(controller),
            if (handDetectionState.hasHand)
              RepaintBoundary(
                child: CustomPaint(
                  painter: HandLandmarksPainter(
                    landmarks: handDetectionState.landmarks,
                    isFrontCamera: cameraState.isUsingFrontCamera,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Camera status badge ─────────────────────────────────────────────────────

  Widget _buildCameraBadge(model.CameraState cameraState) {
    if (cameraState.isReady) {
      final isFront = cameraState.isUsingFrontCamera;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xCC050915),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isFront ? const Color(0x4D22C55E) : const Color(0x4DEAB308),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFront
                    ? const Color(0xFF22C55E)
                    : const Color(0xFFEAB308),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              isFront ? 'LIVE' : 'REAR CAM',
              style: AppTheme.text.caption.copyWith(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: isFront
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFFFDE047),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
    }

    // Loading / initializing
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xCC050915),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x337C3AED)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 8,
            height: 8,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation(Color(0xFFA78BFA)),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'STARTING CAM...',
            style: AppTheme.text.caption.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFA78BFA),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Game Phase Overlay Content ──────────────────────────────────────────────

  Widget _buildPhaseContent(HandDetectionState handDetectionState, GestureResult gestureResult) {
    switch (widget.phase) {
      case GameUiPhase.idle:
        return _buildIdleContent();
      case GameUiPhase.detecting:
        return _buildDetectingContent(handDetectionState, gestureResult);
      case GameUiPhase.countdown:
        return _buildCountdownContent();
      case GameUiPhase.go:
        return _buildGoContent();
      case GameUiPhase.thinking:
        return _buildThinkingContent();
      case GameUiPhase.revealed:
        return _buildRevealedContent(handDetectionState);
    }
  }

  // ── PHASE 1: IDLE ───────────────────────────────────────────────────────────

  Widget _buildIdleContent() {
    return AnimatedBuilder(
      animation: _idlePulseController,
      builder: (context, _) {
        final opacity = lerpDouble(0.6, 1.0, _idlePulseController.value)!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: opacity,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x267C3AED),
                  border: Border.all(color: const Color(0x4D7C3AED)),
                ),
                child: const Center(
                  child: Text('📷', style: TextStyle(fontSize: 34)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xCC050915),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x22FFFFFF)),
              ),
              child: Text(
                'Tap start to begin',
                style: AppTheme.text.bodyMedium.copyWith(
                  fontSize: 13,
                  color: const Color(0xFFCBD5E1),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── PHASE 2: DETECTING ──────────────────────────────────────────────────────

  Widget _buildDetectingContent(HandDetectionState handDetectionState, GestureResult gestureResult) {
    // A. Detection Error State
    if (handDetectionState.hasError) {
      return Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xE6050915),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x66EF4444)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Color(0xFFEF4444), size: 36),
            const SizedBox(height: 10),
            Text(
              'Detection Error',
              style: AppTheme.text.bodyMedium.copyWith(
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              handDetectionState.errorMessage ?? 'An error occurred during detection.',
              textAlign: TextAlign.center,
              style: AppTheme.text.caption.copyWith(
                color: const Color(0xFFCBD5E1),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _startHandDetection,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text('Retry Detection', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      );
    }

    // B. Hand Detected State
    if (handDetectionState.hasHand) {
      final badge = Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xCC050915),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFF00FF66)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x6600FF66),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF00FF66),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'HAND DETECTED — 21 POINTS (${(handDetectionState.confidence * 100).toInt()}% CONF)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.text.bodyMedium.copyWith(
                      fontSize: 10,
                      color: const Color(0xFF86EFAC),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // If gesture remained unknown for 5+ seconds, show feedback banner
      if (gestureResult.isUnsupported) {
        return Stack(
          alignment: Alignment.center,
          children: [
            badge,
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xE6050915),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4DF59E0B),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('⚠️', style: TextStyle(fontSize: 26)),
                  const SizedBox(height: 6),
                  Text(
                    'Unsupported Gesture',
                    style: AppTheme.text.bodyMedium.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFFBBF24),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Please show Rock, Paper or Scissors.',
                    textAlign: TextAlign.center,
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 11,
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }

      return badge;
    }

    // D. Scanning / Waiting for Hand (No Hand Detected)
    return AnimatedBuilder(
      animation: _detectingController,
      builder: (context, _) {
        final handScale = lerpDouble(1.0, 1.1, _detectingController.value)!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 130,
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ...List.generate(3, (i) => _buildDetectingRing(i)),
                  Transform.scale(
                    scale: handScale,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x2606B6D4),
                        border: Border.all(color: const Color(0x4D06B6D4)),
                      ),
                      child: const Center(
                        child: Text('🖐️', style: TextStyle(fontSize: 36)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xCC050915),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x4D06B6D4)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'No Hand Detected',
                    style: AppTheme.text.bodyMedium.copyWith(
                      fontSize: 13,
                      color: const Color(0xFF06B6D4),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Scanning for hand...',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 11,
                      color: const Color(0xFF06B6D4),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Place your hand inside the camera frame',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 10,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetectingRing(int index) {
    final ringSize = 64.0 + index * 23.0;
    final delay = index * 0.333;
    return AnimatedBuilder(
      animation: _thinkingController,
      builder: (context, _) {
        final t = ((_thinkingController.value - delay + 1.0) % 1.0);
        final maxScale = 1.8 + index * 0.4;
        final scale = lerpDouble(1.0, maxScale, t)!;
        final opacity = lerpDouble(0.5, 0.0, t)!;
        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Container(
              width: ringSize,
              height: ringSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF06B6D4), width: 2),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── PHASE 3: COUNTDOWN ──────────────────────────────────────────────────────

  Widget _buildCountdownContent() {
    final entranceScale = Tween<double>(begin: 1.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _countdownController,
        curve: const Interval(0.0, 0.58, curve: Curves.easeOut),
      ),
    );
    final pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 33),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.96), weight: 33),
      TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.0), weight: 34),
    ]).animate(
      CurvedAnimation(
        parent: _countdownController,
        curve: const Interval(0.58, 1.0, curve: Curves.easeInOut),
      ),
    );

    final ringScale = Tween<double>(begin: 1.0, end: 2.5).animate(
      CurvedAnimation(
        parent: _countdownController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );
    final ringOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _countdownController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final numberFontSize =
            (constraints.maxWidth * 0.38).clamp(56.0, 96.0);

        return AnimatedBuilder(
          animation: _countdownController,
          builder: (context, _) {
            final combinedScale = _countdownController.value < 0.58
                ? entranceScale.value
                : pulseScale.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.scale(
                      scale: ringScale.value,
                      child: Opacity(
                        opacity: ringOpacity.value,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF7C3AED),
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x807C3AED),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: combinedScale,
                      child: ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
                        ).createShader(b),
                        child: Text(
                          '${widget.countdownValue}',
                          style: AppTheme.text.displayLarge.copyWith(
                            fontSize: numberFontSize,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: Color(0x807C3AED),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xCC050915),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0x337C3AED)),
                  ),
                  child: Text(
                    'Hold your gesture!',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 12,
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── PHASE 4: GO ─────────────────────────────────────────────────────────────

  Widget _buildGoContent() {
    final entranceScale = Tween<double>(begin: 1.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _goController,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );
    final pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.95), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.08), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 30),
    ]).animate(
      CurvedAnimation(
        parent: _goController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeInOut),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final goFontSize =
            (constraints.maxWidth * 0.30).clamp(44.0, 72.0);

        return AnimatedBuilder(
          animation: _goController,
          builder: (context, _) {
            final s = _goController.value < 0.6
                ? entranceScale.value
                : pulseScale.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF22C55E),
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x9922C55E),
                            blurRadius: 28,
                          ),
                        ],
                      ),
                    ),
                    Transform.scale(
                      scale: s,
                      child: ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [Color(0xFF22C55E), Color(0xFF06B6D4)],
                        ).createShader(b),
                        child: Text(
                          'GO',
                          style: AppTheme.text.displayLarge.copyWith(
                            fontSize: goFontSize,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: Color(0x9922C55E),
                                blurRadius: 28,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xCC050915),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0x4D22C55E)),
                  ),
                  child: Text(
                    'Show your gesture!',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 12,
                      color: const Color(0xFF86EFAC),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── PHASE 5: THINKING ───────────────────────────────────────────────────────

  Widget _buildThinkingContent() {
    return AnimatedBuilder(
      animation: Listenable.merge(
        [_thinkingController, _thinkingInnerController],
      ),
      builder: (context, _) {
        final innerScale =
            lerpDouble(0.85, 1.05, _thinkingInnerController.value)!;
        final innerOpacity =
            lerpDouble(0.6, 1.0, _thinkingInnerController.value)!;
        final rotation = _thinkingController.value * 2 * math.pi;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: rotation,
                  child: CustomPaint(
                    size: const Size(80, 80),
                    painter: _ArcPainter(),
                  ),
                ),
                Transform.scale(
                  scale: innerScale,
                  child: Opacity(
                    opacity: innerOpacity,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xCC050915),
                        border: Border.all(color: const Color(0x4D7C3AED)),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.psychology_rounded,
                          size: 28,
                          color: Color(0xFFA78BFA),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) => _buildThinkingDot(i)),
            ),
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xCC050915),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x337C3AED)),
              ),
              child: Text(
                'AI is thinking...',
                style: AppTheme.text.bodyMedium.copyWith(
                  fontSize: 12,
                  color: const Color(0xFFA78BFA),
                  letterSpacing: 0.08 * 12,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildThinkingDot(int index) {
    final delay = index * 0.267;
    return AnimatedBuilder(
      animation: _thinkingController,
      builder: (context, _) {
        final t =
            ((_thinkingController.value * 1.4 / 0.7 - delay + 2.0) % 1.0);
        final yOffset = math.sin(t * math.pi) * -6.0;
        final opacity = lerpDouble(0.3, 1.0, math.sin(t * math.pi))!;
        return Padding(
          padding: EdgeInsets.only(right: index < 2 ? 6.0 : 0),
          child: Transform.translate(
            offset: Offset(0, yOffset),
            child: Opacity(
              opacity: opacity.clamp(0.3, 1.0),
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF7C3AED),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── PHASE 6: REVEALED ───────────────────────────────────────────────────────

  Widget _buildRevealedContent(HandDetectionState handDetectionState) {
    return AnimatedBuilder(
      animation: _revealedController,
      builder: (context, _) {
        final pulse = lerpDouble(1.0, 1.08, _revealedController.value)!;
        final hasHand = handDetectionState.hasHand;
        final emoji = hasHand ? '✋' : '✊';
        final label = hasHand ? 'HAND DETECTED' : 'ROCK LOCKED';

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.scale(
              scale: pulse,
              child: Container(
                decoration: const BoxDecoration(
                  boxShadow: [
                    BoxShadow(color: Color(0xB206B6D4), blurRadius: 18),
                  ],
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 64)),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xCC050915),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x4D06B6D4)),
              ),
              child: Text(
                label,
                style: AppTheme.text.headingSmall.copyWith(
                  fontSize: 10,
                  color: const Color(0xFF67E8F9),
                  letterSpacing: 0.1 * 10,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Corner brackets ─────────────────────────────────────────────────────────

  Widget _buildCornerBrackets() {
    final isDetecting = widget.phase == GameUiPhase.detecting;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _bracketController,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _CornerBracketWidget(
                    corner: _Corner.topLeft,
                    isActive: isDetecting,
                    animValue: _bracketController.value,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _CornerBracketWidget(
                    corner: _Corner.topRight,
                    isActive: isDetecting,
                    animValue: _bracketController.value,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _CornerBracketWidget(
                    corner: _Corner.bottomLeft,
                    isActive: isDetecting,
                    animValue: _bracketController.value,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _CornerBracketWidget(
                    corner: _Corner.bottomRight,
                    isActive: isDetecting,
                    animValue: _bracketController.value,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Status bar ──────────────────────────────────────────────────────────────

  Widget _buildStatusBar(HandDetectionState handDetectionState, GestureResult gestureResult) {
    final isDetecting = widget.phase == GameUiPhase.detecting;
    final isHandDetected = isDetecting && handDetectionState.hasHand;
    final isGestureStable = isHandDetected &&
        gestureResult.isStable &&
        gestureResult.gesture != GestureType.unknown;
    final isUnsupported = isHandDetected && gestureResult.isUnsupported;

    // Status bar color: amber for unsupported gesture, cyan for stable gesture, green for hand present,
    // neutral otherwise.
    final borderColor = isUnsupported
        ? const Color(0xCCF59E0B)
        : isGestureStable
            ? const Color(0x8006B6D4)
            : isHandDetected
                ? const Color(0x8000FF66)
                : const Color(0x12FFFFFF);

    final glowColor = isUnsupported
        ? const Color(0x4DF59E0B)
        : isGestureStable
            ? const Color(0x3306B6D4)
            : isHandDetected
                ? const Color(0x3300FF66)
                : null;

    return Center(
      child: GestureDetector(
        onLongPress: () {
          setState(() {
            _showDevDiagnostics = !_showDevDiagnostics;
          });
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xCC050915),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor),
                boxShadow: glowColor != null
                    ? [BoxShadow(color: glowColor, blurRadius: 8, spreadRadius: 1)]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StatusDot(phase: widget.phase),
                  const SizedBox(width: 8),
                  Text(
                    _getStatusText(handDetectionState, gestureResult),
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 11,
                      color: isUnsupported
                          ? const Color(0xFFFBBF24)
                          : isGestureStable
                              ? const Color(0xFF67E8F9)
                              : isHandDetected
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevDiagnosticsOverlay(GestureDiagnostics diag) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showDevDiagnostics = false;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xF2050915),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0x6606B6D4)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'DEV DIAGNOSTICS (tap to hide)',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF67E8F9),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Frame #${diag.frameSequence} | ${diag.timestampMs}ms',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 8.5,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Raw: ${diag.rawGesture.name.toUpperCase()}',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF86EFAC),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Stable: ${diag.stabilizedGesture.name.toUpperCase()}',
                    style: AppTheme.text.caption.copyWith(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF67E8F9),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ...diag.fingers.map((f) => Text(
                    '${f.name.padRight(6)}: ${f.state.name.toUpperCase().padRight(9)} '
                    'PIP:${f.pipAngleDeg.toInt()}° DIP:${f.dipAngleDeg.toInt()}° '
                    'rch:${f.reachRatio.toStringAsFixed(2)} wst:${f.wristRatio.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 8.5,
                      color: Colors.white70,
                    ),
                  )),
              Text(
                'Thumb : ${diag.thumb.state.name.toUpperCase().padRight(9)} '
                'span:${diag.thumb.spanRatio.toStringAsFixed(2)} idx:${diag.thumb.indexProximityRatio.toStringAsFixed(2)} '
                'IP:${diag.thumb.ipAngleDeg.toInt()}°',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 8.5,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Scores: Rock: ${diag.rockScore.toStringAsFixed(2)} | '
                'Paper: ${diag.paperScore.toStringAsFixed(2)} | '
                'Scissors: ${diag.scissorsScore.toStringAsFixed(2)}',
                style: AppTheme.text.caption.copyWith(
                  fontSize: 8.5,
                  color: const Color(0xFFFDE047),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStatusText(HandDetectionState handDetectionState, GestureResult gestureResult) {
    switch (widget.phase) {
      case GameUiPhase.idle:
        return 'Point camera at hand';
      case GameUiPhase.detecting:
        if (handDetectionState.hasError) return 'Detection Error';
        if (handDetectionState.isInitializing) return 'Initializing...';
        if (!handDetectionState.hasHand) return 'No Hand Detected';
        if (gestureResult.isUnsupported) return 'Unsupported Gesture';
        // Hand present — show gesture recognition status.
        if (gestureResult.isStable && gestureResult.gesture != GestureType.unknown) {
          return gestureResult.gesture.statusLabel;
        }
        return 'RECOGNIZING...';
      case GameUiPhase.countdown:
      case GameUiPhase.go:
        return 'Round starting...';
      case GameUiPhase.thinking:
        return 'AI choosing move...';
      case GameUiPhase.revealed:
        return handDetectionState.hasHand
            ? 'Hand Captured!'
            : 'Gesture captured!';
    }
  }
  // ── Border glow ────────────────────────────────────────────────────────────

  List<BoxShadow> _buildBorderGlow() {
    if (widget.phase == GameUiPhase.idle) {
      return const [
        BoxShadow(
          color: Color(0x4D7C3AED),
          blurRadius: 6,
          spreadRadius: 0,
        )
      ];
    }
    final t = _glowController.value;
    final blurA = lerpDouble(14, 28, t)!;
    final blurB = lerpDouble(2, 6, t)!;
    final colorA =
        Color.lerp(const Color(0x667C3AED), const Color(0x8006B6D4), t)!;
    return [BoxShadow(color: colorA, blurRadius: blurA, spreadRadius: blurB)];
  }

  // ── Handlers ───────────────────────────────────────────────────────────────

  Future<void> _handleRetry() async {
    try {
      await ref.read(cameraViewModelProvider.notifier).retryInitialization();
    } catch (e) {
      debugPrint('[GameCameraView] Retry failed: $e');
    }
  }

  Future<void> _handleOpenSettings() async {
    await ph.openAppSettings();
  }
}


// ── Permission View ───────────────────────────────────────────────────────────

class _CameraPermissionView extends StatelessWidget {
  const _CameraPermissionView({
    required this.isPermanentlyDenied,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final bool isPermanentlyDenied;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x267C3AED),
                border: Border.all(color: const Color(0x4D7C3AED)),
              ),
              child: const Icon(
                Icons.videocam_off_rounded,
                color: Color(0xFFA78BFA),
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Camera Access Required',
              style: AppTheme.text.headingSmall.copyWith(
                color: AppTheme.colors.textPrimary,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isPermanentlyDenied
                  ? 'Camera access was permanently denied. Open Settings to allow camera access for the game.'
                  : 'Allow camera access to use hand gestures during the game.',
              style: AppTheme.text.bodyMedium.copyWith(
                color: AppTheme.colors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isPermanentlyDenied)
                  ElevatedButton(
                    onPressed: onOpenSettings,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text('Open Settings',
                        style: TextStyle(fontSize: 12)),
                  )
                else
                  ElevatedButton(
                    onPressed: onRetry,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text('Grant Access',
                        style: TextStyle(fontSize: 12)),
                  ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: onRetry,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF94A3B8),
                    side: const BorderSide(color: Color(0x33FFFFFF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  child: const Text('Retry', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error View ────────────────────────────────────────────────────────────────

class _CameraErrorView extends StatelessWidget {
  const _CameraErrorView({
    required this.icon,
    required this.title,
    required this.message,
    required this.showRetry,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool showRetry;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x26EF4444),
                border: Border.all(color: const Color(0x4DEF4444)),
              ),
              child: Icon(icon, color: const Color(0xFFF87171), size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTheme.text.headingSmall.copyWith(
                color: AppTheme.colors.textPrimary,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: AppTheme.text.bodyMedium.copyWith(
                color: AppTheme.colors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (showRetry && onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 14),
                label: const Text('Retry', style: TextStyle(fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Status Dot ────────────────────────────────────────────────────────────────

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.phase});

  final GameUiPhase phase;

  @override
  Widget build(BuildContext context) {
    final color = switch (phase) {
      GameUiPhase.idle => const Color(0xFF475569),
      GameUiPhase.detecting => const Color(0xFF06B6D4),
      GameUiPhase.countdown => const Color(0xFF7C3AED),
      GameUiPhase.go => const Color(0xFF22C55E),
      GameUiPhase.thinking => const Color(0xFFA78BFA),
      GameUiPhase.revealed => const Color(0xFF06B6D4),
    };

    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.6),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

// ── Corner Bracket ────────────────────────────────────────────────────────────

enum _Corner { topLeft, topRight, bottomLeft, bottomRight }

class _CornerBracketWidget extends StatelessWidget {
  const _CornerBracketWidget({
    required this.corner,
    required this.isActive,
    required this.animValue,
  });

  final _Corner corner;
  final bool isActive;
  final double animValue;

  @override
  Widget build(BuildContext context) {
    final baseColor =
        isActive ? const Color(0xFF06B6D4) : const Color(0x667C3AED);
    final activeColor =
        isActive ? const Color(0xFF67E8F9) : const Color(0xCC7C3AED);
    final color = Color.lerp(baseColor, activeColor, animValue)!;

    return CustomPaint(
      size: const Size(20, 20),
      painter: _BracketPainter(corner: corner, color: color),
    );
  }
}

class _BracketPainter extends CustomPainter {
  const _BracketPainter({required this.corner, required this.color});

  final _Corner corner;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    const len = 16.0;

    switch (corner) {
      case _Corner.topLeft:
        path.moveTo(0, len);
        path.lineTo(0, 0);
        path.lineTo(len, 0);
        break;
      case _Corner.topRight:
        path.moveTo(size.width - len, 0);
        path.lineTo(size.width, 0);
        path.lineTo(size.width, len);
        break;
      case _Corner.bottomLeft:
        path.moveTo(0, size.height - len);
        path.lineTo(0, size.height);
        path.lineTo(len, size.height);
        break;
      case _Corner.bottomRight:
        path.moveTo(size.width - len, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width, size.height - len);
        break;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_BracketPainter old) =>
      old.color != color || old.corner != corner;
}

// ── Background Grid ───────────────────────────────────────────────────────────

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x0A7C3AED)
      ..strokeWidth = 1.0;
    const spacing = 32.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter _) => false;
}

// ── Thinking Arc ──────────────────────────────────────────────────────────────

class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    const startAngle = -math.pi / 2;
    const sweepAngle = 270 * math.pi / 180;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [Color(0xFF7C3AED), Color(0xFF06B6D4), Colors.transparent],
        stops: [0.0, 0.75, 1.0],
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter _) => false;
}
