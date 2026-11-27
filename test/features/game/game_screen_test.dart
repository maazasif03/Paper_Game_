import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/core/widgets/background/animated_background.dart';
import 'package:stone_paper/features/game/view/game_screen.dart';
import 'package:stone_paper/features/game/presentation/game_ui_phase.dart';
import 'package:stone_paper/features/game/presentation/game_presentation_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  Widget buildGameApp({Widget? homePlaceholder}) {
    return ProviderScope(
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: AppRoutes.game,
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, __) =>
                  homePlaceholder ?? const Scaffold(body: Text('Home')),
            ),
            GoRoute(
              path: AppRoutes.game,
              builder: (_, __) => const GameScreen(),
            ),
          ],
        ),
      ),
    );
  }

  // Sets a tall phone viewport so the full game screen (camera 3:4 + CTA)
  // fits without scrolling in the test canvas.
  void useTallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
  }

  group('GameScreen — Phase 10 UI', () {
    testWidgets('GameScreen renders without exceptions', (tester) async {
      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('Header shows You and AI scores', (tester) async {
      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('You'), findsOneWidget);
      expect(find.text('AI'), findsOneWidget);
      // VS separator — at least one (GameMoveComparison also has VS)
      expect(find.text('VS'), findsAtLeastNWidgets(1));
    });

    testWidgets('AnimatedBackground is present', (tester) async {
      await tester.pumpWidget(buildGameApp());
      await tester.pump();
      expect(find.byType(AnimatedBackground), findsOneWidget);
    });

    testWidgets('Camera viewport placeholder renders (no real camera)',
        (tester) async {
      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(GameScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Idle state: "Tap start to begin" is visible', (tester) async {
      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Tap start to begin'), findsOneWidget);
    });

    testWidgets('Idle state: Start Detection CTA is present', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Start Detection'), findsOneWidget);
    });

    testWidgets('Detecting state renders correctly', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Start Detection'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Scanning for hand...'), findsOneWidget);
    });

    testWidgets('Countdown state renders — 3, 2, 1', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Start Detection'));

      await tester.pump(const Duration(milliseconds: 2100));
      // AnimatedSwitcher may keep both old and new widgets during transition
      expect(find.text('3'), findsAtLeastNWidgets(1));

      await tester.pump(const Duration(milliseconds: 950));
      expect(find.text('2'), findsAtLeastNWidgets(1));

      await tester.pump(const Duration(milliseconds: 950));
      expect(find.text('1'), findsAtLeastNWidgets(1));
    });

    testWidgets('GO state renders', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Start Detection'));
      // detecting(2000) + 3x countdown(900) = 4700ms
      await tester.pump(const Duration(milliseconds: 4800));
      expect(find.text('GO'), findsOneWidget);
    });

    testWidgets('Thinking state renders', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Start Detection'));
      // detecting(2000) + 3x countdown(900) + go(650) = 5350ms
      await tester.pump(const Duration(milliseconds: 5500));
      expect(find.text('AI is thinking...'), findsOneWidget);
    });

    testWidgets('Revealed state shows ROCK LOCKED', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Start Detection'));
      // detecting(2000) + 3x countdown(900) + go(650) + thinking(1500) = 6850ms
      await tester.pump(const Duration(milliseconds: 7000));
      expect(find.text('ROCK LOCKED'), findsOneWidget);
    });

    testWidgets('Play Again appears in revealed state', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Start Detection'));
      await tester.pump(const Duration(milliseconds: 7000));
      expect(find.text('Play Again'), findsOneWidget);
    });

    testWidgets('Play Again resets to idle', (tester) async {
      useTallViewport(tester);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Start Detection'));
      await tester.pump(const Duration(milliseconds: 7000));

      // Phase 11: "Play Again" in the revealed CTA now shows the Result Overlay.
      // Tapping it opens the overlay with a demo result.
      await tester.tap(find.text('Play Again'));
      await tester.pump(const Duration(milliseconds: 500));

      // Dismiss the overlay's Play Again to return to idle
      await tester.tap(find.text('↺  Play Again'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Start Detection'), findsOneWidget);
    });

    testWidgets('Exit button navigates back to Home', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: AppRoutes.game,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, __) => const Scaffold(body: Text('Home Screen')),
              ),
              GoRoute(
                path: AppRoutes.game,
                builder: (_, __) => const GameScreen(),
              ),
            ],
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 400));

      final exitButton = find.byWidgetPredicate(
        (w) => w is Icon && w.icon == Icons.close_rounded,
      );
      expect(exitButton, findsOneWidget);
      await tester.tap(exitButton);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.text('Home Screen'), findsOneWidget);
    });

    testWidgets('Responsive: no overflow on small device (360x640)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('Responsive: no overflow on tablet (768x1024)', (tester) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildGameApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  group('GamePresentationController — unit', () {
    test('Starts in idle phase', () {
      final ctrl = GamePresentationController();
      expect(ctrl.phase, GameUiPhase.idle);
      ctrl.dispose();
    });

    test('resetToIdle returns to idle', () {
      final ctrl = GamePresentationController();
      ctrl.resetToIdle();
      expect(ctrl.phase, GameUiPhase.idle);
      expect(ctrl.countdownValue, 3);
      ctrl.dispose();
    });

    test('startPresentationSequence transitions to detecting', () async {
      final ctrl = GamePresentationController();
      ctrl.startPresentationSequence();
      expect(ctrl.phase, GameUiPhase.detecting);
      ctrl.dispose();
    });
  });
}
