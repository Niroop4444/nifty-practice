import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/domain/engine/day_picker.dart';
import 'package:nifty_practice/domain/engine/indicators.dart';
import 'package:nifty_practice/domain/engine/replay_engine.dart';
import 'package:nifty_practice/domain/engine/stats.dart';
import 'package:nifty_practice/domain/models/candle.dart';
import 'package:nifty_practice/domain/models/trade.dart';

Candle candle(int i, double o, double h, double l, double c) => Candle(
  time: DateTime(2026, 1, 1, 9, 15).add(Duration(minutes: 5 * i)),
  open: o,
  high: h,
  low: l,
  close: c,
);

OrderRequest order(
  Side side, {
  double stop = 5,
  double target = 10,
  int lots = 1,
}) => OrderRequest(
  side: side,
  lots: lots,
  stopPoints: stop,
  targetPoints: target,
  reason: 'test',
);

void main() {
  group('ema', () {
    test('matches a hand-computed value', () {
      expect(ema([1, 2, 3], 3), [1, 1.5, 2.25]);
    });

    test('constant input stays constant', () {
      expect(ema([7, 7, 7, 7], 9), everyElement(closeTo(7, 1e-9)));
    });
  });

  group('replay engine', () {
    test('buy fills at next open and closes at target', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 102, 104, 101, 103), // fill at 102: stop 97, target 112
        candle(2, 103, 113, 102, 110), // target touched at 112
      ]);
      engine.placeOrder(order(Side.buy));
      engine.step();
      expect(engine.openPosition!.entryPrice, 102);
      engine.step();
      expect(engine.openPosition, isNull);
      final t = engine.closedTrades.single;
      expect(t.entryPrice, 102);
      expect(t.exitPrice, 112);
      expect(t.exitReason, ExitReason.target);
      expect(t.pnlPoints, 10);
    });

    test('stop wins when stop and target touch on the same candle', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100), // fill at 100: stop 95, target 110
        candle(2, 100, 111, 94, 100), // both touched
      ]);
      engine.placeOrder(order(Side.buy));
      engine.step();
      engine.step();
      final t = engine.closedTrades.single;
      expect(t.exitReason, ExitReason.stop);
      expect(t.exitPrice, 95);
      expect(t.pnlPoints, -5);
    });

    test('a gap through the stop exits at the open', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100), // fill at 100, stop 95
        candle(2, 92, 96, 91, 94), // opens below stop
      ]);
      engine.placeOrder(order(Side.buy));
      engine.step();
      engine.step();
      expect(engine.closedTrades.single.exitPrice, 92);
      expect(engine.closedTrades.single.pnlPoints, -8);
    });

    test('sell side makes money when price falls to target', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100), // fill at 100: stop 105, target 90
        candle(2, 98, 100, 89, 95), // target touched at 90
      ]);
      engine.placeOrder(order(Side.sell));
      engine.step();
      engine.step();
      expect(engine.closedTrades.single.pnlPoints, 10);
      expect(engine.closedTrades.single.exitReason, ExitReason.target);
    });

    test('exit now closes at the latest visible close', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100), // fill at 100
        candle(2, 101, 104, 100, 103),
        candle(3, 103, 104, 101, 102),
      ]);
      engine.placeOrder(order(Side.buy));
      engine.step();
      engine.step();
      engine.exitNow();
      final t = engine.closedTrades.single;
      expect(t.exitPrice, 103);
      expect(t.exitReason, ExitReason.manual);
      expect(t.pnlPoints, 3);
    });

    test('stepping past the last candle closes at its close', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100), // fill at 100, stop 95, target 110
        candle(2, 101, 105, 99, 104), // nothing touched
      ]);
      engine.placeOrder(order(Side.buy));
      engine.step();
      engine.step();
      expect(engine.openPosition, isNotNull);
      engine.step();
      expect(engine.isFinished, isTrue);
      final t = engine.closedTrades.single;
      expect(t.exitReason, ExitReason.sessionEnd);
      expect(t.pnlPoints, 4);
    });

    test('only one position at a time', () {
      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100),
        candle(2, 100, 101, 99, 100),
      ]);
      engine.placeOrder(order(Side.buy));
      engine.step(); // fills
      expect(() => engine.placeOrder(order(Side.sell)), throwsStateError);
    });

    test('cannot order on the last candle, and reason is required', () {
      final single = ReplayEngine([candle(0, 100, 101, 99, 100)]);
      expect(() => single.placeOrder(order(Side.buy)), throwsStateError);

      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100),
      ]);
      expect(
        () => engine.placeOrder(
          OrderRequest(
            side: Side.buy,
            lots: 1,
            stopPoints: 5,
            targetPoints: 10,
            reason: '  ',
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('stats', () {
    ClosedTrade trade(double pnl) => ClosedTrade(
      side: Side.buy,
      lots: 1,
      entryPrice: 100,
      exitPrice: 100 + pnl,
      entryIndex: 1,
      exitIndex: 2,
      exitReason: ExitReason.manual,
      reason: 'x',
      pnlPoints: pnl,
    );

    test('win rate, averages, best and worst', () {
      final s = computeStats([trade(10), trade(-5), trade(4), trade(-2)]);
      expect(s.tradeCount, 4);
      expect(s.winRate, 0.5);
      expect(s.totalPoints, 7);
      expect(s.averageWinPoints, 7);
      expect(s.averageLossPoints, -3.5);
      expect(s.bestTradePoints, 10);
      expect(s.worstTradePoints, -5);
    });

    test('empty input gives zeros and nulls', () {
      final s = computeStats(const []);
      expect(s.winRate, 0);
      expect(s.bestTradePoints, isNull);
    });
  });

  test(
    'PE buy follows the index down and keeps its leg label on the trade',
    () {
      expect(OptionLeg.putBuy.indexSide, Side.sell);
      expect(OptionLeg.callBuy.indexSide, Side.buy);

      final engine = ReplayEngine([
        candle(0, 100, 101, 99, 100),
        candle(1, 100, 101, 99, 100), // fill at 100 as a short index position
        candle(2, 98, 99, 88, 90), // target 90 touched
      ]);
      engine.placeOrder(
        OrderRequest(
          side: OptionLeg.putBuy.indexSide,
          leg: OptionLeg.putBuy,
          lots: 1,
          stopPoints: 5,
          targetPoints: 10,
          reason: 'test',
        ),
      );
      engine.step();
      engine.step();
      final t = engine.closedTrades.single;
      expect(t.leg, OptionLeg.putBuy);
      expect(t.pnlPoints, 10);
    },
  );

  test('points convert to rupees using lots and lot size', () {
    expect(pointsToRupees(10, 2, 75), 1500);
  });

  test('day picker never returns day 0', () {
    for (var i = 0; i < 200; i++) {
      expect(pickPracticeDayIndex(5), inInclusiveRange(1, 4));
    }
    expect(() => pickPracticeDayIndex(1), throwsArgumentError);
  });
}
