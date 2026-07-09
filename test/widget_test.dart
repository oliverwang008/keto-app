// Basic smoke test for BiteWiseApp.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package.

import 'package:flutter_test/flutter_test.dart';

import 'package:keto_app/main.dart';

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const BiteWiseApp());
    await tester.pump();

    // The root widget should be present in the tree.
    expect(find.byType(BiteWiseApp), findsOneWidget);
  });
}
