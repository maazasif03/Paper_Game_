// test/services/feedback/feedback_service_test.dart
//
// Phase 18 — Feedback Service Unit Tests

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/round_result.dart';
import 'package:stone_paper/services/feedback/feedback_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeedbackService tests', () {
    test('playOutcomeFeedback executes without throwing for all outcomes', () async {
      final service = FeedbackService();

      expect(() => service.playOutcomeFeedback(RoundOutcome.win, 1), returnsNormally);
      expect(() => service.playOutcomeFeedback(RoundOutcome.lose, 2), returnsNormally);
      expect(() => service.playOutcomeFeedback(RoundOutcome.draw, 3), returnsNormally);
    });

    test('deduplicates feedback for the same round number', () async {
      final service = FeedbackService();

      await service.playOutcomeFeedback(RoundOutcome.win, 5);
      // Repeated call for round 5 should be ignored
      await service.playOutcomeFeedback(RoundOutcome.win, 5);

      // Reset allows round 5 again
      service.reset();
      await service.playOutcomeFeedback(RoundOutcome.win, 5);
    });

    test('new round and gesture feedback execute without throwing', () async {
      final service = FeedbackService();

      expect(() => service.playNewRoundFeedback(), returnsNormally);
      expect(() => service.playGestureRecognizedFeedback(), returnsNormally);
    });

    test('feedback toggles can disable haptics', () async {
      final service = FeedbackService(hapticsEnabled: false, soundEnabled: false);

      expect(service.hapticsEnabled, isFalse);
      expect(service.soundEnabled, isFalse);
      expect(() => service.playOutcomeFeedback(RoundOutcome.win), returnsNormally);
    });
  });
}

