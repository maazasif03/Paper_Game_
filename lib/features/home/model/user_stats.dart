// lib/features/home/model/user_stats.dart
//
// Persistent user gameplay statistics model for the Home Screen & Riverpod state.

import 'package:flutter/foundation.dart';
import '../../game/model/round_result.dart';

@immutable
class UserStats {
  const UserStats({
    this.played = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.currentStreak = 0,
    this.highestStreak = 0,
  });

  /// Total games/rounds played.
  final int played;

  /// Total games/rounds won by the user.
  final int wins;

  /// Total games/rounds won by the computer (user losses).
  final int losses;

  /// Total games/rounds ending in a draw.
  final int draws;

  /// Current active consecutive win streak.
  final int currentStreak;

  /// All-time highest consecutive win streak.
  final int highestStreak;

  /// Win percentage rounded to the nearest integer.
  int get winPercentage => played > 0 ? ((wins / played) * 100).round() : 0;

  /// Returns a new [UserStats] updated for the given round [outcome].
  UserStats recordOutcome(RoundOutcome outcome) {
    switch (outcome) {
      case RoundOutcome.win:
        final newStreak = currentStreak + 1;
        return UserStats(
          played: played + 1,
          wins: wins + 1,
          losses: losses,
          draws: draws,
          currentStreak: newStreak,
          highestStreak: newStreak > highestStreak ? newStreak : highestStreak,
        );
      case RoundOutcome.lose:
        return UserStats(
          played: played + 1,
          wins: wins,
          losses: losses + 1,
          draws: draws,
          currentStreak: 0,
          highestStreak: highestStreak,
        );
      case RoundOutcome.draw:
        return UserStats(
          played: played + 1,
          wins: wins,
          losses: losses,
          draws: draws + 1,
          currentStreak: currentStreak,
          highestStreak: highestStreak,
        );
    }
  }

  static const zero = UserStats();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserStats &&
          runtimeType == other.runtimeType &&
          played == other.played &&
          wins == other.wins &&
          losses == other.losses &&
          draws == other.draws &&
          currentStreak == other.currentStreak &&
          highestStreak == other.highestStreak;

  @override
  int get hashCode =>
      Object.hash(played, wins, losses, draws, currentStreak, highestStreak);

  @override
  String toString() =>
      'UserStats(Played: $played, Wins: $wins, Losses: $losses, Draws: $draws, Streak: $currentStreak, Best: $highestStreak)';
}
