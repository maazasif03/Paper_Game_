// test/features/game/hand_detection_state_test.dart
//
// Phase 15 — Unit Tests for HandDetectionState

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/hand_detection_state.dart';
import 'package:stone_paper/features/game/model/hand_landmark.dart';

void main() {
  group('HandDetectionState Model Tests', () {
    test('Initial state properties', () {
      const state = HandDetectionState.initial();
      expect(state.status, equals(HandDetectionStatus.initial));
      expect(state.isInitial, isTrue);
      expect(state.hasHand, isFalse);
      expect(state.isDetecting, isFalse);
      expect(state.isReady, isFalse);
      expect(state.hasError, isFalse);
      expect(state.landmarks, isEmpty);
    });

    test('Initializing state properties', () {
      const state = HandDetectionState.initializing();
      expect(state.status, equals(HandDetectionStatus.initializing));
      expect(state.isInitializing, isTrue);
      expect(state.hasHand, isFalse);
    });

    test('Ready state properties', () {
      const state = HandDetectionState.ready();
      expect(state.status, equals(HandDetectionStatus.ready));
      expect(state.isReady, isTrue);
      expect(state.hasHand, isFalse);
      expect(state.hasError, isFalse);
    });

    test('Detecting state properties', () {
      const state = HandDetectionState.detecting();
      expect(state.status, equals(HandDetectionStatus.detecting));
      expect(state.isDetecting, isTrue);
      expect(state.hasHand, isFalse);
    });

    test('handDetected state with 21 landmarks', () {
      final dummyLandmarks = List.generate(
        21,
        (i) => HandLandmark(x: i / 20.0, y: i / 20.0, z: 0.0),
      );

      final state = HandDetectionState.handDetected(
        landmarks: dummyLandmarks,
        handedness: 'Right',
        confidence: 0.95,
        timestampMs: 1234567,
      );

      expect(state.status, equals(HandDetectionStatus.handDetected));
      expect(state.hasHand, isTrue);
      expect(state.isDetecting, isTrue);
      expect(state.landmarks.length, equals(21));
      expect(state.handedness, equals('Right'));
      expect(state.confidence, equals(0.95));
      expect(state.timestampMs, equals(1234567));
    });

    test('noHandDetected state properties', () {
      const state = HandDetectionState.noHandDetected(
        timestampMs: 7654321,
        statusNote: 'FRAME_DROPPED_BUSY',
      );

      expect(state.status, equals(HandDetectionStatus.noHandDetected));
      expect(state.hasHand, isFalse);
      expect(state.isDetecting, isTrue);
      expect(state.landmarks, isEmpty);
      expect(state.statusNote, equals('FRAME_DROPPED_BUSY'));
    });

    test('Error state properties', () {
      const state = HandDetectionState.error('Model failed to load');
      expect(state.status, equals(HandDetectionStatus.error));
      expect(state.hasError, isTrue);
      expect(state.errorMessage, equals('Model failed to load'));
      expect(state.hasHand, isFalse);
    });
  });
}
