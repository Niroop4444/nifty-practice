import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../domain/models/trade.dart';

/// Rupee text for a points value at the given lot count, e.g. "+₹1250.00".
String rupeesText(double points, int lots) {
  final r = pointsToRupees(points, lots, kLotSize);
  final sign = r >= 0 ? '+' : '';
  return '$sign₹${r.toStringAsFixed(2)}';
}

/// Signed points, e.g. "+12.50 pts", green when not negative and red otherwise.
/// When [lots] is set, the rupee value for that lot count is shown below it.
class PnlText extends StatelessWidget {
  const PnlText({super.key, required this.points, this.lots});

  final double points;
  final int? lots;

  @override
  Widget build(BuildContext context) {
    final sign = points >= 0 ? '+' : '';
    final l = lots;
    final rupees = l == null ? '' : '\n${rupeesText(points, l)}';
    return Text(
      '$sign${points.toStringAsFixed(2)} pts$rupees',
      textAlign: TextAlign.right,
      style: TextStyle(
        color: points >= 0 ? Colors.green : Colors.red,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
