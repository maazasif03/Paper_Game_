import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stone_paper/app.dart';

void main() {
  testWidgets('App smoke test — builds without throwing', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MyApp()),
    );
    // One pump to ensure the initial route (SplashScreen) renders
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
