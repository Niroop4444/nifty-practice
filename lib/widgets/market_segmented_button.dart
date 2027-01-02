import 'package:flutter/material.dart';
import 'package:nifty_practice/core/strings.dart';

import '../data/candle_repository.dart';

/// Picks a market. With [includeAll], a leading "All" segment stands for null.
class MarketSegmentedButton extends StatelessWidget {
  const MarketSegmentedButton({
    super.key,
    required this.selected,
    required this.onChanged,
    this.includeAll = false,
  });

  final Market? selected;
  final ValueChanged<Market?> onChanged;
  final bool includeAll;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<Market?>(
      segments: [
        if (includeAll) const ButtonSegment(value: null, label: Text(Strings.all)),
        for (final m in Market.values)
          ButtonSegment(value: m, label: Text(m.label)),
      ],
      selected: {selected},
      onSelectionChanged: (sel) => onChanged(sel.first),
    );
  }
}
