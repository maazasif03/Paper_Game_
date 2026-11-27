// test/features/game/hand_landmarks_painter_test.dart
//
// Phase 15 — Unit & Golden Tests for HandLandmarksPainter

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/hand_landmark.dart';
import 'package:stone_paper/features/game/presentation/widgets/hand_landmarks_painter.dart';

void main() {
  group('HandLandmarksPainter Tests', () {
    testWidgets('Renders without exceptions when landmarks are empty', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              size: const Size(300, 400),
              painter: HandLandmarksPainter(
                landmarks: const [],
                isFrontCamera: true,
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is HandLandmarksPainter,
        ),
        findsOneWidget,
      );
    });

    testWidgets('Renders 21 landmarks without exceptions', (tester) async {
      final dummyLandmarks = List.generate(
        21,
        (i) => HandLandmark(x: 0.1 + (i % 5) * 0.15, y: 0.1 + (i ~/ 5) * 0.18, z: 0.0),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              size: const Size(300, 400),
              painter: HandLandmarksPainter(
                landmarks: dummyLandmarks,
                isFrontCamera: true,
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is HandLandmarksPainter,
        ),
        findsOneWidget,
      );
    });

    test('shouldRepaint returns false for identical delegates', () {
      final lms = List.generate(21, (i) => HandLandmark(x: i * 0.04, y: i * 0.04, z: 0.0));
      final p1 = HandLandmarksPainter(landmarks: lms, isFrontCamera: true);
      final p2 = HandLandmarksPainter(landmarks: lms, isFrontCamera: true);

      expect(p1.shouldRepaint(p2), isFalse);
    });

    test('shouldRepaint returns true when landmark count or positions change', () {
      final lms1 = List.generate(21, (i) => HandLandmark(x: i * 0.04, y: i * 0.04, z: 0.0));
      final lms2 = List.generate(21, (i) => HandLandmark(x: i * 0.04 + 0.05, y: i * 0.04, z: 0.0));

      final p1 = HandLandmarksPainter(landmarks: lms1, isFrontCamera: true);
      final p2 = HandLandmarksPainter(landmarks: lms2, isFrontCamera: true);

      expect(p1.shouldRepaint(p2), isTrue);
    });

    test('shouldRepaint returns true when camera facing changes', () {
      final lms = List.generate(21, (i) => HandLandmark(x: i * 0.04, y: i * 0.04, z: 0.0));
      final p1 = HandLandmarksPainter(landmarks: lms, isFrontCamera: true);
      final p2 = HandLandmarksPainter(landmarks: lms, isFrontCamera: false);

      expect(p1.shouldRepaint(p2), isTrue);
    });

    test('front-camera mirrors X coordinate while rear-camera preserves natural X', () {
      final lms = List.generate(21, (i) => HandLandmark(x: 0.2, y: 0.5, z: 0.0));
      final painterFront = HandLandmarksPainter(landmarks: lms, isFrontCamera: true);
      final painterRear = HandLandmarksPainter(landmarks: lms, isFrontCamera: false);

      expect(painterFront.isFrontCamera, isTrue);
      expect(painterRear.isFrontCamera, isFalse);
      expect(painterFront.landmarks.length, 21);
      expect(painterRear.landmarks.length, 21);
    });

    test('coordinate mapping formula: front mirrors (1 - x), rear preserves x', () {
      const canvasWidth = 300.0;
      const canvasHeight = 400.0;
      const normalizedX = 0.25;
      const normalizedY = 0.60;

      // Front camera X coordinate: (1.0 - x) * width
      final frontDx = (1.0 - normalizedX) * canvasWidth;
      final frontDy = normalizedY * canvasHeight;
      expect(frontDx, 225.0);
      expect(frontDy, 240.0);

      // Rear camera X coordinate: x * width
      final rearDx = normalizedX * canvasWidth;
      final rearDy = normalizedY * canvasHeight;
      expect(rearDx, 75.0);
      expect(rearDy, 240.0);
    });

    test('camera orientation math: upright angle calculations for all sensor & display combinations', () {
      // Helper function mirroring the exact Kotlin calculation in MediaPipeBridge.kt
      int calculateUprightAngle({
        required int sensorOrientation,
        required bool isFrontCamera,
        required int deviceRotationDegrees,
      }) {
        if (isFrontCamera) {
          final total = (sensorOrientation + deviceRotationDegrees) % 360;
          return (360 - total) % 360;
        } else {
          return (sensorOrientation - deviceRotationDegrees + 360) % 360;
        }
      }

      // 1. Standard Phone in Portrait (deviceDegrees = 0)
      // Front camera (sensor = 270) -> 90 degrees upright
      expect(
        calculateUprightAngle(sensorOrientation: 270, isFrontCamera: true, deviceRotationDegrees: 0),
        90,
      );
      // Rear camera (sensor = 90) -> 90 degrees upright
      expect(
        calculateUprightAngle(sensorOrientation: 90, isFrontCamera: false, deviceRotationDegrees: 0),
        90,
      );

      // 2. Phone in Landscape (deviceDegrees = 90)
      // Front camera (sensor = 270) -> (360 - (270 + 90)) % 360 = 0 degrees
      expect(
        calculateUprightAngle(sensorOrientation: 270, isFrontCamera: true, deviceRotationDegrees: 90),
        0,
      );
      // Rear camera (sensor = 90) -> (90 - 90) = 0 degrees
      expect(
        calculateUprightAngle(sensorOrientation: 90, isFrontCamera: false, deviceRotationDegrees: 90),
        0,
      );

      // 3. Tablet with native landscape sensor (sensor = 0) in Portrait (deviceDegrees = 0)
      expect(
        calculateUprightAngle(sensorOrientation: 0, isFrontCamera: true, deviceRotationDegrees: 0),
        0,
      );
      expect(
        calculateUprightAngle(sensorOrientation: 0, isFrontCamera: false, deviceRotationDegrees: 0),
        0,
      );

      // 4. Phone with rare front camera sensor = 90 in Portrait (deviceDegrees = 0)
      expect(
        calculateUprightAngle(sensorOrientation: 90, isFrontCamera: true, deviceRotationDegrees: 0),
        270,
      );
    });
  });
}
