/// One 5-minute OHLC candle of the Nifty 50 index, in index points.
class Candle {
  const Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });

  final DateTime time;
  final double open;
  final double high;
  final double low;
  final double close;

  /// Parses one entry of the bundled JSON: {"t","o","h","l","c"}.
  /// The "t" value is IST wall-clock time, e.g. "2026-10-03T09:15:00+05:30".
  /// The offset is dropped so the hour and minute shown are IST, whatever the device timezone.
  factory Candle.fromJson(Map<String, dynamic> json) => Candle(
    time: DateTime.parse((json['t'] as String).substring(0, 19)),
    open: (json['o'] as num).toDouble(),
    high: (json['h'] as num).toDouble(),
    low: (json['l'] as num).toDouble(),
    close: (json['c'] as num).toDouble(),
  );
}
