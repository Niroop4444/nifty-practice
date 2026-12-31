import 'package:flutter/material.dart';

import '../../../data/candle_repository.dart';
import '../../../domain/models/trade.dart';
import '../practice_controller.dart';
import 'order_panel.dart';

/// Open position with live P&L, then closed trades and totals.
class TradePanel extends StatelessWidget {
  const TradePanel({super.key, required this.snapshot});

  final PracticeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    final theme = Theme.of(context);
    final open = s.open;
    final unreal = s.unrealizedPoints ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Open position', style: theme.textTheme.titleSmall),
        if (open == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text('No open position.'),
          )
        else
          Card(
            child: ListTile(
              dense: true,
              title: Text(
                '${open.leg?.label ?? (open.side == Side.buy ? 'BUY' : 'SELL')} ${open.lots} lot'
                '${open.lots > 1 ? 's' : ''} @ ${open.entryPrice.toStringAsFixed(2)}',
              ),
              subtitle: Text(
                'SL ${open.stopPrice?.toStringAsFixed(2) ?? 'none'} · '
                'Target ${open.targetPrice?.toStringAsFixed(2) ?? 'none'}\n'
                'Why: ${open.reason}',
              ),
              trailing: Text(
                '${unreal >= 0 ? '+' : ''}${unreal.toStringAsFixed(2)} pts'
                '${s.market == Market.nifty ? '\n${rupeesText(unreal, open.lots)}' : ''}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: unreal >= 0 ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text('Closed trades', style: theme.textTheme.titleSmall),
        if (s.closed.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text('None yet.'),
          )
        else
          for (final t in s.closed)
            _ClosedTile(trade: t, showRupees: s.market == Market.nifty),
        if (s.closed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Total: ${s.realizedPoints.toStringAsFixed(2)} pts'
              '${s.market == Market.nifty ? ' · ${rupeesText(s.realizedPoints, 1)} per lot' : ''}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _ClosedTile extends StatelessWidget {
  const _ClosedTile({required this.trade, required this.showRupees});

  final ClosedTrade trade;
  final bool showRupees;

  @override
  Widget build(BuildContext context) {
    final p = trade.pnlPoints;
    final exitLabel = switch (trade.exitReason) {
      ExitReason.stop => 'stop',
      ExitReason.target => 'target',
      ExitReason.manual => 'manual exit',
      ExitReason.sessionEnd => 'day end',
    };
    return Card(
      child: ListTile(
        dense: true,
        title: Text(
          '${trade.leg?.label ?? (trade.side == Side.buy ? 'BUY' : 'SELL')} ${trade.lots} lot'
          '${trade.lots > 1 ? 's' : ''}: '
          '${trade.entryPrice.toStringAsFixed(2)} → '
          '${trade.exitPrice.toStringAsFixed(2)} ($exitLabel)',
        ),
        subtitle: Text('Why: ${trade.reason}'),
        trailing: Text(
          '${p >= 0 ? '+' : ''}${p.toStringAsFixed(2)} pts'
          '${showRupees ? '\n${rupeesText(p, trade.lots)}' : ''}',
          textAlign: TextAlign.right,
          style: TextStyle(
            color: p >= 0 ? Colors.green : Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
