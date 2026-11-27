// lib/services/mediapipe/gesture_stabilizer.dart
//
// Phase 16 — Gesture Stabilizer (Temporal Smoother & Debouncer)
//
// Wraps the raw per-frame output of [GestureClassifier] with a rolling-window
// majority vote to eliminate single-frame glitches and ensure stable gesture output.
//
// Key Responsibilities:
//   • Maintain a configurable rolling window of recent inference results.
//   • Require consistent classifications before declaring a gesture STABLE.
//   • Debounce: reject duplicate timestamps (dropped/repeated frames).
//   • Stale result rejection: reject out-of-order inferences where timestampMs < last.
//   • Clean reset: clear window when the hand disappears.

import '../../features/game/model/gesture_result.dart';

// ── Configuration ─────────────────────────────────────────────────────────────

/// Configurable settings for temporal smoothing and stabilization.
class GestureStabilizerConfig {
  const GestureStabilizerConfig({
    this.windowSize = 7,
    this.requiredMatches = 5,
  })  : assert(requiredMatches <= windowSize,
            'requiredMatches must be ≤ windowSize');

  /// Maximum number of recent frames kept in the rolling window.
  final int windowSize;

  /// Number of matching votes within [windowSize] frames required for stability.
  final int requiredMatches;

  static const GestureStabilizerConfig defaults = GestureStabilizerConfig();
}

// ── Stabilizer ────────────────────────────────────────────────────────────────

/// Stateful temporal smoother for gesture classification results.
class GestureStabilizer {
  GestureStabilizer({this.config = GestureStabilizerConfig.defaults});

  final GestureStabilizerConfig config;

  final List<GestureType> _window = [];
  int _lastTimestampMs = -1;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Ingests one fresh [GestureResult] from the classifier.
  ///
  /// Returns the result with [GestureResult.isStable] updated:
  ///   • `true`  — the majority gesture has achieved [requiredMatches] in the window.
  ///   • `false` — still accumulating or transitioning.
  ///
  /// Rejects duplicate timestamps (repeated frames) and stale timestamps (out-of-order).
  GestureResult feed(GestureResult raw) {
    // 1. Stale inference rejection (out-of-order frames)
    if (raw.timestampMs > 0 && _lastTimestampMs > 0 && raw.timestampMs < _lastTimestampMs) {
      return raw.copyWith(
        isStable: _isCurrentStable(),
        diagnosticReason: 'STALE_FRAME_REJECTED(${raw.timestampMs} < $_lastTimestampMs)',
      );
    }

    // 2. Duplicate frame debouncing (identical timestamp from dropped/repeated frame)
    if (raw.timestampMs > 0 && raw.timestampMs == _lastTimestampMs) {
      return raw.copyWith(
        isStable: _isCurrentStable(),
        diagnosticReason: 'DUPLICATE_FRAME_SKIPPED',
      );
    }

    _lastTimestampMs = raw.timestampMs;

    // 3. Update rolling window
    _window.add(raw.gesture);
    if (_window.length > config.windowSize) {
      _window.removeAt(0);
    }

    // If raw classification is UNKNOWN, immediately break stability and clear the window.
    // Do NOT allow a previous gesture (such as Paper or Rock) to be retained
    // when the user is showing an ambiguous or unsupported hand pose
    // (e.g. single finger extended pointing up or down, or three fingers).
    if (raw.gesture == GestureType.unknown) {
      _window.clear();
      final updatedDiag = raw.diagnostics?.copyWith(stabilizedGesture: GestureType.unknown);
      return raw.copyWith(
        gesture: GestureType.unknown,
        isStable: false,
        diagnostics: updatedDiag,
      );
    }

    // 4. Evaluate stability for recognized gestures
    final stable = _isCurrentStable();
    final majority = _majority();
    final stabilizedType = (stable && majority != GestureType.unknown) ? majority : GestureType.unknown;

    final updatedDiag = raw.diagnostics?.copyWith(stabilizedGesture: stabilizedType);

    // If stable, the recognized gesture is the majority vote
    if (stable && majority != GestureType.unknown) {
      return raw.copyWith(
        gesture: majority,
        isStable: true,
        diagnostics: updatedDiag,
      );
    }

    return raw.copyWith(
      isStable: stable,
      diagnostics: updatedDiag,
    );
  }

  /// Clears the rolling window and resets timestamp tracking.
  /// Must be invoked whenever the hand leaves the frame.
  void reset() {
    _window.clear();
    _lastTimestampMs = -1;
  }

  /// Returns true if the buffer currently has a stable majority.
  bool get isStable => _isCurrentStable();

  /// The gesture type that currently leads the rolling window vote.
  GestureType get currentMajority => _majority();

  /// The current number of items in the rolling buffer.
  int get windowCount => _window.length;

  // ── Private Helpers ────────────────────────────────────────────────────────

  bool _isCurrentStable() {
    if (_window.length < config.requiredMatches) return false;
    final majority = _majority();
    if (majority == GestureType.unknown) return false;
    final count = _window.where((g) => g == majority).length;
    return count >= config.requiredMatches;
  }

  GestureType _majority() {
    if (_window.isEmpty) return GestureType.unknown;

    final counts = <GestureType, int>{};
    for (final g in _window) {
      counts[g] = (counts[g] ?? 0) + 1;
    }

    GestureType best = GestureType.unknown;
    int bestCount = 0;
    for (final entry in counts.entries) {
      if (entry.value > bestCount) {
        bestCount = entry.value;
        best = entry.key;
      }
    }
    return best;
  }
}
