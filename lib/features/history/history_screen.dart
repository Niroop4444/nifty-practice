import 'package:flutter/material.dart';
import 'package:nifty_practice/core/strings.dart';
import 'package:nifty_practice/core/spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/candle_repository.dart';
import '../../data/practice_record.dart';
import '../../data/practice_store.dart';
import '../../domain/engine/stats.dart';
import '../../widgets/market_segmented_button.dart';
import '../../widgets/practice_disclaimer.dart';
import '../../widgets/trade_tile.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  /// null shows every market.
  Market? _market;

  @override
  Widget build(BuildContext context) {
    final store = ref.read(practiceStoreProvider);
    final all = store.all();
    final marketName = _market?.name;
    final records = marketName == null
        ? all
        : all.where((r) => r.market == marketName).toList();
    final statsDays = marketName == null
        ? store.statsRecords()
        : store.statsRecords().where((r) => r.market == marketName).toList();
    final allTrades = [for (final r in statsDays) ...r.trades];
    final stats = computeStats(allTrades);
    // Rupee totals use the Nifty lot size, so only Nifty days count here.
    final totalRupees = statsDays
        .where((r) => r.market == Market.nifty.name)
        .fold(0.0, (s, r) => s + r.totalRupees);

    return Scaffold(
      appBar: AppBar(title: const Text(Strings.previousPerformances)),
      body: records.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(Space.xl),
              child: Column(
                children: [
                  PracticeDisclaimer(),
                  SizedBox(height: Space.xxl),
                  Text(Strings.noDays),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(Space.md),
              children: [
                const PracticeDisclaimer(),
                const SizedBox(height: Space.sm),
                MarketSegmentedButton(
                  selected: _market,
                  includeAll: true,
                  onChanged: (m) => setState(() => _market = m),
                ),
                const SizedBox(height: Space.sm),
                _StatsCard(
                  stats: stats,
                  totalRupees: totalRupees,
                  days: statsDays.length,
                  completedDays: statsDays.where((r) => r.completed).length,
                ),
                const SizedBox(height: Space.md),
                Text(
                  Strings.practiceDays,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                for (final r in records) _DayTile(record: r),
              ],
            ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.stats,
    required this.totalRupees,
    required this.days,
    required this.completedDays,
  });

  final PracticeStats stats;
  final double totalRupees;
  final int days;
  final int completedDays;

  @override
  Widget build(BuildContext context) {
    String pts(double? v) =>
        v == null ? '–' : '${v >= 0 ? '+' : ''}${v.toStringAsFixed(2)}';
    String rs(double v) => '${v >= 0 ? '+' : ''}₹${v.toStringAsFixed(2)}';

    final rows = <(String, String)>[
      (Strings.daysPractised, '$days ($completedDays completed)'),
      (Strings.trades, '${stats.tradeCount}'),
      (Strings.winRate, '${(stats.winRate * 100).toStringAsFixed(0)}%'),
      (Strings.totalPoints, pts(stats.totalPoints)),
      ('Total rupees, Nifty only (lot size $kLotSize)', rs(totalRupees)),
      (Strings.averageWin, pts(stats.averageWinPoints)),
      (Strings.averageLoss, pts(stats.averageLossPoints)),
      (Strings.bestTrade, pts(stats.bestTradePoints)),
      (Strings.worstTrade, pts(stats.worstTradePoints)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: Text(label)),
                    Text(
                      value,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.record});

  final PracticeRecord record;

  @override
  Widget build(BuildContext context) {
    // The date is only shown once the day has been completed.
    final marketLabel = Market.values
        .firstWhere((m) => m.name == record.market, orElse: () => Market.nifty)
        .label;
    final title = '$marketLabel · ${record.date}';
    final r = record.totalRupees;
    return Card(
      child: ExpansionTile(
        title: Text(title),
        subtitle: Text(
          '${record.trades.length} trades · '
          '${record.totalPoints.toStringAsFixed(2)} pts'
          '${record.market == Market.nifty.name ? ' · ${r >= 0 ? '+' : ''}₹${r.toStringAsFixed(2)}' : ''}',
        ),
        children: [
          if (record.trades.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Space.md),
              child: Text(Strings.noTradesDay),
            ),
          for (final t in record.trades)
            TradeTile(trade: t, showExitReason: false),
        ],
      ),
    );
  }
}
