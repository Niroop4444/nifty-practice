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

/// A market the user can practise on. Each has its own bundled candle file.
enum Market {
  nifty(
    'Nifty 50',
    kCandleAsset,
    'Practice on past Nifty 50 data. Not live trading. Not financial advice.',
  ),
  bitcoin(
    'Bitcoin',
    kBtcCandleAsset,
    'Practice on past Bitcoin (BTCUSDT) data. Not live trading. Not financial advice.',
  );

  const Market(this.label, this.asset, this.disclaimer);

  final String label;
  final String asset;
  final String disclaimer;
}

class MarketNotifier extends Notifier<Market> {
  @override
  Market build() => Market.nifty;

  void select(Market market) => state = market;
}

final marketProvider =
    NotifierProvider<MarketNotifier, Market>(MarketNotifier.new);

/// Loads a bundled candle asset.
Future<List<TradingDay>> loadTradingDays(AssetBundle bundle, String asset) async {
  final raw = jsonDecode(await bundle.loadString(asset)) as List<dynamic>;
  return groupCandlesByDay(raw);
}

/// Trading days for the selected market.
final tradingDaysProvider = FutureProvider<List<TradingDay>>((ref) {
  final market = ref.watch(marketProvider);
  return loadTradingDays(rootBundle, market.asset);
});
