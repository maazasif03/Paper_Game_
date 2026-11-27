// test/services/mediapipe/gesture_fixtures.dart
//
// Realistic 3D Landmark Fixtures for Gesture Recognition Tests.
//
// Based on actual anatomical hand topology and MediaPipe's 21 normalized landmarks.
// Provides helper functions for 3D rotation, scaling, and left/right mirroring.

import 'dart:math' as math;
import 'package:stone_paper/features/game/model/hand_landmark.dart';

/// Creates realistic 21-landmark fixtures for unit tests.
class GestureFixtures {
  // ── Open Palm (PAPER) ───────────────────────────────────────────────────────
  static List<HandLandmark> openPalm({double cx = 0.5, double cy = 0.6}) {
    return [
      // 0: Wrist
      HandLandmark(x: cx, y: cy + 0.25, z: 0.0),
      // 1-4: Thumb (extended outward to the left)
      HandLandmark(x: cx - 0.08, y: cy + 0.16, z: -0.01),
      HandLandmark(x: cx - 0.15, y: cy + 0.08, z: -0.02),
      HandLandmark(x: cx - 0.21, y: cy + 0.00, z: -0.03),
      HandLandmark(x: cx - 0.27, y: cy - 0.08, z: -0.04), // Tip far from index
      // 5-8: Index finger (straight up, extended)
      HandLandmark(x: cx - 0.08, y: cy - 0.02, z: 0.0),  // MCP
      HandLandmark(x: cx - 0.09, y: cy - 0.14, z: -0.01), // PIP
      HandLandmark(x: cx - 0.10, y: cy - 0.24, z: -0.01), // DIP
      HandLandmark(x: cx - 0.11, y: cy - 0.34, z: -0.02), // TIP
      // 9-12: Middle finger (straight up, extended)
      HandLandmark(x: cx,        y: cy - 0.04, z: 0.0),  // MCP
      HandLandmark(x: cx,        y: cy - 0.17, z: -0.01), // PIP
      HandLandmark(x: cx,        y: cy - 0.28, z: -0.01), // DIP
      HandLandmark(x: cx,        y: cy - 0.39, z: -0.02), // TIP
      // 13-16: Ring finger (straight up, extended)
      HandLandmark(x: cx + 0.08, y: cy - 0.02, z: 0.0),  // MCP
      HandLandmark(x: cx + 0.09, y: cy - 0.13, z: -0.01), // PIP
      HandLandmark(x: cx + 0.10, y: cy - 0.23, z: -0.01), // DIP
      HandLandmark(x: cx + 0.11, y: cy - 0.33, z: -0.02), // TIP
      // 17-20: Pinky finger (straight up, extended)
      HandLandmark(x: cx + 0.15, y: cy + 0.02, z: 0.0),  // MCP
      HandLandmark(x: cx + 0.17, y: cy - 0.07, z: -0.01), // PIP
      HandLandmark(x: cx + 0.18, y: cy - 0.15, z: -0.01), // DIP
      HandLandmark(x: cx + 0.19, y: cy - 0.23, z: -0.02), // TIP
    ];
  }

  // ── Closed Fist (ROCK) ──────────────────────────────────────────────────────
  static List<HandLandmark> closedFist({
    double cx = 0.5,
    double cy = 0.6,
    bool thumbFoldedAcross = true,
  }) {
    return [
      // 0: Wrist
      HandLandmark(x: cx, y: cy + 0.25, z: 0.0),
      // 1-4: Thumb
      HandLandmark(x: cx - 0.08, y: cy + 0.16, z: 0.02),
      HandLandmark(x: cx - 0.10, y: cy + 0.08, z: 0.04),
      thumbFoldedAcross
          ? HandLandmark(x: cx - 0.04, y: cy + 0.01, z: 0.06) // tucked over fingers
          : HandLandmark(x: cx - 0.13, y: cy + 0.02, z: 0.03), // tucked beside
      thumbFoldedAcross
          ? HandLandmark(x: cx + 0.02, y: cy - 0.01, z: 0.07) // tip over index/middle MCP
          : HandLandmark(x: cx - 0.10, y: cy - 0.03, z: 0.04),
      // 5-8: Index finger (curled tightly into palm)
      HandLandmark(x: cx - 0.08, y: cy - 0.02, z: 0.0),  // MCP
      HandLandmark(x: cx - 0.08, y: cy - 0.09, z: 0.05), // PIP (bent 90°)
      HandLandmark(x: cx - 0.08, y: cy - 0.02, z: 0.08), // DIP (bent down toward palm)
      HandLandmark(x: cx - 0.07, y: cy + 0.03, z: 0.05), // TIP (curled into palm)
      // 9-12: Middle finger (curled into palm)
      HandLandmark(x: cx,        y: cy - 0.04, z: 0.0),  // MCP
      HandLandmark(x: cx,        y: cy - 0.11, z: 0.05), // PIP
      HandLandmark(x: cx,        y: cy - 0.04, z: 0.08), // DIP
      HandLandmark(x: cx,        y: cy + 0.02, z: 0.05), // TIP
      // 13-16: Ring finger (curled into palm)
      HandLandmark(x: cx + 0.08, y: cy - 0.02, z: 0.0),  // MCP
      HandLandmark(x: cx + 0.08, y: cy - 0.09, z: 0.05), // PIP
      HandLandmark(x: cx + 0.08, y: cy - 0.02, z: 0.08), // DIP
      HandLandmark(x: cx + 0.07, y: cy + 0.03, z: 0.05), // TIP
      // 17-20: Pinky finger (curled into palm)
      HandLandmark(x: cx + 0.15, y: cy + 0.02, z: 0.0),  // MCP
      HandLandmark(x: cx + 0.15, y: cy - 0.04, z: 0.05), // PIP
      HandLandmark(x: cx + 0.15, y: cy + 0.02, z: 0.07), // DIP
      HandLandmark(x: cx + 0.14, y: cy + 0.06, z: 0.04), // TIP
    ];
  }

