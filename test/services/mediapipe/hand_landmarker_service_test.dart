// test/services/mediapipe/hand_landmarker_service_test.dart
//
// Phase 15 — Unit Tests for HandLandmarkerService

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/hand_detection_state.dart';
import 'package:stone_paper/services/mediapipe/hand_landmarker_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MethodChannel channel;
  late HandLandmarkerService service;
  final List<MethodCall> log = <MethodCall>[];

  setUp(() {
    log.clear();
    channel = const MethodChannel('com.example.stone_paper/mediapipe');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      log.add(methodCall);
      switch (methodCall.method) {
        case 'init':
          return true;
        case 'close':
          return true;
        case 'processFrame':
          return {
            'hasHand': true,
            'confidence': 0.95,
            'handedness': 'Right',
            'timestampMs': 123456,
            'landmarks': List.generate(
              21,
              (i) => {'x': i * 0.04, 'y': i * 0.04, 'z': 0.0},
            ),
            'worldLandmarks': List.generate(
              21,
              (i) => {'x': 0.0, 'y': 0.0, 'z': 0.0},
            ),
          };
        default:
          return null;
      }
    });

    service = HandLandmarkerService(channel: channel);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('HandLandmarkerService — Initialization', () {
    test('initial state is uninitialized and not processing', () {
      expect(service.isInitialized, isFalse);
      expect(service.isProcessing, isFalse);
    });

    test('initialize sends correct parameters and succeeds', () async {
      final success = await service.initialize(
        modelAsset: 'assets/models/hand_landmarker.task',
        numHands: 1,
        minDetectionConfidence: 0.6,
      );

      expect(success, isTrue);
      expect(service.isInitialized, isTrue);
      expect(log.length, 1);
      expect(log.first.method, 'init');
      expect(log.first.arguments['modelAsset'], 'assets/models/hand_landmarker.task');
      expect(log.first.arguments['numHands'], 1);
      expect(log.first.arguments['minDetectionConfidence'], 0.6);
      expect(log.first.arguments['runningMode'], 'LIVE_STREAM');
    });

    test('initialize returns false when channel throws PlatformException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'INIT_FAIL', message: 'Failed to init');
      });

      final success = await service.initialize();
      expect(success, isFalse);
      expect(service.isInitialized, isFalse);
      expect(service.lastInitError, 'Failed to init');
    });

    test('initialize returns false if already disposed', () async {
      await service.dispose();
      final success = await service.initialize();
      expect(success, isFalse);
    });
  });

  group('HandLandmarkerService — Frame Processing', () {
    CameraImage createMockCameraImage({int planeCount = 3}) {
      final planes = List.generate(
        planeCount,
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

    test('processFrame returns initial state if service not initialized', () async {
      final img = createMockCameraImage();
      final result = await service.processFrame(
        img,
        rotation: 270,
        isFrontCamera: true,
      );

      expect(result.status, HandDetectionStatus.initial);
      expect(log, isEmpty);
    });

    test('processFrame returns error if fewer than 3 planes provided', () async {
      await service.initialize();
      final img = createMockCameraImage(planeCount: 1);
      final result = await service.processFrame(
        img,
        rotation: 270,
        isFrontCamera: true,
      );

      expect(result.status, HandDetectionStatus.error);
      expect(result.errorMessage, contains('Expected 3 YUV420 image planes'));
    });

    test('processFrame returns handDetected with 21 landmarks on detection', () async {
      await service.initialize();
      final img = createMockCameraImage();
      final result = await service.processFrame(
        img,
        rotation: 270,
        isFrontCamera: true,
      );

      expect(result.status, HandDetectionStatus.handDetected);
      expect(result.hasHand, isTrue);
      expect(result.landmarks.length, 21);
      expect(result.worldLandmarks.length, 21);
      expect(result.handedness, 'Right');
      expect(result.confidence, 0.95);
      expect(result.timestampMs, 123456);
      expect(service.isProcessing, isFalse);
    });

    test('processFrame returns noHandDetected when hasHand is false', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'init') return true;
        if (call.method == 'processFrame') {
          return {
            'hasHand': false,
            'landmarks': <Map<String, dynamic>>[],
            'timestampMs': 123457,
          };
        }
        return null;
      });

      await service.initialize();
      final img = createMockCameraImage();
      final result = await service.processFrame(
        img,
        rotation: 270,
        isFrontCamera: true,
      );

      expect(result.status, HandDetectionStatus.noHandDetected);
      expect(result.hasHand, isFalse);
      expect(result.landmarks, isEmpty);
      expect(result.timestampMs, 123457);
    });

    test('processFrame returns error on platform exception', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'init') return true;
        if (call.method == 'processFrame') {
          throw PlatformException(code: 'INFER_ERR', message: 'Inference failure');
        }
        return null;
      });

      await service.initialize();
      final img = createMockCameraImage();
      final result = await service.processFrame(
        img,
        rotation: 270,
        isFrontCamera: true,
      );

      expect(result.status, HandDetectionStatus.error);
      expect(result.errorMessage, contains('Inference failure'));
      expect(service.isProcessing, isFalse);
    });

    test('processFrame handles watchdog timeout without permanent deadlock', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'init') return true;
        if (call.method == 'processFrame') {
          // Simulate hanging native bridge by returning after 1800ms
          await Future.delayed(const Duration(milliseconds: 1800));
          return {'hasHand': true};
        }
        return null;
      });

      await service.initialize();
      final img = createMockCameraImage();
      final result = await service.processFrame(
        img,
        rotation: 270,
        isFrontCamera: true,
      );

      // Timeout watchdog should trigger and return noHandDetected
      expect(result.status, HandDetectionStatus.noHandDetected);
      expect(result.statusNote, 'TIMEOUT');
      expect(service.isProcessing, isFalse);
    });
  });

  group('HandLandmarkerService — Disposal', () {
    test('dispose calls close on platform channel and resets state', () async {
      await service.initialize();
      expect(service.isInitialized, isTrue);

      await service.dispose();
      expect(service.isInitialized, isFalse);
      expect(log.any((call) => call.method == 'close'), isTrue);
    });
  });
}
