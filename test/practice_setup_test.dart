import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/data/candle_repository.dart';
import 'package:nifty_practice/domain/engine/practice_context.dart';
import 'package:nifty_practice/domain/models/candle.dart';

Map<String, dynamic> raw(String t, double o, double h, double l, double c) => {
  't': t,
  'o': o,
  'h': h,
  'l': l,
  'c': c,
};

Candle c(double close) => Candle(
  time: DateTime(2026, 1, 1, 9, 15),
  open: close,
  high: close + 1,
  low: close - 1,
  close: close,
);

void main() {
  test('groups raw candles by date and keeps IST wall-clock time', () {
    final days = groupCandlesByDay([
      raw('2026-10-02T09:15:00+05:30', 1, 2, 0, 1),
      raw('2026-10-02T09:20:00+05:30', 1, 2, 0, 1),
      raw('2026-10-01T09:15:00+05:30', 1, 2, 0, 1),
    ]);
    expect(days.map((d) => d.date), ['2026-10-01', '2026-10-02']);
    expect(days[1].candles.length, 2);
    expect(days[1].candles.first.time.hour, 9);
    expect(days[1].candles.first.time.minute, 15);
  });

  test('practice context uses previous sessions and previous-day levels', () {
    final days = [
      [c(100), c(110)], // day 0
      [c(120), c(130)], // day 1 (previous day for day 2)
      [c(140), c(150)], // day 2 (today)
    ];
    final ctx = buildPracticeContext(days, 2, previousSessions: 2);
    expect(ctx.history.length, 4);
    expect(ctx.today.length, 2);
    expect(ctx.combined.length, 6);
    expect(ctx.fastEma.length, 6);
    expect(ctx.prevHigh, 131); // day 1 high: 130 + 1
    expect(ctx.prevLow, 119); // day 1 low: 120 - 1
    expect(ctx.prevClose, 130);
  });

  test('practice context on day 1 has only one previous session', () {
    final days = [
      [c(100)],
      [c(120)],
    ];
    final ctx = buildPracticeContext(days, 1);
    expect(ctx.history.length, 1);
    expect(ctx.prevClose, 100);
  });
}
