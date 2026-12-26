import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/population_point.dart';
import '../logic/population_model.dart';
import '../state/app_controller.dart';
import 'common.dart';

/// Kartu "Cek tahun": masukkan tahun (2000–2050), lihat penduduknya.
///
/// Tahun historis menampilkan data BPS (atau interpolasi linear bila tahun
/// tidak punya titik), sedangkan tahun setelah data terakhir menampilkan
/// proyeksi model. Tahun 2027 menjadi pilihan awal.
class YearLookupCard extends StatefulWidget {
  const YearLookupCard({super.key, required this.controller});

  final AppController controller;

  @override
  State<YearLookupCard> createState() => _YearLookupCardState();
}

class _YearLookupCardState extends State<YearLookupCard> {
  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  late int _syncedYear;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _syncedYear = widget.controller.selectedYear;
    _textController = TextEditingController(text: '$_syncedYear');
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant YearLookupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final year = widget.controller.selectedYear;
    if (year != _syncedYear) {
      _syncedYear = year;
      final text = '$year';
      if (_textController.text != text) {
        _textController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
      _errorText = null;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) return;
    final raw = _textController.text;
    final parsed = int.tryParse(raw);
    if (raw.length == 4 && parsed != null && parsed >= kMinQueryYear && parsed <= kMaxQueryYear) {
      if (parsed != _syncedYear) _applyYear(parsed);
    } else {
      // Tinggalkan kolom dengan teks yang tidak valid -> kembalikan ke tahun aktif.
      final active = '${widget.controller.selectedYear}';
      _textController.value = TextEditingValue(
        text: active,
        selection: TextSelection.collapsed(offset: active.length),
      );
      if (_errorText != null) {
        setState(() => _errorText = null);
      }
    }
  }

  void _applyYear(int year) {
    _syncedYear = year;
    if (_errorText != null) {
      setState(() => _errorText = null);
    }
    widget.controller.selectYear(year);
  }

  void _handleChanged(String raw) {
    if (raw.length == 4) {
      final parsed = int.tryParse(raw);
      if (parsed == null || parsed < kMinQueryYear || parsed > kMaxQueryYear) {
        setState(() => _errorText = 'Tahun di luar rentang $kMinQueryYear–$kMaxQueryYear.');
        return;
      }
      _applyYear(parsed);
    } else if (_errorText != null) {
      setState(() => _errorText = null);
    }
  }

  void _handleSubmitted(String raw) {
    final parsed = int.tryParse(raw);
    if (raw.length != 4 || parsed == null) {
      setState(() => _errorText = 'Tahun harus 4 digit ($kMinQueryYear–$kMaxQueryYear).');
      return;
    }
    if (parsed < kMinQueryYear || parsed > kMaxQueryYear) {
      setState(() => _errorText = 'Tahun di luar rentang $kMinQueryYear–$kMaxQueryYear.');
      return;
    }
    _applyYear(parsed);
    _focusNode.unfocus();
  }

  void _chooseQuickYear(int year) {
    HapticFeedback.selectionClick();
    _focusNode.unfocus();
    _textController.value = TextEditingValue(
      text: '$year',
      selection: TextSelection.collapsed(offset: 4),
    );
    _applyYear(year);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final result = controller.lookupYear(controller.selectedYear);

    // Chip cepat mengikuti data aktif: pada mode Sensus & SUPAS, data terakhir
    // adalah 2020 sehingga tidak ada chip 2026 yang menyesatkan.
    final quickYears = <int>{2020, controller.latestPoint.year, 2027}.toList()..sort();

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cek tahun',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Masukkan tahun, lihat penduduknya',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 11.8,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _YearField(
                controller: _textController,
                focusNode: _focusNode,
                onChanged: _handleChanged,
                onSubmitted: _handleSubmitted,
              ),
            ],
          ),
          if (_errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.error_outline_rounded, size: 14, color: AppColors.danger),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 11.3,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final year in quickYears)
                _QuickChip(
                  label: year == 2027 ? '2027 · prediksi' : '$year',
                  selected: controller.selectedYear == year,
                  accent: year == 2027 ? AppColors.orange : null,
                  onTap: () => _chooseQuickYear(year),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          _YearResult(
            result: result,
            evaluation: controller.evaluation,
            showExponential: controller.showExponential,
          ),
        ],
      ),
    );
  }
}

