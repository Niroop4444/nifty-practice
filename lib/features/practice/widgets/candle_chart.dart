import 'dart:math';

import 'package:nifty_practice/core/strings.dart';
import 'package:flutter/material.dart';
import 'package:nifty_practice/core/tokens.dart';

import '../../../core/constants.dart';
import '../../../domain/models/trade.dart';
import '../practice_controller.dart';

const _green = Color(0xFF2E7D32);
const _red = Color(0xFFC62828);
const _blue = Color(0xFF1E88E5);
const _orange = Color(0xFFFB8C00);
const _grey = Color(0xFF757575);

/// Share of the chart width used for candles. The newest candle sits at this point,
/// and the rest of the width on the right stays empty.
const _plotFraction = 0.6;

/// Candle chart: previous sessions, today's revealed candles, EMAs and previous-day levels.
/// Today's future candles are not drawn. Trade markers appear once the day has finished.
class CandleChart extends StatelessWidget {
  const CandleChart({super.key, required this.snapshot});

  final PracticeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ChartPainter(snapshot),
      child: const SizedBox.expand(),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.s);

  final PracticeSnapshot s;

  @override
  void paint(Canvas canvas, Size size) {
    final ctx = s.context;
    if (ctx == null) return;

    final combined = ctx.combined;
    final historyLen = ctx.history.length;
    final end = historyLen + s.cursor + 1; // exclusive
    final start = max(0, end - kChartWindow);

    // Price range: visible candles, previous-day levels and open-position levels.
    var lo = ctx.prevLow;
    var hi = ctx.prevHigh;
    for (var i = start; i < end; i++) {
      lo = min(lo, combined[i].low);
      hi = max(hi, combined[i].high);
    }
    final open = s.open;
    if (open != null) {
      final stop = open.stopPrice;
      final target = open.targetPrice;
      if (stop != null) lo = min(lo, stop);
      if (target != null) hi = max(hi, target);
    }
    final pad = max((hi - lo) * 0.05, 1.0);
    lo -= pad;
    hi += pad;

    double yOf(double p) => size.height * (1 - (p - lo) / (hi - lo));
    // Candles use the left part of the chart, leaving empty space on the right.
    final plotW = size.width * _plotFraction;
    final slotW = plotW / kChartWindow;
    double xOf(int index) => (index - start + 0.5) * slotW;

    // Boundary between previous sessions and today.
    if (historyLen > start && historyLen < end) {
      final x = xOf(historyLen) - slotW / 2;
      _dashedLine(
        canvas,
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = _grey.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      _text(canvas, Strings.chartToday, Offset(x + 4, 2), _grey);
    }

    // Previous-day levels.
    _levelLine(canvas, size, yOf(ctx.prevHigh), Strings.chartPdh, _red);
    _levelLine(canvas, size, yOf(ctx.prevLow), Strings.chartPdl, _green);
    _levelLine(canvas, size, yOf(ctx.prevClose), Strings.chartPdc, _grey);

    // Candles.
    final wick = Paint()..strokeWidth = 1;
    final body = Paint();
    for (var i = start; i < end; i++) {
      final c = combined[i];
      final color = c.close >= c.open ? _green : _red;
      final x = xOf(i);
      wick.color = color;
      canvas.drawLine(Offset(x, yOf(c.high)), Offset(x, yOf(c.low)), wick);
      final top = yOf(max(c.open, c.close));
      final bottom = yOf(min(c.open, c.close));
      body.color = color;
      canvas.drawRect(
        Rect.fromLTRB(
          x - slotW * 0.3,
          top,
          x + slotW * 0.3,
          max(bottom, top + 1),
        ),
        body,
      );
    }

    // EMAs over the visible range.
    _emaPath(canvas, ctx.fastEma, start, end, xOf, yOf, _blue);
    _emaPath(canvas, ctx.slowEma, start, end, xOf, yOf, _orange);

    // Open position levels.
    if (open != null) {
      _levelLine(canvas, size, yOf(open.entryPrice), Strings.chartEntry, _blue);
      if (open.stopPrice != null) {
        _levelLine(canvas, size, yOf(open.stopPrice!), Strings.chartStop, _red);
      }
      if (open.targetPrice != null) {
        _levelLine(canvas, size, yOf(open.targetPrice!), Strings.chartTarget, _green);
      }
      _marker(
        canvas,
        Offset(xOf(historyLen + open.entryIndex), yOf(open.entryPrice)),
        open.side,
      );
    }

    // Trade markers, revealed only after the day has finished.
    if (s.finished) {
      for (final t in s.closed) {
        final entryX = xOf(historyLen + t.entryIndex);
        final exitX = xOf(historyLen + t.exitIndex);
        _marker(canvas, Offset(entryX, yOf(t.entryPrice)), t.side);
        canvas.drawCircle(
          Offset(exitX, yOf(t.exitPrice)),
          4,
          Paint()..color = t.pnlPoints >= 0 ? _green : _red,
        );
      }
    }
  }

  void _levelLine(Canvas canvas, Size size, double y, String label, Color c) {
    final plotRight = size.width * _plotFraction;
    _dashedLine(
      canvas,
      Offset(0, y),
      Offset(plotRight, y),
      Paint()
        ..color = c.withValues(alpha: 0.7)
        ..strokeWidth = 1,
    );
    _text(canvas, label, Offset(plotRight + 4, y - 6), c);
  }

  void _emaPath(
    Canvas canvas,
    List<double> values,
    int start,
    int end,
    double Function(int) xOf,
    double Function(double) yOf,
    Color color,
  ) {
    final path = Path();
    for (var i = start; i < end; i++) {
      final p = Offset(xOf(i), yOf(values[i]));
      if (i == start) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _marker(Canvas canvas, Offset at, Side side) {
    final isBuy = side == Side.buy;
    final dy = isBuy ? 6.0 : -6.0;
    final path = Path()
      ..moveTo(at.dx, at.dy + (isBuy ? -2 : 2))
      ..lineTo(at.dx - 5, at.dy + dy)
      ..lineTo(at.dx + 5, at.dy + dy)
      ..close();
    canvas.drawPath(path, Paint()..color = isBuy ? _green : _red);
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const gap = 4.0;
    final total = (b - a).distance;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final from = a + dir * d;
      final to = a + dir * min(d + dash, total);
      canvas.drawLine(from, to, paint);
      d += dash + gap;
    }
  }

  void _text(Canvas canvas, String text, Offset at, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: TextSize.xs),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) => oldDelegate.s != s;
}
