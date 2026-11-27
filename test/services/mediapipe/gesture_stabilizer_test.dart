// test/services/mediapipe/gesture_stabilizer_test.dart
//
// Phase 16 — Automated Unit Tests for Gesture Stabilizer (Temporal Smoother).
//
// Covers items 14, 15, 16, 17, 18 of Section 10 specification:
//   14. Stable gesture after repeated consistent results.
//   15. Rapid gesture changes and debouncing.
//   16. No hand detected (stabilizer reset).
//   17. Dropped frames do not disrupt window accumulation.
//   18. Stale out-of-order inference results do not overwrite newer classifications.

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';
import 'package:stone_paper/services/mediapipe/gesture_stabilizer.dart';

void main() {
  late GestureStabilizer stabilizer;

  setUp(() {
    stabilizer = GestureStabilizer(
      config: const GestureStabilizerConfig(windowSize: 7, requiredMatches: 5),
    );
  });

  GestureResult mockResult(GestureType type, int timestampMs, {double score = 0.9}) {
    return GestureResult(
      gesture: type,
      fingerStates: const FingerStates.unknown(),
      score: score,
      isStable: false,
      timestampMs: timestampMs,
    );
  }

  group('Phase 16 — Temporal Smoothing & Stability', () {
    test('14. Gesture becomes STABLE after reaching required threshold (5/7)', () {
      expect(stabilizer.isStable, isFalse);

      // Feed 4 ROCK results — not yet stable (needs 5)
      for (int i = 1; i <= 4; i++) {
        final res = stabilizer.feed(mockResult(GestureType.rock, i * 100));
        expect(res.isStable, isFalse);
      }

      // 5th ROCK result — meets requirement (5 matches)
      final stableRes = stabilizer.feed(mockResult(GestureType.rock, 500));
      expect(stableRes.isStable, isTrue);
      expect(stableRes.gesture, GestureType.rock);
      expect(stabilizer.isStable, isTrue);
    });

    test('15. Rapid flickering does not produce premature stability', () {
      // Rapidly alternate between ROCK and PAPER
      final gestures = [
        GestureType.rock,
        GestureType.paper,
        GestureType.rock,
        GestureType.paper,
        GestureType.scissors,
        GestureType.rock,
        GestureType.paper,
      ];

      for (int i = 0; i < gestures.length; i++) {
        final res = stabilizer.feed(mockResult(gestures[i], (i + 1) * 100));
        // No gesture achieved 5 votes in the 7-frame window
        expect(res.isStable, isFalse);
      }
    });

    test('15b. Debounce: Duplicate timestamp is ignored without corrupting buffer', () {
      stabilizer.feed(mockResult(GestureType.rock, 100));
      expect(stabilizer.windowCount, 1);

      // Feed exact same timestamp again (simulating duplicate frame delivery)
      final dupRes = stabilizer.feed(mockResult(GestureType.rock, 100));
      expect(dupRes.diagnosticReason, contains('DUPLICATE'));
      expect(stabilizer.windowCount, 1); // window size did not increase!
    });

    test('16. Hand leaving resets stabilizer buffer completely', () {
      // Make it stable
      for (int i = 1; i <= 5; i++) {
        stabilizer.feed(mockResult(GestureType.rock, i * 100));
      }
      expect(stabilizer.isStable, isTrue);

      // Hand disappears
      stabilizer.reset();
      expect(stabilizer.isStable, isFalse);
      expect(stabilizer.windowCount, 0);

      // Showing hand again starts fresh (needs 5 frames again)
      final firstFrame = stabilizer.feed(mockResult(GestureType.paper, 1000));
      expect(firstFrame.isStable, isFalse);
    });

    test('17. Dropped frames do not disrupt window accumulation', () {
      // Frame 1 arrives (t=100)
      stabilizer.feed(mockResult(GestureType.scissors, 100));
      // Frames 2, 3 dropped by camera/bridge (gap in timestamps)
      // Frame 4 arrives (t=400)
      stabilizer.feed(mockResult(GestureType.scissors, 400));
      stabilizer.feed(mockResult(GestureType.scissors, 500));
      stabilizer.feed(mockResult(GestureType.scissors, 600));
      final res5 = stabilizer.feed(mockResult(GestureType.scissors, 700));

      // Successfully accumulated 5 valid frames despite the drop
      expect(res5.isStable, isTrue);
      expect(res5.gesture, GestureType.scissors);
    });

    test('18. Stale out-of-order inference results are rejected', () {
      // Latest frame is t=1000
      stabilizer.feed(mockResult(GestureType.rock, 1000));

      // Out-of-order frame arriving late with t=800
      final staleResult = stabilizer.feed(mockResult(GestureType.paper, 800));

      expect(staleResult.diagnosticReason, contains('STALE_FRAME_REJECTED'));
      expect(stabilizer.currentMajority, GestureType.rock); // Window was not polluted
    });

    test('19. Transition from Paper to Pointing (UNKNOWN) immediately breaks stability without retaining Paper', () {
      // 1. Accumulate stable PAPER (5 frames)
      for (int i = 1; i <= 5; i++) {
        final res = stabilizer.feed(mockResult(GestureType.paper, i * 100));
        if (i == 5) expect(res.isStable, isTrue);
      }
      expect(stabilizer.isStable, isTrue);
      expect(stabilizer.currentMajority, GestureType.paper);

      // 2. User changes hand to pointing finger (classified as UNKNOWN)
      final unknownRes = stabilizer.feed(mockResult(GestureType.unknown, 600));

      // Must NOT retain or output PAPER! Must immediately be UNKNOWN and NOT stable
      expect(unknownRes.gesture, GestureType.unknown);
      expect(unknownRes.isStable, isFalse);
      expect(unknownRes.gesture, isNot(GestureType.paper));
    });
  });
}

