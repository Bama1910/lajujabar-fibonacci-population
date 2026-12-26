import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../algorithms/fibonacci_benchmark.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

enum _FibMethod { rekursif, iteratif }

/// Halaman "Algoritma": membandingkan fibonacciRecursive() dan
/// fibonacciIterative() secara nyata — nilai, waktu, jumlah panggilan,
/// pohon panggilan, dan tabel benchmark.
class AlgorithmsPage extends StatefulWidget {
  const AlgorithmsPage({super.key});

  @override
  State<AlgorithmsPage> createState() => _AlgorithmsPageState();
}

class _AlgorithmsPageState extends State<AlgorithmsPage> {
  static const int _minN = 5;
  static const int _maxRecursiveN = 32;
  static const int _maxIterativeN = 42;
  static const List<int> _benchmarkN = <int>[10, 15, 20, 25, 30];

  _FibMethod _method = _FibMethod.rekursif;
  int _n = 24;

  FibonacciMeasurement? _measurement;
  bool _measuring = true;
  int _requestId = 0;
  Timer? _debounce;
  String? _measureError;

  List<FibonacciMeasurement>? _benchmark;
  bool _benchmarkRunning = true;
  String? _benchmarkError;

  int get _maxN => _method == _FibMethod.rekursif ? _maxRecursiveN : _maxIterativeN;

  @override
  void initState() {
    super.initState();
    _requestMeasure();
    _runBenchmark();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _setN(int value, {bool debounce = false}) {
    final next = value.clamp(_minN, _maxN);
    if (next != _n) {
      setState(() => _n = next);
    }
    _requestMeasure(delay: debounce ? const Duration(milliseconds: 160) : Duration.zero);
  }

  void _setMethod(_FibMethod method) {
    if (method == _method) return;
    HapticFeedback.selectionClick();
    setState(() {
      _method = method;
      if (_n > _maxN) _n = _maxN;
    });
    // Pengukuran yang sama sudah memuat waktu rekursif dan iteratif,
    // kecuali n > 32 yang hanya mengukur versi iteratif.
    final current = _measurement;
    final needsMeasure = current == null ||
        (_method == _FibMethod.rekursif && current.recursiveNanos < 0);
    if (needsMeasure) {
      _requestMeasure();
    }
  }

  void _requestMeasure({Duration delay = Duration.zero}) {
    _debounce?.cancel();
    final requestId = ++_requestId;
    if (delay == Duration.zero) {
      _runMeasure(requestId);
    } else {
      _debounce = Timer(delay, () => _runMeasure(requestId));
    }
  }

  Future<void> _runMeasure(int requestId) async {
    final n = _n;
    setState(() {
      _measuring = true;
      _measurement = null;
      _measureError = null;
    });

    try {
      final result = await measureFibonacci(
        n: n,
        measureRecursive: n <= _maxRecursiveN,
        measureIterative: true,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _measurement = result;
        _measuring = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _measuring = false;
        _measureError = 'Pengukuran gagal: $error';
      });
    }
  }

