// lib/features/game/domain/computer_gesture_generator.dart
//
// Phase 17 — Computer Gesture Generation
//
// Generates valid computer moves (Rock, Paper, Scissors) with equal probability.

import 'dart:math' as math;
import '../model/gesture_result.dart';

/// Contract for computer gesture generation.
abstract class ComputerGestureGenerator {
  const ComputerGestureGenerator();

  /// Generates a valid computer move (never [GestureType.unknown]).
  GestureType generate();
}

/// Production implementation using [math.Random] to select among
/// Rock, Paper, and Scissors with equal probability (1/3 each).
class RandomComputerGestureGenerator implements ComputerGestureGenerator {
  RandomComputerGestureGenerator([math.Random? random])
      : _random = random ?? math.Random();

  final math.Random _random;

  static const List<GestureType> _validGestures = [
    GestureType.rock,
    GestureType.paper,
    GestureType.scissors,
  ];

  @override
  GestureType generate() {
    final index = _random.nextInt(_validGestures.length);
    return _validGestures[index];
  }
}

/// Deterministic generator for unit testing with a predetermined sequence.
class DeterministicComputerGestureGenerator implements ComputerGestureGenerator {
  DeterministicComputerGestureGenerator(this.sequence) {
    if (sequence.isEmpty) {
      throw ArgumentError('Sequence cannot be empty');
    }
    for (final g in sequence) {
      if (!g.isPlayable || g == GestureType.unknown) {
        throw ArgumentError(
            'Deterministic sequence must contain only playable gestures (got $g)');
      }
    }
  }

  final List<GestureType> sequence;
  int _currentIndex = 0;

  @override
  GestureType generate() {
    final gesture = sequence[_currentIndex % sequence.length];
    _currentIndex++;
    return gesture;
  }

  /// Resets sequence pointer back to 0.
  void reset() {
    _currentIndex = 0;
  }
}