class _YearField extends StatelessWidget {
  const _YearField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: 'Tahun yang ingin dicek',
      child: SizedBox(
        width: 94,
        height: 46,
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          textAlign: TextAlign.center,
          maxLength: 4,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          style: appMono(
            size: 17,
            weight: FontWeight.w500,
            color: AppColors.text,
            letterSpacing: 1.4,
          ),
          cursorColor: AppColors.cyan,
          cursorWidth: 1.6,
          cursorHeight: 19,
          decoration: InputDecoration(
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: AppColors.bg.withValues(alpha: 0.62),
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            hintText: '2027',
            hintStyle: appMono(size: 17, color: AppColors.textFaint, letterSpacing: 1.4),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderStrong),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cyan, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accent ?? AppColors.cyan;
    final fg = selected ? tone : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Pilih tahun $label',
      child: Material(
        color: selected ? tone.withValues(alpha: 0.14) : AppColors.surfaceAlt.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(
            color: selected ? tone.withValues(alpha: 0.55) : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: kFontSans,
                fontSize: 11.4,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: fg,
                height: 1.15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _YearResult extends StatelessWidget {
  const _YearResult({
    required this.result,
    required this.evaluation,
    required this.showExponential,
  });

  final YearLookupResult result;
  final ModelEvaluation evaluation;
  final bool showExponential;

  @override
  Widget build(BuildContext context) {
    final isModel = result.isModel;
    final isInterpolated = result.kind == YearLookupKind.interpolasi;
    final exact = result.exactPoint;

    final String eyebrow;
    final String badge;
    final Color badgeColor;
    final double headline;
    final String precisionLine;

    if (isModel) {
      eyebrow = 'Perkiraan penduduk ${result.year}';
      badge = 'Proyeksi Fibonacci';
      badgeColor = AppColors.orange;
      headline = result.fibPopulation;
      precisionLine = '≈ ${formatIntId(result.primaryPopulation)} jiwa';
    } else if (isInterpolated) {
      eyebrow = 'Perkiraan penduduk ${result.year}';
      badge = 'Interpolasi linear';
      badgeColor = AppColors.textMuted;
      headline = result.interpolatedPopulation!.toDouble();
      precisionLine = '≈ ${formatIntId(result.primaryPopulation)} jiwa';
    } else {
      eyebrow = 'Penduduk Jawa Barat ${result.year}';
      badge = exact!.category.label;
      badgeColor = exact.category == DataCategory.proyeksi ? AppColors.amber : AppColors.cyan;
      headline = exact.population.toDouble();
      precisionLine = '${formatIntId(exact.population)} jiwa';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                eyebrow,
                style: const TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 12.8,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TagPill(label: badge, color: badgeColor, dense: true),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatJuta(headline),
                  style: const TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 43,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    letterSpacing: -1.6,
                    color: AppColors.text,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
            const Padding(
              padding: EdgeInsets.only(bottom: 5),
              child: Text(
                'juta jiwa',
                style: TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          precisionLine,
          style: appMono(size: 12, color: AppColors.textFaint, letterSpacing: 0.1),
        ),
        const SizedBox(height: 13),
        if (result.delta != null && result.previousPoint != null)
          _DeltaBox(
            isModel: isModel,
            year: result.year,
            delta: result.delta!,
            deltaPercent: result.deltaPercent!,
            baseline: result.previousPoint!,
            isInterpolated: isInterpolated,
          )
        else if (exact != null)
          _SourceLine(text: exact.source, icon: Icons.book_outlined),
        if (isInterpolated && result.lowerPoint != null && result.upperPoint != null && result.previousPoint != null) ...[
          if (result.previousPoint!.year != result.lowerPoint!.year) ...[
            const SizedBox(height: 7),
            _SourceLine(
              text: 'Dari data ${result.lowerPoint!.year} ke ${result.upperPoint!.year}.',
              icon: Icons.straighten_rounded,
            ),
          ] else ...[
            const SizedBox(height: 7),
            _SourceLine(
              text: 'Interpolasi antara data ${result.lowerPoint!.year} dan ${result.upperPoint!.year}.',
              icon: Icons.straighten_rounded,
            ),
          ],
        ],
        if (!isModel && exact != null && result.delta != null) ...[
          const SizedBox(height: 8),
          _SourceLine(text: exact.source, icon: Icons.book_outlined),
        ],
        if (isModel) ...[
          if (showExponential) ...[
            const SizedBox(height: 10),
            _ExponentialStrip(
              fibPopulation: result.fibPopulation,
              expPopulation: result.expPopulation,
            ),
          ],
        ] else ...[
          const SizedBox(height: 11),
          _ModelComparisonStrip(
            fibPopulation: result.fibPopulation,
            expPopulation: result.expPopulation,
            showExponential: showExponential,
          ),
        ],
      ],
    );
  }
}

class _DeltaBox extends StatelessWidget {
  const _DeltaBox({
    required this.isModel,
    required this.year,
    required this.delta,
    required this.deltaPercent,
    required this.baseline,
    required this.isInterpolated,
  });

  final bool isModel;
  final int year;
  final double delta;
  final double deltaPercent;
  final PopulationPoint baseline;
  final bool isInterpolated;

  @override
  Widget build(BuildContext context) {
    final accent = isModel ? AppColors.orange : AppColors.cyan;
    final rising = delta >= 0;
    final verb = rising ? 'Naik' : 'Turun';
    final amount = '${formatSignedJuta(delta)} juta jiwa (${formatSignedPercent(deltaPercent)})';
    final String contextText;
    if (isModel) {
      contextText = 'dibanding data terakhir ${baseline.year}.';
    } else if (isInterpolated) {
      contextText = 'dari titik data ${baseline.year}.';
    } else {
      contextText = 'dibanding titik sebelumnya (${baseline.year}).';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: BoxDecoration(
        color: isModel ? AppColors.orange.withValues(alpha: 0.075) : AppColors.surfaceAlt.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isModel ? AppColors.orange.withValues(alpha: 0.24) : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              rising ? Icons.trending_up_rounded : Icons.trending_down_rounded,
              size: 17,
              color: accent,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w500,
                  height: 1.42,
                  color: AppColors.textMuted,
                ),
                children: [
                  TextSpan(
                    text: '$verb $amount ',
                    style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: contextText),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 13.5, color: AppColors.textFaint),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 11.3,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: AppColors.textFaint,
            ),
          ),
        ),
      ],
    );
  }
}

