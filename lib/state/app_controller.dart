import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/population_point.dart';
import '../logic/population_model.dart';

/// Pilihan cakupan data BPS yang dipakai untuk mencocokkan model.
///
/// Label dan keterangan dibuat dinamis dari rentang tahun yang ada di CSV,
/// sehingga tetap benar bila berkas CSV diganti pengguna.
enum SeriesMode { lengkap, sensus }

enum YearLookupKind { data, interpolasi, model }

/// Hasil "Cek penduduk tahun X".
@immutable
class YearLookupResult {
  const YearLookupResult({
    required this.year,
    required this.kind,
    required this.fibPopulation,
    required this.expPopulation,
    this.exactPoint,
    this.interpolatedPopulation,
    this.lowerPoint,
    this.upperPoint,
    this.previousPoint,
    this.delta,
    this.deltaPercent,
  });

  final int year;
  final YearLookupKind kind;

  /// Nilai kurva Fibonacci (selalu dihitung, juga untuk tahun historis).
  final double fibPopulation;

  /// Nilai regresi eksponensial.
  final double expPopulation;

  /// Terisi jika tahun ini punya titik data BPS persis.
  final PopulationPoint? exactPoint;

  /// Terisi jika tahun ini berada di antara dua titik data (interpolasi linear).
  final int? interpolatedPopulation;
  final PopulationPoint? lowerPoint;
  final PopulationPoint? upperPoint;

  /// Titik pembanding untuk selisih (titik sebelumnya, atau data terakhir).
  final PopulationPoint? previousPoint;
  final double? delta;
  final double? deltaPercent;

  bool get isModel => kind == YearLookupKind.model;

  int get primaryPopulation => isModel ? fibPopulation.round() : (exactPoint?.population ?? interpolatedPopulation!);
}

/// Menyimpan seluruh state model, pilihan data, dan tahun yang sedang dicek.
class AppController extends ChangeNotifier {
  AppController(List<PopulationPoint> points)
      : allPoints = List.unmodifiable(
          [...points]..sort((a, b) => a.year.compareTo(b.year)),
        ),
        censusPoints = List.unmodifiable(
          points.where((p) => p.category != DataCategory.proyeksi).toList()
            ..sort((a, b) => a.year.compareTo(b.year)),
        ) {
    if (allPoints.isEmpty) {
      throw ArgumentError('Data penduduk tidak boleh kosong.');
    }
    _activePoints = _pointsFor(_mode);
    _applyFit(_mode);
    _recomputeEvaluation();
  }

  /// Semua baris data dari CSV (dipakai di halaman Data).
  final List<PopulationPoint> allPoints;

  /// Titik Sensus/SUPAS saja; bisa kosong bila CSV seluruhnya proyeksi.
  final List<PopulationPoint> censusPoints;

  /// Mode sensus hanya terpisah bila ada minimal dua titik Sensus/SUPAS.
  bool get hasCensusSubset => censusPoints.length >= 2;

  /// Label menu yang mengikuti rentang tahun yang benar-benar ada di CSV.
  String labelFor(SeriesMode mode) {
    final first = allPoints.first.year;
    final last = allPoints.last.year;
    if (mode == SeriesMode.sensus && hasCensusSubset) {
      return 'Sensus & SUPAS · ${censusPoints.first.year}–${censusPoints.last.year}';
    }
    if (mode == SeriesMode.sensus) {
      return 'Tanpa sensus · $first–$last';
    }
    return 'Jawa Barat · BPS $first–$last';
  }

  /// Keterangan singkat untuk tiap pilihan dataset.
  String descriptionFor(SeriesMode mode) {
    if (mode == SeriesMode.sensus) {
      return hasCensusSubset
          ? 'Hanya titik sensus dan SUPAS'
          : 'Semua baris proyeksi; memakai seluruh data';
    }
    return 'Semua titik yang tersedia di CSV';
  }

