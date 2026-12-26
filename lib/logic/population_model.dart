import 'dart:math' as math;

import '../data/population_point.dart';

/// Awal rentang data yang dipakai untuk indeks waktu model.
const int kModelBaseYear = 2000;

/// Batas tahun yang boleh dicek di aplikasi.
const int kMinQueryYear = 2000;
const int kMaxQueryYear = 2050;

final double kSqrt5 = math.sqrt(5);

/// Rasio emas phi = (1 + sqrt(5)) / 2.
final double kPhi = (1 + kSqrt5) / 2;

/// |psi| = (sqrt(5) - 1) / 2 = 1 / phi.
final double kAbsPsi = (kSqrt5 - 1) / 2;

/// Perluasan kontinu barisan Fibonacci (Binet) untuk n real >= 0.
///
/// F(n) = (phi^n - |psi|^n * cos(pi*n)) / sqrt(5).
/// Untuk n bilangan bulat, cos(pi*n) = (-1)^n sehingga rumus ini sama persis
/// dengan F(0)=0, F(1)=1, F(n)=F(n-1)+F(n-2).
double generalizedFibonacci(double n) {
  if (n < 0) {
    throw ArgumentError.value(n, 'n', 'Indeks Fibonacci tidak boleh negatif.');
  }
  return (math.pow(kPhi, n) - math.cos(math.pi * n) * math.pow(kAbsPsi, n)) / kSqrt5;
}

/// Indeks Fibonacci kontinu untuk sebuah tahun.
double fibonacciIndexForYear(
  num year, {
  required double n0,
  required double yearsPerTerm,
}) {
  return n0 + (year - kModelBaseYear) / yearsPerTerm;
}

/// Parameter hasil pencocokan kurva Fibonacci ke data.
class FibonacciFit {
  const FibonacciFit({
    required this.n0,
    required this.yearsPerTerm,
    required this.scale,
    required this.mape,
    required this.rmse,
  });

  final double n0;
  final double yearsPerTerm;
  final double scale;

  /// MAPE dalam persen (0-100).
  final double mape;

  /// RMSE dalam jiwa.
  final double rmse;
}

/// Regresi eksponensial: P(t) = exp(a + b * (t - 2000)).
class ExponentialFit {
  const ExponentialFit({required this.logA, required this.b});

  final double logA;
  final double b;

  double populationAt(int year) => math.exp(logA + b * (year - kModelBaseYear));

  /// Laju pertumbuhan tahunan e^b - 1 (bukan persen).
  double get annualRate => math.exp(b) - 1;
}

/// Satu evaluasi lengkap: kurva Fibonacci (parameter manual) + regresi eksponensial.
class ModelEvaluation {
  const ModelEvaluation({
    required this.points,
    required this.n0,
    required this.yearsPerTerm,
    required this.scale,
    required this.exponential,
    required this.rmseFib,
    required this.mapeFib,
    required this.rmseExp,
    required this.mapeExp,
  });

  final List<PopulationPoint> points;
  final double n0;
  final double yearsPerTerm;
  final double scale;
  final ExponentialFit exponential;

  /// RMSE dalam jiwa.
  final double rmseFib;
  final double rmseExp;

  /// MAPE dalam persen (0-100).
  final double mapeFib;
  final double mapeExp;

  /// Laju tahunan setara phi per langkah, dalam persen.
  double get fibAnnualRatePercent => (math.log(kPhi) / yearsPerTerm) * 100;

  /// Laju regresi eksponensial, dalam persen.
  double get expAnnualRatePercent => exponential.annualRate * 100;

  double fibonacciAt(int year) {
    final index = fibonacciIndexForYear(
      year,
      n0: n0,
      yearsPerTerm: yearsPerTerm,
    );
    return scale * generalizedFibonacci(index);
  }

  double exponentialAt(int year) => exponential.populationAt(year);
}

/// Regresi linear log-populasi terhadap tahun (kuadrat terkecil).
ExponentialFit fitExponentialCurve(List<PopulationPoint> points) {
  if (points.length < 2) {
    throw ArgumentError('Regresi eksponensial membutuhkan minimal dua titik data.');
  }

  var sumX = 0.0;
  var sumY = 0.0;
  for (final point in points) {
    sumX += point.year - kModelBaseYear;
    sumY += math.log(point.population);
  }
  final meanX = sumX / points.length;
  final meanY = sumY / points.length;

  var covariance = 0.0;
  var varianceX = 0.0;
  for (final point in points) {
    final dx = (point.year - kModelBaseYear) - meanX;
    final dy = math.log(point.population) - meanY;
    covariance += dx * dy;
    varianceX += dx * dx;
  }
  if (varianceX == 0) {
    throw ArgumentError('Titik data harus memiliki tahun yang berbeda.');
  }

  final b = covariance / varianceX;
  return ExponentialFit(logA: meanY - b * meanX, b: b);
}

