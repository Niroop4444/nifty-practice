import 'dart:math';

import '../../core/constants.dart';
import '../models/candle.dart';
import 'indicators.dart';

/// Everything the practice screen needs for one day: previous sessions for
/// context, today's candles, EMAs over both, and the previous day's levels.
class PracticeDayContext {
  const PracticeDayContext({
    required this.history,
    required this.today,
    required this.fastEma,
    required this.slowEma,
    required this.prevHigh,
    required this.prevLow,
    required this.prevClose,
  });

  /// Previous sessions, oldest first.
  final List<Candle> history;

  /// Today's full session. The replay reveals it one candle at a time.
  final List<Candle> today;

  /// EMAs over [combined], index-aligned with it.
  final List<double> fastEma;
  final List<double> slowEma;

  final double prevHigh;
  final double prevLow;
  final double prevClose;

  List<Candle> get combined => [...history, ...today];
}

/// Builds the context for [dayIndex]. Day 0 is never a valid index (no previous day).
PracticeDayContext buildPracticeContext(
  List<List<Candle>> days,
  int dayIndex, {
  int previousSessions = kPreviousSessions,
}) {
  assert(dayIndex >= 1 && dayIndex < days.length);
  final today = days[dayIndex];
  final firstHistoryDay = max(0, dayIndex - previousSessions);
  final history = [for (var i = firstHistoryDay; i < dayIndex; i++) ...days[i]];
  final prev = days[dayIndex - 1];
  final closes = [...history, ...today].map((c) => c.close).toList();

  return PracticeDayContext(
    history: history,
    today: today,
    fastEma: ema(closes, kFastEmaPeriod),
    slowEma: ema(closes, kSlowEmaPeriod),
    prevHigh: prev.map((c) => c.high).reduce((a, b) => a > b ? a : b),
    prevLow: prev.map((c) => c.low).reduce((a, b) => a < b ? a : b),
    prevClose: prev.last.close,
  );
}
