// Phase 13 — Responsive widget tests.
//
// Validates every screen at compact, normal, large-phone, and tablet sizes.
// Also checks landscape and elevated text-scale factor.
// NO camera, NO AI, NO game logic — UI-only assertions.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stone_paper/core/routes/app_routes.dart';
import 'package:stone_paper/features/home/view/home_screen.dart';
import 'package:stone_paper/features/onboarding/view/onboarding_screen.dart';
import 'package:stone_paper/features/splash/view/splash_screen.dart';
import 'package:stone_paper/features/game/view/game_screen.dart';
import 'package:stone_paper/features/how_to_play/view/how_to_play_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stone_paper/core/widgets/responsive/responsive_helpers.dart';

// ── Screen-size constants ─────────────────────────────────────────────────────

const _small    = Size(320, 568);    // compact phone
const _normal   = Size(390, 844);    // normal phone
const _large    = Size(430, 932);    // large phone
const _tabletP  = Size(768, 1024);   // tablet portrait
const _tabletL  = Size(1024, 768);   // tablet landscape
const _landscape = Size(844, 390);   // phone landscape

// ── Helper ────────────────────────────────────────────────────────────────────

/// Applies a virtual [size] and optional [textScaleFactor], runs [body],
/// then resets everything via addTearDown.
Future<void> withScreen(
  WidgetTester tester,
  Size size,
  Future<void> Function() body, {
  double textScaleFactor = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  await body();
}

// ── Widget builders ───────────────────────────────────────────────────────────

Widget _splash() {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(path: AppRoutes.splash,     builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.onboarding, builder: (_, __) => const Scaffold(body: Text('Onboarding'))),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

Widget _onboarding() {
  final router = GoRouter(
    initialLocation: AppRoutes.onboarding,
    routes: [
      GoRoute(path: AppRoutes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: AppRoutes.home,       builder: (_, __) => const Scaffold(body: Text('Home'))),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

Widget _home() {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
      GoRoute(path: AppRoutes.game, builder: (_, __) => const Scaffold(body: Text('Game'))),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

Widget _game() {
  final router = GoRouter(
    initialLocation: AppRoutes.game,
    routes: [
      GoRoute(path: AppRoutes.game, builder: (_, __) => const GameScreen()),
      GoRoute(path: AppRoutes.home, builder: (_, __) => const Scaffold(body: Text('Home'))),
    ],
  );
  return ProviderScope(child: MaterialApp.router(routerConfig: router));
}

Widget _sheet() => const MaterialApp(
      home: Scaffold(body: HowToPlayBottomSheet()),
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  // ── SplashScreen ────────────────────────────────────────────────────────────
  group('SplashScreen — responsive', () {
    for (final sz in [_small, _normal, _large, _tabletP]) {
      testWidgets('no overflow ${sz.width}×${sz.height}', (tester) async {
        await withScreen(tester, sz, () async {
          await tester.pumpWidget(_splash());
          await tester.pump(const Duration(milliseconds: 150));
          expect(tester.takeException(), isNull);
        });
      });
    }

    testWidgets('landscape — no overflow', (tester) async {
      await withScreen(tester, _landscape, () async {
        await tester.pumpWidget(_splash());
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('text scale 1.3 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_splash());
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.3);
    });
  });

  // ── OnboardingScreen ────────────────────────────────────────────────────────
  group('OnboardingScreen — responsive', () {
    for (final sz in [_small, _normal, _large, _tabletP, _tabletL]) {
      testWidgets('no overflow ${sz.width}×${sz.height}', (tester) async {
        await withScreen(tester, sz, () async {
          await tester.pumpWidget(_onboarding());
          await tester.pump(const Duration(milliseconds: 150));
          expect(tester.takeException(), isNull);
          // CTA must remain reachable
          expect(find.text('GET STARTED'), findsOneWidget);
        });
      });
    }

    testWidgets('landscape — no overflow', (tester) async {
      await withScreen(tester, _landscape, () async {
        await tester.pumpWidget(_onboarding());
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('text scale 1.3 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_onboarding());
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.3);
    });

    testWidgets('text scale 1.5 — CTA still visible', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_onboarding());
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text('GET STARTED'), findsOneWidget);
      }, textScaleFactor: 1.5);
    });
  });

  // ── HomeScreen ──────────────────────────────────────────────────────────────
  group('HomeScreen — responsive', () {
    for (final sz in [_small, _normal, _large, _tabletP, _tabletL]) {
      testWidgets('no overflow ${sz.width}×${sz.height}', (tester) async {
        await withScreen(tester, sz, () async {
          await tester.pumpWidget(_home());
          await tester.pump(const Duration(milliseconds: 1200));
          expect(tester.takeException(), isNull);
        });
      });
    }

    testWidgets('compact — Play Game button visible', (tester) async {
      await withScreen(tester, _small, () async {
        await tester.pumpWidget(_home());
        await tester.pump(const Duration(milliseconds: 1200));
        expect(find.text('Play Game'), findsOneWidget);
        expect(find.text('How to Play'), findsOneWidget);
      });
    });

    testWidgets('compact — stat cards render without overflow', (tester) async {
      await withScreen(tester, _small, () async {
        await tester.pumpWidget(_home());
        await tester.pump(const Duration(milliseconds: 1200));
        expect(find.text('Played'), findsOneWidget);
        expect(find.text('Wins'),   findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('landscape — no overflow', (tester) async {
      await withScreen(tester, _landscape, () async {
        await tester.pumpWidget(_home());
        await tester.pump(const Duration(milliseconds: 1200));
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('text scale 1.3 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_home());
        await tester.pump(const Duration(milliseconds: 1200));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.3);
    });

    testWidgets('text scale 1.5 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_home());
        await tester.pump(const Duration(milliseconds: 1200));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.5);
    });
  });

  // ── GameScreen ──────────────────────────────────────────────────────────────
  group('GameScreen — responsive', () {
    for (final sz in [_small, _normal, _large, _tabletP, _tabletL]) {
      testWidgets('no overflow ${sz.width}×${sz.height}', (tester) async {
        await withScreen(tester, sz, () async {
          await tester.pumpWidget(_game());
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull);
        });
      });
    }

    testWidgets('compact — Start Detection button visible', (tester) async {
      await withScreen(tester, _small, () async {
        await tester.pumpWidget(_game());
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Start Detection'), findsOneWidget);
      });
    });

    testWidgets('landscape — no overflow', (tester) async {
      await withScreen(tester, _landscape, () async {
        await tester.pumpWidget(_game());
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('text scale 1.3 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_game());
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.3);
    });
  });

  // ── HowToPlayBottomSheet ─────────────────────────────────────────────────────
  group('HowToPlayBottomSheet — responsive', () {
    for (final sz in [_small, _normal, _tabletP, _tabletL]) {
      testWidgets('no overflow ${sz.width}×${sz.height}', (tester) async {
        await withScreen(tester, sz, () async {
          await tester.pumpWidget(_sheet());
          await tester.pump(const Duration(milliseconds: 700));
          expect(tester.takeException(), isNull);
          expect(find.text('HOW TO PLAY'), findsOneWidget);
          expect(find.text('Got it!'),     findsOneWidget);
        });
      });
    }

    testWidgets('compact — Got it! accessible', (tester) async {
      await withScreen(tester, _small, () async {
        await tester.pumpWidget(_sheet());
        await tester.pump(const Duration(milliseconds: 700));
        expect(find.text('Got it!'), findsOneWidget);
      });
    });

    testWidgets('text scale 1.3 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_sheet());
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.3);
    });

    testWidgets('text scale 1.5 — no overflow', (tester) async {
      await withScreen(tester, _normal, () async {
        await tester.pumpWidget(_sheet());
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull);
      }, textScaleFactor: 1.5);
    });
  });

  // ── ResponsiveLayout helpers ─────────────────────────────────────────────────
  group('ResponsiveLayout helpers', () {
    testWidgets('isCompact — true below 360px', (tester) async {
      await withScreen(tester, const Size(340, 600), () async {
        await tester.pumpWidget(Builder(builder: (ctx) {
          expect(ResponsiveLayout.isCompact(ctx), isTrue);
          return const SizedBox();
        }));
        await tester.pump();
      });
    });

    testWidgets('isTablet — true at 768px', (tester) async {
      await withScreen(tester, const Size(768, 1024), () async {
        await tester.pumpWidget(Builder(builder: (ctx) {
          expect(ResponsiveLayout.isTablet(ctx), isTrue);
          return const SizedBox();
        }));
        await tester.pump();
      });
    });

    testWidgets('isTablet — false at 599px', (tester) async {
      await withScreen(tester, const Size(599, 900), () async {
        await tester.pumpWidget(Builder(builder: (ctx) {
          expect(ResponsiveLayout.isTablet(ctx), isFalse);
          return const SizedBox();
        }));
        await tester.pump();
      });
    });

    testWidgets('contentMaxWidth — infinity on phone', (tester) async {
      await withScreen(tester, const Size(390, 844), () async {
        await tester.pumpWidget(Builder(builder: (ctx) {
          expect(ResponsiveLayout.contentMaxWidth(ctx), equals(double.infinity));
          return const SizedBox();
        }));
        await tester.pump();
      });
    });

    testWidgets('contentMaxWidth — 600 on tablet', (tester) async {
      await withScreen(tester, const Size(768, 1024), () async {
        await tester.pumpWidget(Builder(builder: (ctx) {
          expect(ResponsiveLayout.contentMaxWidth(ctx), equals(600.0));
          return const SizedBox();
        }));
        await tester.pump();
      });
    });
  });
}
