import '../models/trade.dart';

/// Summary of closed trades, all in index points.
class PracticeStats {
  const PracticeStats({
    required this.tradeCount,
    required this.winCount,
    required this.lossCount,
    required this.totalPoints,
    required this.averageWinPoints,
    required this.averageLossPoints,
    required this.bestTradePoints,
    required this.worstTradePoints,
  });

  final int tradeCount;
  final int winCount;
  final int lossCount;
  final double totalPoints;

  /// Average of winning trades (positive). 0 when there are none.
  final double averageWinPoints;

  /// Average of losing trades (negative). 0 when there are none.
  final double averageLossPoints;

  /// Null when there are no trades.
  final double? bestTradePoints;
  final double? worstTradePoints;

  /// Fraction of trades that were winners, 0 to 1. 0 when there are no trades.
  double get winRate => tradeCount == 0 ? 0 : winCount / tradeCount;
}

/// Computes stats from closed trades. Break-even trades count as neither win nor loss.
PracticeStats computeStats(Iterable<ClosedTrade> trades) {
  final pnl = trades.map((t) => t.pnlPoints).toList();
  final wins = pnl.where((p) => p > 0).toList();
  final losses = pnl.where((p) => p < 0).toList();

  double avg(List<double> xs) =>
      xs.isEmpty ? 0 : xs.reduce((a, b) => a + b) / xs.length;

  return PracticeStats(
    tradeCount: pnl.length,
    winCount: wins.length,
    lossCount: losses.length,
    totalPoints: pnl.fold(0.0, (a, b) => a + b),
    averageWinPoints: avg(wins),
    averageLossPoints: avg(losses),
    bestTradePoints: pnl.isEmpty ? null : pnl.reduce((a, b) => a > b ? a : b),
    worstTradePoints: pnl.isEmpty ? null : pnl.reduce((a, b) => a < b ? a : b),
  );
}