  static const double minYearsPerTerm = 15;
  static const double maxYearsPerTerm = 60;
  static const double minN0 = 1;
  static const double maxN0 = 4;
  static const int minHorizon = 2027;
  static const int maxHorizon = 2050;
  static const int defaultHorizon = 2035;
  static const int defaultSelectedYear = 2027;

  SeriesMode _mode = SeriesMode.lengkap;
  SeriesMode get mode => _mode;

  late List<PopulationPoint> _activePoints;

  /// Titik data yang sedang dipakai model (sudah terurut).
  List<PopulationPoint> get activePoints => _activePoints;

  List<PopulationPoint> _pointsFor(SeriesMode mode) {
    if (mode == SeriesMode.sensus && hasCensusSubset) {
      return List.unmodifiable(censusPoints);
    }
    return List.unmodifiable(allPoints);
  }

  final Map<SeriesMode, FibonacciFit> _fitCache = <SeriesMode, FibonacciFit>{};
  final Map<SeriesMode, ExponentialFit> _expCache = <SeriesMode, ExponentialFit>{};

  double _yearsPerTerm = 35.5;
  double _n0 = 2.55;
  bool _showExponential = true;
  int _horizon = defaultHorizon;
  int _selectedYear = defaultSelectedYear;
  late ModelEvaluation _evaluation;

  double get yearsPerTerm => _yearsPerTerm;
  double get n0 => _n0;
  bool get showExponential => _showExponential;
  int get horizon => _horizon;
  int get selectedYear => _selectedYear;
  ModelEvaluation get evaluation => _evaluation;

  int get firstYear => _activePoints.first.year;
  int get lastYear => _activePoints.last.year;

  /// Data terakhir yang tersedia untuk pembanding prediksi.
  PopulationPoint get latestPoint => _activePoints.last;

  FibonacciFit _fitFor(SeriesMode mode) {
    return _fitCache.putIfAbsent(mode, () => fitFibonacciCurve(_pointsFor(mode)));
  }

  ExponentialFit _exponentialFor(SeriesMode mode) {
    return _expCache.putIfAbsent(mode, () => fitExponentialCurve(_pointsFor(mode)));
  }

  void _applyFit(SeriesMode mode) {
    final fit = _fitFor(mode);
    _n0 = fit.n0;
    _yearsPerTerm = fit.yearsPerTerm;
  }

  void _recomputeEvaluation() {
    _evaluation = evaluateModel(
      points: _activePoints,
      n0: _n0,
      yearsPerTerm: _yearsPerTerm,
      exponential: _exponentialFor(_mode),
    );
  }

  void setMode(SeriesMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    _activePoints = _pointsFor(mode);
    _applyFit(mode);
    _recomputeEvaluation();
    notifyListeners();
  }

  void setYearsPerTerm(double value) {
    final next = value.clamp(minYearsPerTerm, maxYearsPerTerm).toDouble();
    if ((next - _yearsPerTerm).abs() < 1e-9) return;
    _yearsPerTerm = next;
    _recomputeEvaluation();
    notifyListeners();
  }

  void setN0(double value) {
    final next = value.clamp(minN0, maxN0).toDouble();
    if ((next - _n0).abs() < 1e-9) return;
    _n0 = next;
    _recomputeEvaluation();
    notifyListeners();
  }

  /// Mengembalikan n0 dan L ke hasil pencocokan otomatis untuk data aktif.
  void autoFit() {
    _applyFit(_mode);
    _recomputeEvaluation();
    notifyListeners();
  }

  /// Sama dengan [autoFit]; dipisah agar maksud tombol Reset jelas.
  void resetToAutoFit() => autoFit();

  void setShowExponential(bool value) {
    if (_showExponential == value) return;
    _showExponential = value;
    notifyListeners();
  }

  void setHorizon(int value) {
    final next = value.clamp(minHorizon, maxHorizon);
    if (next == _horizon) return;
    _horizon = next;
    if (_selectedYear > _horizon) {
      _selectedYear = _horizon;
    }
    notifyListeners();
  }

