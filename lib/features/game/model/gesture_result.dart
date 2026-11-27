// lib/features/game/model/gesture_result.dart
//
// Phase 16 — Gesture Result Model & Diagnostics
//
// Immutable model representing the output of the gesture recognition pipeline.
// Carries the classified gesture type, per-finger states, a heuristic score,
// stability flag from the temporal stabilizer, and comprehensive diagnostic
// data for developer inspection.

import 'package:flutter/foundation.dart';

// ── Gesture Type ─────────────────────────────────────────────────────────────

/// The four gestures this application recognizes.
enum GestureType {
  /// Closed fist: all four fingers folded.
  rock,

  /// Open palm: all four fingers extended.
  paper,

  /// Victory / scissors: index + middle extended, ring + pinky folded.
  scissors,

  /// Does not match any known gesture pattern, or confidence too low.
  unknown,
}

extension GestureTypeExtension on GestureType {
  /// Emoji representation shown in the UI move card.
  String get emoji {
    switch (this) {
      case GestureType.rock:     return '✊';
      case GestureType.paper:    return '🖐️';
      case GestureType.scissors: return '✌️';
      case GestureType.unknown:  return '❓';
    }
  }

  /// Display name shown in the UI move card.
  String get displayName {
    switch (this) {
      case GestureType.rock:     return 'ROCK';
      case GestureType.paper:    return 'PAPER';
      case GestureType.scissors: return 'SCISSORS';
      case GestureType.unknown:  return 'UNKNOWN';
    }
  }

  /// Short status label used in the camera HUD status bar.
  String get statusLabel {
    switch (this) {
      case GestureType.rock:     return 'ROCK DETECTED';
      case GestureType.paper:    return 'PAPER DETECTED';
      case GestureType.scissors: return 'SCISSORS DETECTED';
      case GestureType.unknown:  return 'RECOGNIZING...';
    }
  }

  /// Whether this gesture type is a valid game move.
  bool get isPlayable => this != GestureType.unknown;
}

// ── Finger State ─────────────────────────────────────────────────────────────

/// The extension state of a single finger determined by geometric analysis.
enum FingerState {
  /// All joints are substantially extended (straight finger).
  extended,

  /// Finger is curled inward towards palm / wrist.
  folded,

  /// Joint angles and distances are in an ambiguous mid-range.
  uncertain,
}

// ── Finger States ─────────────────────────────────────────────────────────────

/// The extension state of all five fingers for a given frame.
@immutable
class FingerStates {
  const FingerStates({
    required this.thumb,
    required this.index,
    required this.middle,
    required this.ring,
    required this.pinky,
  });

  final FingerState thumb;
  final FingerState index;
  final FingerState middle;
  final FingerState ring;
  final FingerState pinky;

  /// Convenience constructor — all fingers set to uncertain.
  const FingerStates.unknown()
      : thumb = FingerState.uncertain,
        index = FingerState.uncertain,
        middle = FingerState.uncertain,
        ring = FingerState.uncertain,
        pinky = FingerState.uncertain;

  @override
  String toString() =>
      'FingerStates(thumb: ${thumb.name}, index: ${index.name}, '
      'middle: ${middle.name}, ring: ${ring.name}, pinky: ${pinky.name})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FingerStates &&
          runtimeType == other.runtimeType &&
          thumb == other.thumb &&
          index == other.index &&
          middle == other.middle &&
          ring == other.ring &&
          pinky == other.pinky;

  @override
  int get hashCode => Object.hash(thumb, index, middle, ring, pinky);
}

// ── Diagnostics Models ───────────────────────────────────────────────────────

/// Detailed diagnostic measurements for an individual long finger.
@immutable
class FingerDiagnostic {
  const FingerDiagnostic({
    required this.name,
    required this.pipAngleDeg,
    required this.dipAngleDeg,
    required this.reachRatio,
    required this.wristRatio,
    required this.state,
    this.curlRatio = 0.0,
    this.palmReachRatio = 0.0,
  });

  final String name;
  final double pipAngleDeg;
  final double dipAngleDeg;
  final double reachRatio;
  final double wristRatio;
  final FingerState state;

  /// Invariant 3D Chord-to-Arc curl ratio: dist(MCP, TIP) / sum(bone segments).
  final double curlRatio;

  /// Palm-relative reach: dist(MCP, TIP) / palmReferenceSize.
  final double palmReachRatio;

  @override
  String toString() =>
      '$name: ${state.name.toUpperCase()} (PIP: ${pipAngleDeg.toInt()}°, '
      'DIP: ${dipAngleDeg.toInt()}°, reach: ${reachRatio.toStringAsFixed(2)}, '
      'wrist: ${wristRatio.toStringAsFixed(2)}, curl: ${curlRatio.toStringAsFixed(2)})';
}

/// Detailed diagnostic measurements for the thumb.
@immutable
class ThumbDiagnostic {
  const ThumbDiagnostic({
    required this.spanRatio,
    required this.indexProximityRatio,
    required this.ipAngleDeg,
    required this.state,
    this.isExtendedAway = false,
  });

  final double spanRatio;
  final double indexProximityRatio;
  final double ipAngleDeg;
  final FingerState state;

  /// True if the thumb is extended outward into free space away from the hand
  /// (e.g. Thumbs Up, Thumbs Down, Hitchhiker), which disqualifies Rock.
  final bool isExtendedAway;

  @override
  String toString() =>
      'Thumb: ${state.name.toUpperCase()} (span: ${spanRatio.toStringAsFixed(2)}, '
      'idxProx: ${indexProximityRatio.toStringAsFixed(2)}, IP: ${ipAngleDeg.toInt()}°, '
      'away: $isExtendedAway)';
}

