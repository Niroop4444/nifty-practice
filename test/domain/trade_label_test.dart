import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/domain/engine/replay_engine.dart';
import 'package:nifty_practice/domain/models/trade.dart';

void main() {
  ClosedTrade closed({required Side side, OptionLeg? leg}) => ClosedTrade(
    side: side,
    lots: 1,
    entryPrice: 100,
    exitPrice: 101,
    entryIndex: 0,
    exitIndex: 1,
    exitReason: ExitReason.manual,
    reason: 'test',
    pnlPoints: 1,
    leg: leg,
  );

  OpenPosition open({required Side side, OptionLeg? leg}) => OpenPosition(
    side: side,
    lots: 1,
    entryPrice: 100,
    stopPrice: null,
    targetPrice: null,
    reason: 'test',
    entryIndex: 0,
    leg: leg,
  );

  test('ClosedTrade.legLabel shows the leg when there is one', () {
    expect(
      closed(side: Side.sell, leg: OptionLeg.putSell).legLabel,
      'PE Sell',
    );
  });

  test('ClosedTrade.legLabel falls back to BUY or SELL without a leg', () {
    expect(closed(side: Side.buy).legLabel, 'BUY');
    expect(closed(side: Side.sell).legLabel, 'SELL');
  });

  test('OpenPosition.legLabel shows the leg when there is one', () {
    expect(
      open(side: Side.buy, leg: OptionLeg.callBuy).legLabel,
      'CE Buy',
    );
  });

  test('OpenPosition.legLabel falls back to BUY or SELL without a leg', () {
    expect(open(side: Side.buy).legLabel, 'BUY');
    expect(open(side: Side.sell).legLabel, 'SELL');
  });
}
