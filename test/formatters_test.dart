import 'package:flutter_test/flutter_test.dart';
import 'package:kurva_penduduk/core/formatters.dart';

void main() {
  group('Pemformat angka Indonesia', () {
    test('ribuan memakai titik', () {
      expect(formatIntId(0), '0');
      expect(formatIntId(999), '999');
      expect(formatIntId(1000), '1.000');
      expect(formatIntId(35729537), '35.729.537');
      expect(formatIntId(-1250000), '−1.250.000');
    });

    test('desimal memakai koma', () {
      expect(formatDecimalId(1234.5, decimals: 1), '1.234,5');
      expect(formatDecimalId(52.031078, decimals: 2), '52,03');
      expect(formatDecimalId(-0.874, decimals: 3), '−0,874');
      expect(formatDecimalId(double.nan), '–');
    });

    test('juta jiwa dan persen', () {
      expect(formatJuta(52031078), '52,03');
      expect(formatJuta(5163890, decimals: 2), '5,16');
      expect(formatSignedJuta(867188), '+0,87');
      expect(formatSignedJuta(-867188), '−0,87');
      expect(formatPercent(1.356), '1,36%');
      expect(formatPercent(0.568), '0,57%');
      expect(formatSignedPercent(1.69), '+1,69%');
      expect(formatSignedPercent(-0.4), '−0,40%');
    });

    test('parameter model', () {
      expect(formatYearsPerTerm(35.5), '35,5');
      expect(formatIndex(2.55), '2,55');
      expect(formatIndex(2.5), '2,50');
    });

    test('durasi dari nanodetik', () {
      expect(formatDurationFromNanos(-1), '–');
      expect(formatDurationFromNanos(50), '<0,1 µs');
      expect(formatDurationFromNanos(500), '0,50 µs');
      expect(formatDurationFromNanos(5000), '5,0 µs');
      expect(formatDurationFromNanos(250000), '250 µs');
      expect(formatDurationFromNanos(1500000), '1,50 ms');
    });

    test('jumlah besar diringkas', () {
      expect(formatCompactCount(150), '150');
      expect(formatCompactCount(2692537), '2,69 jt');
      expect(formatCompactCount(1500000000), '1,50 M');
    });
  });
}
