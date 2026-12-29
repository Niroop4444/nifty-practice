import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../domain/models/candle.dart';

/// One trading session: its date (YYYY-MM-DD) and its 5-minute candles in time order.
class TradingDay {
  const TradingDay({required this.date, required this.candles});

  final String date;
  final List<Candle> candles;
}

/// Groups raw JSON candle maps by their date and sorts the days.
List<TradingDay> groupCandlesByDay(List<dynamic> rawCandles) {
  final byDate = <String, List<Candle>>{};
  for (final raw in rawCandles) {
    final map = raw as Map<String, dynamic>;
    final date = (map['t'] as String).substring(0, 10);
    byDate.putIfAbsent(date, () => []).add(Candle.fromJson(map));
  }
  final dates = byDate.keys.toList()..sort();
  return [for (final d in dates) TradingDay(date: d, candles: byDate[d]!)];
}

/// Loads the bundled candle asset.
Future<List<TradingDay>> loadTradingDays(AssetBundle bundle) async {
  final raw =
      jsonDecode(await bundle.loadString(kCandleAsset)) as List<dynamic>;
  return groupCandlesByDay(raw);
}

final tradingDaysProvider = FutureProvider<List<TradingDay>>(
  (ref) => loadTradingDays(rootBundle),
);
