// test/services/storage/local_storage_service_test.dart
//
// Tests for LocalStorageService state, defensive validation, and persistence.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stone_paper/features/game/model/round_result.dart';
import 'package:stone_paper/features/home/model/user_stats.dart';
import 'package:stone_paper/services/storage/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalStorageService tests', () {
    test('initializes and loads stats from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        'user_stats_played': 10,
        'user_stats_wins': 7,
        'user_stats_losses': 3,
        'user_stats_draws': 0,
        'user_stats_current_streak': 3,
        'user_stats_highest_streak': 5,
      });

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      final stats = await service.init(forceReload: true);

      expect(stats.played, 10);
      expect(stats.wins, 7);
      expect(stats.losses, 3);
      expect(stats.draws, 0);
      expect(stats.winPercentage, 70);
      expect(stats.currentStreak, 3);
      expect(stats.highestStreak, 5);
    });

    test('defaults to zero stats when keys are missing or uninitialized', () async {
      SharedPreferences.setMockInitialValues({});

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      final stats = await service.init(forceReload: true);

      expect(stats, equals(UserStats.zero));
      expect(stats.played, 0);
      expect(stats.wins, 0);
      expect(stats.losses, 0);
      expect(stats.draws, 0);
      expect(stats.currentStreak, 0);
      expect(stats.highestStreak, 0);
    });

    test('defensively clamps negative values to zero without crashing', () async {
      SharedPreferences.setMockInitialValues({
        'user_stats_played': -5,
        'user_stats_wins': -2,
        'user_stats_losses': -1,
        'user_stats_draws': -2,
        'user_stats_current_streak': -3,
        'user_stats_highest_streak': -10,
      });

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      final stats = await service.init(forceReload: true);

      expect(stats.played, 0);
      expect(stats.wins, 0);
      expect(stats.losses, 0);
      expect(stats.draws, 0);
      expect(stats.currentStreak, 0);
      expect(stats.highestStreak, 0);
    });

    test('reconciles played count when stored played is less than sum of outcomes', () async {
      // 5 wins + 3 losses + 2 draws = 10, but stored played is only 4
      SharedPreferences.setMockInitialValues({
        'user_stats_played': 4,
        'user_stats_wins': 5,
        'user_stats_losses': 3,
        'user_stats_draws': 2,
        'user_stats_current_streak': 1,
        'user_stats_highest_streak': 3,
      });

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      final stats = await service.init(forceReload: true);

      expect(stats.played, 10); // Auto-reconciled to 5 + 3 + 2 = 10
      expect(stats.wins, 5);
      expect(stats.losses, 3);
      expect(stats.draws, 2);
    });

    test('defensively parses string-encoded numbers and handles type anomalies', () async {
      SharedPreferences.setMockInitialValues({
        'user_stats_played': '8',
        'user_stats_wins': '5',
        'user_stats_losses': '3',
        'user_stats_draws': 0,
        'user_stats_current_streak': 2,
        'user_stats_highest_streak': 4,
      });

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      final stats = await service.init(forceReload: true);

      expect(stats.played, 8);
      expect(stats.wins, 5);
      expect(stats.losses, 3);
      expect(stats.draws, 0);
    });

    test('guarantees highestStreak is at least currentStreak', () async {
      SharedPreferences.setMockInitialValues({
        'user_stats_played': 5,
        'user_stats_wins': 5,
        'user_stats_losses': 0,
        'user_stats_draws': 0,
        'user_stats_current_streak': 5,
        'user_stats_highest_streak': 2, // Inconsistent: smaller than current
      });

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      final stats = await service.init(forceReload: true);

      expect(stats.currentStreak, 5);
      expect(stats.highestStreak, 5); // Corrected to currentStreak
    });

    test('recordRound updates in-memory notifier and persists', () async {
      final service = LocalStorageService.instance;
      service.resetForTesting(UserStats.zero);

      await service.recordRound(RoundOutcome.win);
      expect(service.currentStats.played, 1);
      expect(service.currentStats.wins, 1);
      expect(service.currentStats.losses, 0);

      await service.recordRound(RoundOutcome.lose);
      expect(service.currentStats.played, 2);
      expect(service.currentStats.wins, 1);
      expect(service.currentStats.losses, 1);
      expect(service.currentStats.winPercentage, 50);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('user_stats_played'), 2);
      expect(prefs.getInt('user_stats_wins'), 1);
      expect(prefs.getInt('user_stats_losses'), 1);
      expect(prefs.getInt('user_stats_current_streak'), 0);
      expect(prefs.getInt('user_stats_highest_streak'), 1);
    });

    test('resetStats clears both notifier and SharedPreferences', () async {
      final service = LocalStorageService.instance;
      service.resetForTesting(const UserStats(played: 15, wins: 10, losses: 5));

      await service.resetStats();
      expect(service.currentStats, UserStats.zero);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('user_stats_played'), isNull);
      expect(prefs.getInt('user_stats_wins'), isNull);
      expect(prefs.getInt('user_stats_losses'), isNull);
      expect(prefs.getInt('user_stats_draws'), isNull);
      expect(prefs.getInt('user_stats_current_streak'), isNull);
      expect(prefs.getInt('user_stats_highest_streak'), isNull);
    });

    test('forceReload re-reads preferences even when previously initialized', () async {
      SharedPreferences.setMockInitialValues({
        'user_stats_played': 1,
        'user_stats_wins': 1,
        'user_stats_losses': 0,
        'user_stats_draws': 0,
      });

      final service = LocalStorageService.instance;
      service.resetForTesting(null, false);
      await service.init();
      expect(service.currentStats.played, 1);

      // Mutate underlying SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_stats_played', 20);
      await prefs.setInt('user_stats_wins', 15);
      await prefs.setInt('user_stats_losses', 5);

      // Without forceReload, returns cached
      await service.init(forceReload: false);
      expect(service.currentStats.played, 1);

      // With forceReload, refreshes
      await service.init(forceReload: true);
      expect(service.currentStats.played, 20);
      expect(service.currentStats.wins, 15);
    });
  });
}
