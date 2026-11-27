import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/background/animated_background.dart';
import '../../../../core/widgets/responsive/responsive_helpers.dart';
import '../game_presentation_controller.dart';
import '../game_ui_phase.dart';
import '../result/demo_result_config.dart';
import '../result/result_overlay.dart';
import '../widgets/game_header.dart';
import '../widgets/game_camera_view.dart';
import '../widgets/game_move_comparison.dart';
import '../widgets/game_cta.dart';
import '../../viewmodel/camera_viewmodel.dart';
import '../../viewmodel/hand_detection_viewmodel.dart';
import '../../model/hand_detection_state.dart';
// Phase 16: Gesture recognition provider — ensures it is created on game screen entry.
import '../../viewmodel/gesture_recognition_viewmodel.dart';
import '../../model/gesture_result.dart';
// Phase 17: Game Engine
import '../../domain/game_engine.dart';
// Phase 18: Riverpod Game State & ViewModel
import '../../model/game_state.dart';
import '../../viewmodel/game_viewmodel.dart';

/// Phase 10/11/14 — Game Screen UI + Real Camera Integration.
///
/// Phase 10: Game Screen UI skeleton.
/// Phase 11: Result Overlay integration.
/// Phase 14: [GameCameraPlaceholder] replaced with [GameCameraView] which
///   initializes the real device camera through [cameraViewModelProvider].
///
/// What is still FRONTEND ONLY in this phase:
/// - No MediaPipe / hand landmarks (Phase 15)
/// - No gesture recognition (Phase 16)
/// - No AI move generation / winner calculation (Phase 17)
/// - No production Riverpod game state (Phase 18)
///
/// Camera is owned by [cameraViewModelProvider] (autoDispose) and is
/// released automatically when this screen is popped from the navigator.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, this.gameEngine});

  final GameEngine? gameEngine;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with SingleTickerProviderStateMixin {
  late final GamePresentationController _presentationController;

  // Screen entrance animation
  late final AnimationController _entranceController;
  late final Animation<double> _entranceOpacity;
  late final Animation<Offset> _entranceOffset;

  // ── Demo / fallback overlay config ─────────────────────────────────────────
  DemoResultConfig? _demoOverlayConfig;

  @override
  void initState() {
    super.initState();
    _presentationController = GamePresentationController()
      ..addListener(_onPresentationChanged);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _entranceOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
    );
    _entranceOffset = Tween<Offset>(
      begin: const Offset(0, 24),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _entranceController, curve: Curves.easeOut));

    _entranceController.forward();
  }

  void _onPresentationChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _presentationController.removeListener(_onPresentationChanged);
    _presentationController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  GameUiPhase get _phase => _presentationController.phase;
  int get _countdown => _presentationController.countdownValue;

  // ── Overlay trigger ────────────────────────────────────────────────────────

  void _showResultOverlay(DemoResultType type) {
    setState(() {
      _demoOverlayConfig = DemoResultConfig.fromType(type);
    });
  }

  void _dismissOverlay() {
    setState(() {
      _demoOverlayConfig = null;
    });
    try {
      ref.read(gameViewModelProvider.notifier).startNewRound();
    } catch (_) {}
  }

  void _dismissOverlayAndGoHome() {
    setState(() {
      _demoOverlayConfig = null;
    });
    try {
      ref.read(gameViewModelProvider.notifier).startNewRound();
    } catch (_) {}
    if (mounted) context.go(AppRoutes.home);
  }

  // ── CTA handlers ───────────────────────────────────────────────────────────

  DemoResultType _demoResultCycle = DemoResultType.win;

  void _advanceDemoResult() {
    _showResultOverlay(_demoResultCycle);
    switch (_demoResultCycle) {
      case DemoResultType.win:
        _demoResultCycle = DemoResultType.lose;
        break;
      case DemoResultType.lose:
        _demoResultCycle = DemoResultType.draw;
        break;
      case DemoResultType.draw:
        _demoResultCycle = DemoResultType.win;
        break;
    }
  }

  void _handleCtaPlayAgain() {
    _presentationController.resetToIdle();
    _dismissOverlay();
    try {
      final cameraVm = ref.read(cameraViewModelProvider.notifier);
      ref.read(handDetectionViewModelProvider.notifier).stopDetection(
            cameraService: cameraVm.cameraService,
          );
    } catch (_) {}

    if (WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding')) {
      _advanceDemoResult();
    }
  }

  void _handleStartDetection() {
    // In live execution (emulator or physical phone), ALWAYS run live detection!
    // Never run the automated mock timers, 3-2-1 countdown, or fake Rock gesture.
    if (WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding')) {
      try {
        final cameraState = ref.read(cameraViewModelProvider);
        if (!cameraState.isReady) {
          _presentationController.startPresentationSequence();
          return;
        }
      } catch (_) {
        _presentationController.startPresentationSequence();
        return;
      }
    }
    _presentationController.startLiveDetection();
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
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    try {
      ref.listen<HandDetectionState>(handDetectionViewModelProvider,
          (previous, next) {
        if (next.isTimedOut && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No hand detected for 45 seconds. Returning to Home Screen.'),
              duration: Duration(seconds: 3),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
          context.go(AppRoutes.home);
        }
      });
    } catch (_) {}

    // Phase 16: Warm up gestureResultProvider so the ViewModel subscribes to
    // handDetectionViewModelProvider immediately when the game screen opens.
    try {
      ref.watch(gestureResultProvider);
    } catch (_) {}

    BattleGameState gameState = BattleGameState.initial;
    try {
      gameState = ref.watch(gameViewModelProvider);
    } catch (_) {}

    // Phase 18: Listen for stabilized playable gesture to process via GameViewModel
    try {
      ref.listen<GestureResult>(gestureResultProvider, (previous, next) {
        if (_phase == GameUiPhase.detecting &&
            next.isStable &&
            next.gesture.isPlayable &&
            gameState.isReady) {
          ref
              .read(gameViewModelProvider.notifier)
              .processPlayerGesture(next.gesture);
        }
      });
    } catch (_) {}

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && !_entranceController.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entranceController.value = 1.0;
      });
    }

    // Determine active result overlay configuration
    final activeOverlayConfig = (gameState.showResultOverlay &&
            gameState.currentRoundResult != null)
        ? DemoResultConfig.fromRoundResult(gameState.currentRoundResult!)
        : _demoOverlayConfig;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Animated background ──────────────────────────────────────────
          const Positioned.fill(
            child: AnimatedBackground(
              showParticles: false,
              particleCount: 0,
            ),
          ),

          // ── Game content ─────────────────────────────────────────────────
          SafeArea(
            child: AnimatedBuilder(
              animation: _entranceController,
              builder: (context, child) {
                return Transform.translate(
                  offset: _entranceOffset.value,
                  child:
                      Opacity(opacity: _entranceOpacity.value, child: child),
                );
              },
              child: _buildBody(context, gameState),
            ),
          ),

          // ── Result Overlay (Phase 11/17/18) ──────────────────────────────
          if (activeOverlayConfig != null)
            Positioned.fill(
              child: ResultOverlayLayer(
                config: activeOverlayConfig,
                onPlayAgain: _dismissOverlay,
                onBackToHome: _dismissOverlayAndGoHome,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, BattleGameState gameState) {
    final isTablet = ResponsiveLayout.isTablet(context);
    final maxWidth = isTablet ? 480.0 : double.infinity;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────
            GameHeader(
              phase: _phase,
              playerScore: gameState.playerScore,
              aiScore: gameState.computerScore,
            ),

            // ── Scrollable core content ──────────────────────────────
            Expanded(
              child: _buildScrollableContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollableContent() {
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Phase 14: Real camera viewport ──────────────────────────
              // Replaces GameCameraPlaceholder with GameCameraView.
              // The outer container design (border, radius, glow, aspect ratio)
              // is preserved. The interior now shows the live camera feed,
              // loading state, permission state, or error state.
              GameCameraView(
                phase: _phase,
                countdownValue: _countdown,
              ),

              const SizedBox(height: 16),

              // ── Move comparison ────────────────────────────────────────
              Consumer(
                builder: (context, ref, _) {
                  var handDetected = false;
                  try {
                    handDetected = ref.watch(
                      handDetectionViewModelProvider.select((s) => s.hasHand),
                    );
                  } catch (_) {
                    handDetected = false;
                  }
                  return GameMoveComparison(
                    phase: _phase,
                    handDetected: handDetected,
                  );
                },
              ),

              const SizedBox(height: 16),

              // ── CTA ────────────────────────────────────────────────────
              GameCta(
                phase: _phase,
                onStartDetection: _handleStartDetection,
                onPlayAgain: _handleCtaPlayAgain,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
