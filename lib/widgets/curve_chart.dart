import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../data/population_point.dart';
import '../logic/population_model.dart';

/// Grafik garis tiga seri: data BPS, kurva Fibonacci, dan regresi eksponensial.
///
/// Ketuk di mana saja pada area grafik untuk memilih tahun terdekat.
class CurveChart extends StatelessWidget {
  const CurveChart({
    super.key,
    required this.points,
    required this.evaluation,
    required this.horizon,
    required this.selectedYear,
    required this.showExponential,
    required this.onYearTap,
    this.height = 258,
  });

  final List<PopulationPoint> points;
  final ModelEvaluation evaluation;
  final int horizon;
  final int selectedYear;
  final bool showExponential;
  final ValueChanged<int> onYearTap;
  final double height;

  static const double padLeft = 40;
  static const double padRight = 16;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Grafik penduduk Jawa Barat $kModelBaseYear sampai $horizon. '
          'Ketuk grafik untuk memilih tahun.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              final dx = details.localPosition.dx;
              final plotWidth = width - padLeft - padRight;
              if (plotWidth <= 0) return;
              final normalized = ((dx - padLeft) / plotWidth).clamp(0.0, 1.0);
              final year = (kModelBaseYear + normalized * (horizon - kModelBaseYear)).round();
              HapticFeedback.selectionClick();
              onYearTap(year.clamp(kModelBaseYear, horizon));
            },
            child: CustomPaint(
              size: Size(width, height),
              painter: _CurveChartPainter(
                points: points,
                evaluation: evaluation,
                horizon: horizon,
                selectedYear: selectedYear,
                showExponential: showExponential,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CurveChartPainter extends CustomPainter {
  _CurveChartPainter({
    required this.points,
    required this.evaluation,
    required this.horizon,
    required this.selectedYear,
    required this.showExponential,
  });

  final List<PopulationPoint> points;
  final ModelEvaluation evaluation;
  final int horizon;
  final int selectedYear;
  final bool showExponential;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(
      CurveChart.padLeft,
      10,
      size.width - CurveChart.padRight,
      size.height - 30,
    );
    if (plot.width <= 0 || plot.height <= 0) return;

    // Skala sumbu Y: kelipatan 10 juta dengan sedikit ruang napas.
    var minValue = double.infinity;
    var maxValue = -double.infinity;
    for (final point in points) {
      minValue = math.min(minValue, point.population.toDouble());
      maxValue = math.max(maxValue, point.population.toDouble());
    }
    for (var year = kModelBaseYear; year <= horizon; year++) {
      final fib = evaluation.fibonacciAt(year);
      minValue = math.min(minValue, fib);
      maxValue = math.max(maxValue, fib);
      if (showExponential) {
        final exp = evaluation.exponentialAt(year);
        minValue = math.min(minValue, exp);
        maxValue = math.max(maxValue, exp);
      }
    }
    const tickStep = 10000000.0;
    final yMin = math.max(0.0, ((minValue - 1000000) / tickStep).floor() * tickStep);
    final yMax = ((maxValue + 1000000) / tickStep).ceil() * tickStep;

    double xFor(num year) =>
        plot.left + (year - kModelBaseYear) / (horizon - kModelBaseYear) * plot.width;
    double yFor(num population) =>
        plot.bottom - (population - yMin) / (yMax - yMin) * plot.height;

    // --- Grid horizontal + label sumbu Y ---
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.72)
      ..strokeWidth = 1;
    final axisLabelStyle = appMono(size: 10.2, color: AppColors.textFaint, height: 1.0);
    for (var tick = yMin; tick <= yMax + 1; tick += tickStep) {
      final y = yFor(tick);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _paintText(
        canvas,
        (tick / 1000000).round().toString(),
        axisLabelStyle,
        Offset(plot.left - 8, y),
        alignRight: true,
        centerVertically: true,
      );
    }

    // --- Grid vertikal + label sumbu X ---
    final verticalGridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.32)
      ..strokeWidth = 1;
    final span = horizon - kModelBaseYear;
    final xStep = span <= 40 ? 5 : 10;
    for (var year = kModelBaseYear; year <= horizon; year += xStep) {
      final x = xFor(year);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), verticalGridPaint);
      _paintText(
        canvas,
        year.toString(),
        axisLabelStyle,
        Offset(x, plot.bottom + 11),
        centerHorizontally: true,
      );
    }

    // --- Sorotan tahun terpilih (di belakang kurva) ---
    final xSelected = xFor(selectedYear);
    if (selectedYear >= kModelBaseYear && selectedYear <= horizon) {
      _drawDashedLine(
        canvas,
        Offset(xSelected, plot.top - 2),
        Offset(xSelected, plot.bottom),
        Paint()
          ..color = AppColors.text.withValues(alpha: 0.32)
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round,
        dash: 3,
        gap: 4,
      );
    }

    // --- Kurva dan titik, digambar dalam area plot ---
    canvas.save();
    canvas.clipRect(plot.inflate(7));

    if (showExponential) {
      final expPath = Path();
      for (var year = kModelBaseYear; year <= horizon; year++) {
        final x = xFor(year);
        final y = yFor(evaluation.exponentialAt(year));
        if (year == kModelBaseYear) {
          expPath.moveTo(x, y);
        } else {
          expPath.lineTo(x, y);
        }
      }
      _drawDashedPath(
        canvas,
        expPath,
        Paint()
          ..color = AppColors.green.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
        dash: 7,
        gap: 5,
      );
    }

    // Kurva Fibonacci: sampel rapat supaya lengkungnya mulus.
    final fibPath = Path();
    const sampleStep = 0.25;
    var yearSample = kModelBaseYear.toDouble();
    var first = true;
    while (yearSample <= horizon + 1e-9) {
      final x = xFor(yearSample);
      final y = yFor(evaluation.scale * generalizedFibonacci(
            fibonacciIndexForYear(
              yearSample,
              n0: evaluation.n0,
              yearsPerTerm: evaluation.yearsPerTerm,
            ),
          ));
      if (first) {
        fibPath.moveTo(x, y);
        first = false;
      } else {
        fibPath.lineTo(x, y);
      }
      yearSample += sampleStep;
    }
    canvas.drawPath(
      fibPath,
      Paint()
        ..color = AppColors.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Garis data BPS.
    final dataPath = Path();
    for (var i = 0; i < points.length; i++) {
      final x = xFor(points[i].year);
      final y = yFor(points[i].population);
      if (i == 0) {
        dataPath.moveTo(x, y);
      } else {
        dataPath.lineTo(x, y);
      }
    }
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Titik data BPS dengan cincin warna permukaan agar tidak menumpuk.
    for (final point in points) {
      final center = Offset(xFor(point.year), yFor(point.population));
      canvas.drawCircle(center, 5.6, Paint()..color = AppColors.surface);
      canvas.drawCircle(center, 3.5, Paint()..color = AppColors.cyan);
    }

    canvas.restore();

    // --- Penanda tahun terpilih ---
    if (selectedYear >= kModelBaseYear && selectedYear <= horizon) {
      PopulationPoint? exact;
      for (final point in points) {
        if (point.year == selectedYear) {
          exact = point;
          break;
        }
      }
      if (exact != null) {
        final center = Offset(xSelected, yFor(exact.population));
        canvas.drawCircle(
          center,
          7.4,
          Paint()
            ..color = AppColors.cyan.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      final fibCenter = Offset(xSelected, yFor(evaluation.fibonacciAt(selectedYear)));
      canvas.drawCircle(fibCenter, 6.3, Paint()..color = AppColors.surface);
      canvas.drawCircle(
        fibCenter,
        4.3,
        Paint()
          ..color = AppColors.orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1,
      );

      if (showExponential) {
        final expCenter = Offset(xSelected, yFor(evaluation.exponentialAt(selectedYear)));
        canvas.drawCircle(expCenter, 5.6, Paint()..color = AppColors.surface);
        canvas.drawCircle(
          expCenter,
          3.8,
          Paint()
            ..color = AppColors.green
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9,
        );
      }
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    TextStyle style,
    Offset anchor, {
    bool alignRight = false,
    bool centerHorizontally = false,
    bool centerVertically = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    )..layout();
    var dx = anchor.dx;
    var dy = anchor.dy;
    if (alignRight) dx -= painter.width;
    if (centerHorizontally) dx -= painter.width / 2;
    if (centerVertically) dy -= painter.height / 2;
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _CurveChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.evaluation != evaluation ||
        oldDelegate.horizon != horizon ||
        oldDelegate.selectedYear != selectedYear ||
        oldDelegate.showExponential != showExponential;
  }
}

void _drawDashedPath(
  Canvas canvas,
  Path path,
  Paint paint, {
  double dash = 6,
  double gap = 4,
}) {
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final end = math.min(distance + dash, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance = end + gap;
    }
  }
}

void _drawDashedLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint, {
  double dash = 4,
  double gap = 4,
}) {
  final path = Path()
    ..moveTo(start.dx, start.dy)
    ..lineTo(end.dx, end.dy);
  _drawDashedPath(canvas, path, paint, dash: dash, gap: gap);
}

/// Baris legenda kecil untuk grafik.
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.showExponential});

  final bool showExponential;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 7,
      children: [
        const _LegendItem(color: AppColors.cyan, label: 'Penduduk BPS'),
        const _LegendItem(color: AppColors.orange, label: 'Fibonacci (terskala)'),
        if (showExponential)
          const _LegendItem(color: AppColors.green, label: 'Eksponensial (regresi)', dashed: true),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, this.dashed = false});

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dashed)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dash(color),
              const SizedBox(width: 2),
              _dash(color),
              const SizedBox(width: 2),
              _dash(color),
            ],
          )
        else
          Container(
            width: 18,
            height: 3,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontFamily: kFontSans,
            fontSize: 11.4,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
            height: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _dash(Color color) => Container(
        width: 4.5,
        height: 2.6,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1.5)),
      );
}
