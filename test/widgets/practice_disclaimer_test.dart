import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/core/constants.dart';
import 'package:nifty_practice/widgets/practice_disclaimer.dart';

void main() {
  testWidgets('shows the practice-only disclaimer in an amber box', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PracticeDisclaimer()),
      ),
    );

    final text = find.text(kPracticeDisclaimer);
    expect(text, findsOneWidget);

    final box = tester.widget<Container>(
      find.ancestor(of: text, matching: find.byType(Container)).first,
    );
    expect((box.decoration as BoxDecoration).color, Colors.amber.shade100);
  });

  testWidgets('shows custom text in place of the default', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PracticeDisclaimer(text: 'Custom notice')),
      ),
    );

    expect(find.text('Custom notice'), findsOneWidget);
    expect(find.text(kPracticeDisclaimer), findsNothing);
  });
}
