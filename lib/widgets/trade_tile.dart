import 'package:flutter/material.dart';

import '../domain/models/trade.dart';
import 'pnl_text.dart';

/// A closed trade: leg, prices, the reason it was taken, and its P&L.
class TradeTile extends StatelessWidget {
  const TradeTile({
    super.key,
    required this.trade,
    this.showRupees = false,
    this.showExitReason = true,
  });

  final ClosedTrade trade;
  final bool showRupees;
  final bool showExitReason;

  @override
  Widget build(BuildContext context) {
    final lots = trade.lots;
    final exit = showExitReason ? ' (${_exitLabel(trade.exitReason)})' : '';
    return ListTile(
      dense: true,
      title: Text(
        '${trade.legLabel} $lots lot${lots > 1 ? 's' : ''}: '
        '${trade.entryPrice.toStringAsFixed(2)} → '
        '${trade.exitPrice.toStringAsFixed(2)}$exit',
      ),
      subtitle: Text('Why: ${trade.reason}'),
      trailing: PnlText(
        points: trade.pnlPoints,
        lots: showRupees ? lots : null,
      ),
    );
  }
}

String _exitLabel(ExitReason reason) => switch (reason) {
  ExitReason.stop => 'stop',
  ExitReason.target => 'target',
  ExitReason.manual => 'manual exit',
  ExitReason.sessionEnd => 'day end',
};
