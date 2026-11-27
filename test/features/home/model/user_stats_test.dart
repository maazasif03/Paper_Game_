// test/features/home/model/user_stats_test.dart
//
// Tests for UserStats domain model and win percentage calculations.

import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/features/game/model/round_result.dart';
import 'package:stone_paper/features/home/model/user_stats.dart';

void main() {
  group('UserStats model tests', () {
    test('initial zero stats have 0 for all fields and 0% win rate', () {
      const stats = UserStats.zero;
      expect(stats.played, 0);
      expect(stats.wins, 0);
      expect(stats.losses, 0);
      expect(stats.draws, 0);
      expect(stats.winPercentage, 0);
    });

    test('recordOutcome with WIN increments played and wins', () {
      var stats = UserStats.zero;
      stats = stats.recordOutcome(RoundOutcome.win);

      expect(stats.played, 1);
      expect(stats.wins, 1);
      expect(stats.losses, 0);
      expect(stats.draws, 0);
      expect(stats.winPercentage, 100);
    });

    test('recordOutcome with LOSE increments played and losses', () {
      var stats = const UserStats(played: 1, wins: 1);
      stats = stats.recordOutcome(RoundOutcome.lose);

      expect(stats.played, 2);
      expect(stats.wins, 1);
      expect(stats.losses, 1);
      expect(stats.winPercentage, 50);
    });

    test('recordOutcome with DRAW increments played and draws', () {
      var stats = const UserStats(played: 2, wins: 1, losses: 1);
      stats = stats.recordOutcome(RoundOutcome.draw);

      expect(stats.played, 3);
      expect(stats.wins, 1);
      expect(stats.losses, 1);
      expect(stats.draws, 1);
      expect(stats.winPercentage, 33);
    });

    test('calculates correct win percentage rounding', () {
      // 8 wins out of 12 played = 66.666% -> rounds to 67%
      const stats = UserStats(played: 12, wins: 8, losses: 4);
      expect(stats.winPercentage, 67);

      // 1 win out of 3 played = 33.333% -> rounds to 33%
      const stats2 = UserStats(played: 3, wins: 1, losses: 2);
      expect(stats2.winPercentage, 33);
    });

    test('equality and toString', () {
      const s1 = UserStats(played: 5, wins: 3, losses: 2);
      const s2 = UserStats(played: 5, wins: 3, losses: 2);
      expect(s1, equals(s2));
      expect(s1.hashCode, equals(s2.hashCode));
      expect(s1.toString(), contains('Played: 5, Wins: 3, Losses: 2'));
    });

    test('streaks accumulate on win and reset on loss', () {
      var stats = UserStats.zero;
      expect(stats.currentStreak, 0);
      expect(stats.highestStreak, 0);

      // Win 1
      stats = stats.recordOutcome(RoundOutcome.win);
      expect(stats.currentStreak, 1);
      expect(stats.highestStreak, 1);

      // Win 2
      stats = stats.recordOutcome(RoundOutcome.win);
      expect(stats.currentStreak, 2);
      expect(stats.highestStreak, 2);

      // Draw does not break streak
      stats = stats.recordOutcome(RoundOutcome.draw);
      expect(stats.currentStreak, 2);
      expect(stats.highestStreak, 2);

      // Loss resets current streak, keeps highest
      stats = stats.recordOutcome(RoundOutcome.lose);
      expect(stats.currentStreak, 0);
      expect(stats.highestStreak, 2);

      // Win again starts streak at 1
      stats = stats.recordOutcome(RoundOutcome.win);
      expect(stats.currentStreak, 1);
      expect(stats.highestStreak, 2);
    });
  });
}