class _ExponentialStrip extends StatelessWidget {
  const _ExponentialStrip({required this.fibPopulation, required this.expPopulation});

  final double fibPopulation;
  final double expPopulation;

  @override
  Widget build(BuildContext context) {
    final gap = expPopulation - fibPopulation;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembanding eksponensial',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatJuta(expPopulation)} juta',
                  style: const TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.green,
                    height: 1.2,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 38,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: AppColors.border,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selisih eksp. − Fibonacci',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatSignedJuta(gap)} juta',
                  style: appMono(size: 14, weight: FontWeight.w500, color: AppColors.text, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelComparisonStrip extends StatelessWidget {
  const _ModelComparisonStrip({
    required this.fibPopulation,
    required this.expPopulation,
    required this.showExponential,
  });

  final double fibPopulation;
  final double expPopulation;
  final bool showExponential;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PEMBANDING MODEL',
          style: appMono(
            size: 9.8,
            weight: FontWeight.w500,
            color: AppColors.textFaint,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _ModelMiniBox(
                label: 'Fibonacci',
                value: '${formatJuta(fibPopulation)} juta',
                color: AppColors.orange,
              ),
            ),
            if (showExponential) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _ModelMiniBox(
                  label: 'Eksponensial',
                  value: '${formatJuta(expPopulation)} juta',
                  color: AppColors.green,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ModelMiniBox extends StatelessWidget {
  const _ModelMiniBox({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 8, 10, 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 2.5, color: color, margin: const EdgeInsets.only(right: 5)),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 10.6,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
