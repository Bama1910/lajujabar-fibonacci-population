import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../state/app_controller.dart';
import 'common.dart';

/// Kartu "Pengaturan model": data, dua slider, horizon, tombol, dan toggle.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.controller,
    required this.onAutoFit,
    required this.onReset,
  });

  final AppController controller;
  final VoidCallback onAutoFit;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pengaturan model',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'data BPS',
                style: appMono(size: 10.5, color: AppColors.textFaint, letterSpacing: 0.6),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DatasetPicker(controller: controller),
          const SizedBox(height: 8),
          _ParameterSlider(
            label: 'Tahun per suku Fibonacci',
            valueText: '${formatYearsPerTerm(controller.yearsPerTerm)} th',
            value: controller.yearsPerTerm,
            min: AppController.minYearsPerTerm,
            max: AppController.maxYearsPerTerm,
            divisions: ((AppController.maxYearsPerTerm - AppController.minYearsPerTerm) * 10).round(),
            onChanged: (value) {
              HapticFeedback.selectionClick();
              controller.setYearsPerTerm(value);
            },
          ),
          _ParameterSlider(
            label: 'Indeks awal n₀',
            valueText: formatIndex(controller.n0),
            value: controller.n0,
            min: AppController.minN0,
            max: AppController.maxN0,
            divisions: ((AppController.maxN0 - AppController.minN0) * 20).round(),
            onChanged: (value) {
              HapticFeedback.selectionClick();
              controller.setN0(value);
            },
          ),
          const SizedBox(height: 2),
          _HorizonRow(controller: controller),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final fitButton = FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onAutoFit();
                },
                child: const Text(
                  'Cocokkan otomatis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              final resetButton = OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onReset();
                },
                child: const Text('Reset'),
              );

              // Di layar sempit, tombol ditumpuk agar label tidak terpotong.
              if (constraints.maxWidth < 284) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    fitButton,
                    const SizedBox(height: 8),
                    resetButton,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: fitButton),
                  const SizedBox(width: 10),
                  resetButton,
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          _ExponentialToggle(
            value: controller.showExponential,
            onChanged: (value) {
              HapticFeedback.selectionClick();
              controller.setShowExponential(value);
            },
          ),
        ],
      ),
    );
  }
}

class _DatasetPicker extends StatelessWidget {
  const _DatasetPicker({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Data: ${controller.labelFor(controller.mode)}',
      child: PopupMenuButton<SeriesMode>(
        tooltip: 'Pilih cakupan data',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        color: AppColors.surfaceAlt,
        onSelected: (mode) {
          HapticFeedback.selectionClick();
          controller.setMode(mode);
        },
        itemBuilder: (context) {
          return [
            for (final mode in SeriesMode.values)
              PopupMenuItem<SeriesMode>(
                value: mode,
                height: 62,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: mode == controller.mode
                          ? const Icon(Icons.check_rounded, size: 17, color: AppColors.cyan)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.labelFor(mode),
                            style: TextStyle(
                              fontFamily: kFontSans,
                              fontSize: 12.8,
                              fontWeight: mode == controller.mode ? FontWeight.w700 : FontWeight.w600,
                              color: AppColors.text,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            controller.descriptionFor(mode),
                            style: const TextStyle(
                              fontFamily: kFontSans,
                              fontSize: 10.8,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ];
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
          decoration: BoxDecoration(
            color: AppColors.bg.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.dataset_outlined, size: 17, color: AppColors.cyan),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Data',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 10.3,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textFaint,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.labelFor(controller.mode),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 12.8,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded, size: 20, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParameterSlider extends StatelessWidget {
  const _ParameterSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  height: 1.2,
                ),
              ),
            ),
            Text(
              valueText,
              style: appMono(size: 13, weight: FontWeight.w500, color: AppColors.text, height: 1.2),
            ),
          ],
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 32,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackShape: const RoundedRectSliderTrackShape(),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5, elevation: 0, pressedElevation: 0),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
              semanticFormatterCallback: (v) => '$label $valueText',
            ),
          ),
        ),
      ],
    );
  }
}

class _HorizonRow extends StatelessWidget {
  const _HorizonRow({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Proyeksi sampai tahun',
                style: TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  height: 1.25,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Tahun yang dicek: 2000–2050',
                style: TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 10.4,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textFaint,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        AppIconButton(
          icon: Icons.remove_rounded,
          tooltip: 'Kurangi horizon',
          size: 36,
          onTap: controller.horizon > AppController.minHorizon
              ? () {
                  HapticFeedback.selectionClick();
                  controller.setHorizon(controller.horizon - 1);
                }
              : null,
        ),
        SizedBox(
          width: 46,
          child: Text(
            '${controller.horizon}',
            textAlign: TextAlign.center,
            style: appMono(size: 14.5, weight: FontWeight.w500, color: AppColors.text, letterSpacing: -0.2),
          ),
        ),
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Tambah horizon',
          size: 36,
          onTap: controller.horizon < AppController.maxHorizon
              ? () {
                  HapticFeedback.selectionClick();
                  controller.setHorizon(controller.horizon + 1);
                }
              : null,
        ),
      ],
    );
  }
}

class _ExponentialToggle extends StatelessWidget {
  const _ExponentialToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: value,
      label: 'Tampilkan pembanding eksponensial',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? AppColors.cyan.withValues(alpha: 0.2) : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: value ? AppColors.cyan : AppColors.borderStrong,
                    width: 1.4,
                  ),
                ),
                child: value
                    ? const Icon(Icons.check_rounded, size: 14, color: AppColors.cyan)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tampilkan pembanding eksponensial',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 12.6,
                    fontWeight: FontWeight.w500,
                    color: value ? AppColors.text : AppColors.textMuted,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
