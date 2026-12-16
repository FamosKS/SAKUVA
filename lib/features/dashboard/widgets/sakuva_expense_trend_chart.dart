import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/sakuva_theme.dart';
import '../../../core/format/rupiah_formatter.dart';
import '../../financial/models/financial_models.dart';

/// Smooth linear/area chart for confirmed daily expenses.
///
/// Mirrors the refined SAKUVA Web dashboard chart language using Deep Forest
/// stroke, subtle gradient area fill, integer Rupiah Y-axis ticks, and
/// non-overlapping date labels. Never fabricates unconfirmed days as Rp0.
class SakuvaExpenseTrendChart extends StatefulWidget {
  const SakuvaExpenseTrendChart({
    super.key,
    required this.points,
    this.height = 176,
  });

  final List<TrendPoint> points;
  final double height;

  @override
  State<SakuvaExpenseTrendChart> createState() =>
      _SakuvaExpenseTrendChartState();
}

class _SakuvaExpenseTrendChartState extends State<SakuvaExpenseTrendChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant SakuvaExpenseTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.points.length) {
      _selectedIndex = null;
    }
  }

  String _formatCompactAxisRupiah(int amount) {
    if (amount <= 0) {
      return 'Rp0';
    }
    if (amount >= 1000000) {
      final double millions = amount / 1000000;
      final String formatted = millions == millions.roundToDouble()
          ? millions.round().toString()
          : millions.toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp${formatted}jt';
    }
    if (amount >= 1000) {
      final double thousands = amount / 1000;
      final String formatted = thousands == thousands.roundToDouble()
          ? thousands.round().toString()
          : thousands.toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp${formatted}rb';
    }
    return 'Rp$amount';
  }

  String _formatShortDate(String isoDate) {
    if (isoDate.length >= 10 && isoDate[4] == '-' && isoDate[7] == '-') {
      final String month = isoDate.substring(5, 7);
      final String day = isoDate.substring(8, 10);
      return '$day/$month';
    }
    return isoDate;
  }

  void _selectNearestPoint(double localX, double chartWidth) {
    if (widget.points.isEmpty) {
      return;
    }
    const double leftPad = 56;
    const double rightPad = 12;
    final double plotWidth = math.max(1, chartWidth - leftPad - rightPad);
    final double clampedX = (localX - leftPad).clamp(0, plotWidth);

    final int index = widget.points.length == 1
        ? 0
        : ((clampedX / plotWidth) * (widget.points.length - 1)).round().clamp(
            0,
            widget.points.length - 1,
          );
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<TrendPoint> points = widget.points;
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    int maxExpense = 0;
    for (final TrendPoint point in points) {
      if (point.totalExpense > maxExpense) {
        maxExpense = point.totalExpense;
      }
    }
    final int yCeiling = _niceCeiling(maxExpense);
    final TrendPoint? activePoint =
        _selectedIndex != null && _selectedIndex! < points.length
        ? points[_selectedIndex!]
        : null;

    return Column(
      key: const Key('dashboard_expense_trend_chart'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (activePoint != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: SakuvaTheme.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SakuvaTheme.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  activePoint.date,
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.labelMedium,
                    color: SakuvaTheme.mutedForeground,
                  ),
                ),
                Text(
                  RupiahFormatter.format(activePoint.totalExpense),
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.labelLarge,
                    color: SakuvaTheme.deepForest,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double chartWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 300;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (TapDownDetails details) {
                _selectNearestPoint(details.localPosition.dx, chartWidth);
              },
              onHorizontalDragUpdate: (DragUpdateDetails details) {
                _selectNearestPoint(details.localPosition.dx, chartWidth);
              },
              child: Semantics(
                label:
                    'Grafik tren pengeluaran harian untuk ${points.length} hari terkonfirmasi',
                child: SizedBox(
                  height: widget.height,
                  width: chartWidth,
                  child: CustomPaint(
                    painter: _ExpenseTrendPainter(
                      points: points,
                      yCeiling: yCeiling,
                      selectedIndex: _selectedIndex,
                      formatYAxis: _formatCompactAxisRupiah,
                      formatXAxis: _formatShortDate,
                      labelStyle: SakuvaTheme.tabularNumStyle(
                        theme.textTheme.labelSmall,
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  int _niceCeiling(int rawMax) {
    if (rawMax <= 0) {
      return 10000;
    }
    final double magnitude = math
        .pow(10, (math.log(rawMax) / math.ln10).floor())
        .toDouble();
    final double normalized = rawMax / magnitude;
    final double niceFactor = normalized <= 1.2
        ? 1.2
        : normalized <= 1.5
        ? 1.5
        : normalized <= 2.0
        ? 2.0
        : normalized <= 3.0
        ? 3.0
        : normalized <= 5.0
        ? 5.0
        : normalized <= 8.0
        ? 8.0
        : 10.0;
    return math.max(rawMax, (niceFactor * magnitude).ceil());
  }
}

class _ExpenseTrendPainter extends CustomPainter {
  const _ExpenseTrendPainter({
    required this.points,
    required this.yCeiling,
    required this.selectedIndex,
    required this.formatYAxis,
    required this.formatXAxis,
    required this.labelStyle,
  });

  final List<TrendPoint> points;
  final int yCeiling;
  final int? selectedIndex;
  final String Function(int) formatYAxis;
  final String Function(String) formatXAxis;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const double leftPad = 56;
    const double rightPad = 12;
    const double topPad = 14;
    const double bottomPad = 24;

    final double plotWidth = math.max(1, size.width - leftPad - rightPad);
    final double plotHeight = math.max(1, size.height - topPad - bottomPad);
    final double baselineY = topPad + plotHeight;

    // 1. Horizontal dashed gridlines & Rupiah Y-axis ticks (0%, 50%, 100%).
    final Paint gridPaint = Paint()
      ..color = SakuvaTheme.border
      ..strokeWidth = 1;
    final List<int> yValues = <int>[0, (yCeiling / 2).round(), yCeiling];
    for (int i = 0; i < yValues.length; i++) {
      final double fraction = i / (yValues.length - 1);
      final double y = baselineY - (fraction * plotHeight);
      _drawDashedLine(
        canvas,
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );

      final TextPainter tp = TextPainter(
        text: TextSpan(text: formatYAxis(yValues[i]), style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: leftPad - 6);
      tp.paint(canvas, Offset(leftPad - tp.width - 8, y - tp.height / 2));
    }

    // 2. Compute screen coordinates for each confirmed day.
    final List<Offset> coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final double x = points.length == 1
          ? leftPad + plotWidth / 2
          : leftPad + (i / (points.length - 1)) * plotWidth;
      final double ratio = yCeiling > 0
          ? (points[i].totalExpense / yCeiling).clamp(0.0, 1.0)
          : 0.0;
      final double y = baselineY - (ratio * plotHeight);
      coords.add(Offset(x, y));
    }

    // 3. Draw smooth monotone spline curve and soft vertical gradient fill.
    if (coords.length >= 2) {
      final Path linePath = _buildMonotonePath(coords);
      final Path areaPath = Path.from(linePath)
        ..lineTo(coords.last.dx, baselineY)
        ..lineTo(coords.first.dx, baselineY)
        ..close();

      final Paint areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            SakuvaTheme.deepForest.withValues(alpha: 0.14),
            SakuvaTheme.freshMint.withValues(alpha: 0.03),
            SakuvaTheme.freshMint.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, plotWidth, plotHeight));
      canvas.drawPath(areaPath, areaPaint);

      final Paint strokePaint = Paint()
        ..color = SakuvaTheme.deepForest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, strokePaint);
    } else if (coords.length == 1) {
      final Paint stemPaint = Paint()
        ..color = SakuvaTheme.freshMint
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(coords.first.dx, baselineY),
        coords.first,
        stemPaint,
      );
    }

    // 4. Optional active vertical guideline + data nodes.
    for (int i = 0; i < coords.length; i++) {
      final Offset c = coords[i];
      final bool isSelected = selectedIndex == i;
      if (isSelected) {
        final Paint guidePaint = Paint()
          ..color = SakuvaTheme.deepForest.withValues(alpha: 0.25)
          ..strokeWidth = 1;
        canvas.drawLine(
          Offset(c.dx, topPad),
          Offset(c.dx, baselineY),
          guidePaint,
        );
      }
      final double outerRadius = isSelected ? 5.5 : 3.8;
      final double innerRadius = isSelected ? 3.5 : 2.3;
      canvas.drawCircle(c, outerRadius, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        innerRadius,
        Paint()
          ..color = isSelected ? SakuvaTheme.warmAmber : SakuvaTheme.deepForest,
      );
    }

    // 5. Non-overlapping X-axis date labels (at most 5 evenly distributed ticks).
    final List<int> tickIndices = _selectXAxisIndices(points.length);
    for (final int idx in tickIndices) {
      final TextPainter tp = TextPainter(
        text: TextSpan(text: formatXAxis(points[idx].date), style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      double dx = coords[idx].dx - tp.width / 2;
      dx = dx.clamp(leftPad - 4, size.width - rightPad - tp.width);
      tp.paint(canvas, Offset(dx, baselineY + 6));
    }
  }

  /// Fritsch–Carlson monotone cubic spline so the curve never overshoots.
  Path _buildMonotonePath(List<Offset> pts) {
    final int n = pts.length;
    final List<double> dx = List<double>.filled(n - 1, 0);
    final List<double> dy = List<double>.filled(n - 1, 0);
    final List<double> slopes = List<double>.filled(n - 1, 0);
    for (int i = 0; i < n - 1; i++) {
      dx[i] = pts[i + 1].dx - pts[i].dx;
      dy[i] = pts[i + 1].dy - pts[i].dy;
      slopes[i] = dx[i] == 0 ? 0 : dy[i] / dx[i];
    }

    final List<double> tangents = List<double>.filled(n, 0);
    tangents[0] = slopes[0];
    tangents[n - 1] = slopes[n - 2];
    for (int i = 1; i < n - 1; i++) {
      if (slopes[i - 1] * slopes[i] <= 0) {
        tangents[i] = 0;
      } else {
        tangents[i] = (slopes[i - 1] + slopes[i]) / 2;
      }
    }

    for (int i = 0; i < n - 1; i++) {
      if (slopes[i] == 0) {
        tangents[i] = 0;
        tangents[i + 1] = 0;
      } else {
        final double a = tangents[i] / slopes[i];
        final double b = tangents[i + 1] / slopes[i];
        final double sumSq = a * a + b * b;
        if (sumSq > 9) {
          final double tau = 3 / math.sqrt(sumSq);
          tangents[i] = tau * a * slopes[i];
          tangents[i + 1] = tau * b * slopes[i];
        }
      }
    }

    final Path path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < n - 1; i++) {
      final double h = dx[i];
      final Offset p0 = pts[i];
      final Offset p1 = pts[i + 1];
      final Offset c1 = Offset(p0.dx + h / 3, p0.dy + (h / 3) * tangents[i]);
      final Offset c2 = Offset(
        p1.dx - h / 3,
        p1.dy - (h / 3) * tangents[i + 1],
      );
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p1.dx, p1.dy);
    }
    return path;
  }

  List<int> _selectXAxisIndices(int count) {
    if (count <= 5) {
      return List<int>.generate(count, (int i) => i);
    }
    final Set<int> selected = <int>{0, count - 1};
    const int steps = 4;
    for (int i = 1; i < steps; i++) {
      selected.add(((i * (count - 1)) / steps).round());
    }
    final List<int> sorted = selected.toList()..sort();
    return sorted;
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const double dashWidth = 4;
    const double dashSpace = 4;
    double x = start.dx;
    while (x < end.dx) {
      final double nextX = math.min(x + dashWidth, end.dx);
      canvas.drawLine(Offset(x, start.dy), Offset(nextX, start.dy), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _ExpenseTrendPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.yCeiling != yCeiling ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
