import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stone_paper/core/routes/app_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/features/splash/view/splash_screen.dart';
import 'package:stone_paper/features/onboarding/view/onboarding_screen.dart';
import 'package:stone_paper/features/home/view/home_screen.dart';
import 'package:stone_paper/features/game/view/game_screen.dart';

void main() {
  Widget buildTestApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) {
          final router = ref.watch(appRouterProvider);
          return MaterialApp.router(
            routerConfig: router,
          );
        },
      ),
    );
  }

  group('Navigation System Tests', () {
    testWidgets('Initial route is Splash', (tester) async {
      final container = ProviderContainer();
      await tester.pumpWidget(buildTestApp(container));
      // Pump one frame — enough to build the initial route (SplashScreen)
      // without waiting for looping AnimatedBackground animations
      await tester.pump();
      await tester.pump();

      expect(find.byType(SplashScreen), findsOneWidget);
      container.dispose();
    });

    testWidgets('Navigation to Onboarding', (tester) async {
      final container = ProviderContainer();
      await tester.pumpWidget(buildTestApp(container));
      await tester.pump();

      final router = container.read(appRouterProvider);
      router.go(AppRoutes.onboarding);
      // Drive through the 500ms fade/scale transition
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      container.dispose();
    });

    testWidgets('Navigation to Home', (tester) async {
      final container = ProviderContainer();
      await tester.pumpWidget(buildTestApp(container));
      await tester.pump();

      final router = container.read(appRouterProvider);
      router.go(AppRoutes.home);
      // Drive through the 380ms slideFadeFromRight transition
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.byType(HomeScreen), findsOneWidget);
      container.dispose();
    });

    testWidgets('Navigation to Game', (tester) async {
      final container = ProviderContainer();
      await tester.pumpWidget(buildTestApp(container));
      await tester.pump();

      final router = container.read(appRouterProvider);
      // Navigate to home first so push is sensible
      router.go(AppRoutes.home);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      router.push(AppRoutes.game);
      // Drive through the 380ms slideFadeFromBottom transition
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.byType(GameScreen), findsOneWidget);
      container.dispose();
    });

    testWidgets('Unknown route does not crash', (tester) async {
      final container = ProviderContainer();
      await tester.pumpWidget(buildTestApp(container));
      await tester.pump();

      final router = container.read(appRouterProvider);
      router.go('/some_unknown_route_xyz');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.text('Route Not Found'), findsOneWidget);
      expect(tester.takeException(), isNull);
      container.dispose();
    });
  });
}