  Future<void> _runBenchmark() async {
    if (!_benchmarkRunning) {
      setState(() {
        _benchmarkRunning = true;
        _benchmarkError = null;
      });
    }
    try {
      final rows = <FibonacciMeasurement>[];
      for (final n in _benchmarkN) {
        rows.add(await measureFibonacci(n: n));
      }
      if (!mounted) return;
      setState(() {
        _benchmark = rows;
        _benchmarkRunning = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _benchmarkRunning = false;
        _benchmarkError = 'Benchmark gagal: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const PageStorageKey<String>('algorithms-page'),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        const AppHeader(
          eyebrow: 'Di balik layar · Fibonacci',
          title: 'Menghitung Fibonacci, dua cara',
        ),
        const SizedBox(height: 8),
        const Text(
          'F(n) yang dihasilkan sama, tetapi biayanya jauh berbeda. Geser indeks n, '
          'lalu bandingkan panggilan rekursif naif dengan satu putaran iteratif.',
          style: TextStyle(
            fontFamily: kFontSans,
            fontSize: 12.8,
            fontWeight: FontWeight.w500,
            height: 1.55,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        _buildExplorerCard(),
        const SizedBox(height: 12),
        _buildBenchmarkCard(),
        const SizedBox(height: 12),
        _buildCallTreeCard(),
        const SizedBox(height: 12),
        _buildCodeCard(
          title: 'Rekursif naif',
          badge: 'O(2^n)',
          badgeColor: AppColors.orange,
          file: 'fibonacciRecursive(int n)',
          code: 'int fibonacciRecursive(int n) {\n'
              '  if (n < 2) return n;\n'
              '  return fibonacciRecursive(n - 1)\n'
              '      + fibonacciRecursive(n - 2);\n'
              '}',
          notes: const [
            'Waktu: T(n) = T(n−1) + T(n−2) + O(1), sehingga O(2^n). Batas yang lebih tajam adalah Θ(φ^n) dengan φ ≈ 1,618.',
            'Jumlah panggilan: C(n) = 2·F(n+1) − 1. Untuk n = 30, satu nilai saja memerlukan 2.692.537 panggilan fungsi.',
            'Ruang: O(n), sedalam tumpukan rekursi. Tidak ada memoization, jadi subtugas yang sama dihitung berkali-kali.',
          ],
        ),
        const SizedBox(height: 12),
        _buildCodeCard(
          title: 'Iteratif',
          badge: 'O(n)',
          badgeColor: AppColors.green,
          file: 'fibonacciIterative(int n)',
          code: 'int fibonacciIterative(int n) {\n'
              '  if (n < 2) return n;\n'
              '  var previous = 0;\n'
              '  var current = 1;\n'
              '  for (var i = 2; i <= n; i++) {\n'
              '    final next = previous + current;\n'
              '    previous = current;\n'
              '    current = next;\n'
              '  }\n'
              '  return current;\n'
              '}',
          notes: const [
            'Waktu: O(n) — hanya n − 1 penjumlahan dan satu perulangan sederhana. Untuk n = 30, cukup 29 penjumlahan.',
            'Ruang: O(1) — dua variabel bantu (previous dan current), tanpa tumpukan rekursi.',
            'Dipakai juga untuk menghitung C(n) = 2·F(n+1) − 1 dan nilai pada tabel benchmark.',
          ],
        ),
      ],
    );
  }

  Widget _buildExplorerCard() {
    final m = _measurement;
    final isRecursive = _method == _FibMethod.rekursif;
    final accent = isRecursive ? AppColors.orange : AppColors.green;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Uji satu indeks',
            style: TextStyle(
              fontFamily: kFontSans,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 11),
          _MethodToggle(method: _method, onChanged: _setMethod),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Indeks n',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 12.6,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Text(
                'rentang $_minN–$_maxN',
                style: appMono(size: 10.6, color: AppColors.textFaint),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              AppIconButton(
                icon: Icons.remove_rounded,
                tooltip: 'Kurangi n',
                onTap: _n > _minN ? () {
                  HapticFeedback.selectionClick();
                  _setN(_n - 1);
                } : null,
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$_n',
                    style: appMono(
                      size: 34,
                      weight: FontWeight.w500,
                      color: AppColors.text,
                      height: 1.0,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ),
              AppIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Tambah n',
                onTap: _n < _maxN ? () {
                  HapticFeedback.selectionClick();
                  _setN(_n + 1);
                } : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Slider(
            value: _n.toDouble(),
            min: _minN.toDouble(),
            max: _maxN.toDouble(),
            divisions: _maxN - _minN,
            label: 'n = $_n',
            onChanged: (value) => _setN(value.round(), debounce: true),
            onChangeEnd: (value) => _setN(value.round()),
            semanticFormatterCallback: (value) => 'Indeks n ${value.round()}',
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final quick in isRecursive
                  ? const <int>[10, 15, 20, 25, 30]
                  : const <int>[10, 20, 30, 40])
                _QuickN(
                  label: '$quick',
                  selected: _n == quick,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _setN(quick);
                  },
                ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 15),
          if (_measureError != null)
            Text(
              _measureError!,
              style: const TextStyle(
                fontFamily: kFontSans,
                fontSize: 12,
                color: AppColors.danger,
              ),
            )
          else if (_measuring || m == null)
            SizedBox(
              height: 142,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Menghitung F($_n) di isolate terpisah…',
                      style: const TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 11.8,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _ResultBlock(measurement: m, method: _method, accent: accent),
        ],
      ),
    );
  }

