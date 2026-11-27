// lib/features/game/model/hand_detection_state.dart
//
// Phase 15 — Hand Detection State Model
//
// Immutable state representing the real-time hand detection status,
// extracted landmarks, handedness, and confidence score.

import 'package:flutter/foundation.dart';
import 'hand_landmark.dart';

/// The operational status of the hand detector.
enum HandDetectionStatus {
  /// Detector has not yet been initialized.
  initial,

  /// Model loading and runtime initialization in progress.
  initializing,

  /// Model initialized and ready to ingest camera frames.
  ready,

  /// Actively processing camera frames.
  detecting,

  /// Hand detected with valid 21 landmarks.
  handDetected,

  /// Frame processed, but no hand presence detected in the viewfinder.
  noHandDetected,

  /// An error occurred during initialization or inference.
  error,
}

/// Immutable state snapshot of hand landmark detection.
@immutable
class HandDetectionState {
  const HandDetectionState({
    required this.status,
    this.landmarks = const [],
    this.worldLandmarks = const [],
    this.handedness,
    this.confidence = 0.0,
    this.timestampMs = 0,
    this.errorMessage,
    this.statusNote,
  });

  /// Current lifecycle / detection status.
  final HandDetectionStatus status;

  /// The 21 normalized landmarks (x, y, z in [0.0, 1.0]).
  final List<HandLandmark> landmarks;

  /// 3D world landmarks in metric units relative to the hand root.
  final List<HandLandmark> worldLandmarks;

  /// Detected handedness ("Left" or "Right").
  final String? handedness;

  /// Detection / presence confidence score (range [0.0, 1.0]).
  final double confidence;

  /// Monotonic timestamp of the frame in milliseconds.
  final int timestampMs;

  /// Error message when [status] is [HandDetectionStatus.error].
  final String? errorMessage;

  /// Informational note (e.g. "FRAME_DROPPED_BUSY").
  final String? statusNote;

  // ── Named Constructors ──────────────────────────────────────────────────────

  const HandDetectionState.initial()
      : status = HandDetectionStatus.initial,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        timestampMs = 0,
        errorMessage = null,
        statusNote = null;

  const HandDetectionState.initializing()
      : status = HandDetectionStatus.initializing,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        timestampMs = 0,
        errorMessage = null,
        statusNote = null;

  const HandDetectionState.ready()
      : status = HandDetectionStatus.ready,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        timestampMs = 0,
        errorMessage = null,
        statusNote = null;

  const HandDetectionState.detecting()
      : status = HandDetectionStatus.detecting,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        timestampMs = 0,
        errorMessage = null,
        statusNote = null;

  const HandDetectionState.handDetected({
    required this.landmarks,
    this.worldLandmarks = const [],
    this.handedness,
    this.confidence = 0.0,
    this.timestampMs = 0,
  })  : status = HandDetectionStatus.handDetected,
        errorMessage = null,
        statusNote = null;

  const HandDetectionState.noHandDetected({
    this.timestampMs = 0,
    this.statusNote,
  })  : status = HandDetectionStatus.noHandDetected,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        errorMessage = null;

  const HandDetectionState.error(String message)
      : status = HandDetectionStatus.error,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        timestampMs = 0,
        errorMessage = message,
        statusNote = null;

  const HandDetectionState.timedOut({
    this.errorMessage =
        'No hand detected for 45 seconds. Returning to Home Screen.',
  })  : status = HandDetectionStatus.initial,
        landmarks = const [],
        worldLandmarks = const [],
        handedness = null,
        confidence = 0.0,
        timestampMs = 0,
        statusNote = 'TIMED_OUT_NO_HAND';

  // ── Convenience Getters ─────────────────────────────────────────────────────

  bool get isInitial => status == HandDetectionStatus.initial;
  bool get isInitializing => status == HandDetectionStatus.initializing;
  bool get isReady => status == HandDetectionStatus.ready;
  bool get isDetecting =>
      status == HandDetectionStatus.detecting ||
      status == HandDetectionStatus.handDetected ||
      status == HandDetectionStatus.noHandDetected;
  bool get hasHand =>
      status == HandDetectionStatus.handDetected && landmarks.isNotEmpty;
  bool get isNoHand => status == HandDetectionStatus.noHandDetected;
  bool get hasError => status == HandDetectionStatus.error;
  bool get isTimedOut => statusNote == 'TIMED_OUT_NO_HAND';

  @override
  String toString() =>
      'HandDetectionState(status: ${status.name}, hasHand: $hasHand, '
      'landmarks: ${landmarks.length}, handedness: $handedness, '
      'confidence: ${confidence.toStringAsFixed(2)})';
}
