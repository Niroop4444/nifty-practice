import 'package:flutter/material.dart';
import 'package:nifty_practice/core/strings.dart';
import 'package:nifty_practice/core/spacing.dart';

import '../../../data/candle_repository.dart';
import '../../../widgets/pnl_text.dart';
import '../../../widgets/trade_tile.dart';
import '../practice_controller.dart';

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
        Text(Strings.openPosition, style: theme.textTheme.titleSmall),
        if (open == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.sm),
            child: Text(Strings.noOpenPosition),
          )
        else
          Card(
            child: ListTile(
              dense: true,
              title: Text(
                '${open.legLabel} ${open.lots} lot'
                '${open.lots > 1 ? 's' : ''} @ ${open.entryPrice.toStringAsFixed(2)}',
              ),
              subtitle: Text(
                'SL ${open.stopPrice?.toStringAsFixed(2) ?? 'none'} · '
                'Target ${open.targetPrice?.toStringAsFixed(2) ?? 'none'}\n'
                'Why: ${open.reason}',
              ),
              trailing: PnlText(
                points: unreal,
                lots: s.market == Market.nifty ? open.lots : null,
              ),
            ),
          ),
        const SizedBox(height: Space.md),
        Text(Strings.closedTrades, style: theme.textTheme.titleSmall),
        if (s.closed.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.sm),
            child: Text(Strings.noneYet),
          )
        else
          for (final t in s.closed)
            Card(
              child: TradeTile(trade: t, showRupees: s.market == Market.nifty),
            ),
        if (s.closed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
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
