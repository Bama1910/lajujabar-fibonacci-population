import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../logic/population_model.dart';
import '../state/app_controller.dart';
import 'common.dart';
import 'curve_chart.dart';

/// Kartu "Kurva": legenda, grafik interaktif, dan metrik evaluasi.
class CurveCard extends StatelessWidget {
  const CurveCard({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final evaluation = controller.evaluation;

    const hint = 'Ketuk grafik untuk memilih tahun.';

    final metrics = <_MetricData>[
      _MetricData('RMSE Fibonacci', '${formatDecimalId(evaluation.rmseFib / 1000000)} juta'),
      _MetricData('MAPE Fibonacci', formatPercent(evaluation.mapeFib)),
      if (controller.showExponential) ...[
        _MetricData('RMSE eksponensial', '${formatDecimalId(evaluation.rmseExp / 1000000)} juta'),
        _MetricData('MAPE eksponensial', formatPercent(evaluation.mapeExp)),
      ],
      _MetricData('Laju setara φ/langkah', '${formatPercent(evaluation.fibAnnualRatePercent)}/th'),
      if (controller.showExponential)
        _MetricData('Laju regresi eksp.', '${formatPercent(evaluation.expAnnualRatePercent)}/th'),
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'Kurva',
                style: TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              Text(
                '$kModelBaseYear–${controller.horizon} · juta jiwa',
                style: appMono(size: 10.4, color: AppColors.textFaint, letterSpacing: 0.1),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ChartLegend(showExponential: controller.showExponential),
          const SizedBox(height: 4),
          CurveChart(
            points: controller.activePoints,
            evaluation: evaluation,
            horizon: controller.horizon,
            selectedYear: controller.selectedYear,
            showExponential: controller.showExponential,
            onYearTap: (year) {
              HapticFeedback.selectionClick();
              controller.selectYear(year);
            },
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 10.8,
              fontWeight: FontWeight.w500,
              height: 1.45,
              color: AppColors.textFaint,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 9.0;
              final tileWidth = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final metric in metrics)
                    SizedBox(
                      width: tileWidth,
                      child: _MetricTile(data: metric),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricData {
  const _MetricData(this.title, this.value);

  final String title;
  final String value;
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.data});

  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.82)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 11.1,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: const TextStyle(
                fontFamily: kFontSans,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.15,
                letterSpacing: -0.35,
                color: AppColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
