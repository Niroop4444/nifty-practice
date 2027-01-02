import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/data/candle_repository.dart';
import 'package:nifty_practice/widgets/market_segmented_button.dart';

void main() {
  testWidgets('lists every market and reports the tapped one', (tester) async {
    Market? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarketSegmentedButton(
            selected: Market.nifty,
            onChanged: (m) => picked = m,
          ),
        ),
      ),
    );

    expect(find.text('All'), findsNothing);
    for (final m in Market.values) {
      expect(find.text(m.label), findsOneWidget);
    }

    await tester.tap(find.text(Market.values.last.label));
    await tester.pump();
    expect(picked, Market.values.last);
  });

  testWidgets('includeAll adds an All segment that reports null', (
    tester,
  ) async {
    var called = false;
    Market? picked = Market.nifty;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarketSegmentedButton(
            selected: picked,
            includeAll: true,
            onChanged: (m) {
              called = true;
              picked = m;
            },
          ),
        ),
      ),
    );

    expect(find.text('All'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pump();
    expect(called, isTrue);
    expect(picked, isNull);
  });
}
