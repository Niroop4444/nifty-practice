import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/core/constants.dart';
import 'package:nifty_practice/domain/models/trade.dart';
import 'package:nifty_practice/widgets/trade_tile.dart';

const _winner = ClosedTrade(
  side: Side.buy,
  lots: 2,
  entryPrice: 22000,
  exitPrice: 22010.5,
  entryIndex: 0,
  exitIndex: 5,
  exitReason: ExitReason.target,
  reason: 'Bounce off PDL',
  pnlPoints: 10.5,
  leg: OptionLeg.callBuy,
);

const _loser = ClosedTrade(
  side: Side.sell,
  lots: 1,
  entryPrice: 22000,
  exitPrice: 22004,
  entryIndex: 0,
  exitIndex: 3,
  exitReason: ExitReason.stop,
  reason: 'Rejected at PDH',
  pnlPoints: -4,
);

Future<void> _pump(WidgetTester tester, Widget tile) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: ListView(children: [tile])),
  ),
);

void main() {
  testWidgets('shows leg, lots, prices, exit reason, reason and signed points', (
    tester,
  ) async {
    await _pump(tester, const TradeTile(trade: _winner));

    expect(
      find.text('CE Buy 2 lots: 22000.00 → 22010.50 (target)'),
      findsOneWidget,
    );
    expect(find.text('Why: Bounce off PDL'), findsOneWidget);
    expect(find.text('+10.50 pts'), findsOneWidget);
  });

  testWidgets('shows the rupee value under the points when showRupees is set', (
    tester,
  ) async {
    await _pump(tester, const TradeTile(trade: _winner, showRupees: true));

    final rupees = (10.5 * 2 * kLotSize).toStringAsFixed(2);
    expect(find.text('+10.50 pts\n+₹$rupees'), findsOneWidget);
  });

  testWidgets('hides the exit reason and uses red for a losing trade', (
    tester,
  ) async {
    await _pump(tester, const TradeTile(trade: _loser, showExitReason: false));

    expect(find.text('SELL 1 lot: 22000.00 → 22004.00'), findsOneWidget);
    final pnl = tester.widget<Text>(find.text('-4.00 pts'));
    expect(pnl.style?.color, Colors.red);
  });
}
