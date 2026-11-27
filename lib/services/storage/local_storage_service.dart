// lib/services/storage/local_storage_service.dart
//
// Manages persistent local storage for user gameplay statistics and win streaks.

import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/home/model/user_stats.dart';
import '../../features/game/model/round_result.dart';

/// Service managing persistent local storage for user gameplay statistics.
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  static const String _keyPlayed = 'user_stats_played';
  static const String _keyWins = 'user_stats_wins';
  static const String _keyLosses = 'user_stats_losses';
  static const String _keyDraws = 'user_stats_draws';
  static const String _keyCurrentStreak = 'user_stats_current_streak';
  static const String _keyHighestStreak = 'user_stats_highest_streak';

  final ValueNotifier<UserStats> statsNotifier =
      ValueNotifier<UserStats>(UserStats.zero);

  UserStats get currentStats => statsNotifier.value;

  bool _initialized = false;

  /// Safely reads a non-negative integer from [SharedPreferences].
  ///
  /// Recovers gracefully from type mismatches, string-encoded numbers,
  /// negative values, or missing keys without throwing exceptions.
  int _readNonNegativeInt(SharedPreferences prefs, String key) {
    try {
      final val = prefs.get(key);
      if (val is int) return val >= 0 ? val : 0;
      if (val is num) return val.toInt() >= 0 ? val.toInt() : 0;
      if (val is String) {
        final parsed = int.tryParse(val);
        if (parsed != null && parsed >= 0) return parsed;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  /// Loads saved statistics from [SharedPreferences].
  ///
  /// Applies defensive validation to ensure all counts are non-negative,
  /// `played` is consistent with `wins + losses + draws`, and `highestStreak`
  /// is at least as large as `currentStreak`.
  Future<UserStats> init({bool forceReload = false}) async {
    if (_initialized && !forceReload) return statsNotifier.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      final played = _readNonNegativeInt(prefs, _keyPlayed);
      final wins = _readNonNegativeInt(prefs, _keyWins);
      final losses = _readNonNegativeInt(prefs, _keyLosses);
      final draws = _readNonNegativeInt(prefs, _keyDraws);
      final currentStreak = _readNonNegativeInt(prefs, _keyCurrentStreak);
      final highestStreak = _readNonNegativeInt(prefs, _keyHighestStreak);

      final sumOutcomes = wins + losses + draws;
      final validatedPlayed = math.max(played, sumOutcomes);
      final validatedHighest = math.max(highestStreak, currentStreak);

      final stats = UserStats(
        played: validatedPlayed,
        wins: wins,
        losses: losses,
        draws: draws,
        currentStreak: currentStreak,
        highestStreak: validatedHighest,
      );
      statsNotifier.value = stats;
      _initialized = true;
      return stats;
    } catch (_) {
      _initialized = true;
      return statsNotifier.value;
    }
  }

  /// Records a completed round outcome and persists the updated statistics.
  Future<void> recordRound(RoundOutcome outcome) async {
    final updated = statsNotifier.value.recordOutcome(outcome);
    statsNotifier.value = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyPlayed, updated.played);
      await prefs.setInt(_keyWins, updated.wins);
      await prefs.setInt(_keyLosses, updated.losses);
      await prefs.setInt(_keyDraws, updated.draws);
      await prefs.setInt(_keyCurrentStreak, updated.currentStreak);
      await prefs.setInt(_keyHighestStreak, updated.highestStreak);
    } catch (_) {}
  }

  /// Resets all statistics back to zero.
  Future<void> resetStats() async {
    statsNotifier.value = UserStats.zero;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyPlayed);
      await prefs.remove(_keyWins);
      await prefs.remove(_keyLosses);
      await prefs.remove(_keyDraws);
      await prefs.remove(_keyCurrentStreak);
      await prefs.remove(_keyHighestStreak);
    } catch (_) {}
  }

  @visibleForTesting
  void resetForTesting([UserStats? initialStats, bool initialized = true]) {
    _initialized = initialized;
    statsNotifier.value = initialStats ?? UserStats.zero;
  }
}
