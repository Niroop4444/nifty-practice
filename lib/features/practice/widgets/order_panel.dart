import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../domain/models/trade.dart';
import '../practice_controller.dart';

class OrderPanel extends ConsumerStatefulWidget {
  const OrderPanel({super.key, required this.snapshot});

  final PracticeSnapshot snapshot;

  @override
  ConsumerState<OrderPanel> createState() => _OrderPanelState();
}

class _OrderPanelState extends ConsumerState<OrderPanel> {
  OptionLeg _leg = OptionLeg.callBuy;

  bool get _isPut => _leg == OptionLeg.putBuy || _leg == OptionLeg.putSell;

  Side get _action => (_leg == OptionLeg.callBuy || _leg == OptionLeg.putBuy)
      ? Side.buy
      : Side.sell;

  /// Builds the leg from the option type (CE or PE) and the buy or sell choice.
  static OptionLeg _compose(bool isPut, Side action) {
    if (isPut) {
      return action == Side.buy ? OptionLeg.putBuy : OptionLeg.putSell;
    }
    return action == Side.buy ? OptionLeg.callBuy : OptionLeg.callSell;
  }

  final _lots = TextEditingController(text: '1');
  // Stop and target are optional: left blank, the trade has no stop or no target.
  final _stop = TextEditingController();
  final _target = TextEditingController();

  @override
  void dispose() {
    _lots.dispose();
    _stop.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final lots = int.tryParse(_lots.text.trim());
    final stopText = _stop.text.trim();
    final targetText = _target.text.trim();
    final stop = stopText.isEmpty ? null : double.tryParse(stopText);
    final target = targetText.isEmpty ? null : double.tryParse(targetText);
    if (lots == null || lots < 1) {
      _snack('Lots must be a whole number, 1 or more.');
      return;
    }
    final stopBad = stopText.isNotEmpty && (stop == null || stop <= 0);
    final targetBad = targetText.isNotEmpty && (target == null || target <= 0);
    if (stopBad || targetBad) {
      _snack(
        'Stop and target must be positive numbers of points, or left blank.',
      );
      return;
    }

    // Freeze the replay while the reason dialog is open. Resume it after Place or Cancel
    // if it was playing before.
    final c = ref.read(practiceControllerProvider.notifier);
    final wasPlaying = ref.read(practiceControllerProvider).playing;
    c.pause();

    final reason = await _askReason(context);
    String? error;
    if (reason != null && mounted) {
      error = c.placeOrder(
        OrderRequest(
          side: _leg.indexSide,
          leg: _leg,
          lots: lots,
          stopPoints: stop,
          targetPoints: target,
          reason: reason,
        ),
      );
    }
    if (wasPlaying) c.play();
    if (error != null && mounted) _snack(error);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.snapshot;
    final c = ref.read(practiceControllerProvider.notifier);
    final canOrder = s.canPlaceOrder;

    String statusText;
    if (s.finished) {
      statusText = 'Day finished.';
    } else if (s.open != null) {
      statusText = 'Position open. Exit closes at the latest candle close.';
    } else if (s.pending != null) {
      statusText = 'Order queued. It fills at the next candle open.';
    } else {
      statusText = 'Fills at the next candle open.';
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kIsWeb)
              // Web: one horizontal row, e.g. CE Buy | CE Sell | PE Buy | PE Sell
              SegmentedButton<OptionLeg>(
                segments: [
                  for (final leg in OptionLeg.values)
                    ButtonSegment(value: leg, label: Text(leg.label)),
                ],
                selected: {_leg},
                onSelectionChanged: canOrder
                    ? (sel) => setState(() => _leg = sel.first)
                    : null,
              )
            else ...[
              // Mobile: CE / PE on top, Buy / Sell below
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('CE')),
                  ButtonSegment(value: true, label: Text('PE')),
                ],
                selected: {_isPut},
                onSelectionChanged: canOrder
                    ? (sel) =>
                          setState(() => _leg = _compose(sel.first, _action))
                    : null,
              ),
              const SizedBox(height: 8),
              SegmentedButton<Side>(
                segments: const [
                  ButtonSegment(value: Side.buy, label: Text('Buy')),
                  ButtonSegment(value: Side.sell, label: Text('Sell')),
                ],
                selected: {_action},
                onSelectionChanged: canOrder
                    ? (sel) =>
                          setState(() => _leg = _compose(_isPut, sel.first))
                    : null,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _field(_lots, 'Lots', enabled: canOrder)),
                const SizedBox(width: 8),
                Expanded(
                  child: _field(
                    _stop,
                    'Stop (pts, optional)',
                    enabled: canOrder,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _field(
                    _target,
                    'Target (pts, optional)',
                    enabled: canOrder,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(statusText, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: canOrder ? _placeOrder : null,
                    child: const Text('Place order'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: s.open != null && !s.finished
                        ? () => c.exitNow()
                        : null,
                    child: const Text('Exit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    required bool enabled,
    ValueChanged<String>? onChanged,
  }) => TextField(
    controller: controller,
    enabled: enabled,
    onChanged: onChanged,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, isDense: true),
  );
}

/// Asks "why I took this". Returns null if cancelled or left empty.
Future<String?> _askReason(BuildContext context) => showDialog<String>(
  context: context,
  builder: (ctx) => const _ReasonDialog(),
);

/// Owns its text controller, so the controller is disposed only after the dialog
/// has finished closing.
class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Why did you take this trade?'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 120,
        decoration: const InputDecoration(
          hintText: 'e.g. Bounce off PDL with rising 9 EMA',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) return;
            Navigator.pop(context, text);
          },
          child: const Text('Place'),
        ),
      ],
    );
  }
}

/// Rupee text for a points value at the default lot size.
String rupeesText(double points, int lots) {
  final r = points * lots * kLotSize;
  final sign = r >= 0 ? '+' : '';
  return '$sign₹${r.toStringAsFixed(2)}';
}
