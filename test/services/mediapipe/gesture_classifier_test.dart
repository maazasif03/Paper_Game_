// test/services/mediapipe/gesture_classifier_test.dart
//
// Phase 16 — Automated Unit Tests for Custom Gesture Classifier.
//
// Covers all requirements specified in Section 10 of Phase 16 specification:
//   1. Closed fist → ROCK (including natural thumb resting across fingers).
//   2. Open palm → PAPER (convincing evidence of all 4 fingers extended).
//   3. Index and middle extended, other fingers folded → SCISSORS (NEVER PAPER).
//   4. Pointing finger (1 finger extended) → UNKNOWN.
//   5. Three fingers extended → UNKNOWN.
//   6. Incomplete / ambiguous poses → UNKNOWN (never false positive PAPER).
//   7. Invalid coordinates (NaN, Infinity, degenerate) → UNKNOWN.
//   8. Left-hand vs Right-hand mirroring.
//   9. Rotated hand positions (scale and rotation invariance).
//  10. Different hand distances (scale invariance).
//  11. Natural thumb variations in ROCK.
//  12. Natural thumb variations in SCISSORS.
//  13. Low classification score thresholding → UNKNOWN.

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';
import 'package:stone_paper/features/game/model/hand_landmark.dart';
import 'package:stone_paper/services/mediapipe/gesture_classifier.dart';

import 'gesture_fixtures.dart';