  /// Memilih tahun yang dicek. Tahun di atas horizon akan memperluas horizon.
  bool selectYear(int year) {
    if (year < kMinQueryYear || year > kMaxQueryYear) return false;
    if (year > _horizon) _horizon = year;
    _selectedYear = year;
    notifyListeners();
    return true;
  }

  /// Hasil untuk kartu "Cek tahun".
  YearLookupResult lookupYear(int year) {
    final fibAt = _evaluation.fibonacciAt(year);
    final expAt = _evaluation.exponentialAt(year);

    PopulationPoint? exact;
    var exactIndex = -1;
    for (var i = 0; i < _activePoints.length; i++) {
      if (_activePoints[i].year == year) {
        exact = _activePoints[i];
        exactIndex = i;
        break;
      }
    }

    if (exact != null) {
      final previous = exactIndex > 0 ? _activePoints[exactIndex - 1] : null;
      return YearLookupResult(
        year: year,
        kind: YearLookupKind.data,
        fibPopulation: fibAt,
        expPopulation: expAt,
        exactPoint: exact,
        previousPoint: previous,
        delta: previous == null ? null : exact.population - previous.population.toDouble(),
        deltaPercent: previous == null ? null : (exact.population - previous.population) / previous.population * 100,
      );
    }

    // Di antara dua titik aktif -> interpolasi linear.
    if (year > firstYear && year < lastYear) {
      PopulationPoint? lower;
      PopulationPoint? upper;
      for (var i = 0; i < _activePoints.length - 1; i++) {
        final a = _activePoints[i];
        final b = _activePoints[i + 1];
        if (year > a.year && year < b.year) {
          lower = a;
          upper = b;
          break;
        }
      }
      if (lower != null && upper != null) {
        final t = (year - lower.year) / (upper.year - lower.year);
        final value = lower.population + (upper.population - lower.population) * t;
        final rounded = value.round();
        return YearLookupResult(
          year: year,
          kind: YearLookupKind.interpolasi,
          fibPopulation: fibAt,
          expPopulation: expAt,
          interpolatedPopulation: rounded,
          lowerPoint: lower,
          upperPoint: upper,
          previousPoint: lower,
          delta: rounded - lower.population.toDouble(),
          deltaPercent: (rounded - lower.population) / lower.population * 100,
        );
      }
    }

    // Di luar jangkauan data aktif (misalnya 2021+ pada mode sensus, atau 2027+).
    final baseline = latestPoint;
    return YearLookupResult(
      year: year,
      kind: YearLookupKind.model,
      fibPopulation: fibAt,
      expPopulation: expAt,
      previousPoint: baseline,
      delta: fibAt - baseline.population,
      deltaPercent: (fibAt - baseline.population) / baseline.population * 100,
    );
  }

  /// Selisih eksponensial terhadap data terakhir (untuk kartu prediksi).
  ({double delta, double percent}) exponentialDeltaFor(YearLookupResult result) {
    final baseline = result.previousPoint?.population ?? latestPoint.population;
    final delta = result.expPopulation - baseline;
    return (delta: delta, percent: (delta / baseline) * 100);
  }

  /// Naik/turun persentase penduduk antartitik aktif (untuk tabel data).
  double? yearOverYearPercent(int index) {
    if (index <= 0 || index >= _activePoints.length) return null;
    final previous = _activePoints[index - 1];
    final current = _activePoints[index];
    return (current.population - previous.population) / previous.population * 100;
  }

  /// Jumlah titik aktif untuk ringkasan di halaman Data.
  int get activePointCount => _activePoints.length;

  /// Rata-rata pertumbuhan tahunan majemuk data aktif (CAGR), dalam persen.
  double get cagrPercent {
    final first = _activePoints.first;
    final last = _activePoints.last;
    final years = last.year - first.year;
    if (years <= 0) return 0;
    return (math.pow(last.population / first.population, 1 / years) - 1) * 100;
  }
}
