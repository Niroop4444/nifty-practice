import '../models/candle.dart';
import '../models/trade.dart';

/// An open position. Entry is the fill price; stop and target are absolute levels.
class OpenPosition {
  const OpenPosition({
    required this.side,
    required this.lots,
    required this.entryPrice,
    required this.stopPrice,
    required this.targetPrice,
    required this.reason,
    required this.entryIndex,
    this.leg,
  });

  final Side side;
  final int lots;
  final double entryPrice;

  /// Null when the order had no stop or no target.
  final double? stopPrice;
  final double? targetPrice;
  final String reason;
  final int entryIndex;
  final OptionLeg? leg;

  /// The leg name, or BUY / SELL for positions without a leg.
  String get legLabel => leg?.label ?? (side == Side.buy ? 'BUY' : 'SELL');

  double pnlPointsAt(double price) =>
      side == Side.buy ? price - entryPrice : entryPrice - price;
}

/// Candle-by-candle replay of one trading day.
///
/// Rules:
/// - The first candle (09:15) is visible from the start.
/// - An order placed while candle i is the latest visible one fills at the
///   open of candle i+1, when the user steps forward.
/// - Stop and target are checked on every candle from the fill candle onward.
///   If the stop and target are both touched on one candle, the stop wins.
/// - If a candle opens beyond the stop or target, the trade closes at that open.
/// - Exit closes at the latest visible candle's close.
/// - Stepping past the last candle (15:25) ends the day: any open position
///   closes at that candle's close.
///
/// Pure Dart, no Flutter imports, so it can be unit-tested directly.
class ReplayEngine {
  ReplayEngine(this.candles) {
    if (candles.isEmpty) {
      throw ArgumentError('A day needs at least one candle.');
    }
  }

  final List<Candle> candles;

  int _cursor = 0;
  OrderRequest? _pending;
  OpenPosition? _open;
  final List<ClosedTrade> _closed = [];
  bool _finished = false;

  /// Index of the latest visible candle.
  int get cursor => _cursor;

  /// Candles visible so far (cursor + 1).
  List<Candle> get visibleCandles => candles.sublist(0, _cursor + 1);

  Candle get currentCandle => candles[_cursor];

  bool get isFinished => _finished;

  /// True while there is a next candle to step to.
  bool get canStep => !_finished;

  OrderRequest? get pendingOrder => _pending;

  OpenPosition? get openPosition => _open;

  List<ClosedTrade> get closedTrades => List.unmodifiable(_closed);

  double get realizedPoints => _closed.fold(0.0, (sum, t) => sum + t.pnlPoints);

  /// Open P&L in points at the latest visible close, or null if flat.
  double? get unrealizedPoints => _open?.pnlPointsAt(currentCandle.close);

  /// Queues an order that fills at the next candle's open.
  void placeOrder(OrderRequest order) {
    if (_finished) {
      throw StateError('The day has finished.');
    }
    if (_pending != null || _open != null) {
      throw StateError('Only one position at a time.');
    }
    if (order.lots < 1) {
      throw ArgumentError('Lots must be at least 1.');
    }
    if ((order.stopPoints != null && order.stopPoints! <= 0) ||
        (order.targetPoints != null && order.targetPoints! <= 0)) {
      throw ArgumentError('Stop and target must be positive when given.');
    }
    if (order.reason.trim().isEmpty) {
      throw ArgumentError('Give a short reason for the trade.');
    }
    if (_cursor >= candles.length - 1) {
      throw StateError('No next candle to fill on.');
    }
    _pending = order;
  }

  /// Reveals the next candle, fills any pending order at its open and checks exits.
  /// On the last candle, stepping ends the day instead.
  void step() {
    if (_finished) return;

    if (_cursor == candles.length - 1) {
      _finishDay();
      return;
    }

    _cursor++;
    final candle = candles[_cursor];

    final order = _pending;
    if (order != null) {
      _pending = null;
      final entry = candle.open;
      final isBuy = order.side == Side.buy;
      _open = OpenPosition(
        side: order.side,
        lots: order.lots,
        entryPrice: entry,
        stopPrice: order.stopPoints == null
            ? null
            : (isBuy ? entry - order.stopPoints! : entry + order.stopPoints!),
        targetPrice: order.targetPoints == null
            ? null
            : (isBuy
                  ? entry + order.targetPoints!
                  : entry - order.targetPoints!),
        reason: order.reason,
        entryIndex: _cursor,
        leg: order.leg,
      );
    }

    _checkExits(_cursor);
  }

  /// Closes the open position at the latest visible close. Cancels a pending order.
  void exitNow() {
    _pending = null;
    final pos = _open;
    if (pos == null) return;
    _close(pos, currentCandle.close, ExitReason.manual, _cursor);
  }

  void _checkExits(int index) {
    final pos = _open;
    if (pos == null) return;

    final c = candles[index];
    final isBuy = pos.side == Side.buy;

    final stop = pos.stopPrice;
    final target = pos.targetPrice;

    if (stop != null) {
      final stopGap = isBuy ? c.open <= stop : c.open >= stop;
      final stopTouched = isBuy ? c.low <= stop : c.high >= stop;
      if (stopGap) {
        _close(pos, c.open, ExitReason.stop, index);
        return;
      }
      if (stopTouched) {
        _close(pos, stop, ExitReason.stop, index);
        return;
      }
    }
    if (target != null) {
      final targetGap = isBuy ? c.open >= target : c.open <= target;
      final targetTouched = isBuy ? c.high >= target : c.low <= target;
      if (targetGap) {
        _close(pos, c.open, ExitReason.target, index);
      } else if (targetTouched) {
        _close(pos, target, ExitReason.target, index);
      }
    }
  }

  void _close(OpenPosition pos, double price, ExitReason reason, int index) {
    _closed.add(
      ClosedTrade(
        side: pos.side,
        lots: pos.lots,
        entryPrice: pos.entryPrice,
        exitPrice: price,
        entryIndex: pos.entryIndex,
        exitIndex: index,
        exitReason: reason,
        reason: pos.reason,
        pnlPoints: pos.pnlPointsAt(price),
        leg: pos.leg,
      ),
    );
    _open = null;
  }

  void _finishDay() {
    _pending = null;
    final pos = _open;
    if (pos != null) {
      _close(
        pos,
        candles.last.close,
        ExitReason.sessionEnd,
        candles.length - 1,
      );
    }
    _finished = true;
  }
}
