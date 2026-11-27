import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/core/widgets/background/animated_background.dart';
import 'package:stone_paper/core/widgets/branding/logo_widget.dart';
import 'package:stone_paper/features/splash/view/splash_screen.dart';

void main() {
  Widget buildTestApp(GoRouter router) {
    return MaterialApp.router(
      routerConfig: router,
    );
  }

  group('SplashScreen Tests', () {
    testWidgets('Splash renders all elements', (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const SplashScreen(),
          ),
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (context, state) => const Scaffold(body: Text('Onboarding')),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(AnimatedBackground), findsOneWidget);
      expect(find.byType(LogoWidget), findsOneWidget);
      expect(find.text('GESTURE BATTLE'), findsOneWidget);
      expect(find.text('AI ROCK PAPER SCISSORS'), findsOneWidget);
      expect(find.text('INITIALIZING AI...'), findsOneWidget);

      // Finish the animation
      await tester.pumpAndSettle();
    });

    testWidgets('Automatic navigation triggers', (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const SplashScreen(),
          ),
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (context, state) => const Scaffold(body: Text('Onboarding Placeholder')),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));

      expect(find.byType(SplashScreen), findsOneWidget);
      
      // Wait for the animation to complete
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('Onboarding Placeholder'), findsOneWidget);
    });
  });
}
