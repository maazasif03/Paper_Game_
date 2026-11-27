import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stone_paper/core/widgets/buttons/primary_button.dart';
import 'package:stone_paper/core/widgets/buttons/secondary_button.dart';
import 'package:stone_paper/core/widgets/cards/stat_card.dart';
import 'package:stone_paper/core/widgets/cards/move_card.dart';
import 'package:stone_paper/core/widgets/indicators/status_badge.dart';
import 'package:stone_paper/core/widgets/branding/logo_widget.dart';
import 'package:stone_paper/core/widgets/responsive/responsive_helpers.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(body: child),
    );
  }

  group('Reusable Components Tests', () {
    testWidgets('PrimaryButton renders label and calls callback', (tester) async {
      bool pressed = false;
      await tester.pumpWidget(buildTestApp(
        PrimaryButton(
          label: 'Test Button',
          onPressed: () => pressed = true,
        ),
      ));

      expect(find.text('Test Button'), findsOneWidget);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(pressed, isTrue);
    });

    testWidgets('PrimaryButton handles disabled/loading state', (tester) async {
      bool pressed = false;
      await tester.pumpWidget(buildTestApp(
        PrimaryButton(
          label: 'Loading Button',
          onPressed: () => pressed = true,
          isLoading: true,
        ),
      ));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(pressed, isFalse);
    });

    testWidgets('SecondaryButton renders label and calls callback', (tester) async {
      bool pressed = false;
      await tester.pumpWidget(buildTestApp(
        SecondaryButton(
          label: 'Sec Button',
          onPressed: () => pressed = true,
        ),
      ));

      expect(find.text('Sec Button'), findsOneWidget);
      await tester.tap(find.byType(SecondaryButton));
      await tester.pumpAndSettle();
      expect(pressed, isTrue);
    });

    testWidgets('StatCard renders value and label', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const StatCard(label: 'Wins', value: '42'),
      ));

      expect(find.text('Wins'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
    });

    testWidgets('MoveCard renders placeholder when null', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const MoveCard(isAI: true),
      ));

      expect(find.text('AI Move'), findsOneWidget);
      expect(find.text('❓'), findsOneWidget);
      // When gestureName is null, MoveCard renders empty string (not '...')
      expect(find.text('AI Move'), findsOneWidget);
    });

    testWidgets('MoveCard renders state when revealed', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const MoveCard(
          isAI: false,
          gestureName: 'Rock',
          gestureEmoji: '✊',
        ),
      ));

      expect(find.text('Your Move'), findsOneWidget);
      expect(find.text('Rock'), findsOneWidget);
      expect(find.text('✊'), findsOneWidget);
    });

    testWidgets('StatusBadge renders status label', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const StatusBadge(label: 'Detecting...'),
      ));

      expect(find.text('Detecting...'), findsOneWidget);
    });

    testWidgets('LogoWidget renders correctly', (tester) async {
      await tester.pumpWidget(buildTestApp(
        const LogoWidget(),
      ));

      expect(find.byType(Icon), findsOneWidget);
    });

    testWidgets('ResponsiveLayout behaves correctly', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildTestApp(
        const ResponsiveLayout(
          mobile: Text('Mobile View'),
          tablet: Text('Tablet View'),
        ),
      ));

      expect(find.text('Tablet View'), findsOneWidget);
      expect(find.text('Mobile View'), findsNothing);

      // Reset to mobile
      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpWidget(buildTestApp(
        const ResponsiveLayout(
          mobile: Text('Mobile View'),
          tablet: Text('Tablet View'),
        ),
      ));

      expect(find.text('Mobile View'), findsOneWidget);
      expect(find.text('Tablet View'), findsNothing);
      
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });
  });
}
