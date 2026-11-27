import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/features/home/view/home_screen.dart';
import 'package:stone_paper/core/widgets/background/animated_background.dart';
import 'package:stone_paper/core/widgets/branding/logo_widget.dart';
import 'package:stone_paper/core/widgets/cards/stat_card.dart';
import 'package:stone_paper/core/widgets/buttons/primary_button.dart';
import 'package:stone_paper/core/widgets/buttons/secondary_button.dart';

void main() {
  Widget buildTestApp(GoRouter router) {
    return MaterialApp.router(
      routerConfig: router,
    );
  }

  group('HomeScreen Tests', () {
    testWidgets('HomeScreen renders correctly', (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));
      await tester.pump(const Duration(milliseconds: 1500)); // Entrance animation
      await tester.pump();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AnimatedBackground), findsOneWidget);
      expect(find.text('Ready to play?'), findsOneWidget);
      expect(find.text('AI Battle'), findsOneWidget);
      expect(find.byType(LogoWidget), findsOneWidget);

      expect(find.text('✊'), findsOneWidget);
      expect(find.text('🖐️'), findsOneWidget);
      expect(find.text('✌️'), findsOneWidget);
      expect(find.text('ROCK PAPER'), findsOneWidget);
      expect(find.text('SCISSORS AI'), findsOneWidget);
      expect(find.text('Show your hand. Beat the machine.'), findsOneWidget);

      expect(find.text('YOUR STATS'), findsOneWidget);
      expect(find.byType(StatCard), findsNWidgets(4));
      expect(find.text('Played'), findsOneWidget);
      expect(find.text('Wins'), findsOneWidget);
      expect(find.text('Losses'), findsOneWidget);
      expect(find.text('Draws'), findsOneWidget);

      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.byType(SecondaryButton), findsOneWidget);
    });

    testWidgets('Play Game navigates to /game', (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.game,
            builder: (context, state) => const Scaffold(body: Text('Game Placeholder')),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();

      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      
      // Transition
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.text('Game Placeholder'), findsOneWidget);
    });

    testWidgets('Responsive layout does not overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 500); // Small device
      tester.view.devicePixelRatio = 1.0;

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();

      expect(tester.takeException(), isNull);
      
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
