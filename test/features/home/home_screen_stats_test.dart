// test/features/home/home_screen_stats_test.dart
//
// Tests verifying that HomeScreen displays live user statistics from LocalStorageService.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/core/widgets/cards/stat_card.dart';
import 'package:stone_paper/features/game/model/round_result.dart';
import 'package:stone_paper/features/home/model/user_stats.dart';
import 'package:stone_paper/features/home/view/home_screen.dart';
import 'package:stone_paper/services/storage/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('HomeScreen Live Stats Display Tests', () {
    testWidgets('HomeScreen displays initial injected stats', (tester) async {
      const testStats = UserStats(
        played: 20,
        wins: 15,
        losses: 3,
        draws: 2,
      );

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(initialStats: testStats),
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      // Pump past entrance animation & tween builder
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();

      expect(find.byType(StatCard), findsNWidgets(4));
      expect(find.text('20'), findsOneWidget); // Played
      expect(find.text('15'), findsOneWidget); // Wins
      expect(find.text('3'), findsOneWidget);  // Losses
      expect(find.text('2'), findsOneWidget);  // Draws
    });

    testWidgets('HomeScreen dynamically reacts when stats are updated', (tester) async {
      LocalStorageService.instance.resetForTesting(
        const UserStats(played: 4, wins: 2, losses: 1, draws: 1),
        true,
      );

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(),
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();

      expect(find.text('4'), findsOneWidget); // Played
      expect(find.text('2'), findsOneWidget); // Wins
      expect(find.text('1'), findsNWidgets(2)); // Losses = 1, Draws = 1

      // Simulate a draw round
      await LocalStorageService.instance.recordRound(RoundOutcome.draw);
      await tester.pump(); // Triggers rebuild and starts tween
      await tester.pump(const Duration(milliseconds: 1000)); // Completes 900ms tween

      expect(find.text('5'), findsOneWidget); // Played now 5
      expect(find.text('2'), findsNWidgets(2)); // Wins = 2, Draws now 2
    });
  });
}

