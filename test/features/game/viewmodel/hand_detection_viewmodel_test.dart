// test/features/game/viewmodel/hand_detection_viewmodel_test.dart
//
// Phase 15 — Unit Tests for HandDetectionViewModel
//
// Tests:
//   1. Initial state verification.
//   2. Detector initialization lifecycle.
//   3. Camera stream start and frame ingestion.
//   4. Backpressure throttling (dropped frames do NOT clear valid landmarks).
//   5. Accurate latency measurement on completed inferences only.
//   6. Hand presence change logging & state mutation.
//   7. Stream stop and resource cleanup on disposal.

import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/hand_detection_state.dart';
import 'package:stone_paper/features/game/model/hand_landmark.dart';
import 'package:stone_paper/features/game/viewmodel/hand_detection_viewmodel.dart';
import 'package:stone_paper/services/camera/camera_service.dart';
import 'package:stone_paper/services/mediapipe/hand_landmarker_service.dart';

class FakeHandLandmarkerService extends HandLandmarkerService {
  FakeHandLandmarkerService() : super();

  bool mockInitialized = true;
  bool mockProcessing = false;
  HandDetectionState mockResult = const HandDetectionState.initial();
  int processFrameCallCount = 0;

  @override
  bool get isInitialized => mockInitialized;

  @override
  bool get isProcessing => mockProcessing;

  @override
  Future<bool> initialize({
    String modelAsset = 'assets/models/hand_landmarker.task',
    int numHands = 1,
    double minDetectionConfidence = 0.5,
    double minTrackingConfidence = 0.5,
    double minPresenceConfidence = 0.5,
    String runningMode = 'LIVE_STREAM',
  }) async {
    return mockInitialized;
  }

  @override
  Future<HandDetectionState> processFrame(
    CameraImage image, {
    required int rotation,
    required bool isFrontCamera,
  }) async {
    processFrameCallCount++;
    return mockResult;
  }

  @override
  Future<void> dispose() async {}
}

class FakeCameraService extends CameraService {
  bool streamStarted = false;
  bool streamStopped = false;
  void Function(CameraImage)? onFrameCallback;

  @override
  Future<void> startImageStream(void Function(CameraImage) onAvailable) async {
    streamStarted = true;
    onFrameCallback = onAvailable;
  }

  @override
  Future<void> stopImageStream() async {
    streamStopped = true;
    onFrameCallback = null;
  }
}