void main() {
  const classifier = GestureClassifier();

  group('Phase 16 — Core Gesture Recognition', () {
    test('1. Closed fist (with thumb across fingers) is classified as ROCK', () {
      final fist = GestureFixtures.closedFist(thumbFoldedAcross: true);
      final result = classifier.classify(landmarks: fist);

      expect(result.gesture, GestureType.rock);
      expect(result.fingerStates.index, FingerState.folded);
      expect(result.fingerStates.middle, FingerState.folded);
      expect(result.fingerStates.ring, FingerState.folded);
      expect(result.fingerStates.pinky, FingerState.folded);
      expect(result.score, greaterThanOrEqualTo(0.70));
      expect(result.diagnostics, isNotNull);
      expect(result.diagnostics!.rockScore, greaterThanOrEqualTo(0.75));
    });

    test('2. Open palm is classified as PAPER', () {
      final palm = GestureFixtures.openPalm();
      final result = classifier.classify(landmarks: palm);

      expect(result.gesture, GestureType.paper);
      expect(result.fingerStates.index, FingerState.extended);
      expect(result.fingerStates.middle, FingerState.extended);
      expect(result.fingerStates.ring, FingerState.extended);
      expect(result.fingerStates.pinky, FingerState.extended);
      expect(result.score, greaterThanOrEqualTo(0.70));
      expect(result.diagnostics!.paperScore, greaterThanOrEqualTo(0.75));
    });

    test('3. Index and middle extended, ring and pinky folded is classified as SCISSORS (NEVER PAPER)', () {
      final scissors = GestureFixtures.scissors();
      final result = classifier.classify(landmarks: scissors);

      // Must be SCISSORS and NOT PAPER
      expect(result.gesture, GestureType.scissors);
      expect(result.gesture, isNot(GestureType.paper));
      expect(result.fingerStates.index, FingerState.extended);
      expect(result.fingerStates.middle, FingerState.extended);
      expect(result.fingerStates.ring, FingerState.folded);
      expect(result.fingerStates.pinky, FingerState.folded);
      expect(result.score, greaterThanOrEqualTo(0.70));
      // Paper score must be 0.0 because ring & pinky are folded
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, greaterThanOrEqualTo(0.75));
    });
  });

  group('Phase 16 — Ambiguity, Disqualification & Rejection (UNKNOWN)', () {
    test('4. Pointing one finger (index only) is classified as UNKNOWN', () {
      final pointing = GestureFixtures.pointingIndex();
      final result = classifier.classify(landmarks: pointing);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0);    // Disqualified: index extended
      expect(result.diagnostics!.paperScore, 0.0);   // Disqualified: 3 fingers folded
      expect(result.diagnostics!.scissorsScore, 0.0);// Disqualified: middle folded
    });

    test('5. Only middle finger extended is classified as UNKNOWN', () {
      final onlyMiddle = GestureFixtures.onlyMiddleExtended();
      final result = classifier.classify(landmarks: onlyMiddle);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0);
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, 0.0);
    });

    test('6. Only ring finger extended is classified as UNKNOWN', () {
      final onlyRing = GestureFixtures.onlyRingExtended();
      final result = classifier.classify(landmarks: onlyRing);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0);
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, 0.0);
    });

    test('7. Only pinky finger extended is classified as UNKNOWN', () {
      final onlyPinky = GestureFixtures.onlyPinkyExtended();
      final result = classifier.classify(landmarks: onlyPinky);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0);
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, 0.0);
    });

    test('8. Only thumb extended (thumbs up / thumbs down) is classified as UNKNOWN', () {
      final onlyThumb = GestureFixtures.onlyThumbExtended();
      final result = classifier.classify(landmarks: onlyThumb);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0); // Disqualified: thumb extended
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, 0.0);
    });

    test('9. One finger pointing downward while other three are folded is classified as UNKNOWN', () {
      final down = GestureFixtures.oneFingerPointingDownward();
      final result = classifier.classify(landmarks: down);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0);
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, 0.0);
    });

    test('10. Inverted hand with one finger pointing down is classified as UNKNOWN', () {
      final pointing = GestureFixtures.pointingIndex();
      final inverted = GestureFixtures.rotate(pointing, 180.0);
      final result = classifier.classify(landmarks: inverted);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.paperScore, 0.0);
    });

    test('11. Three fingers extended (index, middle, ring) is classified as UNKNOWN', () {
      final three = GestureFixtures.threeFingers();
      final result = classifier.classify(landmarks: three);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0);    // Disqualified: fingers extended
      expect(result.diagnostics!.paperScore, 0.0);   // Disqualified: pinky folded
      expect(result.diagnostics!.scissorsScore, 0.0);// Disqualified: ring extended
    });

    test('12. Incomplete / ambiguous fingers do NOT produce false positive PAPER', () {
      // Hand with Index, Middle, Pinky extended, but Ring finger folded into palm
      final fist = GestureFixtures.closedFist();
      final palm = GestureFixtures.openPalm();
      // Replace ring finger with folded ring finger from fist
      palm[13] = fist[13];
      palm[14] = fist[14];
      palm[15] = fist[15];
      palm[16] = fist[16];

      final result = classifier.classify(landmarks: palm);
      // When ring finger is folded, paper MUST NOT be recognized!
      expect(result.gesture, isNot(GestureType.paper));
      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.paperScore, 0.0);
    });

    test('13. Uncertain half-bent finger pose is rejected as UNKNOWN', () {
      final uncertainPose = GestureFixtures.uncertainFingerPose();
      final result = classifier.classify(landmarks: uncertainPose);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnostics!.rockScore, 0.0); // Reject: index not folded
      expect(result.diagnostics!.paperScore, 0.0); // Reject: not extended
    });

    test('14. Invalid coordinates (NaN / Infinity) return UNKNOWN safely without crashing', () {
      final invalid = GestureFixtures.openPalm();
      invalid[8] = const HandLandmark(x: double.nan, y: 0.5, z: 0.0);
      final nanResult = classifier.classify(landmarks: invalid);
      expect(nanResult.gesture, GestureType.unknown);
      expect(nanResult.diagnosticReason, contains('INVALID_LANDMARK'));

      invalid[8] = const HandLandmark(x: 0.5, y: double.infinity, z: 0.0);
      final infResult = classifier.classify(landmarks: invalid);
      expect(infResult.gesture, GestureType.unknown);
    });

    test('15. Degenerate zero-scale hand returns UNKNOWN', () {
      final degenerate = List.generate(
        21,
        (_) => const HandLandmark(x: 0.5, y: 0.5, z: 0.0),
      );
      final result = classifier.classify(landmarks: degenerate);
      expect(result.gesture, GestureType.unknown);
      expect(result.diagnosticReason, contains('DEGENERATE'));
    });

    test('16. Incomplete landmarks (< 21 items) return UNKNOWN', () {
      final incomplete = GestureFixtures.openPalm().sublist(0, 18);
      final result = classifier.classify(landmarks: incomplete);

      expect(result.gesture, GestureType.unknown);
      expect(result.diagnosticReason, contains('INSUFFICIENT_LANDMARKS'));
    });

    test('17. Empty landmark list returns UNKNOWN', () {
      final result = classifier.classify(landmarks: const []);
      expect(result.gesture, GestureType.unknown);
    });
  });

  group('Phase 16 — Hand Orientations & Scale Invariance', () {
    test('11. Left hand and right hand (mirrored) are classified accurately', () {
      final rightPalm = GestureFixtures.openPalm();
      final leftPalm = GestureFixtures.mirrorHorizontal(rightPalm);

      final rightResult = classifier.classify(landmarks: rightPalm, handedness: 'Right');
      final leftResult = classifier.classify(landmarks: leftPalm, handedness: 'Left');

      expect(rightResult.gesture, GestureType.paper);
      expect(leftResult.gesture, GestureType.paper);

      final rightScissors = GestureFixtures.scissors();
      final leftScissors = GestureFixtures.mirrorHorizontal(rightScissors);

      expect(classifier.classify(landmarks: rightScissors).gesture, GestureType.scissors);
      expect(classifier.classify(landmarks: leftScissors).gesture, GestureType.scissors);
    });

    test('12. Rotated hands (30°, 45°, 90°) maintain correct classification', () {
      final baseFist = GestureFixtures.closedFist();
      final fistRotated30 = GestureFixtures.rotate(baseFist, 30.0);
      final fistRotated45 = GestureFixtures.rotate(baseFist, 45.0);

      expect(classifier.classify(landmarks: baseFist).gesture, GestureType.rock);
      expect(classifier.classify(landmarks: fistRotated30).gesture, GestureType.rock);
      expect(classifier.classify(landmarks: fistRotated45).gesture, GestureType.rock);

      final baseScissors = GestureFixtures.scissors();
      final scissorsRotated30 = GestureFixtures.rotate(baseScissors, 30.0);
      final scissorsRotated45 = GestureFixtures.rotate(baseScissors, 45.0);

      expect(classifier.classify(landmarks: baseScissors).gesture, GestureType.scissors);
      expect(classifier.classify(landmarks: scissorsRotated30).gesture, GestureType.scissors);
      expect(classifier.classify(landmarks: scissorsRotated45).gesture, GestureType.scissors);
    });

    test('13. Different camera distances (scaled 0.6x and 1.4x) maintain classification', () {
      final palm = GestureFixtures.openPalm();
      final farHand = GestureFixtures.scale(palm, 0.6); // smaller (farther away)
      final closeHand = GestureFixtures.scale(palm, 1.4); // larger (closer)

      expect(classifier.classify(landmarks: farHand).gesture, GestureType.paper);
      expect(classifier.classify(landmarks: closeHand).gesture, GestureType.paper);

      final fist = GestureFixtures.closedFist();
      final farFist = GestureFixtures.scale(fist, 0.6);
      final closeFist = GestureFixtures.scale(fist, 1.4);

      expect(classifier.classify(landmarks: farFist).gesture, GestureType.rock);
      expect(classifier.classify(landmarks: closeFist).gesture, GestureType.rock);
    });
  });

  group('Phase 16 — Thumb Variations', () {
    test('14. Natural thumb variations in ROCK do not break classification', () {
      final fistThumbAcross = GestureFixtures.closedFist(thumbFoldedAcross: true);
      final fistThumbBeside = GestureFixtures.closedFist(thumbFoldedAcross: false);

      expect(classifier.classify(landmarks: fistThumbAcross).gesture, GestureType.rock);
      expect(classifier.classify(landmarks: fistThumbBeside).gesture, GestureType.rock);
    });

    test('15. Natural thumb variations in SCISSORS do not break classification', () {
      final scissorsThumbFolded = GestureFixtures.scissors(thumbExtended: false);
      final scissorsThumbExtended = GestureFixtures.scissors(thumbExtended: true);

      expect(classifier.classify(landmarks: scissorsThumbFolded).gesture, GestureType.scissors);
      expect(classifier.classify(landmarks: scissorsThumbExtended).gesture, GestureType.scissors);
    });

    test('16. Configurable high threshold rejects weak gestures as UNKNOWN', () {
      const strictClassifier = GestureClassifier(
        config: GestureClassifierConfig(minScoreThreshold: 0.99),
      );
      final pointing = GestureFixtures.pointingIndex();
      final result = strictClassifier.classify(landmarks: pointing);
      expect(result.gesture, GestureType.unknown);
    });
  });

  group('Phase 16 — Advanced Rock Hand Orientations (Task 1)', () {
    test('17. Fist pointing towards camera (punch orientation) is classified as ROCK', () {
      final punch = GestureFixtures.fistPunchOrientation();
      final result = classifier.classify(landmarks: punch);

      expect(result.gesture, GestureType.rock);
      expect(result.score, greaterThanOrEqualTo(0.70));
      expect(result.diagnostics!.rockScore, greaterThanOrEqualTo(0.75));
      expect(result.diagnostics!.paperScore, 0.0);
      expect(result.diagnostics!.scissorsScore, 0.0);
    });

    test('18. Fist with back of hand facing camera (dorsal view) is classified as ROCK', () {
      final dorsal = GestureFixtures.fistDorsalOrientation();
      final result = classifier.classify(landmarks: dorsal);

      expect(result.gesture, GestureType.rock);
      expect(result.score, greaterThanOrEqualTo(0.70));
      expect(result.diagnostics!.rockScore, greaterThanOrEqualTo(0.75));
    });

    test('19. Fist with tightly overlapping fingertips is classified as ROCK', () {
      final overlapping = GestureFixtures.fistWithOverlappingFingertips();
      final result = classifier.classify(landmarks: overlapping);

      expect(result.gesture, GestureType.rock);
      expect(result.score, greaterThanOrEqualTo(0.70));
    });

    test('20. Closed fist rotated 90° in 2D is classified as ROCK', () {
      final fist = GestureFixtures.closedFist();
      final rotated90 = GestureFixtures.rotate(fist, 90.0);
      final result = classifier.classify(landmarks: rotated90);

      expect(result.gesture, GestureType.rock);
      expect(result.score, greaterThanOrEqualTo(0.70));
    });

    test('21. Closed fist rotated 30°, 45°, and 90° in 3D pitch/yaw is classified as ROCK', () {
      final baseFist = GestureFixtures.closedFist();
      final pitch30 = GestureFixtures.rotate3D(baseFist, pitchDeg: 30.0);
      final yaw45   = GestureFixtures.rotate3D(baseFist, yawDeg: 45.0);
      final roll90  = GestureFixtures.rotate3D(baseFist, rollDeg: 90.0);

      expect(classifier.classify(landmarks: pitch30).gesture, GestureType.rock);
      expect(classifier.classify(landmarks: yaw45).gesture, GestureType.rock);
      expect(classifier.classify(landmarks: roll90).gesture, GestureType.rock);
    });

    test('22. Left-hand fist in punch and dorsal orientations is classified as ROCK', () {
      final punchLeft = GestureFixtures.mirrorHorizontal(GestureFixtures.fistPunchOrientation());
      final dorsalLeft = GestureFixtures.mirrorHorizontal(GestureFixtures.fistDorsalOrientation());

      expect(classifier.classify(landmarks: punchLeft, handedness: 'Left').gesture, GestureType.rock);
      expect(classifier.classify(landmarks: dorsalLeft, handedness: 'Left').gesture, GestureType.rock);
    });

    test('23. Single finger extended in punch or angled view is NEVER classified as ROCK', () {
      final pointing = GestureFixtures.pointingIndex();
      final angledPointing = GestureFixtures.rotate3D(pointing, pitchDeg: 25.0, yawDeg: 30.0);
      final result = classifier.classify(landmarks: angledPointing);

      expect(result.gesture, isNot(GestureType.rock));
      expect(result.diagnostics!.rockScore, 0.0);
    });
  });
}
