import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:stone_paper/features/game/model/camera_state.dart';
import 'package:stone_paper/features/game/model/hand_detection_state.dart';
import 'package:stone_paper/features/game/model/hand_landmark.dart';
import 'package:stone_paper/features/game/view/game_screen.dart';
import 'package:stone_paper/features/game/viewmodel/camera_viewmodel.dart';
import 'package:stone_paper/features/game/viewmodel/hand_detection_viewmodel.dart';
import 'package:stone_paper/services/camera/camera_service.dart';

class _FakeCameraController extends Fake implements CameraController {
  _FakeCameraController({
    required this.description,
    required CameraValue initialValue,
  }) : _notifier = ValueNotifier<CameraValue>(initialValue);

  final ValueNotifier<CameraValue> _notifier;

  @override
  final CameraDescription description;

  @override
  CameraValue get value => _notifier.value;

  @override
  set value(CameraValue newValue) => _notifier.value = newValue;

  @override
  void addListener(VoidCallback listener) => _notifier.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _notifier.removeListener(listener);

  @override
  Widget buildPreview() => const SizedBox(width: 480, height: 640);

  @override
  Future<void> dispose() async {
    _notifier.dispose();
  }
}

class _FakeCameraService extends Fake implements CameraService {
  @override
  Future<void> stopImageStream() async {}

  @override
  Future<void> dispose() async {}
}

class _FakeCameraViewModel extends CameraViewModel {
  _FakeCameraViewModel([this._initialState = const CameraState.loading()]);

  final CameraState _initialState;
  final _FakeCameraService _fakeCameraService = _FakeCameraService();

  @override
  CameraService get cameraService => _fakeCameraService;

  @override
  CameraState build() => _initialState;

  @override
  Future<void> initializeCamera() async {
    state = _initialState;
  }

  @override
  Future<void> retryInitialization() async {}

  @override
  Future<void> pauseCamera() async {}

  @override
  Future<void> resumeCamera() async {}

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  void emitState(CameraState newState) {
    state = newState;
  }
}

class _FakeHandDetectionViewModel extends HandDetectionViewModel {
  @override
  HandDetectionState build() => const HandDetectionState.initial();

  @override
  Future<bool> initializeDetector({
    String runningMode = 'LIVE_STREAM',
  }) async {
    state = const HandDetectionState.ready();
    return true;
  }

  @override
  Future<void> startDetection({
    required CameraService cameraService,
    required int sensorOrientation,
    required bool isFrontCamera,
  }) async {
    state = const HandDetectionState.detecting();
  }

  @override
  Future<void> stopDetection({CameraService? cameraService}) async {
    state = const HandDetectionState.ready();
  }

  void emitState(HandDetectionState newState) {
    state = newState;
  }
}

List<HandLandmark> _generateLandmarks(int frameIndex) {
  final shift = (frameIndex % 20) * 0.01;
  return List.generate(
    21,
    (i) => HandLandmark(
      x: (0.2 + i * 0.03 + shift).clamp(0.0, 1.0),
      y: (0.3 + i * 0.02 + shift).clamp(0.0, 1.0),
      z: -0.05 - i * 0.001,
    ),
  );
}

Widget _buildTestApp({
  required _FakeCameraViewModel cameraVm,
  required _FakeHandDetectionViewModel handVm,
}) {
  final router = GoRouter(
    initialLocation: '/game',
    routes: [
      GoRoute(
        path: '/game',
        builder: (context, state) => const GameScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(body: Text('Home')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      cameraViewModelProvider.overrideWith(() => cameraVm),
      handDetectionViewModelProvider.overrideWith(() => handVm),
    ],
    child: MaterialApp.router(
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets(
    'GameScreen survives rapid landmark, hand flicker, postFrame, transient, and resize updates',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final cameraVm = _FakeCameraViewModel();
      final handVm = _FakeHandDetectionViewModel();

      await tester.pumpWidget(
        _buildTestApp(cameraVm: cameraVm, handVm: handVm),
      );
      await tester.pump(const Duration(milliseconds: 400));

      final startButton = find.text('Start Detection');
      expect(startButton, findsOneWidget);
      await tester.tap(startButton);
      await tester.pump(const Duration(milliseconds: 16));

      for (var frame = 0; frame < 150; frame++) {
        if (frame % 3 == 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            handVm.emitState(
              HandDetectionState.handDetected(
                landmarks: _generateLandmarks(frame + 1),
                handedness: 'Right',
                confidence: 0.9,
                timestampMs: 2000 + frame * 33,
              ),
            );
          });
        }
        if (frame % 5 == 0) {
          SchedulerBinding.instance.scheduleFrameCallback((_) {
            handVm.emitState(
              HandDetectionState.noHandDetected(
                timestampMs: 2010 + frame * 33,
              ),
            );
          });
        }
        if (frame % 7 == 0) {
          cameraVm.emitState(
            frame.isEven
                ? const CameraState.loading()
                : const CameraState.initial(),
          );
        }
        if (frame % 11 == 0) {
          tester.view.physicalSize = frame.isEven
              ? const Size(390, 900)
              : const Size(360, 640);
        }

        final hasHand = frame.isEven;
        handVm.emitState(
          hasHand
              ? HandDetectionState.handDetected(
                  landmarks: _generateLandmarks(frame),
                  handedness: 'Right',
                  confidence: 0.92,
                  timestampMs: 1000 + frame * 33,
                )
              : HandDetectionState.noHandDetected(
                  timestampMs: 1000 + frame * 33,
                ),
        );

        await tester.pump(const Duration(milliseconds: 16));
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'GameScreen with live CameraPreview and HandLandmarksPainter survives rapid detection updates',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const description = CameraDescription(
        name: '1',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 270,
      );
      final fakeController = _FakeCameraController(
        description: description,
        initialValue: const CameraValue.uninitialized(description).copyWith(
          isInitialized: true,
          previewSize: const Size(640, 480),
          deviceOrientation: DeviceOrientation.portraitUp,
        ),
      );
      addTearDown(fakeController.dispose);

      final cameraVm = _FakeCameraViewModel(
        CameraState.ready(
          controller: fakeController,
          isUsingFrontCamera: true,
        ),
      );
      final handVm = _FakeHandDetectionViewModel();

      await tester.pumpWidget(
        _buildTestApp(cameraVm: cameraVm, handVm: handVm),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final startButton = find.text('Start Detection');
      expect(startButton, findsOneWidget);
      await tester.tap(startButton);
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byType(CameraPreview), findsOneWidget);

      for (var frame = 0; frame < 150; frame++) {
        if (frame % 4 == 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            handVm.emitState(
              HandDetectionState.handDetected(
                landmarks: _generateLandmarks(frame + 1),
                handedness: 'Right',
                confidence: 0.94,
                timestampMs: 2000 + frame * 33,
              ),
            );
          });
        }

        // Notify CameraValue listeners simultaneously like real camera frames
        if (frame % 10 == 0) {
          fakeController.value = fakeController.value.copyWith(
            isPreviewPaused: false,
          );
        }

        handVm.emitState(
          frame % 3 == 0
              ? HandDetectionState.noHandDetected(
                  timestampMs: 1000 + frame * 33,
                )
              : HandDetectionState.handDetected(
                  landmarks: _generateLandmarks(frame),
                  handedness: 'Left',
                  confidence: 0.89,
                  timestampMs: 1000 + frame * 33,
                ),
        );

        await tester.pump(const Duration(milliseconds: 16));
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
