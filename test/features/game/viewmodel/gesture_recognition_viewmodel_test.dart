// test/features/game/viewmodel/gesture_recognition_viewmodel_test.dart
//
// Phase 16 — Unit Tests for GestureRecognitionViewModel.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';
import 'package:stone_paper/features/game/model/hand_detection_state.dart';
import 'package:stone_paper/features/game/viewmodel/gesture_recognition_viewmodel.dart';
import 'package:stone_paper/features/game/viewmodel/hand_detection_viewmodel.dart';
import 'package:stone_paper/services/mediapipe/hand_landmarker_service.dart';

import '../../../services/mediapipe/gesture_fixtures.dart';

class _FakeLandmarkerService extends HandLandmarkerService {
  @override
  bool get isInitialized => true;
  @override
  bool get isProcessing => false;
}

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        handLandmarkerServiceProvider.overrideWithValue(_FakeLandmarkerService()),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('GestureRecognitionViewModel starts with initial unknown gesture', () {
    final state = container.read(gestureResultProvider);
    expect(state.gesture, GestureType.unknown);
    expect(state.isStable, isFalse);
    expect(state.isUnsupported, isFalse);
  });

  test('When hand detection emits noHandDetected, gesture resets to noHand', () {
    // Read provider to activate it
    container.read(gestureResultProvider);

    // Hand leaves
    container.read(handDetectionViewModelProvider.notifier).stopDetection();

    final state = container.read(gestureResultProvider);
    expect(state.gesture, GestureType.unknown);
    expect(state.isUnsupported, isFalse);
  });

  test('When valid rock landmarks are emitted repeatedly, gesture becomes stable rock', () {
    // Warm up listener
    container.read(gestureResultProvider);

    final fist = GestureFixtures.closedFist();

    // Directly emit 6 hand detection states
    for (int i = 1; i <= 6; i++) {
      final classifier = container.read(gestureClassifierProvider);
      final stabilizer = container.read(gestureStabilizerProvider);

      final classified = classifier.classify(landmarks: fist, timestampMs: i * 100);
      final stabilized = stabilizer.feed(classified);

      if (i >= 5) {
        expect(stabilized.isStable, isTrue);
        expect(stabilized.gesture, GestureType.rock);
      }
    }
  });

  group('Task 2 — 5-Second Unsupported Gesture Feedback Timer', () {
    testWidgets('Unsupported gesture triggers isUnsupported after 5 continuous seconds', (tester) async {
      final sub = container.listen(gestureResultProvider, (_, __) {});

      final pointingLandmarks = GestureFixtures.pointingIndex();

      // Emit hand detection with pointing finger (unknown gesture)
      container.read(handDetectionViewModelProvider.notifier).emitStateForTesting(
        HandDetectionState(
          status: HandDetectionStatus.handDetected,
          landmarks: pointingLandmarks,
          confidence: 0.95,
          timestampMs: 1000,
        ),
      );

      // Immediately: isUnsupported should be false
      expect(sub.read().isUnsupported, isFalse);

      // Advance by 2 seconds: still false
      await tester.pump(const Duration(seconds: 2));
      expect(sub.read().isUnsupported, isFalse);

      // Advance by another 2 seconds (total 4s): still false
      await tester.pump(const Duration(seconds: 2));
      expect(sub.read().isUnsupported, isFalse);

      // Advance past 5 continuous seconds (total 5.2s): timer fires -> isUnsupported becomes true!
      await tester.pump(const Duration(milliseconds: 1200));
      expect(sub.read().isUnsupported, isTrue);

      // Now emit a recognized playable gesture (ROCK) across several frames to stabilize
      final fistLandmarks = GestureFixtures.closedFist();
      for (int i = 1; i <= 6; i++) {
        container.read(handDetectionViewModelProvider.notifier).emitStateForTesting(
          HandDetectionState(
            status: HandDetectionStatus.handDetected,
            landmarks: fistLandmarks,
            confidence: 0.98,
            timestampMs: 6000 + (i * 100),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }

      // Valid gesture recognized: isUnsupported must reset to false immediately
      final rockState = sub.read();
      expect(rockState.gesture, GestureType.rock);
      expect(rockState.isUnsupported, isFalse);
    });

    testWidgets('Timer resets if hand leaves the camera frame before 5 seconds', (tester) async {
      final sub = container.listen(gestureResultProvider, (_, __) {});

      final pointingLandmarks = GestureFixtures.pointingIndex();

      container.read(handDetectionViewModelProvider.notifier).emitStateForTesting(
        HandDetectionState(
          status: HandDetectionStatus.handDetected,
          landmarks: pointingLandmarks,
          confidence: 0.95,
          timestampMs: 1000,
        ),
      );

      // Advance 3 seconds
      await tester.pump(const Duration(seconds: 3));
      expect(sub.read().isUnsupported, isFalse);

      // Hand leaves frame -> timer resets
      container.read(handDetectionViewModelProvider.notifier).emitStateForTesting(
        const HandDetectionState.noHandDetected(),
      );

      // Advance another 3 seconds (total 6s from start)
      await tester.pump(const Duration(seconds: 3));

      // Must remain false because hand was absent
      expect(sub.read().isUnsupported, isFalse);
    });
  });
}
