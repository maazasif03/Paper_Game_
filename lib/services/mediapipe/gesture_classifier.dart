// lib/services/mediapipe/gesture_classifier.dart
//
// Phase 16 — Custom Rock, Paper, Scissors Gesture Classifier
//
// Classifies Rock / Paper / Scissors / Unknown from the 21 MediaPipe hand
// landmarks returned by HandLandmarkerService.
//
// Root Cause Fixes Applied:
//   1. Paper Disqualification: PAPER now strictly requires all 4 long fingers
//      (Index, Middle, Ring, Pinky) to be EXTENDED. If any finger is folded or
//      uncertain, Paper is immediately disqualified (score = 0.0). This prevents
//      Scissors (which has folded ring/pinky) from ever triggering Paper.
//   2. Dual Extension Metrics: Combines 3D joint angles (PIP, DIP) with the
//      anatomical radial metric (dist(Wrist, Tip) vs dist(Wrist, PIP)) and the
//      proximal reach ratio (dist(MCP, Tip) / dist(MCP, PIP)).
//   3. Natural Fist Support: Removed punishing thumbBonus penalty from Rock.
//      Natural fist thumb positions (resting across curled fingers) are fully
//      accepted.
//   4. Tie-Break Safety: Ambiguous or equal-scoring gestures return UNKNOWN
//      rather than defaulting to Paper.
//   5. Complete Diagnostics: Every frame generates a full [GestureDiagnostics]
//      snapshot with joint angles, reach ratios, thumb metrics, and scores.

import 'dart:math' as math;
import '../../features/game/model/hand_landmark.dart';
import '../../features/game/model/gesture_result.dart';

// ── Configuration ─────────────────────────────────────────────────────────────

/// Configurable geometric thresholds for gesture classification.
class GestureClassifierConfig {
  const GestureClassifierConfig({
    this.extendedAngleDeg = 140.0,
    this.foldedAngleDeg = 120.0,
    this.extendedReachRatio = 1.30,
    this.foldedReachRatio = 1.18,
    this.extendedWristRatio = 1.05,
    this.foldedWristRatio = 1.02,
    this.thumbExtendedRatio = 0.55,
    this.minScoreThreshold = 0.70,
    this.curlRatioFolded = 0.62,
    this.curlRatioExtended = 0.85,
    this.palmReachFolded = 0.42,
    this.palmReachExtended = 0.60,
  });

  /// Joint angle (in degrees) above which a finger joint is considered extended.
  final double extendedAngleDeg;

  /// Joint angle (in degrees) below which a finger joint is considered folded.
  final double foldedAngleDeg;

  /// Ratio of dist(MCP, TIP) to dist(MCP, PIP) above which a finger is extended.
  final double extendedReachRatio;

  /// Ratio of dist(MCP, TIP) to dist(MCP, PIP) below which a finger is folded.
  final double foldedReachRatio;

  /// Ratio of dist(Wrist, TIP) to dist(Wrist, PIP) for extended finger.
  final double extendedWristRatio;

  /// Ratio of dist(Wrist, TIP) to dist(Wrist, PIP) below which a finger is folded.
  final double foldedWristRatio;

  /// Thumb span ratio relative to palm reference length for extended thumb.
  final double thumbExtendedRatio;

  /// Minimum score [0.0, 1.0] required to declare a gesture; below this is UNKNOWN.
  final double minScoreThreshold;

  /// Invariant 3D curl ratio (Chord / Arc) below which a finger is folded.
  final double curlRatioFolded;

  /// Invariant 3D curl ratio (Chord / Arc) above which a finger is extended.
  final double curlRatioExtended;

  /// Palm-relative reach ratio below which a finger is folded.
  final double palmReachFolded;

  /// Palm-relative reach ratio above which a finger is extended.
  final double palmReachExtended;

  static const GestureClassifierConfig defaults = GestureClassifierConfig();
}

// ── Classifier ────────────────────────────────────────────────────────────────

/// Stateless, deterministic gesture classifier for 21-landmark hand topologies.
class GestureClassifier {
  const GestureClassifier({this.config = GestureClassifierConfig.defaults});

  final GestureClassifierConfig config;

  static int _frameCounter = 0;