/// Skala terbaik k untuk parameter n0 dan L tertentu.
///
/// k = exp(mean(ln(P_i) - ln(F(n_i)))) = rata-rata geometrik P_i / F(n_i).
double _bestScale(
  List<PopulationPoint> points,
  double n0,
  double yearsPerTerm,
) {
  var sum = 0.0;
  for (final point in points) {
    final raw = generalizedFibonacci(
      fibonacciIndexForYear(point.year, n0: n0, yearsPerTerm: yearsPerTerm),
    );
    sum += math.log(point.population) - math.log(raw);
  }
  return math.exp(sum / points.length);
}

ModelEvaluation evaluateModel({
  required List<PopulationPoint> points,
  required double n0,
  required double yearsPerTerm,
  ExponentialFit? exponential,
}) {
  if (points.isEmpty) {
    throw ArgumentError('Data penduduk tidak boleh kosong.');
  }
  if (yearsPerTerm <= 0) {
    throw ArgumentError.value(yearsPerTerm, 'yearsPerTerm', 'Harus lebih dari nol.');
  }

  final expFit = exponential ?? fitExponentialCurve(points);
  final scale = _bestScale(points, n0, yearsPerTerm);

  var sumSquaredFib = 0.0;
  var sumAbsPctFib = 0.0;
  var sumSquaredExp = 0.0;
  var sumAbsPctExp = 0.0;

  for (final point in points) {
    final fib = scale *
        generalizedFibonacci(
          fibonacciIndexForYear(point.year, n0: n0, yearsPerTerm: yearsPerTerm),
        );
    final exp = expFit.populationAt(point.year);
    final actual = point.population.toDouble();

    final errorFib = fib - actual;
    final errorExp = exp - actual;
    sumSquaredFib += errorFib * errorFib;
    sumSquaredExp += errorExp * errorExp;
    sumAbsPctFib += errorFib.abs() / actual;
    sumAbsPctExp += errorExp.abs() / actual;
  }

  final n = points.length.toDouble();
  return ModelEvaluation(
    points: points,
    n0: n0,
    yearsPerTerm: yearsPerTerm,
    scale: scale,
    exponential: expFit,
    rmseFib: math.sqrt(sumSquaredFib / n),
    mapeFib: (sumAbsPctFib / n) * 100,
    rmseExp: math.sqrt(sumSquaredExp / n),
    mapeExp: (sumAbsPctExp / n) * 100,
  );
}

/// Mencari n0 dan L yang meminimalkan MAPE dengan grid search.
///
/// Rentang: n0 1.00..4.00 (langkah 0.05) dan L 20.0..55.0 (langkah 0.1).
/// Skala k selalu dihitung ulang secara optimal untuk setiap pasangan.
FibonacciFit fitFibonacciCurve(
  List<PopulationPoint> points, {
  double minN0 = 1.0,
  double maxN0 = 4.0,
  double n0Step = 0.05,
  double minYearsPerTerm = 20.0,
  double maxYearsPerTerm = 55.0,
  double yearsStep = 0.1,
}) {
  if (points.length < 2) {
    throw ArgumentError('Pencocokan kurva membutuhkan minimal dua titik data.');
  }

  final countN0 = ((maxN0 - minN0) / n0Step).round();
  final countYears = ((maxYearsPerTerm - minYearsPerTerm) / yearsStep).round();

  var bestMape = double.infinity;
  var bestN0 = minN0;
  var bestYears = minYearsPerTerm;
  var bestScale = 1.0;

  for (var i = 0; i <= countN0; i++) {
    final n0 = minN0 + i * n0Step;
    for (var j = 0; j <= countYears; j++) {
      final years = minYearsPerTerm + j * yearsStep;

      var logSum = 0.0;
      final raws = List<double>.filled(points.length, 0);
      var valid = true;
      for (var k = 0; k < points.length; k++) {
        final raw = generalizedFibonacci(
          fibonacciIndexForYear(points[k].year, n0: n0, yearsPerTerm: years),
        );
        if (!raw.isFinite || raw <= 0) {
          valid = false;
          break;
        }
        raws[k] = raw;
        logSum += math.log(points[k].population) - math.log(raw);
      }
      if (!valid) continue;

      final scale = math.exp(logSum / points.length);
      var absPct = 0.0;
      for (var k = 0; k < points.length; k++) {
        final predicted = scale * raws[k];
        absPct += (predicted - points[k].population).abs() / points[k].population;
      }
      final mape = (absPct / points.length) * 100;

      if (mape < bestMape) {
        bestMape = mape;
        bestN0 = n0;
        bestYears = years;
        bestScale = scale;
      }
    }
  }

  final evaluation = evaluateModel(
    points: points,
    n0: bestN0,
    yearsPerTerm: bestYears,
  );

  return FibonacciFit(
    n0: double.parse(bestN0.toStringAsFixed(4)),
    yearsPerTerm: double.parse(bestYears.toStringAsFixed(4)),
    scale: bestScale,
    mape: evaluation.mapeFib,
    rmse: evaluation.rmseFib,
  );
}