  Widget _buildBenchmarkCard() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tabel benchmark',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: AppColors.text,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Waktu rata-rata per panggilan, diukur langsung di perangkat ini.',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 11.6,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Ukur ulang benchmark',
                size: 36,
                onTap: _benchmarkRunning ? null : _runBenchmark,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_benchmarkError != null)
            Text(
              _benchmarkError!,
              style: const TextStyle(fontFamily: kFontSans, fontSize: 12, color: AppColors.danger),
            )
          else if (_benchmark == null) ...[
            const LinearProgressIndicator(minHeight: 2.5),
            const SizedBox(height: 12),
            Text(
              'Mengukur n = ${_benchmarkN.join(', ')}… versi rekursif untuk n = 30 bisa memakan waktu sejenak.',
              style: const TextStyle(
                fontFamily: kFontSans,
                fontSize: 11.8,
                fontWeight: FontWeight.w500,
                height: 1.45,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
          ] else
            _BenchmarkTable(rows: _benchmark!),
        ],
      ),
    );
  }

  Widget _buildCallTreeCard() {
    const pills = <String>[
      'fib(5) 1×',
      'fib(4) 1×',
      'fib(3) 2×',
      'fib(2) 3×',
      'fib(1) 5×',
      'fib(0) 3×',
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text(
                  'Pohon panggilan fib(5)',
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.text,
                  ),
                ),
              ),
              const TagPill(label: '15 panggilan', color: AppColors.amber, dense: true),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Cabang yang sama muncul berulang kali. fib(3) dihitung dua kali, '
            'fib(2) tiga kali — inilah pemborosan yang dihilangkan versi iteratif.',
            style: TextStyle(
              fontFamily: kFontSans,
              fontSize: 11.8,
              fontWeight: FontWeight.w500,
              height: 1.5,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              color: AppColors.bg.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                'fib(5)\n'
                '├─ fib(4)\n'
                '│  ├─ fib(3)\n'
                '│  │  ├─ fib(2) → fib(1) + fib(0)\n'
                '│  │  └─ fib(1)\n'
                '│  └─ fib(2) → fib(1) + fib(0)\n'
                '└─ fib(3)\n'
                '   ├─ fib(2) → fib(1) + fib(0)\n'
                '   └─ fib(1)',
                style: appMono(size: 11.2, color: AppColors.text, height: 1.62),
              ),
            ),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final pill in pills)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    pill,
                    style: appMono(size: 10.6, color: AppColors.textMuted, height: 1.15),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            'Total = 1 + 1 + 2 + 3 + 5 + 3 = 15 = 2·F(6) − 1, cocok dengan rumus C(n) = 2·F(n+1) − 1.',
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 11.3,
              fontWeight: FontWeight.w500,
              height: 1.5,
              color: AppColors.textFaint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeCard({
    required String title,
    required String badge,
    required Color badgeColor,
    required String file,
    required String code,
    required List<String> notes,
  }) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.text,
                  ),
                ),
              ),
              TagPill(label: badge, color: badgeColor, dense: true),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$file · lib/algorithms/fibonacci.dart',
            style: appMono(size: 10.3, color: AppColors.textFaint, letterSpacing: 0.1),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              color: AppColors.bg.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                code,
                style: appMono(size: 11.2, color: AppColors.text, height: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _NoteRow(index: i + 1, text: notes[i], color: badgeColor),
          ],
        ],
      ),
    );
  }
}

class _MethodToggle extends StatelessWidget {
  const _MethodToggle({required this.method, required this.onChanged});

