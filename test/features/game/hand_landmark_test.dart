// test/features/game/hand_landmark_test.dart
//
// Phase 15 — Unit Tests for HandLandmark & Skeletal Connections

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/hand_landmark.dart';

void main() {
  group('HandLandmark Model Tests', () {
    test('Constructs correctly with coordinates', () {
      const lm = HandLandmark(x: 0.25, y: 0.5, z: -0.1);
      expect(lm.x, equals(0.25));
      expect(lm.y, equals(0.5));
      expect(lm.z, equals(-0.1));
    });

    test('fromMap parses valid numeric values correctly', () {
      final map = {'x': 0.123, 'y': 0.456, 'z': -0.789};
      final lm = HandLandmark.fromMap(map);
      expect(lm.x, closeTo(0.123, 0.001));
      expect(lm.y, closeTo(0.456, 0.001));
      expect(lm.z, closeTo(-0.789, 0.001));
    });

    test('fromMap handles null or missing keys with 0.0 fallback', () {
      final map = <dynamic, dynamic>{};
      final lm = HandLandmark.fromMap(map);
      expect(lm.x, equals(0.0));
      expect(lm.y, equals(0.0));
      expect(lm.z, equals(0.0));
    });

    test('toMap exports valid map', () {
      const lm = HandLandmark(x: 0.1, y: 0.2, z: 0.3);
      final map = lm.toMap();
      expect(map['x'], equals(0.1));
      expect(map['y'], equals(0.2));
      expect(map['z'], equals(0.3));
    });

    test('Value equality and hashCode work correctly', () {
      const lm1 = HandLandmark(x: 0.5, y: 0.5, z: 0.0);
      const lm2 = HandLandmark(x: 0.5, y: 0.5, z: 0.0);
      const lm3 = HandLandmark(x: 0.6, y: 0.5, z: 0.0);

      expect(lm1, equals(lm2));
      expect(lm1.hashCode, equals(lm2.hashCode));
      expect(lm1, isNot(equals(lm3)));
    });

    test('handLandmarkConnections contains exactly 21 standard connections', () {
      expect(handLandmarkConnections.length, equals(21));
    });

    test('All connections reference valid landmark indices (0 to 20)', () {
      for (final conn in handLandmarkConnections) {
        expect(conn.start, inInclusiveRange(0, 20));
        expect(conn.end, inInclusiveRange(0, 20));
        expect(conn.start, isNot(equals(conn.end)));
      }
    });

    test('MediaPipe indices constants correspond to standard definitions', () {
      expect(HandLandmarkIndices.wrist, equals(0));
      expect(HandLandmarkIndices.thumbTip, equals(4));
      expect(HandLandmarkIndices.indexTip, equals(8));
      expect(HandLandmarkIndices.middleTip, equals(12));
      expect(HandLandmarkIndices.ringTip, equals(16));
      expect(HandLandmarkIndices.pinkyTip, equals(20));
    });
  });
}