CameraImage createTestCameraImage() {
  final planes = List.generate(
    3,
    (_) => {
      'bytes': Uint8List(16),
      'bytesPerRow': 4,
      'bytesPerPixel': 1,
      'height': 4,
      'width': 4,
    },
  );

  // ignore: deprecated_member_use
  return CameraImage.fromPlatformData({
    'format': 35, // ImageFormat.YUV_420_888
    'height': 4,
    'width': 4,
    'planes': planes,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late FakeHandLandmarkerService fakeService;
  late FakeCameraService fakeCamera;

  setUp(() {
    fakeService = FakeHandLandmarkerService();
    fakeCamera = FakeCameraService();

    container = ProviderContainer(
      overrides: [
        handLandmarkerServiceProvider.overrideWithValue(fakeService),
      ],
    );
    // Keep autoDispose provider alive during test executions
    container.listen(handDetectionViewModelProvider, (_, __) {});
  });

  tearDown(() {
    container.dispose();
  });

  group('HandDetectionViewModel — Lifecycle & Initialization', () {
    test('initial state is HandDetectionStatus.initial', () {
      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.initial);
      expect(state.landmarks, isEmpty);
      expect(state.hasHand, isFalse);
    });

    test('initializeDetector transitions through initializing to ready on success', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      fakeService.mockInitialized = true;

      final success = await vm.initializeDetector();
      expect(success, isTrue);

      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.ready);
      expect(state.isReady, isTrue);
    });

    test('initializeDetector transitions to error on service failure', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      fakeService.mockInitialized = false;

      final success = await vm.initializeDetector();
      expect(success, isFalse);

      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.error);
      expect(state.errorMessage, contains('Failed to initialize'));
    });
  });

  group('HandDetectionViewModel — Stream Ingestion & Backpressure', () {
    test('startDetection initiates camera stream and enters detecting state', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      expect(fakeCamera.streamStarted, isTrue);
      expect(fakeCamera.onFrameCallback, isNotNull);
      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.detecting);
    });

    test('valid 21 landmarks update state to handDetected', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      final dummyLandmarks = List.generate(
        21,
        (i) => HandLandmark(x: i * 0.04, y: i * 0.04, z: 0.0),
      );

      fakeService.mockResult = HandDetectionState.handDetected(
        landmarks: dummyLandmarks,
        confidence: 0.95,
        handedness: 'Right',
        timestampMs: 1000,
      );

      // Ingest frame
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.handDetected);
      expect(state.hasHand, isTrue);
      expect(state.landmarks.length, 21);
      expect(state.confidence, 0.95);
      expect(state.handedness, 'Right');
      expect(fakeService.processFrameCallCount, 1);
    });

    test('incoming frames while busy are dropped WITHOUT clearing active landmarks', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      // Step 1: Detect hand
      final dummyLandmarks = List.generate(
        21,
        (i) => HandLandmark(x: i * 0.04, y: i * 0.04, z: 0.0),
      );
      fakeService.mockResult = HandDetectionState.handDetected(
        landmarks: dummyLandmarks,
        confidence: 0.95,
      );
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      expect(container.read(handDetectionViewModelProvider).hasHand, isTrue);
      expect(fakeService.processFrameCallCount, 1);

      // Step 2: Now simulate service being busy with inference
      fakeService.mockProcessing = true;

      // Ingest next frame while busy
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      // processFrame must NOT have been called again (dropped by guard)
      expect(fakeService.processFrameCallCount, 1);

      // State MUST retain previous valid detection! Must NOT be wiped to noHandDetected!
      final stateAfterDrop = container.read(handDetectionViewModelProvider);
      expect(stateAfterDrop.hasHand, isTrue);
      expect(stateAfterDrop.landmarks.length, 21);
    });

    test('genuine no-hand result clears landmarks', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      // First detect hand
      fakeService.mockResult = HandDetectionState.handDetected(
        landmarks: List.generate(21, (i) => HandLandmark(x: 0.1, y: 0.1, z: 0.0)),
      );
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);
      expect(container.read(handDetectionViewModelProvider).hasHand, isTrue);

      // Next completed inference finds no hand
      fakeService.mockProcessing = false;
      fakeService.mockResult = const HandDetectionState.noHandDetected(timestampMs: 2000);
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.noHandDetected);
      expect(state.hasHand, isFalse);
      expect(state.landmarks, isEmpty);
    });

    test('stopDetection stops camera stream and resets to ready if hand was present', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      fakeService.mockResult = HandDetectionState.handDetected(
        landmarks: List.generate(21, (i) => HandLandmark(x: 0.1, y: 0.1, z: 0.0)),
      );
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      await vm.stopDetection(cameraService: fakeCamera);

      expect(fakeCamera.streamStopped, isTrue);
      final state = container.read(handDetectionViewModelProvider);
      expect(state.status, HandDetectionStatus.ready);
      expect(state.landmarks, isEmpty);
    });
  });

  group('HandDetectionViewModel — 45-Second No-Hand Continuous Timeout', () {
    test('continuous absence of hand triggers timeout and stops stream', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      // Configure a fast 50ms timeout for automated test
      vm.setNoHandTimeoutDurationForTesting(const Duration(milliseconds: 50));

      bool timeoutCallbackFired = false;
      vm.onNoHandTimeout = () {
        timeoutCallbackFired = true;
      };

      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      expect(fakeCamera.streamStarted, isTrue);
      expect(container.read(handDetectionViewModelProvider).isDetecting, isTrue);

      // Wait for 70ms without detecting hand
      await Future<void>.delayed(const Duration(milliseconds: 70));

      expect(timeoutCallbackFired, isTrue);
      expect(fakeCamera.streamStopped, isTrue);
      final state = container.read(handDetectionViewModelProvider);
      expect(state.isTimedOut, isTrue);
      expect(state.errorMessage, contains('45 seconds'));
    });

    test('detecting a hand resets continuous timeout timer', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      vm.setNoHandTimeoutDurationForTesting(const Duration(milliseconds: 60));

      bool timeoutCallbackFired = false;
      vm.onNoHandTimeout = () {
        timeoutCallbackFired = true;
      };

      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      // After 30ms (before 60ms timeout), hand is detected
      await Future<void>.delayed(const Duration(milliseconds: 30));
      fakeService.mockResult = HandDetectionState.handDetected(
        landmarks: List.generate(21, (i) => HandLandmark(x: 0.1, y: 0.1, z: 0.0)),
      );
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      // Wait another 40ms (total 70ms since start)
      await Future<void>.delayed(const Duration(milliseconds: 40));

      // Hand was detected, so timeout should NOT have fired!
      expect(timeoutCallbackFired, isFalse);
      expect(container.read(handDetectionViewModelProvider).hasHand, isTrue);
    });

    test('hand disappearing restarts continuous timeout timer', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      vm.setNoHandTimeoutDurationForTesting(const Duration(milliseconds: 50));

      bool timeoutCallbackFired = false;
      vm.onNoHandTimeout = () {
        timeoutCallbackFired = true;
      };

      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      // Hand detected at 20ms
      await Future<void>.delayed(const Duration(milliseconds: 20));
      fakeService.mockResult = HandDetectionState.handDetected(
        landmarks: List.generate(21, (i) => HandLandmark(x: 0.1, y: 0.1, z: 0.0)),
      );
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      // Hand disappears at 30ms
      await Future<void>.delayed(const Duration(milliseconds: 10));
      fakeService.mockResult = const HandDetectionState.noHandDetected();
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      // Wait 70ms after disappearing (exceeds 50ms)
      await Future<void>.delayed(const Duration(milliseconds: 70));

      expect(timeoutCallbackFired, isTrue);
      expect(container.read(handDetectionViewModelProvider).isTimedOut, isTrue);
    });

    test('dropped frame does NOT trigger or reset continuous timeout', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      vm.setNoHandTimeoutDurationForTesting(const Duration(milliseconds: 80));

      bool timeoutCallbackFired = false;
      vm.onNoHandTimeout = () {
        timeoutCallbackFired = true;
      };

      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      // Simulate dropped frame while busy at 40ms
      await Future<void>.delayed(const Duration(milliseconds: 40));
      fakeService.mockProcessing = true;
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);

      // At 50ms, timeout should NOT have fired yet (duration is 80ms)
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(timeoutCallbackFired, isFalse);

      // At 100ms, continuous no-hand timeout triggers
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(timeoutCallbackFired, isTrue);
    });

    test('startDetection restarts stream cleanly when recovering from error state', () async {
      final vm = container.read(handDetectionViewModelProvider.notifier);
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      // Simulate an inference error during streaming
      fakeService.mockResult = const HandDetectionState.error('Native error');
      fakeCamera.onFrameCallback!(createTestCameraImage());
      await Future<void>.delayed(Duration.zero);
      expect(container.read(handDetectionViewModelProvider).hasError, isTrue);

      // Retry detection should stop the errored stream, re-init if needed, and restart cleanly
      fakeService.mockResult = const HandDetectionState.noHandDetected();
      await vm.startDetection(
        cameraService: fakeCamera,
        sensorOrientation: 270,
        isFrontCamera: true,
      );

      expect(fakeCamera.streamStopped, isTrue);
      expect(container.read(handDetectionViewModelProvider).hasError, isFalse);
      expect(container.read(handDetectionViewModelProvider).isDetecting, isTrue);
    });
  });
}
