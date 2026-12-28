// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ledger_models.dart';
import '../theme/pixel_theme.dart';

class PixelTrendChart extends StatelessWidget {
  const PixelTrendChart({
    super.key,
    required this.palette,
    required this.records,
  });

  final PixelPalette palette;
  final List<LedgerRecord> records;

  @override
  Widget build(BuildContext context) {
    final byDay = <String, _DayPoint>{};
    for (final r in records) {
      if (r.isStockpile) continue;
      final key = LedgerFormatters.dateOnly(r.occurredAt);
      final prev = byDay[key];
      if (prev == null) {
        byDay[key] = _DayPoint(day: key, profit: r.profit, revenue: r.price);
      } else {
        byDay[key] = _DayPoint(
          day: key,
          profit: prev.profit + r.profit,
          revenue: prev.revenue + r.price,
        );
      }
    }
    final points = byDay.values.toList()
      ..sort((a, b) => a.day.compareTo(b.day));

    return PixelBox(
      palette: palette,
      borderWidth: 3,
      shadowOffset: 4,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '每日销售收益趋势',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
              const Spacer(),
              _LegendItem(color: palette.profit, label: '净收益', ink: palette.inkSecondary),
              const SizedBox(width: 10),
              _LegendItem(color: palette.accent, label: '总售价', ink: palette.inkSecondary),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 132,
            width: double.infinity,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      '暂无销售趋势数据',
                      style: TextStyle(fontSize: 12, color: palette.inkTertiary),
                    ),
                  )
                : CustomPaint(
                    painter: _PixelChartPainter(
                      palette: palette,
                      points: points,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.ink,
  });

  final Color color;
  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: ink, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _DayPoint {
  const _DayPoint({
    required this.day,
    required this.profit,
    required this.revenue,
  });

  final String day;
  final double profit;
  final double revenue;
}

class _PixelChartPainter extends CustomPainter {
  const _PixelChartPainter({
    required this.palette,
    required this.points,
  });

  final PixelPalette palette;
  final List<_DayPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 42.0;
    const padR = 12.0;
    const padT = 10.0;
    const padB = 22.0;
    final plotW = math.max(1.0, size.width - padL - padR);
    final plotH = math.max(1.0, size.height - padT - padB);

    double minV = 0;
    double maxV = 10;
    for (final pt in points) {
      minV = math.min(minV, math.min(pt.profit, pt.revenue));
      maxV = math.max(maxV, math.max(pt.profit, pt.revenue));
    }
    final span = math.max(1.0, maxV - minV);

    double xOf(int i) => points.length == 1
        ? padL + plotW / 2
        : padL + (i / (points.length - 1)) * plotW;
    double yOf(double v) => padT + plotH - ((v - minV) / span) * plotH;

    final gridPaint = Paint()
      ..color = palette.divider
      ..strokeWidth = 1;

    for (int i = 0; i <= 2; i++) {
      final v = minV + (span * i) / 2;
      final y = yOf(v);
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '¥${v.round()}',
          style: TextStyle(
            fontSize: 10,
            color: palette.inkTertiary,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padL - tp.width - 5, y - tp.height / 2));
    }

    final revPaint = Paint()
      ..color = palette.accent.withOpacity(0.65)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final revPath = Path();
    for (int i = 0; i < points.length; i++) {
      final x = xOf(i);
      final y = yOf(points[i].revenue);
      if (i == 0) {
        revPath.moveTo(x, y);
      } else {
        revPath.lineTo(x, y);
      }
    }
    canvas.drawPath(revPath, revPaint);

    final profitPaint = Paint()
      ..color = palette.profit
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final profitPath = Path();
    for (int i = 0; i < points.length; i++) {
      final x = xOf(i);
      final y = yOf(points[i].profit);
      if (i == 0) {
        profitPath.moveTo(x, y);
      } else {
        profitPath.lineTo(x, y);
      }
    }
    canvas.drawPath(profitPath, profitPaint);

    final step = math.max(1, (points.length / 5).ceil());
    for (int i = 0; i < points.length; i++) {
      final x = xOf(i);
      final py = yOf(points[i].profit);
      final ry = yOf(points[i].revenue);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, ry), width: 6, height: 6),
        Paint()..color = palette.accent,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, py), width: 8, height: 8),
        Paint()..color = palette.border,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, py), width: 4, height: 4),
        Paint()..color = palette.profit,
      );

      if (i % step == 0 || i == points.length - 1) {
        final label = points[i].day.length >= 10
            ? points[i].day.substring(5)
            : points[i].day;
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              fontSize: 10,
              color: palette.inkTertiary,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, size.height - 16));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelChartPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.points != points;
}