  final _FibMethod method;
  final ValueChanged<_FibMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleOption(
              label: 'Rekursif naif',
              caption: 'O(2^n)',
              selected: method == _FibMethod.rekursif,
              color: AppColors.orange,
              onTap: () => onChanged(_FibMethod.rekursif),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ToggleOption(
              label: 'Iteratif',
              caption: 'O(n)',
              selected: method == _FibMethod.iteratif,
              color: AppColors.green,
              onTap: () => onChanged(_FibMethod.iteratif),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleOption extends StatelessWidget {
  const _ToggleOption({
    required this.label,
    required this.caption,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String caption;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label $caption',
      excludeSemantics: true,
      child: Material(
        color: selected ? color.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(9.5),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kFontSans,
                    fontSize: 12.4,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? color : AppColors.textMuted,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  style: appMono(
                    size: 10.3,
                    weight: FontWeight.w500,
                    color: selected ? color.withValues(alpha: 0.9) : AppColors.textFaint,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickN extends StatelessWidget {
  const _QuickN({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Pilih n $label',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.cyan.withValues(alpha: 0.13) : AppColors.surfaceAlt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(9),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: selected ? AppColors.cyan.withValues(alpha: 0.5) : AppColors.border,
              ),
            ),
            child: Text(
              'n = $label',
              style: appMono(
                size: 11.2,
                weight: FontWeight.w500,
                color: selected ? AppColors.cyan : AppColors.textMuted,
                height: 1.15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultBlock extends StatelessWidget {
  const _ResultBlock({required this.measurement, required this.method, required this.accent});

  final FibonacciMeasurement measurement;
  final _FibMethod method;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final m = measurement;
    final isRecursive = method == _FibMethod.rekursif;
    final bothMeasured = m.recursiveNanos > 0 && m.iterativeNanos > 0;
    final ratio = bothMeasured ? m.recursiveNanos / m.iterativeNanos : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'F(${m.n}) · ${isRecursive ? 'rekursif naif' : 'iteratif'}',
                style: const TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 12.6,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  height: 1.25,
                ),
              ),
            ),
            TagPill(
              label: isRecursive ? 'O(2^n) dikerjakan' : 'O(n) dikerjakan',
              color: accent,
              dense: true,
            ),
          ],
        ),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatIntId(m.value),
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 38,
              fontWeight: FontWeight.w700,
              height: 1.05,
              letterSpacing: -1.0,
              color: AppColors.text,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          () {
            final digits = m.value.toString().length;
            final calls = isRecursive
                ? '${formatIntId(m.calls)} panggilan fungsi'
                : '${m.n - 1} penjumlahan · ruang O(1)';
            return '$digits digit · $calls';
          }(),
          style: appMono(size: 11.4, color: AppColors.textFaint, height: 1.45),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: isRecursive ? 'Waktu rekursif' : 'Waktu iteratif',
                value: formatDurationFromNanos(
                  isRecursive ? m.recursiveNanos : m.iterativeNanos,
                ),
                valueColor: accent,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatBox(
                label: isRecursive ? 'Panggilan fungsi' : 'Penjumlahan',
                value: isRecursive ? formatCompactCount(m.calls) : '${m.n - 1}',
                valueColor: AppColors.text,
              ),
            ),
          ],
        ),
        if (bothMeasured && ratio != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 11.7,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  color: AppColors.textMuted,
                ),
                children: [
                  const TextSpan(text: 'Iteratif selesai dalam '),
                  TextSpan(
                    text: formatDurationFromNanos(m.iterativeNanos),
                    style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' — sekitar '),
                  TextSpan(
                    text: '${formatIntId(ratio.round())}× lebih cepat',
                    style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' dari rekursif naif (${formatDurationFromNanos(m.recursiveNanos)}).'),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 9),
        Text(
          'Diukur di isolate terpisah lewat compute(), jadi UI tidak tersendat. '
          'Angka waktu bisa berbeda di tiap perangkat.',
          style: const TextStyle(
            fontFamily: kFontSans,
            fontSize: 10.6,
            fontWeight: FontWeight.w500,
            height: 1.45,
            color: AppColors.textFaint,
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value, required this.valueColor});

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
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
              fontSize: 10.6,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: appMono(
                size: 15,
                weight: FontWeight.w500,
                color: valueColor,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenchmarkTable extends StatelessWidget {
  const _BenchmarkTable({required this.rows});

  final List<FibonacciMeasurement> rows;

  @override
  Widget build(BuildContext context) {
    final headerStyle = appMono(
      size: 9.6,
      weight: FontWeight.w500,
      color: AppColors.textFaint,
      letterSpacing: 0.3,
      height: 1.25,
    );
    final cellStyle = appMono(size: 11.2, color: AppColors.text, height: 1.25);

    Widget cell(String text, TextStyle style, {bool alignRight = true}) {
      return Align(
        alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(text, maxLines: 1, style: style),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 7),
            child: Row(
              children: [
                Expanded(flex: 9, child: cell('n', headerStyle, alignRight: false)),
                Expanded(flex: 22, child: cell('Panggilan rekursif', headerStyle)),
                Expanded(flex: 21, child: cell('Rekursif', headerStyle)),
                Expanded(flex: 21, child: cell('Iteratif', headerStyle)),
                Expanded(flex: 22, child: cell('Rekursif ÷ iteratif', headerStyle)),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            Builder(
              builder: (context) {
                final row = rows[i];
                final ratio = row.iterativeNanos > 0
                    ? row.recursiveNanos / row.iterativeNanos
                    : double.nan;
                final ratioText = ratio.isFinite
                    ? (ratio >= 1000
                        ? '${formatIntId(ratio.round())}×'
                        : '${formatDecimalId(ratio, decimals: 1)}×')
                    : '–';
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 9,
                        child: cell('${row.n}', appMono(size: 11.4, weight: FontWeight.w500, color: AppColors.cyan, height: 1.25), alignRight: false),
                      ),
                      Expanded(
                        flex: 22,
                        child: cell(formatCompactCount(row.calls), cellStyle),
                      ),
                      Expanded(
                        flex: 21,
                        child: cell(
                          formatDurationFromNanos(row.recursiveNanos),
                          appMono(size: 11.2, weight: FontWeight.w500, color: AppColors.orange, height: 1.25),
                        ),
                      ),
                      Expanded(
                        flex: 21,
                        child: cell(
                          formatDurationFromNanos(row.iterativeNanos),
                          appMono(size: 11.2, weight: FontWeight.w500, color: AppColors.green, height: 1.25),
                        ),
                      ),
                      Expanded(
                        flex: 22,
                        child: cell(ratioText, appMono(size: 11.0, color: AppColors.textMuted, height: 1.25)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.index, required this.text, required this.color});

  final int index;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          margin: const EdgeInsets.only(top: 1.5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$index',
            style: appMono(size: 10, weight: FontWeight.w500, color: color, height: 1.0),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: kFontSans,
              fontSize: 12.1,
              fontWeight: FontWeight.w500,
              height: 1.55,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}


