import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/candle_repository.dart';
import '../../data/practice_record.dart';
import '../../data/practice_store.dart';
import '../../domain/engine/stats.dart';
import '../../domain/models/trade.dart';
import '../../widgets/practice_disclaimer.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  /// null shows every market; otherwise a Market name ('nifty' or 'bitcoin').
  String? _market;

  @override
  Widget build(BuildContext context) {
    final store = ref.read(practiceStoreProvider);
    final all = store.all();
    final records = _market == null
        ? all
        : all.where((r) => r.market == _market).toList();
    final statsDays = _market == null
        ? store.statsRecords()
        : store.statsRecords().where((r) => r.market == _market).toList();
    final allTrades = [for (final r in statsDays) ...r.trades];
    final stats = computeStats(allTrades);
    // Rupee totals use the Nifty lot size, so only Nifty days count here.
    final totalRupees = statsDays
        .where((r) => r.market == Market.nifty.name)
        .fold(0.0, (s, r) => s + r.totalRupees);

    return Scaffold(
      appBar: AppBar(title: const Text('Previous performances')),
      body: records.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  PracticeDisclaimer(),
                  SizedBox(height: 24),
                  Text('No practice days saved yet.'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const PracticeDisclaimer(),
                const SizedBox(height: 8),
                SegmentedButton<String?>(
                  segments: [
                    const ButtonSegment(value: null, label: Text('All')),
                    for (final m in Market.values)
                      ButtonSegment(value: m.name, label: Text(m.label)),
                  ],
                  selected: {_market},
                  onSelectionChanged: (sel) =>
                      setState(() => _market = sel.first),
                ),
                const SizedBox(height: 8),
                _StatsCard(
                  stats: stats,
                  totalRupees: totalRupees,
                  days: statsDays.length,
                  completedDays: statsDays.where((r) => r.completed).length,
                ),
                const SizedBox(height: 12),
                Text(
                  'Practice days',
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
      ('Days practised', '$days ($completedDays completed)'),
      ('Trades', '${stats.tradeCount}'),
      ('Win rate', '${(stats.winRate * 100).toStringAsFixed(0)}%'),
      ('Total points', pts(stats.totalPoints)),
      ('Total rupees, Nifty only (lot size $kLotSize)', rs(totalRupees)),
      ('Average win', pts(stats.averageWinPoints)),
      ('Average loss', pts(stats.averageLossPoints)),
      ('Best trade', pts(stats.bestTradePoints)),
      ('Worst trade', pts(stats.worstTradePoints)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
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
              padding: EdgeInsets.all(12),
              child: Text('No trades on this day.'),
            ),
          for (final t in record.trades) _TradeLine(trade: t),
        ],
      ),
    );
  }
}

class _TradeLine extends StatelessWidget {
  const _TradeLine({required this.trade});

  final ClosedTrade trade;

  @override
  Widget build(BuildContext context) {
    final label = trade.leg?.label ?? (trade.side == Side.buy ? 'BUY' : 'SELL');
    final p = trade.pnlPoints;
    return ListTile(
      dense: true,
      title: Text(
        '$label ${trade.lots} lot · '
        '${trade.entryPrice.toStringAsFixed(2)} → ${trade.exitPrice.toStringAsFixed(2)}',
      ),
      subtitle: Text('Why: ${trade.reason}'),
      trailing: Text(
        '${p >= 0 ? '+' : ''}${p.toStringAsFixed(2)} pts',
        style: TextStyle(color: p >= 0 ? Colors.green : Colors.red),
      ),
    );
  }
}
