import 'package:flutter_test/flutter_test.dart';
import 'package:kurva_penduduk/algorithms/fibonacci.dart';
import 'package:kurva_penduduk/algorithms/fibonacci_benchmark.dart';

void main() {
  group('Fibonacci', () {
    test('versi rekursif dan iteratif memberi nilai yang sama', () {
      for (var n = 0; n <= 24; n++) {
        expect(fibonacciRecursive(n), fibonacciIterative(n), reason: 'n = $n');
      }
    });

    test('nilai-nilai yang diketahui', () {
      expect(fibonacciIterative(0), 0);
      expect(fibonacciIterative(1), 1);
      expect(fibonacciIterative(10), 55);
      expect(fibonacciRecursive(20), 6765);
      expect(fibonacciIterative(30), 832040);
      expect(fibonacciIterative(42), 267914296);
    });

    test('jumlah panggilan rekursif mengikuti 2*F(n+1) - 1', () {
      for (final n in <int>[0, 1, 2, 3, 5, 8, 10, 15, 18]) {
        final counter = <int>[0];
        final value = fibonacciRecursiveCounted(n, counter);
        expect(value, fibonacciIterative(n), reason: 'nilai n = $n');
        expect(counter[0], fibonacciCallCount(n), reason: 'capaian n = $n');
        expect(counter[0], 2 * fibonacciIterative(n + 1) - 1);
      }
      expect(fibonacciCallCount(5), 15);
      expect(fibonacciCallCount(30), 2692537);
    });

    test('indeks negatif ditolak', () {
      expect(() => fibonacciRecursive(-1), throwsArgumentError);
      expect(() => fibonacciIterative(-1), throwsArgumentError);
      expect(() => fibonacciCallCount(-1), throwsArgumentError);
    });

    test('pengukuran di isolate mengembalikan nilai, panggilan, dan waktu', () async {
      final measurement = await measureFibonacci(n: 20);
      expect(measurement.n, 20);
      expect(measurement.value, 6765);
      expect(measurement.calls, fibonacciCallCount(20));
      expect(measurement.recursiveNanos, greaterThan(0));
      expect(measurement.iterativeNanos, greaterThan(0));
    });

    test('n di atas 32 tidak mengukur rekursif', () async {
      final measurement = await measureFibonacci(
        n: 40,
        measureRecursive: false,
      );
      expect(measurement.value, fibonacciIterative(40));
      expect(measurement.recursiveNanos, -1);
      expect(measurement.iterativeNanos, greaterThan(0));
    });
  });
}
