import '../core/constants.dart';
import '../domain/models/trade.dart';

/// One saved practice day: its trades and reasons, and whether it reached 15:30.
class PracticeRecord {
  const PracticeRecord({
    required this.savedAt,
    required this.date,
    required this.completed,
    required this.trades,
    this.market = 'nifty',
  });

  final DateTime savedAt;

  /// The practised day, YYYY-MM-DD. Only shown in history once the day is completed.
  final String date;

  /// True if the replay reached 15:30. False if the user left mid-day.
  final bool completed;

  final List<ClosedTrade> trades;

  /// Market name: 'nifty' or 'bitcoin'. Older saved days have no tag and count as Nifty.
  final String market;

  double get totalPoints => trades.fold(0.0, (sum, t) => sum + t.pnlPoints);

  double get totalRupees => trades.fold(
    0.0,
    (sum, t) => sum + pointsToRupees(t.pnlPoints, t.lots, kLotSize),
  );

  Map<String, dynamic> toJson() => {
    'savedAt': savedAt.toIso8601String(),
    'date': date,
    'completed': completed,
    'market': market,
    'trades': [for (final t in trades) _tradeToJson(t)],
  };

  factory PracticeRecord.fromJson(Map<String, dynamic> json) => PracticeRecord(
    savedAt: DateTime.parse(json['savedAt'] as String),
    date: json['date'] as String,
    completed: json['completed'] as bool,
    market: (json['market'] as String?) ?? 'nifty',
    trades: [
      for (final t in json['trades'] as List<dynamic>)
        _tradeFromJson(t as Map<String, dynamic>),
    ],
  );
}

Map<String, dynamic> _tradeToJson(ClosedTrade t) => {
  'side': t.side.name,
  'lots': t.lots,
  'entryPrice': t.entryPrice,
  'exitPrice': t.exitPrice,
  'entryIndex': t.entryIndex,
  'exitIndex': t.exitIndex,
  'exitReason': t.exitReason.name,
  'reason': t.reason,
  'pnlPoints': t.pnlPoints,
  'leg': t.leg?.name,
};

ClosedTrade _tradeFromJson(Map<String, dynamic> j) => ClosedTrade(
  side: Side.values.byName(j['side'] as String),
  lots: j['lots'] as int,
  entryPrice: (j['entryPrice'] as num).toDouble(),
  exitPrice: (j['exitPrice'] as num).toDouble(),
  entryIndex: j['entryIndex'] as int,
  exitIndex: j['exitIndex'] as int,
  exitReason: ExitReason.values.byName(j['exitReason'] as String),
  reason: j['reason'] as String,
  pnlPoints: (j['pnlPoints'] as num).toDouble(),
  leg: j['leg'] == null ? null : OptionLeg.values.byName(j['leg'] as String),
);
