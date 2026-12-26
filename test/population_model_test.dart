import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kurva_penduduk/algorithms/fibonacci.dart';
import 'package:kurva_penduduk/data/population_csv.dart';
import 'package:kurva_penduduk/data/population_point.dart';
import 'package:kurva_penduduk/logic/population_model.dart';

void main() {
  final csv = File('assets/data/penduduk_jabar.csv').readAsStringSync();
  final allPoints = parsePopulationCsv(csv);
  final censusPoints = allPoints
      .where((p) => p.category != DataCategory.proyeksi)
      .toList(growable: false);

  group('CSV penduduk', () {
    test('membaca 16 titik tahunan terurut', () {
      expect(allPoints, hasLength(16));
      expect(allPoints.first.year, 2010);
      expect(allPoints.first.population, 43227107);
      expect(allPoints.last.year, 2025);
      expect(allPoints.last.population, 50759000);
      for (var i = 1; i < allPoints.length; i++) {
        expect(allPoints[i].year, greaterThan(allPoints[i - 1].year));
      }
    });

    test('kategori dan sumber terbaca', () {
      final byYear = {for (final p in allPoints) p.year: p};
      expect(byYear[2010]!.category, DataCategory.proyeksi);
      expect(byYear[2020]!.category, DataCategory.proyeksi);
      expect(byYear[2020]!.source, contains('SP2010'));
      expect(byYear[2021]!.category, DataCategory.proyeksi);
      expect(byYear[2021]!.source, contains('Hasil SP2020'));
      expect(byYear[2025]!.category, DataCategory.proyeksi);
    });

    test('menolak baris rusak', () {
      expect(
        () => parsePopulationCsv('tahun,jumlah_jiwa,jenis,sumber\n2020,-5,Sensus,BPS\n'),
        throwsFormatException,
      );
      expect(
        () => parsePopulationCsv('tahun,jumlah_jiwa,jenis,sumber\n2020,100,Lain,BPS\n'),
        throwsFormatException,
      );
      expect(
        () => parsePopulationCsv('tahun,jumlah_jiwa,jenis,sumber\n2020,100,Sensus,BPS\n2020,101,Sensus,BPS\n'),
        throwsFormatException,
      );
      expect(
        () => parsePopulationCsv('tahun,jumlah_jiwa,jenis,sumber\n'),
        throwsFormatException,
      );
    });

    test('mendukung tanda kutip dan baris CRLF', () {
      final parsed = parsePopulationCsv(
        'tahun,jumlah_jiwa,jenis,sumber\r\n'
        '2020,"48274162",Sensus,"BPS, Sensus Penduduk 2020"\r\n',
      );
      expect(parsed, hasLength(1));
      expect(parsed.single.population, 48274162);
      expect(parsed.single.source, 'BPS, Sensus Penduduk 2020');
    });

    test('menerima pemisah ribuan titik atau spasi pada jumlah_jiwa', () {
      final parsed = parsePopulationCsv(
        'tahun,jumlah_jiwa,jenis,sumber\n'
        '2020,"48.274.162",Sensus,BPS\n'
        '2021,48 782 402,Proyeksi,BPS\n',
      );
      expect(parsed.map((p) => p.population).toList(), [48274162, 48782402]);
    });
  });

  group('Perluasan Fibonacci kontinu', () {
    test('sama dengan F(n) untuk n bulat 0..60', () {
      for (var n = 0; n <= 60; n++) {
        expect(
          generalizedFibonacci(n.toDouble()),
          closeTo(fibonacciIterative(n).toDouble(), 1e-4 * math.max(1, fibonacciIterative(n))),
          reason: 'n = $n',
        );
      }
    });

    test('positif dan naik mulai indeks 2', () {
      var previous = generalizedFibonacci(2);
      for (var n = 2.25; n <= 12; n += 0.25) {
        final value = generalizedFibonacci(n);
        expect(value, greaterThan(previous), reason: 'n = $n');
        previous = value;
      }
      // Di bawah 2, suku kosinus sempat membuat kurva berayun kecil;
      // model selalu memakai n0 >= 1 dan n(t) naik, sehingga aman.
      expect(generalizedFibonacci(2.5), closeTo(1.4893, 1e-4));
    });

    test('phi dan |psi| memenuhi identitas emas', () {
      expect(kPhi, closeTo(1.6180339887, 1e-9));
      expect(kAbsPsi, closeTo(0.6180339887, 1e-9));
      expect(kPhi * kPhi, closeTo(kPhi + 1, 1e-12));
    });

    test('indeks negatif ditolak', () {
      expect(() => generalizedFibonacci(-0.5), throwsArgumentError);
    });

    test('indeks waktu linear terhadap tahun', () {
      expect(fibonacciIndexForYear(2000, n0: 2.55, yearsPerTerm: 35.5), closeTo(2.55, 1e-12));
      expect(fibonacciIndexForYear(2035.5, n0: 2.55, yearsPerTerm: 35.5), closeTo(3.55, 1e-12));
    });
  });

  group('Pencocokan model — seri lengkap 2010–2025', () {
    late final fit = fitFibonacciCurve(allPoints);
    late final evaluation = evaluateModel(
      points: allPoints,
      n0: fit.n0,
      yearsPerTerm: fit.yearsPerTerm,
    );

    test('parameter hasil grid search', () {
      expect(fit.n0, closeTo(2.55, 1e-9));
      expect(fit.yearsPerTerm, closeTo(49.2, 1e-9));
      expect(fit.scale, closeTo(24898717, 5000));
    });

    test('metrik kesalahan', () {
      expect(evaluation.mapeFib, closeTo(fit.mape, 1e-9));
      expect(evaluation.rmseFib, closeTo(fit.rmse, 1e-9));
      expect(evaluation.mapeFib, closeTo(1.001, 0.01));
      expect(evaluation.rmseFib, closeTo(554785, 3000));
    });

    test('laju tahunan setara phi per langkah', () {
      expect(evaluation.fibAnnualRatePercent, closeTo(0.978, 0.005));
    });

    test('proyeksi ilustratif 2027 dan 2035', () {
      expect(evaluation.fibonacciAt(2027) / 1e6, closeTo(51.852, 0.01));
      expect(evaluation.fibonacciAt(2035) / 1e6, closeTo(55.070, 0.01));
    });

    test('regresi eksponensial', () {
      final exp = evaluation.exponential;
      expect(exp.b, closeTo(0.010319, 1e-5));
      expect(evaluation.expAnnualRatePercent, closeTo(1.037, 0.005));
      expect(evaluation.rmseExp, closeTo(638866, 4000));
      expect(evaluation.mapeExp, closeTo(1.205, 0.02));
      expect(exp.populationAt(2027) / 1e6, closeTo(52.484, 0.01));
      expect(exp.populationAt(2035) / 1e6, closeTo(57.001, 0.01));
    });

    test('kecocokan Fibonacci lebih rapat daripada eksponensial', () {
      expect(evaluation.rmseFib, lessThan(evaluation.rmseExp));
      expect(evaluation.mapeFib, lessThan(evaluation.mapeExp));
    });
  });

  group('CSV tanpa titik Sensus/SUPAS', () {
    test('tidak ada titik sensus/SUPAS pada berkas ini', () {
      expect(censusPoints, isEmpty);
      expect(allPoints.every((p) => p.category == DataCategory.proyeksi), isTrue);
    });
  });

  group('Validasi input model', () {
    test('regresi butuh minimal dua titik', () {
      expect(() => fitExponentialCurve([allPoints.first]), throwsArgumentError);
    });

    test('evaluasi menolak data kosong dan L tidak positif', () {
      expect(() => evaluateModel(points: const [], n0: 2, yearsPerTerm: 30), throwsArgumentError);
      expect(
        () => evaluateModel(points: allPoints, n0: 2, yearsPerTerm: 0),
        throwsArgumentError,
      );
    });

    test('mengubah n0 atau L mengubah hasil evaluasi', () {
      final base = evaluateModel(points: allPoints, n0: 2.55, yearsPerTerm: 35.5);
      final shifted = evaluateModel(points: allPoints, n0: 2.0, yearsPerTerm: 20);
      expect(shifted.mapeFib, greaterThan(base.mapeFib));
      expect(shifted.fibonacciAt(2027), isNot(closeTo(base.fibonacciAt(2027), 1)));
    });
  });
}
