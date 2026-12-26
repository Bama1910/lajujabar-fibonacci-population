import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/population_point.dart';
import '../state/app_controller.dart';
import '../widgets/common.dart';

/// Halaman "Data": tabel penduduk, asal angka, dan rumus.
class DataPage extends StatelessWidget {
  const DataPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final activeYears = controller.activePoints.map((p) => p.year).toSet();
    final isCensusMode = controller.mode == SeriesMode.sensus;
    final latest = controller.latestPoint;

    return ListView(
      key: const PageStorageKey<String>('data-page'),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        const AppHeader(
          eyebrow: 'Data & sumber',
          title: 'Data dan rumus',
        ),
        const SizedBox(height: 8),
        const Text(
          'Semua angka penduduk berasal dari satu berkas CSV di dalam aplikasi. '
          'Halaman ini menjelaskan dari mana angkanya dan bagaimana kurvanya dihitung.',
          style: TextStyle(
            fontFamily: kFontSans,
            fontSize: 12.8,
            fontWeight: FontWeight.w500,
            height: 1.55,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        _buildSummaryCard(latest, isCensusMode),
        const SizedBox(height: 12),
        _buildTableCard(activeYears),
        const SizedBox(height: 12),
        const _ProvenanceCard(),
        const SizedBox(height: 12),
        const _FormulasCard(),
      ],
    );
  }