  // ── Scissors (SCISSORS) ────────────────────────────────────────────────────
  static List<HandLandmark> scissors({
    double cx = 0.5,
    double cy = 0.6,
    bool thumbExtended = false,
  }) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);

    return [
      fist[0], // Wrist
      // Thumb: either folded over ring or extended
      thumbExtended ? palm[1] : fist[1],
      thumbExtended ? palm[2] : fist[2],
      thumbExtended ? palm[3] : fist[3],
      thumbExtended ? palm[4] : fist[4],
      // Index (EXTENDED from open palm)
      palm[5], palm[6], palm[7], palm[8],
      // Middle (EXTENDED from open palm)
      palm[9], palm[10], palm[11], palm[12],
      // Ring (FOLDED from closed fist)
      fist[13], fist[14], fist[15], fist[16],
      // Pinky (FOLDED from closed fist)
      fist[17], fist[18], fist[19], fist[20],
    ];
  }

  // ── Pointing Finger (Ambiguous - UNKNOWN) ──────────────────────────────────
  static List<HandLandmark> pointingIndex({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);

    return [
      fist[0],
      fist[1], fist[2], fist[3], fist[4], // thumb folded
      palm[5], palm[6], palm[7], palm[8], // index EXTENDED
      fist[9], fist[10], fist[11], fist[12], // middle folded
      fist[13], fist[14], fist[15], fist[16], // ring folded
      fist[17], fist[18], fist[19], fist[20], // pinky folded
    ];
  }

  // ── Single Finger Extensions (Ambiguous - UNKNOWN) ─────────────────────────
  static List<HandLandmark> onlyMiddleExtended({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    for (int i = 9; i <= 12; i++) {
      lm[i] = palm[i];
    }
    return lm;
  }

  static List<HandLandmark> onlyRingExtended({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    for (int i = 13; i <= 16; i++) {
      lm[i] = palm[i];
    }
    return lm;
  }

  static List<HandLandmark> onlyPinkyExtended({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    for (int i = 17; i <= 20; i++) {
      lm[i] = palm[i];
    }
    return lm;
  }

  static List<HandLandmark> onlyThumbExtended({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    for (int i = 1; i <= 4; i++) {
      lm[i] = palm[i];
    }
    return lm;
  }

  /// One finger pointing straight downward with wrist at bottom and other three folded.
  static List<HandLandmark> oneFingerPointingDownward({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    // Index finger pointing straight downward towards wrist:
    lm[5] = HandLandmark(x: cx - 0.08, y: cy - 0.02, z: 0.0);
    lm[6] = HandLandmark(x: cx - 0.08, y: cy + 0.08, z: 0.0);
    lm[7] = HandLandmark(x: cx - 0.08, y: cy + 0.18, z: 0.0);
    lm[8] = HandLandmark(x: cx - 0.08, y: cy + 0.28, z: 0.0);
    return lm;
  }

  /// Ambiguous pose with an uncertain half-bent finger.
  static List<HandLandmark> uncertainFingerPose({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    // Index finger half-bent at 130 degrees (neither fully folded nor fully extended)
    lm[5] = HandLandmark(x: cx - 0.08, y: cy - 0.02, z: 0.0);
    lm[6] = HandLandmark(x: cx - 0.08, y: cy - 0.10, z: 0.04);
    lm[7] = HandLandmark(x: cx - 0.08, y: cy - 0.18, z: 0.02);
    lm[8] = HandLandmark(x: cx - 0.08, y: cy - 0.24, z: 0.0);
    return lm;
  }

  // ── Three Fingers (Ambiguous - UNKNOWN) ─────────────────────────────────────
  static List<HandLandmark> threeFingers({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final palm = openPalm(cx: cx, cy: cy);

    return [
      fist[0],
      fist[1], fist[2], fist[3], fist[4],
      palm[5], palm[6], palm[7], palm[8],     // index EXTENDED
      palm[9], palm[10], palm[11], palm[12],  // middle EXTENDED
      palm[13], palm[14], palm[15], palm[16],// ring EXTENDED
      fist[17], fist[18], fist[19], fist[20],// pinky folded
    ];
  }

  // ── Geometry Transformations ───────────────────────────────────────────────

  /// Rotates hand landmarks around the wrist by [angleDeg] degrees.
  static List<HandLandmark> rotate(List<HandLandmark> source, double angleDeg) {
    if (source.isEmpty) return [];
    final rad = angleDeg * math.pi / 180.0;
    final cosA = math.cos(rad);
    final sinA = math.sin(rad);

    final pivot = source[0]; // Wrist

    return source.map((lm) {
      final dx = lm.x - pivot.x;
      final dy = lm.y - pivot.y;
      return HandLandmark(
        x: pivot.x + (dx * cosA - dy * sinA),
        y: pivot.y + (dx * sinA + dy * cosA),
        z: lm.z,
      );
    }).toList();
  }

  /// Scales hand landmarks relative to the wrist (simulating camera distance).
  static List<HandLandmark> scale(List<HandLandmark> source, double factor) {
    if (source.isEmpty) return [];
    final pivot = source[0]; // Wrist

    return source.map((lm) {
      return HandLandmark(
        x: pivot.x + (lm.x - pivot.x) * factor,
        y: pivot.y + (lm.y - pivot.y) * factor,
        z: lm.z * factor,
      );
    }).toList();
  }

  /// Mirrors hand horizontally (simulates Left hand vs Right hand).
  static List<HandLandmark> mirrorHorizontal(List<HandLandmark> source) {
    return source.map((lm) {
      return HandLandmark(
        x: 1.0 - lm.x,
        y: lm.y,
        z: lm.z,
      );
    }).toList();
  }

  /// Rotates hand landmarks in 3D around the wrist using Euler angles (pitch = X, yaw = Y, roll = Z).
  static List<HandLandmark> rotate3D(
    List<HandLandmark> source, {
    double pitchDeg = 0.0,
    double yawDeg = 0.0,
    double rollDeg = 0.0,
  }) {
    if (source.isEmpty) return [];
    final pitch = pitchDeg * math.pi / 180.0;
    final yaw = yawDeg * math.pi / 180.0;
    final roll = rollDeg * math.pi / 180.0;

    final cosP = math.cos(pitch); final sinP = math.sin(pitch);
    final cosY = math.cos(yaw);   final sinY = math.sin(yaw);
    final cosR = math.cos(roll);  final sinR = math.sin(roll);

    final pivot = source[0]; // Wrist

    return source.map((lm) {
      final x = lm.x - pivot.x;
      final y = lm.y - pivot.y;
      final z = lm.z - pivot.z;

      // Roll around Z
      final x1 = x * cosR - y * sinR;
      final y1 = x * sinR + y * cosR;
      final z1 = z;

      // Pitch around X
      final x2 = x1;
      final y2 = y1 * cosP - z1 * sinP;
      final z2 = y1 * sinP + z1 * cosP;

      // Yaw around Y
      final x3 = x2 * cosY + z2 * sinY;
      final y3 = y2;
      final z3 = -x2 * sinY + z2 * cosY;

      return HandLandmark(
        x: pivot.x + x3,
        y: pivot.y + y3,
        z: pivot.z + z3,
      );
    }).toList();
  }

  /// Closed fist pointing towards camera (punch orientation).
  /// MCPs facing camera, fingers curled inward along Z-axis.
  static List<HandLandmark> fistPunchOrientation({double cx = 0.5, double cy = 0.6}) {
    return [
      // 0: Wrist (set back along Z)
      HandLandmark(x: cx, y: cy + 0.15, z: 0.18),
      // 1-4: Thumb (wrapped over fingers)
      HandLandmark(x: cx - 0.08, y: cy + 0.08, z: 0.12),
      HandLandmark(x: cx - 0.10, y: cy + 0.02, z: 0.06),
      HandLandmark(x: cx - 0.05, y: cy - 0.04, z: 0.02),
      HandLandmark(x: cx + 0.02, y: cy - 0.05, z: 0.02),
      // 5-8: Index (MCP forward at z=0, PIP/DIP curled backward)
      HandLandmark(x: cx - 0.08, y: cy - 0.06, z: 0.00),
      HandLandmark(x: cx - 0.08, y: cy - 0.03, z: 0.06),
      HandLandmark(x: cx - 0.07, y: cy + 0.02, z: 0.09),
      HandLandmark(x: cx - 0.06, y: cy + 0.04, z: 0.05),
      // 9-12: Middle (MCP forward)
      HandLandmark(x: cx,        y: cy - 0.07, z: 0.00),
      HandLandmark(x: cx,        y: cy - 0.04, z: 0.06),
      HandLandmark(x: cx,        y: cy + 0.01, z: 0.09),
      HandLandmark(x: cx,        y: cy + 0.03, z: 0.05),
      // 13-16: Ring (MCP forward)
      HandLandmark(x: cx + 0.08, y: cy - 0.06, z: 0.00),
      HandLandmark(x: cx + 0.08, y: cy - 0.03, z: 0.06),
      HandLandmark(x: cx + 0.07, y: cy + 0.02, z: 0.09),
      HandLandmark(x: cx + 0.06, y: cy + 0.04, z: 0.05),
      // 17-20: Pinky (MCP forward)
      HandLandmark(x: cx + 0.14, y: cy - 0.04, z: 0.01),
      HandLandmark(x: cx + 0.14, y: cy - 0.01, z: 0.06),
      HandLandmark(x: cx + 0.13, y: cy + 0.03, z: 0.08),
      HandLandmark(x: cx + 0.12, y: cy + 0.04, z: 0.04),
    ];
  }

  /// Closed fist with back of hand facing camera (dorsal view).
  /// Knuckles / back of hand forward, fingers curled away behind palm.
  static List<HandLandmark> fistDorsalOrientation({double cx = 0.5, double cy = 0.6}) {
    return [
      // 0: Wrist
      HandLandmark(x: cx, y: cy + 0.20, z: 0.0),
      // 1-4: Thumb (wrapped along side / over fingers)
      HandLandmark(x: cx + 0.08, y: cy + 0.12, z: 0.02),
      HandLandmark(x: cx + 0.10, y: cy + 0.05, z: 0.04),
      HandLandmark(x: cx + 0.05, y: cy - 0.01, z: 0.05),
      HandLandmark(x: cx - 0.01, y: cy - 0.02, z: 0.06),
      // 5-8: Index (dorsal view, fingers curl backward away from camera)
      HandLandmark(x: cx + 0.07, y: cy - 0.03, z: 0.0),
      HandLandmark(x: cx + 0.07, y: cy - 0.08, z: 0.04),
      HandLandmark(x: cx + 0.06, y: cy - 0.03, z: 0.08),
      HandLandmark(x: cx + 0.05, y: cy + 0.02, z: 0.06),
      // 9-12: Middle
      HandLandmark(x: cx,        y: cy - 0.05, z: 0.0),
      HandLandmark(x: cx,        y: cy - 0.10, z: 0.04),
      HandLandmark(x: cx,        y: cy - 0.04, z: 0.08),
      HandLandmark(x: cx,        y: cy + 0.01, z: 0.06),
      // 13-16: Ring
      HandLandmark(x: cx - 0.07, y: cy - 0.03, z: 0.0),
      HandLandmark(x: cx - 0.07, y: cy - 0.08, z: 0.04),
      HandLandmark(x: cx - 0.06, y: cy - 0.03, z: 0.08),
      HandLandmark(x: cx - 0.05, y: cy + 0.02, z: 0.06),
      // 17-20: Pinky
      HandLandmark(x: cx - 0.13, y: cy + 0.01, z: 0.0),
      HandLandmark(x: cx - 0.13, y: cy - 0.04, z: 0.04),
      HandLandmark(x: cx - 0.12, y: cy + 0.01, z: 0.07),
      HandLandmark(x: cx - 0.11, y: cy + 0.04, z: 0.05),
    ];
  }

  /// Closed fist with tightly overlapping / bunched fingertips.
  static List<HandLandmark> fistWithOverlappingFingertips({double cx = 0.5, double cy = 0.6}) {
    final fist = closedFist(cx: cx, cy: cy);
    final lm = List<HandLandmark>.from(fist);
    lm[8]  = HandLandmark(x: cx - 0.02, y: cy + 0.02, z: 0.05);
    lm[12] = HandLandmark(x: cx,        y: cy + 0.02, z: 0.06);
    lm[16] = HandLandmark(x: cx + 0.02, y: cy + 0.02, z: 0.05);
    lm[20] = HandLandmark(x: cx + 0.04, y: cy + 0.03, z: 0.04);
    return lm;
  }
}

