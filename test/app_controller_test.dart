import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kurva_penduduk/data/population_csv.dart';
import 'package:kurva_penduduk/data/population_point.dart';
import 'package:kurva_penduduk/state/app_controller.dart';

void main() {
  final points = parsePopulationCsv(
    File('assets/data/penduduk_jabar.csv').readAsStringSync(),
  );

  AppController buildController() => AppController(points);

  group('AppController — keadaan awal', () {
    test('mode lengkap, tahun 2027, horizon 2035', () {
      final c = buildController();
      expect(c.mode, SeriesMode.lengkap);
      expect(c.selectedYear, 2027);
      expect(c.horizon, 2035);
      expect(c.showExponential, isTrue);
      expect(c.activePoints, hasLength(16));
      expect(c.firstYear, 2010);
      expect(c.lastYear, 2025);
      expect(c.n0, closeTo(2.55, 1e-9));
      expect(c.yearsPerTerm, closeTo(49.2, 1e-9));
      expect(c.labelFor(SeriesMode.lengkap), 'Jawa Barat · BPS 2010–2025');
      expect(c.labelFor(SeriesMode.sensus), 'Tanpa sensus · 2010–2025');
      expect(c.hasCensusSubset, isFalse);
    });

    test('tahun 2027 adalah proyeksi model dengan pembanding data 2025', () {
      final c = buildController();
      final result = c.lookupYear(2027);
      expect(result.kind, YearLookupKind.model);
      expect(result.isModel, isTrue);
      expect(result.exactPoint, isNull);
      expect(result.primaryPopulation, closeTo(51851957, 20000));
      expect(result.previousPoint!.year, 2025);
      expect(result.previousPoint!.population, 50759000);
      expect(result.delta, closeTo(1092957, 20000));
      expect(result.deltaPercent, closeTo(2.153, 0.02));
      expect(result.expPopulation, closeTo(52484166, 30000));
    });
  });

  group('AppController — pencarian tahun', () {
    test('tahun yang punya titik data mengembalikan nilai BPS persis', () {
      final c = buildController();
      final result = c.lookupYear(2020);
      expect(result.kind, YearLookupKind.data);
      expect(result.isModel, isFalse);
      expect(result.primaryPopulation, 49935858);
      expect(result.exactPoint!.category, DataCategory.proyeksi);
      expect(result.exactPoint!.source, contains('SP2010'));
      expect(result.previousPoint!.year, 2019);
      expect(result.delta, closeTo(619146, 1e-6));
    });

    test('titik pertama tidak punya pembanding sebelumnya', () {
      final c = buildController();
      final result = c.lookupYear(2010);
      expect(result.kind, YearLookupKind.data);
      expect(result.primaryPopulation, 43227107);
      expect(result.previousPoint, isNull);
      expect(result.delta, isNull);
      expect(result.deltaPercent, isNull);
    });

    test('tahun di luar rentang data memakai proyeksi model', () {
      final c = buildController();
      final result = c.lookupYear(2005);
      expect(result.kind, YearLookupKind.model);
      expect(result.exactPoint, isNull);
      expect(result.fibPopulation, closeTo(c.evaluation.fibonacciAt(2005), 1e-6));
    });

    test('batas data dan proyeksi', () {
      final c = buildController();
      expect(c.lookupYear(2010).kind, YearLookupKind.data);
      expect(c.lookupYear(2025).kind, YearLookupKind.data);
      expect(c.lookupYear(2025).exactPoint!.category, DataCategory.proyeksi);
      expect(c.lookupYear(2027).kind, YearLookupKind.model);
      expect(c.lookupYear(2050).kind, YearLookupKind.model);
    });
  });

  group('AppController — mode alternatif tanpa titik Sensus/SUPAS', () {
    test('memakai seluruh data dan memakai ulang hasil fit', () {
      final c = buildController();
      c.setMode(SeriesMode.sensus);
      expect(c.mode, SeriesMode.sensus);
      expect(c.activePoints, hasLength(16));
      expect(c.firstYear, 2010);
      expect(c.lastYear, 2025);
      expect(c.n0, closeTo(2.55, 1e-9));
      expect(c.yearsPerTerm, closeTo(49.2, 1e-9));
      // Semua baris asli tetap tersedia untuk halaman Data.
      expect(c.allPoints, hasLength(16));
    });

    test('2026 menjadi proyeksi di luar sampel', () {
      final c = buildController();
      c.setMode(SeriesMode.sensus);
      final result = c.lookupYear(2026);
      expect(result.kind, YearLookupKind.model);
      expect(result.exactPoint, isNull);
      expect(result.previousPoint!.year, 2025);
      expect(result.primaryPopulation, closeTo(c.evaluation.fibonacciAt(2026).round(), 1));
    });

    test('CSV tanpa titik Sensus/SUPAS tidak menyebabkan error saat ganti mode', () {
      final custom = AppController([
        const PopulationPoint(
          year: 2010,
          population: 43227107,
          category: DataCategory.proyeksi,
          source: 'BPS',
        ),
        const PopulationPoint(
          year: 2025,
          population: 50759000,
          category: DataCategory.proyeksi,
          source: 'BPS',
        ),
      ]);
      custom.setMode(SeriesMode.sensus);
      expect(custom.activePoints, hasLength(2));
      expect(custom.lookupYear(2015).kind, YearLookupKind.interpolasi);
      expect(custom.lookupYear(2027).kind, YearLookupKind.model);
    });

    test('CSV dengan titik Sensus/SUPAS menampilkan label dan rentang yang benar', () {
      final custom = AppController([
        const PopulationPoint(
          year: 2010,
          population: 43053732,
          category: DataCategory.sensus,
          source: 'BPS',
        ),
        const PopulationPoint(
          year: 2020,
          population: 48274162,
          category: DataCategory.sensus,
          source: 'BPS',
        ),
        const PopulationPoint(
          year: 2025,
          population: 50759000,
          category: DataCategory.proyeksi,
          source: 'BPS',
        ),
      ]);
      expect(custom.hasCensusSubset, isTrue);
      expect(custom.labelFor(SeriesMode.lengkap), 'Jawa Barat · BPS 2010–2025');
      expect(custom.labelFor(SeriesMode.sensus), 'Sensus & SUPAS · 2010–2020');
      custom.setMode(SeriesMode.sensus);
      expect(custom.activePoints, hasLength(2));
      expect(custom.lookupYear(2015).kind, YearLookupKind.interpolasi);
      expect(custom.lookupYear(2023).kind, YearLookupKind.model);
    });
  });

  group('AppController — kontrol model', () {
    test('slider dibatasi dan mengubah evaluasi', () {
      final c = buildController();
      final mapeBefore = c.evaluation.mapeFib;
      c.setYearsPerTerm(999);
      expect(c.yearsPerTerm, AppController.maxYearsPerTerm);
      expect(c.evaluation.mapeFib, greaterThan(mapeBefore));
      c.setN0(-5);
      expect(c.n0, AppController.minN0);
      c.setN0(99);
      expect(c.n0, AppController.maxN0);
    });

    test('autoFit dan reset mengembalikan parameter hasil cocok otomatis', () {
      final c = buildController();
      c.setYearsPerTerm(25);
      c.setN0(1.2);
      expect(c.evaluation.mapeFib, greaterThan(1));
      c.resetToAutoFit();
      expect(c.yearsPerTerm, closeTo(49.2, 1e-9));
      expect(c.n0, closeTo(2.55, 1e-9));
      expect(c.evaluation.mapeFib, closeTo(1.001, 0.01));
      c.setYearsPerTerm(25);
      c.autoFit();
      expect(c.yearsPerTerm, closeTo(49.2, 1e-9));
    });

    test('toggle eksponensial tidak mengubah metrik Fibonacci', () {
      final c = buildController();
      final before = c.evaluation;
      c.setShowExponential(false);
      expect(c.showExponential, isFalse);
      c.setShowExponential(false);
      expect(identical(c.evaluation, before), isTrue);
    });

    test('notifier dipanggil saat state berubah', () {
      final c = buildController();
      var notifications = 0;
      c.addListener(() => notifications++);
      c.setShowExponential(false);
      c.setHorizon(2040);
      c.setHorizon(2040); // tidak berubah
      c.setMode(SeriesMode.lengkap); // tidak berubah
      expect(notifications, 2);
    });
  });

  group('AppController — horizon dan pemilihan tahun', () {
    test('memilih tahun di atas horizon memperluas horizon', () {
      final c = buildController();
      expect(c.selectYear(2040), isTrue);
      expect(c.horizon, 2040);
      expect(c.selectedYear, 2040);
    });

    test('memilih tahun dalam horizon tidak mengubah horizon', () {
      final c = buildController();
      expect(c.selectYear(2018), isTrue);
      expect(c.horizon, 2035);
      expect(c.selectedYear, 2018);
    });

    test('tahun di luar 2000–2050 ditolak', () {
      final c = buildController();
      expect(c.selectYear(1999), isFalse);
      expect(c.selectYear(2051), isFalse);
      expect(c.selectedYear, 2027);
      expect(c.horizon, 2035);
    });

    test('mengurangi horizon menarik tahun terpilih ke horizon', () {
      final c = buildController();
      c.selectYear(2040);
      c.setHorizon(2030);
      expect(c.horizon, 2030);
      expect(c.selectedYear, 2030);
      c.setHorizon(1900);
      expect(c.horizon, AppController.minHorizon);
      c.setHorizon(3000);
      expect(c.horizon, AppController.maxHorizon);
    });
  });

  group('AppController — ringkasan data', () {
    test('CAGR data aktif', () {
      final c = buildController();
      expect(c.cagrPercent, closeTo(1.077, 0.01));
      c.setMode(SeriesMode.sensus);
      expect(c.cagrPercent, closeTo(1.077, 0.01));
    });
  });
}
