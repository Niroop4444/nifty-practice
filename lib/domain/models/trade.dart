enum Side { buy, sell }

/// Why a trade was closed.
enum ExitReason { stop, target, manual, sessionEnd }

/// The instrument the user picks. Trades are still in Nifty index points:
/// a CE buy or PE sell gains when the index rises, so it maps to a long index position.
/// Option premiums are not modelled.
enum OptionLeg {
  callBuy('CE Buy', Side.buy),
  callSell('CE Sell', Side.sell),
  putBuy('PE Buy', Side.sell),
  putSell('PE Sell', Side.buy);

  const OptionLeg(this.label, this.indexSide);

  final String label;

  /// Index direction the leg follows: buy means the index is expected to rise.
  final Side indexSide;
}

/// A request to open a position, as typed by the user.
/// Stop and target are distances in points from the fill price. Either may be null,
/// meaning no stop or no target; the trade then closes only at a manual exit or day end.
class OrderRequest {
  const OrderRequest({
    required this.side,
    required this.lots,
    this.stopPoints,
    this.targetPoints,
    required this.reason,
    this.leg,
  });

  /// Index direction. Must match [leg].indexSide when a leg is given.
  final Side side;
  final int lots;
  final double? stopPoints;
  final double? targetPoints;
  final String reason;
  final OptionLeg? leg;
}

/// A closed trade. P&L is in index points; use [pointsToRupees] for money.
class ClosedTrade {
  const ClosedTrade({
    required this.side,
    required this.lots,
    required this.entryPrice,
    required this.exitPrice,
    required this.entryIndex,
    required this.exitIndex,
    required this.exitReason,
    required this.reason,
    required this.pnlPoints,
    this.leg,
  });

  final Side side;
  final int lots;
  final double entryPrice;
  final double exitPrice;
  final int entryIndex;
  final int exitIndex;
  final ExitReason exitReason;
  final String reason;
  final double pnlPoints;
  final OptionLeg? leg;

  /// The leg name, or BUY / SELL for trades without a leg.
  String get legLabel => leg?.label ?? (side == Side.buy ? 'BUY' : 'SELL');
}

/// Converts index points to rupees for a given lot count and lot size.
double pointsToRupees(double points, int lots, int lotSize) =>
    points * lots * lotSize;
