// lib/features/game/model/hand_landmark.dart
//
// Phase 15 — Hand Landmark Model
//
// Represents a single 3D hand landmark extracted by Google MediaPipe.
// Contains normalized coordinates x, y, z (range [0.0, 1.0]).
// Defines the 21 standard MediaPipe landmark connections for skeletal visualization.

import 'package:flutter/foundation.dart';

/// A single 3D hand landmark.
///
/// Coordinate space:
///   • [x] — normalized horizontal position (0.0 = left, 1.0 = right).
///   • [y] — normalized vertical position (0.0 = top, 1.0 = bottom).
///   • [z] — normalized landmark depth relative to the wrist (smaller = closer to camera).
@immutable
class HandLandmark {
  const HandLandmark({
    required this.x,
    required this.y,
    required this.z,
  });

  final double x;
  final double y;
  final double z;

  factory HandLandmark.fromMap(Map<dynamic, dynamic> map) {
    return HandLandmark(
      x: (map['x'] as num?)?.toDouble() ?? 0.0,
      y: (map['y'] as num?)?.toDouble() ?? 0.0,
      z: (map['z'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, double> toMap() => {'x': x, 'y': y, 'z': z};

  @override
  String toString() =>
      'HandLandmark(x: ${x.toStringAsFixed(3)}, y: ${y.toStringAsFixed(3)}, z: ${z.toStringAsFixed(3)})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HandLandmark &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          z == other.z;

  @override
  int get hashCode => Object.hash(x, y, z);
}

/// Represents a skeletal connection line between two landmark indices.
@immutable
class HandLandmarkConnection {
  const HandLandmarkConnection(this.start, this.end);

  final int start;
  final int end;

  @override
  String toString() => 'Connection($start -> $end)';
}

/// Standard 21 skeletal connections forming the human hand topology in MediaPipe.
const List<HandLandmarkConnection> handLandmarkConnections = [
  // Palm base
  HandLandmarkConnection(0, 1),
  HandLandmarkConnection(0, 5),
  HandLandmarkConnection(5, 9),
  HandLandmarkConnection(9, 13),
  HandLandmarkConnection(13, 17),
  HandLandmarkConnection(0, 17),
  // Thumb
  HandLandmarkConnection(1, 2),
  HandLandmarkConnection(2, 3),
  HandLandmarkConnection(3, 4),
  // Index finger
  HandLandmarkConnection(5, 6),
  HandLandmarkConnection(6, 7),
  HandLandmarkConnection(7, 8),
  // Middle finger
  HandLandmarkConnection(9, 10),
  HandLandmarkConnection(10, 11),
  HandLandmarkConnection(11, 12),
  // Ring finger
  HandLandmarkConnection(13, 14),
  HandLandmarkConnection(14, 15),
  HandLandmarkConnection(15, 16),
  // Pinky finger
  HandLandmarkConnection(17, 18),
  HandLandmarkConnection(18, 19),
  HandLandmarkConnection(19, 20),
];

/// MediaPipe 21 landmark indices reference:
/// 0: WRIST
/// 1: THUMB_CMC, 2: THUMB_MCP, 3: THUMB_IP, 4: THUMB_TIP
/// 5: INDEX_FINGER_MCP, 6: INDEX_FINGER_PIP, 7: INDEX_FINGER_DIP, 8: INDEX_FINGER_TIP
/// 9: MIDDLE_FINGER_MCP, 10: MIDDLE_FINGER_PIP, 11: MIDDLE_FINGER_DIP, 12: MIDDLE_FINGER_TIP
/// 13: RING_FINGER_MCP, 14: RING_FINGER_PIP, 15: RING_FINGER_DIP, 16: RING_FINGER_TIP
/// 17: PINKY_MCP, 18: PINKY_PIP, 19: PINKY_DIP, 20: PINKY_TIP
abstract final class HandLandmarkIndices {
  static const int wrist = 0;
  static const int thumbCmc = 1;
  static const int thumbMcp = 2;
  static const int thumbIp = 3;
  static const int thumbTip = 4;

  static const int indexMcp = 5;
  static const int indexPip = 6;
  static const int indexDip = 7;
  static const int indexTip = 8;

  static const int middleMcp = 9;
  static const int middlePip = 10;
  static const int middleDip = 11;
  static const int middleTip = 12;

  static const int ringMcp = 13;
  static const int ringPip = 14;
  static const int ringDip = 15;
  static const int ringTip = 16;

  static const int pinkyMcp = 17;
  static const int pinkyPip = 18;
  static const int pinkyDip = 19;
  static const int pinkyTip = 20;
}
