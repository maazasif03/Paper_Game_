// lib/features/game/presentation/widgets/hand_landmarks_painter.dart
//
// Phase 15 — Hand Landmarks CustomPainter
//
// Renders the 21 MediaPipe hand landmarks and skeletal connections
// as a glowing cyberpunk overlay on top of the live camera feed.
//
// Features:
//   • Draws 21 skeletal connections between finger joints and wrist.
//   • Draws joint dots with color coding:
//       - Fingertips (4, 8, 12, 16, 20): Highlighted glow dots (Neon Cyan / Accent).
//       - Wrist (0): Root anchor dot (Gold / Amber).
//       - Intermediates: Subtle joints (Purple / Cyan).
//   • Accounts for front-camera selfie mirroring (flips horizontal coordinate).
//   • Gracefully paints nothing when no landmarks are detected.
//   • Implements efficient shouldRepaint checking.

import 'package:flutter/material.dart';
import '../../model/hand_landmark.dart';

/// CustomPainter that renders hand skeletal connections and landmarks.
class HandLandmarksPainter extends CustomPainter {
  HandLandmarksPainter({
    required this.landmarks,
    required this.isFrontCamera,
  });

  /// The 21 detected landmarks (normalized [0.0, 1.0]).
  final List<HandLandmark> landmarks;

  /// Whether the feed is from the front-facing camera (mirrors horizontally).
  final bool isFrontCamera;

  // ── Pre-allocated paints for 60 FPS rendering ───────────────────────────────

  static final Paint _connectionPaint = Paint()
    ..color = const Color(0xFF00E5FF) // High-contrast Neon Cyan
    ..strokeWidth = 3.5
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final Paint _connectionGlowPaint = Paint()
    ..color = const Color(0x6600E5FF) // Glow halo
    ..strokeWidth = 8.5
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final Paint _jointPaint = Paint()
    ..color = const Color(0xFFFFD600) // Vivid Amber Yellow for intermediate joints
    ..style = PaintingStyle.fill;

  static final Paint _fingertipPaint = Paint()
    ..color = const Color(0xFF00FF66) // Neon Emerald Green for active fingertips
    ..style = PaintingStyle.fill;

  static final Paint _fingertipGlowPaint = Paint()
    ..color = const Color(0x8000FF66) // Pulsing fingertip halo
    ..style = PaintingStyle.fill;

  static final Paint _wristPaint = Paint()
    ..color = const Color(0xFFFF1744) // Bright Coral Red for wrist root
    ..style = PaintingStyle.fill;

  static final Paint _centerSparkPaint = Paint()
    ..color = const Color(0xFFFFFFFF) // White core spark for maximum contrast
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.isEmpty || landmarks.length < 21) return;

    // ── 1. Map normalized landmarks to canvas pixel coordinates ───────────────
    final points = List<Offset>.generate(landmarks.length, (i) {
      final lm = landmarks[i];
      // When using front camera, mirror X to align with the selfie viewfinder
      final dx = isFrontCamera ? (1.0 - lm.x) * size.width : lm.x * size.width;
      final dy = lm.y * size.height;
      return Offset(dx, dy);
    });

    // ── 2. Draw skeletal connections (glow + solid core) ─────────────────────
    for (final conn in handLandmarkConnections) {
      if (conn.start < points.length && conn.end < points.length) {
        final p1 = points[conn.start];
        final p2 = points[conn.end];

        // Wide glow pass
        canvas.drawLine(p1, p2, _connectionGlowPaint);
        // High-contrast core line
        canvas.drawLine(p1, p2, _connectionPaint);
      }
    }

    // ── 3. Draw joint dots ───────────────────────────────────────────────────
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];

      if (i == HandLandmarkIndices.wrist) {
        // Wrist root anchor: Red with white center
        canvas.drawCircle(pt, 9.0, Paint()..color = const Color(0x66FF1744));
        canvas.drawCircle(pt, 6.0, _wristPaint);
        canvas.drawCircle(pt, 2.0, _centerSparkPaint);
      } else if (i == HandLandmarkIndices.thumbTip ||
          i == HandLandmarkIndices.indexTip ||
          i == HandLandmarkIndices.middleTip ||
          i == HandLandmarkIndices.ringTip ||
          i == HandLandmarkIndices.pinkyTip) {
        // Fingertip: Green with wide halo and white center
        canvas.drawCircle(pt, 12.0, _fingertipGlowPaint);
        canvas.drawCircle(pt, 6.0, _fingertipPaint);
        canvas.drawCircle(pt, 2.5, _centerSparkPaint);
      } else {
        // Standard joint: Yellow with white center
        canvas.drawCircle(pt, 4.5, _jointPaint);
        canvas.drawCircle(pt, 1.5, _centerSparkPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HandLandmarksPainter oldDelegate) {
    if (identical(this, oldDelegate)) return false;
    if (landmarks.length != oldDelegate.landmarks.length) return true;
    if (isFrontCamera != oldDelegate.isFrontCamera) return true;

    // Fast coordinate difference check on key anchor points
    for (int i = 0; i < landmarks.length; i++) {
      if ((landmarks[i].x - oldDelegate.landmarks[i].x).abs() > 0.005 ||
          (landmarks[i].y - oldDelegate.landmarks[i].y).abs() > 0.005) {
        return true;
      }
    }
    return false;
  }
}