/// Comprehensive snapshot of all geometric calculations and scores for a frame.
@immutable
class GestureDiagnostics {
  const GestureDiagnostics({
    required this.fingers,
    required this.thumb,
    required this.rockScore,
    required this.paperScore,
    required this.scissorsScore,
    required this.rawGesture,
    this.stabilizedGesture = GestureType.unknown,
    this.timestampMs = 0,
    this.frameSequence = 0,
  });

  final List<FingerDiagnostic> fingers;
  final ThumbDiagnostic thumb;
  final double rockScore;
  final double paperScore;
  final double scissorsScore;
  final GestureType rawGesture;
  final GestureType stabilizedGesture;
  final int timestampMs;
  final int frameSequence;

  /// Returns a clean one-line summary formatted for terminal log output.
  String get logSummary {
    final f = fingers.map((f) => '${f.name}:${f.state.name[0].toUpperCase()}(${f.pipAngleDeg.toInt()}°/${f.dipAngleDeg.toInt()}°/r:${f.reachRatio.toStringAsFixed(2)}/w:${f.wristRatio.toStringAsFixed(2)})').join(' ');
    return 'Frame #$frameSequence ($timestampMs ms) | '
           'Fingers: [$f, T:${thumb.state.name[0].toUpperCase()}(span:${thumb.spanRatio.toStringAsFixed(2)}/idx:${thumb.indexProximityRatio.toStringAsFixed(2)}/IP:${thumb.ipAngleDeg.toInt()}°)] | '
           'Scores: [Rock:${rockScore.toStringAsFixed(2)} Paper:${paperScore.toStringAsFixed(2)} Scissors:${scissorsScore.toStringAsFixed(2)}] | '
           'Raw:${rawGesture.name.toUpperCase()} -> Stable:${stabilizedGesture.name.toUpperCase()}';
  }

  GestureDiagnostics copyWith({
    GestureType? stabilizedGesture,
    int? timestampMs,
    int? frameSequence,
  }) {
    return GestureDiagnostics(
      fingers: fingers,
      thumb: thumb,
      rockScore: rockScore,
      paperScore: paperScore,
      scissorsScore: scissorsScore,
      rawGesture: rawGesture,
      stabilizedGesture: stabilizedGesture ?? this.stabilizedGesture,
      timestampMs: timestampMs ?? this.timestampMs,
      frameSequence: frameSequence ?? this.frameSequence,
    );
  }
}

// ── Gesture Result ────────────────────────────────────────────────────────────

/// Immutable result of one round of gesture classification + stabilization.
@immutable
class GestureResult {
  const GestureResult({
    required this.gesture,
    required this.fingerStates,
    required this.score,
    required this.isStable,
    this.diagnosticReason,
    this.diagnostics,
    this.timestampMs = 0,
    this.isUnsupported = false,
  });

  /// The recognized gesture type.
  final GestureType gesture;

  /// Per-finger extension states that led to this classification.
  final FingerStates fingerStates;

  /// Heuristic classification confidence in [0.0, 1.0].
  final double score;

  /// Whether the temporal stabilizer has confirmed this gesture across
  /// the rolling window (true = show in UI, false = still accumulating).
  final bool isStable;

  /// Optional text explaining why a particular classification was chosen.
  final String? diagnosticReason;

  /// Complete developer diagnostic measurements for each joint and score.
  final GestureDiagnostics? diagnostics;

  /// Frame timestamp in milliseconds (monotonic).
  final int timestampMs;

  /// Whether the user has been showing an unsupported gesture continuously for 5+ seconds.
  final bool isUnsupported;

  // ── Named constructors ────────────────────────────────────────────────────

  const GestureResult.initial()
      : gesture = GestureType.unknown,
        fingerStates = const FingerStates.unknown(),
        score = 0.0,
        isStable = false,
        diagnosticReason = null,
        diagnostics = null,
        timestampMs = 0,
        isUnsupported = false;

  const GestureResult.noHand()
      : gesture = GestureType.unknown,
        fingerStates = const FingerStates.unknown(),
        score = 0.0,
        isStable = true,
        diagnosticReason = 'NO_HAND',
        diagnostics = null,
        timestampMs = 0,
        isUnsupported = false;

  // ── Helpers ───────────────────────────────────────────────────────────────

  GestureResult copyWith({
    GestureType? gesture,
    FingerStates? fingerStates,
    double? score,
    bool? isStable,
    String? diagnosticReason,
    GestureDiagnostics? diagnostics,
    int? timestampMs,
    bool? isUnsupported,
  }) {
    return GestureResult(
      gesture: gesture ?? this.gesture,
      fingerStates: fingerStates ?? this.fingerStates,
      score: score ?? this.score,
      isStable: isStable ?? this.isStable,
      diagnosticReason: diagnosticReason ?? this.diagnosticReason,
      diagnostics: diagnostics ?? this.diagnostics,
      timestampMs: timestampMs ?? this.timestampMs,
      isUnsupported: isUnsupported ?? this.isUnsupported,
    );
  }

  @override
  String toString() =>
      'GestureResult(gesture: ${gesture.name}, score: ${score.toStringAsFixed(2)}, '
      'isStable: $isStable, reason: $diagnosticReason)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GestureResult &&
          runtimeType == other.runtimeType &&
          gesture == other.gesture &&
          fingerStates == other.fingerStates &&
          score == other.score &&
          isStable == other.isStable &&
          timestampMs == other.timestampMs &&
          isUnsupported == other.isUnsupported;

  @override
  int get hashCode =>
      Object.hash(gesture, fingerStates, score, isStable, timestampMs, isUnsupported);
}