  /// Resets the internal frame counter (useful in testing).
  static void resetFrameCounter() {
    _frameCounter = 0;
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Classifies the gesture from 21 landmarks.
  ///
  /// Returns [GestureType.unknown] if landmarks list has fewer than 21 items
  /// or contains invalid coordinates.
  GestureResult classify({
    required List<HandLandmark> landmarks,
    List<HandLandmark>? worldLandmarks,
    String? handedness,
    int timestampMs = 0,
  }) {
    // Guard: Validate landmark count
    if (landmarks.length < 21) {
      return GestureResult(
        gesture: GestureType.unknown,
        fingerStates: const FingerStates.unknown(),
        score: 0.0,
        isStable: false,
        diagnosticReason: 'INSUFFICIENT_LANDMARKS(${landmarks.length}/21)',
        timestampMs: timestampMs,
      );
    }

    // Prefer normalized landmarks as primary because they represent the exact
    // projected camera frame visible to the user and are always calibrated.
    final lm = landmarks;

    // Guard: Validate coordinates (no NaN or Infinity)
    for (int i = 0; i < 21; i++) {
      final p = lm[i];
      if (p.x.isNaN || p.y.isNaN || p.z.isNaN ||
          p.x.isInfinite || p.y.isInfinite || p.z.isInfinite) {
        return GestureResult(
          gesture: GestureType.unknown,
          fingerStates: const FingerStates.unknown(),
          score: 0.0,
          isStable: false,
          diagnosticReason: 'INVALID_LANDMARK_COORDINATES_AT_$i',
          timestampMs: timestampMs,
        );
      }
    }

    // Check hand scale: palm reference distance
    final wrist = lm[HandLandmarkIndices.wrist];
    final middleMcp = lm[HandLandmarkIndices.middleMcp];
    final indexMcp = lm[HandLandmarkIndices.indexMcp];
    final pinkyMcp = lm[HandLandmarkIndices.pinkyMcp];
    final palmSpan = math.max(_dist3(wrist, middleMcp), _dist3(indexMcp, pinkyMcp));
    if (palmSpan < 1e-4) {
      return GestureResult(
        gesture: GestureType.unknown,
        fingerStates: const FingerStates.unknown(),
        score: 0.0,
        isStable: false,
        diagnosticReason: 'DEGENERATE_HAND_SCALE',
        timestampMs: timestampMs,
      );
    }

    // ── Analyze individual fingers with detailed metrics ─────────────────────
    final indexDiag  = _analyzeFinger('Index',  lm, wrist, palmSpan, 5, 6, 7, 8);
    final middleDiag = _analyzeFinger('Middle', lm, wrist, palmSpan, 9, 10, 11, 12);
    final ringDiag   = _analyzeFinger('Ring',   lm, wrist, palmSpan, 13, 14, 15, 16);
    final pinkyDiag  = _analyzeFinger('Pinky',  lm, wrist, palmSpan, 17, 18, 19, 20);
    final thumbDiag  = _analyzeThumb(lm, wrist, palmSpan);

    final fingerStates = FingerStates(
      thumb:  thumbDiag.state,
      index:  indexDiag.state,
      middle: middleDiag.state,
      ring:   ringDiag.state,
      pinky:  pinkyDiag.state,
    );

    final fingers = [indexDiag, middleDiag, ringDiag, pinkyDiag];

    // ── Score gestures ───────────────────────────────────────────────────────
    final rockScore     = _scoreRock(fingerStates, thumbDiag, fingers);
    final paperScore    = _scorePaper(fingerStates);
    final scissorsScore = _scoreScissors(fingerStates);

    final bestScore = math.max(rockScore, math.max(paperScore, scissorsScore));

    GestureType rawGesture = GestureType.unknown;
    String reason;

    if (bestScore < config.minScoreThreshold) {
      reason = 'SCORE_BELOW_THRESHOLD(${bestScore.toStringAsFixed(2)} < ${config.minScoreThreshold})';
    } else {
      // Disallow ambiguous ties
      final matchCount = (rockScore >= config.minScoreThreshold ? 1 : 0) +
                         (paperScore >= config.minScoreThreshold ? 1 : 0) +
                         (scissorsScore >= config.minScoreThreshold ? 1 : 0);

      if (matchCount > 1 && (rockScore == paperScore || paperScore == scissorsScore || rockScore == scissorsScore)) {
        reason = 'AMBIGUOUS_TIE(R:${rockScore.toStringAsFixed(2)}, P:${paperScore.toStringAsFixed(2)}, S:${scissorsScore.toStringAsFixed(2)})';
      } else if (rockScore > paperScore && rockScore > scissorsScore) {
        rawGesture = GestureType.rock;
        reason = 'ROCK(score=${rockScore.toStringAsFixed(2)})';
      } else if (scissorsScore > paperScore && scissorsScore > rockScore) {
        rawGesture = GestureType.scissors;
        reason = 'SCISSORS(score=${scissorsScore.toStringAsFixed(2)})';
      } else if (paperScore > rockScore && paperScore > scissorsScore) {
        rawGesture = GestureType.paper;
        reason = 'PAPER(score=${paperScore.toStringAsFixed(2)})';
      } else {
        reason = 'UNKNOWN_GESTURE';
      }
    }

    final frameSeq = ++_frameCounter;

    final diagnostics = GestureDiagnostics(
      fingers: [indexDiag, middleDiag, ringDiag, pinkyDiag],
      thumb: thumbDiag,
      rockScore: rockScore,
      paperScore: paperScore,
      scissorsScore: scissorsScore,
      rawGesture: rawGesture,
      timestampMs: timestampMs,
      frameSequence: frameSeq,
    );

    return GestureResult(
      gesture: rawGesture,
      fingerStates: fingerStates,
      score: bestScore,
      isStable: false,
      diagnosticReason: reason,
      diagnostics: diagnostics,
      timestampMs: timestampMs,
    );
  }

  // ── Finger Extension Analysis ──────────────────────────────────────────────

  /// Analyzes a long finger (Index, Middle, Ring, Pinky) using:
  ///   1. PIP angle and DIP angle (3D joint angles).
  ///   2. Invariant 3D Chord-to-Arc curl ratio (dist(MCP, TIP) / arc length).
  ///   3. Palm-relative reach ratio (dist(MCP, TIP) / palmSpan).
  ///   4. Radial distance from Wrist to TIP vs Wrist to PIP.
  ///   5. Reach ratio from MCP to TIP vs MCP to PIP.
  FingerDiagnostic _analyzeFinger(
    String name,
    List<HandLandmark> lm,
    HandLandmark wrist,
    double palmSpan,
    int mcpIdx,
    int pipIdx,
    int dipIdx,
    int tipIdx,
  ) {
    final mcp = lm[mcpIdx];
    final pip = lm[pipIdx];
    final dip = lm[dipIdx];
    final tip = lm[tipIdx];

    final pipAngle = _angleDeg(mcp, pip, dip);
    final dipAngle = _angleDeg(pip, dip, tip);

    final mcpPipDist = _dist3(mcp, pip);
    final pipDipDist = _dist3(pip, dip);
    final dipTipDist = _dist3(dip, tip);
    final mcpTipDist = _dist3(mcp, tip);
    final wristPipDist = _dist3(wrist, pip);
    final wristTipDist = _dist3(wrist, tip);

    final reachRatio = (mcpPipDist > 1e-6) ? (mcpTipDist / mcpPipDist) : 1.0;
    final wristRatio = (wristPipDist > 1e-6) ? (wristTipDist / wristPipDist) : 1.0;

    // ── 3D Invariant Chord-to-Arc Curl Ratio ──
    // Compares distance from MCP straight to TIP (chord) against the sum of the
    // individual bone segments (arc length).
    // Straight finger: chord ~ arc length -> curlRatio >= 0.85
    // Curled finger (fist): chord << arc length -> curlRatio <= 0.62
    // Completely immune to 3D rotation, tilt, and foreshortening along the camera axis.
    final arcLength = mcpPipDist + pipDipDist + dipTipDist;
    final curlRatio = (arcLength > 1e-6) ? (mcpTipDist / arcLength) : 1.0;

    // ── Palm-Relative Reach Ratio ──
    // Normalizes fingertip reach relative to the palm dimension.
    final palmReachRatio = (palmSpan > 1e-6) ? (mcpTipDist / palmSpan) : 1.0;

    // ── Classification Logic ──
    // EXTENDED:
    // 1. Tip extends significantly beyond PIP from the wrist origin (wristRatio >= 1.05)
    //    with reach ratio high (tip far from MCP knuckle: reachRatio >= 1.30)
    //    and PIP joint open (pipAngle >= 140°)
    // 2. OR fully straight finger extending in any direction (including downward):
    //    high reach ratio (>= 2.0) with both PIP and DIP joints open (>= 140°)
    // 3. OR invariant curl ratio is high (>= curlRatioExtended, 0.85) AND open joints (pipAngle >= 135°).
    final isExtended = (wristRatio >= config.extendedWristRatio &&
                        reachRatio >= config.extendedReachRatio &&
                        pipAngle >= config.extendedAngleDeg) ||
                       (reachRatio >= 2.0 &&
                        pipAngle >= config.extendedAngleDeg &&
                        dipAngle >= config.extendedAngleDeg) ||
                       (curlRatio >= config.curlRatioExtended &&
                        pipAngle >= 135.0 &&
                        palmReachRatio >= config.palmReachExtended);

    // FOLDED:
    // 1. Invariant 3D curl ratio is low (<= curlRatioFolded, 0.62).
    // 2. OR palm-relative reach is small (<= palmReachFolded, 0.42) with curlRatio <= 0.72.
    // 3. OR Tip is closer to wrist than PIP (curled toward palm: wristRatio < 1.02) and reach compressed.
    // 4. OR PIP/DIP joint angle is bent sharply (<= 120°).
    final isFolded = curlRatio <= config.curlRatioFolded ||
                     (palmReachRatio <= config.palmReachFolded && curlRatio <= 0.72) ||
                     (wristRatio <= config.foldedWristRatio && reachRatio <= config.foldedReachRatio) ||
                     (pipAngle <= config.foldedAngleDeg && wristRatio <= 1.05) ||
                     (dipAngle <= config.foldedAngleDeg && reachRatio <= 1.25);

    FingerState state;
    if (isExtended && !isFolded) {
      state = FingerState.extended;
    } else if (isFolded && !isExtended) {
      state = FingerState.folded;
    } else {
      state = FingerState.uncertain;
    }

    return FingerDiagnostic(
      name: name,
      pipAngleDeg: pipAngle,
      dipAngleDeg: dipAngle,
      reachRatio: reachRatio,
      wristRatio: wristRatio,
      curlRatio: curlRatio,
      palmReachRatio: palmReachRatio,
      state: state,
    );
  }

  /// Analyzes the thumb.
  ThumbDiagnostic _analyzeThumb(
    List<HandLandmark> lm,
    HandLandmark wrist,
    double palmSpan,
  ) {
    final thumbMcp  = lm[HandLandmarkIndices.thumbMcp];
    final thumbIp   = lm[HandLandmarkIndices.thumbIp];
    final thumbTip  = lm[HandLandmarkIndices.thumbTip];
    final indexMcp  = lm[HandLandmarkIndices.indexMcp];
    final middleMcp = lm[HandLandmarkIndices.middleMcp];

    final thumbSpan   = _dist3(thumbMcp, thumbTip);
    final tipToIndex  = _dist3(thumbTip, indexMcp);
    final tipToMiddle = _dist3(thumbTip, middleMcp);

    final spanRatio   = (palmSpan > 1e-6) ? (thumbSpan / palmSpan) : 0.0;
    final indexRatio  = (palmSpan > 1e-6) ? (tipToIndex / palmSpan) : 0.0;
    final middleRatio = (palmSpan > 1e-6) ? (tipToMiddle / palmSpan) : 0.0;
    final ipAngle     = _angleDeg(thumbMcp, thumbIp, thumbTip);

    // Extended away: thumb sticking outward into free space (Thumbs Up, Thumbs Down, Hitchhiker)
    final isExtendedAway = spanRatio >= 0.50 &&
                           indexRatio >= 0.45 &&
                           middleRatio >= 0.48 &&
                           ipAngle >= 135.0;

    // Extended thumb: tip extends far out from palm and index MCP with open IP angle
    final isExtended = spanRatio >= config.thumbExtendedRatio &&
                       indexRatio >= 0.30 &&
                       ipAngle >= 145.0;

    // Folded thumb: tucked near index MCP, resting across curled fingers, or folded against palm
    final isFolded = indexRatio < 0.28 ||
                     spanRatio < 0.38 ||
                     ipAngle < 120.0 ||
                     (!isExtendedAway && indexRatio < 0.40);

    FingerState state;
    if (isExtended) {
      state = FingerState.extended;
    } else if (isFolded) {
      state = FingerState.folded;
    } else {
      state = FingerState.uncertain;
    }

    return ThumbDiagnostic(
      spanRatio: spanRatio,
      indexProximityRatio: indexRatio,
      ipAngleDeg: ipAngle,
      state: state,
      isExtendedAway: isExtendedAway,
    );
  }

  // ── Gesture Scoring Functions with Strict Disqualification ─────────────────

  /// ROCK:
  /// All four main fingers (Index, Middle, Ring, Pinky) must be FOLDED.
  /// Robust to rotated fists and punch (camera-facing) orientations.
  /// Strict disqualifications:
  ///   - Any main finger extended -> score = 0.0.
  ///   - Thumb extended away (thumbs up / thumbs down / hitchhiker) -> score = 0.0.
  /// Natural fists with thumb resting across curled fingers or tucked beside knuckles are accepted.
  double _scoreRock(
    FingerStates s,
    ThumbDiagnostic thumbDiag,
    List<FingerDiagnostic> fingers,
  ) {
    // 1. Strict disqualification: If ANY long finger is extended, rock is immediately 0.0
    if (s.index == FingerState.extended ||
        s.middle == FingerState.extended ||
        s.ring == FingerState.extended ||
        s.pinky == FingerState.extended) {
      return 0.0;
    }

    // 2. Strict disqualification: Thumb sticking outward into free space (Thumbs Up/Down) is NOT rock
    if (thumbDiag.isExtendedAway || s.thumb == FingerState.extended) {
      return 0.0;
    }

    // 3. Count folded fingers among the 4 long fingers
    int foldedCount = 0;
    int uncertainCount = 0;
    for (final f in fingers) {
      if (f.state == FingerState.folded) {
        foldedCount++;
      } else if (f.state == FingerState.uncertain) {
        uncertainCount++;
      }
    }

    // Standard fist: all 4 long fingers are clearly folded
    if (foldedCount == 4) {
      return 1.0;
    }

    // Rotated fist / punch orientation robustness:
    // In punch orientation or steep hand rotation (e.g. dorsal view), 3 fingers are clearly folded,
    // and 1 finger (e.g. pinky or ring) is uncertain due to occlusion/perspective, but its
    // curl ratio is <= 0.70 and reach ratio is <= 1.45 (definitely not extended).
    if (foldedCount >= 3 && uncertainCount == 1) {
      final uncertainFinger = fingers.firstWhere((f) => f.state == FingerState.uncertain);
      if (uncertainFinger.reachRatio <= 1.45 &&
          uncertainFinger.pipAngleDeg <= 135.0 &&
          uncertainFinger.curlRatio <= 0.70) {
        return 0.90; // Exceeds minScoreThreshold (0.70)
      }
    }

    return 0.0;
  }

  /// PAPER:
  /// ALL FOUR main fingers (Index, Middle, Ring, Pinky) MUST BE EXTENDED.
  /// If ANY finger is FOLDED or UNCERTAIN, Paper is disqualified (0.0).
  /// This strictly guarantees that Scissors or ambiguous 1/2/3-finger gestures
  /// can NEVER trigger Paper.
  double _scorePaper(FingerStates s) {
    if (s.index != FingerState.extended ||
        s.middle != FingerState.extended ||
        s.ring != FingerState.extended ||
        s.pinky != FingerState.extended) {
      return 0.0; // Strictly disqualified if even one finger is not extended
    }

    // All four long fingers are extended
    // Thumb: bonus if extended, but slight uncertainty allowed
    final thumbBonus = (s.thumb == FingerState.extended) ? 1.0 : 0.90;
    return 1.0 * thumbBonus;
  }

  /// SCISSORS:
  /// Index AND Middle must be EXTENDED.
  /// Ring AND Pinky must be FOLDED.
  /// Reject if any required finger state is uncertain or contradictory.
  double _scoreScissors(FingerStates s) {
    // Index and middle must be extended, ring and pinky must be folded
    if (s.index != FingerState.extended ||
        s.middle != FingerState.extended ||
        s.ring != FingerState.folded ||
        s.pinky != FingerState.folded) {
      return 0.0;
    }

    return 1.0;
  }

  // ── Geometry Helpers ───────────────────────────────────────────────────────

  /// 3D joint angle in degrees at vertex [b] between lines [b]→[a] and [b]→[c].
  double _angleDeg(HandLandmark a, HandLandmark b, HandLandmark c) {
    final v1x = a.x - b.x; final v1y = a.y - b.y; final v1z = a.z - b.z;
    final v2x = c.x - b.x; final v2y = c.y - b.y; final v2z = c.z - b.z;

    final dot  = v1x * v2x + v1y * v2y + v1z * v2z;
    final mag1 = math.sqrt(v1x * v1x + v1y * v1y + v1z * v1z);
    final mag2 = math.sqrt(v2x * v2x + v2y * v2y + v2z * v2z);

    if (mag1 < 1e-9 || mag2 < 1e-9) return 180.0;
    final cosTheta = (dot / (mag1 * mag2)).clamp(-1.0, 1.0);
    return math.acos(cosTheta) * (180.0 / math.pi);
  }

  /// 3D Euclidean distance between two points.
  double _dist3(HandLandmark a, HandLandmark b) {
    final dx = a.x - b.x; final dy = a.y - b.y; final dz = a.z - b.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }
}
