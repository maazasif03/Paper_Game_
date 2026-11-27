import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/core/widgets/background/animated_background.dart';
import 'package:stone_paper/core/widgets/buttons/primary_button.dart';
import 'package:stone_paper/core/widgets/cards/glass_card.dart';
import 'package:stone_paper/core/widgets/indicators/status_badge.dart';
import 'package:stone_paper/features/onboarding/view/onboarding_screen.dart';

void main() {
  Widget buildTestApp(GoRouter router) {
    return MaterialApp.router(
      routerConfig: router,
    );
  }

  group('OnboardingScreen Tests', () {
    testWidgets('Onboarding renders all elements', (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.onboarding,
        routes: [
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const Scaffold(body: Text('Home Screen')),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));
      // Pump enough to finish the 1400ms entrance animation but not forever
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(); // One extra pump to settle widget state

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(AnimatedBackground), findsOneWidget);
      expect(find.byType(GlassCard), findsOneWidget);
      expect(find.textContaining('GESTURE'), findsOneWidget);
      expect(find.textContaining('Experience the classic game reinvented'), findsOneWidget);
      expect(find.byType(StatusBadge), findsNWidgets(3));
      expect(find.text('AI Powered'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.text('GET STARTED'), findsOneWidget);
    });

    testWidgets('CTA navigation to Home triggers correctly', (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.onboarding,
        routes: [
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const Scaffold(body: Text('Home Placeholder')),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));
      // Wait for entrance animation to complete
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();

      expect(find.byType(OnboardingScreen), findsOneWidget);

      // Scroll to button in case it's below viewport, then tap
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      // Drive through the full Material default page transition (≈300ms)
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.text('Home Placeholder'), findsOneWidget);
    });

    testWidgets('Responsive layout handles small height without overflow', (tester) async {
      // Set a very small view size to simulate a short screen
      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1.0;

      final router = GoRouter(
        initialLocation: AppRoutes.onboarding,
        routes: [
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (context, state) => const OnboardingScreen(),
          ),
        ],
      );

      await tester.pumpWidget(buildTestApp(router));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();

      // Verify it builds correctly without overflow exceptions
      expect(find.byType(OnboardingScreen), findsOneWidget);

      // Reset to avoid affecting other tests
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