  Widget _buildSummaryCard(PopulationPoint latest, bool isCensusMode) {
    final first = controller.activePoints.first;
    final last = controller.activePoints.last;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ringkasan data aktif',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.text,
                  ),
                ),
              ),
              TagPill(
                label: !controller.hasCensusSubset
                    ? 'Semua data'
                    : (isCensusMode ? 'Mode Sensus & SUPAS' : 'Mode lengkap'),
                color: isCensusMode && controller.hasCensusSubset
                    ? AppColors.amber
                    : AppColors.cyan,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  label: 'Titik aktif',
                  value: '${controller.activePointCount}',
                  caption: '${first.year}–${last.year}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryTile(
                  label: 'Data terakhir',
                  value: '${formatJuta(latest.population.toDouble())} jt',
                  caption: '${latest.year} · ${latest.category.label}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  label: 'CAGR data aktif',
                  value: '${formatPercent(controller.cagrPercent)}/th',
                  caption: 'majemuk ${first.year}–${last.year}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryTile(
                  label: 'Laju Fibonacci',
                  value: '${formatPercent(controller.evaluation.fibAnnualRatePercent)}/th',
                  caption: 'L = ${formatYearsPerTerm(controller.yearsPerTerm)} th/suku',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTableCard(Set<int> activeYears) {
    final rows = controller.allPoints;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text(
                  'Tabel penduduk Jawa Barat',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.text,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  '${rows.length} baris · jiwa',
                  style: appMono(size: 10.3, color: AppColors.textFaint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bg.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(
                          'TAHUN',
                          style: appMono(
                            size: 9.5,
                            weight: FontWeight.w500,
                            color: AppColors.textFaint,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'PENDUDUK',
                          textAlign: TextAlign.right,
                          style: appMono(
                            size: 9.5,
                            weight: FontWeight.w500,
                            color: AppColors.textFaint,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 96,
                        child: Text(
                          'JENIS',
                          style: appMono(
                            size: 9.5,
                            weight: FontWeight.w500,
                            color: AppColors.textFaint,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.border),
                  Builder(
                    builder: (context) {
                      final point = rows[i];
                      final active = activeYears.contains(point.year);
                      final dim = !active;
                      final categoryColor = switch (point.category) {
                        DataCategory.sensus => AppColors.cyan,
                        DataCategory.supas => AppColors.green,
                        DataCategory.proyeksi => AppColors.amber,
                      };
                      final row = Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 48,
                              child: Text(
                                '${point.year}',
                                style: appMono(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: active ? AppColors.text : AppColors.textFaint,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  formatIntId(point.population),
                                  style: appMono(
                                    size: 12.4,
                                    weight: FontWeight.w500,
                                    color: active ? AppColors.text : AppColors.textFaint,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            SizedBox(
                              width: 96,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: TagPill(
                                    label: point.category.label,
                                    color: dim ? AppColors.textFaint : categoryColor,
                                    dense: true,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                      return dim ? Opacity(opacity: 0.55, child: row) : row;
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value, required this.caption});

  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.82)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 10.8,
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
              value,
              style: const TextStyle(
                fontFamily: kFontSans,
                fontSize: 17.5,
                fontWeight: FontWeight.w700,
                height: 1.15,
                letterSpacing: -0.35,
                color: AppColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: appMono(size: 10.1, color: AppColors.textFaint, height: 1.25),
          ),
        ],
      ),
    );
  }
}

class _ProvenanceCard extends StatelessWidget {
  const _ProvenanceCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('Asal angka'),
          const SizedBox(height: 10),
          const _Bullet(
            icon: Icons.account_balance_outlined,
            color: AppColors.cyan,
            text:
                'Sumber utama adalah Badan Pusat Statistik (BPS). Rincian publikasi untuk setiap tahun '
                'tercantum pada kolom "sumber" di tabel dan di berkas CSV.',
          ),
          const SizedBox(height: 10),
          const _Bullet(
            icon: Icons.map_outlined,
            color: AppColors.cyan,
            text: 'Angka yang dipakai adalah agregat Provinsi Jawa Barat (satu nilai per tahun).',
          ),
          const SizedBox(height: 10),
          const _Bullet(
            icon: Icons.description_outlined,
            color: AppColors.green,
            text:
                'Data dibundel sebagai assets/data/penduduk_jabar.csv dengan kolom tahun, jumlah_jiwa, jenis, '
                'sumber. Untuk memakai CSV lain, timpa berkas itu dengan format yang sama lalu build ulang.',
          ),
        ],
      ),
    );
  }
}

class _FormulasCard extends StatelessWidget {
  const _FormulasCard();

  static const _items = <_FormulaItem>[
    _FormulaItem(
      title: 'Indeks waktu',
      formula: 'n(t) = n₀ + (t − 2000) / L',
      note: 't = tahun, n₀ = indeks awal, L = berapa tahun untuk satu suku Fibonacci.',
    ),
    _FormulaItem(
      title: 'Fibonacci kontinu',
      formula: 'G(n) = (φ^n − |ψ|^n · cos(πn)) / √5',
      note: 'φ = (1 + √5)/2 dan ψ = (1 − √5)/2. Untuk n bilangan bulat, G(n) sama persis dengan F(n).',
    ),
    _FormulaItem(
      title: 'Skala',
      formula: 'k = exp( mean( ln P_i − ln G(n_i) ) )\nP_Fib(t) = k · G(n(t))',
      note: 'Satu faktor skala k menyesuaikan tinggi kurva dengan data; bentuk kurvanya tetap Fibonacci.',
    ),
    _FormulaItem(
      title: 'Regresi eksponensial',
      formula: 'ln P = a + b · (t − 2000)',
      note: 'Kuadrat terkecil pada log populasi. Laju tahunan = e^b − 1; ekuivalen dengan garis lurus di kertas semilog.',
    ),
    _FormulaItem(
      title: 'Pencocokan otomatis',
      formula: 'n₀ ∈ [1,00; 4,00] langkah 0,05\nL  ∈ [20,0; 55,0] langkah 0,1',
      note: 'Grid search yang meminimalkan MAPE. Di setiap pasangan, k dihitung ulang secara optimal.',
    ),
    _FormulaItem(
      title: 'Metrik kesalahan',
      formula: 'RMSE = √( Σ(P̂ − P)² / m )\nMAPE = (100 / m) · Σ |P̂ − P| / P',
      note: 'P̂ = nilai model, P = nilai data, m = jumlah titik aktif. RMSE dalam jiwa; MAPE dalam persen.',
    ),
    _FormulaItem(
      title: 'Laju setara',
      formula: 'r_Fib = ln(φ) / L',
      note: 'Pertumbuhan majemuk per tahun yang setara dengan satu suku Fibonacci setiap L tahun.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('Rumus yang dipakai'),
          const SizedBox(height: 4),
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${i + 1}'.padLeft(2, '0'),
                        style: appMono(size: 10.2, color: AppColors.orange, weight: FontWeight.w500),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _items[i].title,
                          style: const TextStyle(
                            fontFamily: kFontSans,
                            fontSize: 12.8,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                    decoration: BoxDecoration(
                      color: AppColors.bg.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        _items[i].formula,
                        style: appMono(size: 11.4, color: AppColors.text, height: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _items[i].note,
                    style: const TextStyle(
                      fontFamily: kFontSans,
                      fontSize: 11.4,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FormulaItem {
  const _FormulaItem({required this.title, required this.formula, required this.note});

  final String title;
  final String formula;
  final String note;
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: kFontSans,
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: AppColors.text,
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.5),
          child: Icon(icon, size: 14.5, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 12.1,
              fontWeight: FontWeight.w500,
              height: 1.58,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
