// test/features/game/domain/computer_gesture_generator_test.dart
//
// Phase 17 — Computer Gesture Generator Unit Tests

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/domain/computer_gesture_generator.dart';
import 'package:stone_paper/features/game/model/gesture_result.dart';

void main() {
  group('RandomComputerGestureGenerator', () {
    test('generates only playable gestures and never UNKNOWN', () {
      final generator = RandomComputerGestureGenerator();

      for (var i = 0; i < 300; i++) {
        final gesture = generator.generate();
        expect(gesture.isPlayable, isTrue);
        expect(gesture, isNot(GestureType.unknown));
        expect(
          gesture == GestureType.rock ||
              gesture == GestureType.paper ||
              gesture == GestureType.scissors,
          isTrue,
        );
      }
    });

    test('distributes across all three moves over 300 iterations', () {
      final generator = RandomComputerGestureGenerator();
      final counts = <GestureType, int>{
        GestureType.rock: 0,
        GestureType.paper: 0,
        GestureType.scissors: 0,
      };

      for (var i = 0; i < 300; i++) {
        final gesture = generator.generate();
        counts[gesture] = counts[gesture]! + 1;
      }

      // Over 300 runs each should have a non-trivial count (> 40)
      expect(counts[GestureType.rock]!, greaterThan(40));
      expect(counts[GestureType.paper]!, greaterThan(40));
      expect(counts[GestureType.scissors]!, greaterThan(40));
      expect(counts[GestureType.rock]! + counts[GestureType.paper]! + counts[GestureType.scissors]!, 300);
    });
  });

  group('DeterministicComputerGestureGenerator', () {
    test('cycles through given sequence predictably', () {
      final generator = DeterministicComputerGestureGenerator([
        GestureType.rock,
        GestureType.paper,
        GestureType.scissors,
      ]);

      expect(generator.generate(), GestureType.rock);
      expect(generator.generate(), GestureType.paper);
      expect(generator.generate(), GestureType.scissors);
      // Wraps around
      expect(generator.generate(), GestureType.rock);
      expect(generator.generate(), GestureType.paper);

      // Reset
      generator.reset();
      expect(generator.generate(), GestureType.rock);
    });

    test('rejects empty sequence', () {
      expect(
        () => DeterministicComputerGestureGenerator([]),
        throwsArgumentError,
      );
    });

    test('rejects sequence containing UNKNOWN', () {
      expect(
        () => DeterministicComputerGestureGenerator([
          GestureType.rock,
          GestureType.unknown,
        ]),
        throwsArgumentError,
      );
    });
  });
}

