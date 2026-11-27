import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_paper/core/widgets/background/animated_background.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(body: child),
    );
  }

  group('AnimatedBackground Tests', () {
    testWidgets('AnimatedBackground renders and does not throw', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const AnimatedBackground(),
      ));
      expect(find.byType(AnimatedBackground), findsOneWidget);
      // Must wait for ticker to dispose cleanly in test environment
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Configurable particle count and showParticles false', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const AnimatedBackground(particleCount: 0),
      ));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildTestApp(
        const AnimatedBackground(showParticles: false),
      ));
      expect(find.descendant(of: find.byType(AnimatedBackground), matching: find.byType(CustomPaint)), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Orbs can be disabled', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const AnimatedBackground(showOrbs: false),
      ));
      expect(find.byType(ImageFiltered), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Animation can be disabled', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const AnimatedBackground(animate: false),
      ));
      expect(find.byType(AnimatedBackground), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('No interaction interception (IgnorePointer)', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const AnimatedBackground(),
      ));
      expect(find.descendant(of: find.byType(AnimatedBackground), matching: find.byType(IgnorePointer)), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Responsive rendering does not throw', (tester) async {
      // Phone size
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(buildTestApp(const AnimatedBackground()));
      expect(tester.takeException(), isNull);

      // Tablet size
      tester.view.physicalSize = const Size(800, 1024);
      await tester.pumpWidget(buildTestApp(const AnimatedBackground()));
      expect(tester.takeException(), isNull);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
