import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/features/home/view/home_screen.dart';
import 'package:stone_paper/features/how_to_play/view/how_to_play_bottom_sheet.dart';
import 'package:stone_paper/features/how_to_play/widgets/gesture_rule_row.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

Widget buildHomeWithRouter() {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.game,
        builder: (context, state) =>
            const Scaffold(body: Text('Game Placeholder')),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

/// Wraps the sheet standalone for isolated unit tests.
Widget buildSheetStandalone() {
  return const MaterialApp(
    home: Scaffold(body: HowToPlayBottomSheet()),
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('HowToPlayBottomSheet — isolated', () {
    testWidgets('renders HOW TO PLAY title', (tester) async {
      await tester.pumpWidget(buildSheetStandalone());
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('HOW TO PLAY'), findsOneWidget);
    });

    testWidgets('renders all three gesture rows', (tester) async {
      await tester.pumpWidget(buildSheetStandalone());
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(GestureRuleRow), findsNWidgets(3));
    });

    testWidgets('gesture names are visible — Rock, Paper, Scissors',
        (tester) async {
      await tester.pumpWidget(buildSheetStandalone());
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Rock'), findsOneWidget);
      expect(find.text('Paper'), findsOneWidget);
      expect(find.text('Scissors'), findsOneWidget);
    });

    testWidgets('beats text visible — Scissors, Rock, Paper', (tester) async {
      await tester.pumpWidget(buildSheetStandalone());
      await tester.pump(const Duration(milliseconds: 700));

      // GestureRuleRow uses RichText for the "Beats X" line.
      // Verify via semantic labels that each row declares its rule.
      expect(
        find.bySemanticsLabel(RegExp(r'Rock.*beats.*Scissors', caseSensitive: false)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Paper.*beats.*Rock', caseSensitive: false)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Scissors.*beats.*Paper', caseSensitive: false)),
        findsOneWidget,
      );
    });

    testWidgets('info message is visible', (tester) async {
      await tester.pumpWidget(buildSheetStandalone());
      await tester.pump(const Duration(milliseconds: 700));

      expect(
        find.text(
          'Hold your gesture steady for 2 seconds so the AI can detect it',
        ),
        findsOneWidget,
      );
    });

    testWidgets('"Got it!" button is visible', (tester) async {
      await tester.pumpWidget(buildSheetStandalone());
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Got it!'), findsOneWidget);
    });
  });

  // ── Integration via HomeScreen ─────────────────────────────────────────────

  group('HowToPlayBottomSheet — HomeScreen integration', () {
    testWidgets(
        'tapping "How to Play" opens the sheet with HOW TO PLAY title',
        (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      // Find and tap the "How to Play" secondary button
      final howToPlayFinder = find.text('How to Play');
      await tester.ensureVisible(howToPlayFinder);
      await tester.tap(howToPlayFinder);

      // Allow sheet entrance animation to settle
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('HOW TO PLAY'), findsOneWidget);
    });

    testWidgets(
        'sheet shows Rock, Paper, Scissors gesture content after open',
        (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      await tester.ensureVisible(find.text('How to Play'));
      await tester.tap(find.text('How to Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Rock'), findsOneWidget);
      expect(find.text('Paper'), findsOneWidget);
      expect(find.text('Scissors'), findsOneWidget);

      // GestureRuleRow uses RichText — check semantic labels which carry
      // the full "Name — beats OtherName" text.
      expect(
        find.bySemanticsLabel(RegExp(r'Rock.*beats.*Scissors', caseSensitive: false)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Paper.*beats.*Rock', caseSensitive: false)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Scissors.*beats.*Paper', caseSensitive: false)),
        findsOneWidget,
      );
    });

    testWidgets('sheet shows info message after open', (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      await tester.ensureVisible(find.text('How to Play'));
      await tester.tap(find.text('How to Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(
        find.text(
          'Hold your gesture steady for 2 seconds so the AI can detect it',
        ),
        findsOneWidget,
      );
    });

    testWidgets('"Got it!" dismisses the sheet', (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      await tester.ensureVisible(find.text('How to Play'));
      await tester.tap(find.text('How to Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Sheet is open
      expect(find.text('HOW TO PLAY'), findsOneWidget);

      await tester.tap(find.text('Got it!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Sheet should be gone
      expect(find.text('HOW TO PLAY'), findsNothing);
    });

    testWidgets('opening How To Play does NOT navigate away from HomeScreen',
        (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      // HomeScreen is present
      expect(find.byType(HomeScreen), findsOneWidget);

      await tester.ensureVisible(find.text('How to Play'));
      await tester.tap(find.text('How to Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // HomeScreen still present (not replaced)
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('tapping outside (barrier) dismisses the sheet', (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      await tester.ensureVisible(find.text('How to Play'));
      await tester.tap(find.text('How to Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('HOW TO PLAY'), findsOneWidget);

      // Tap on barrier area (top-left corner, well outside the sheet)
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('HOW TO PLAY'), findsNothing);
    });
  });

  // ── Regression ────────────────────────────────────────────────────────────

  group('Regression — Phase 10/11 unaffected', () {
    testWidgets('Play Game still navigates to Game Screen', (tester) async {
      await tester.pumpWidget(buildHomeWithRouter());
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();

      await tester.ensureVisible(find.text('Play Game'));
      await tester.tap(find.text('Play Game'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.text('Game Placeholder'), findsOneWidget);
    });
  });
}
