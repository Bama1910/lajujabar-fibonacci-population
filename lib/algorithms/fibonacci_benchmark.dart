import 'package:flutter/foundation.dart';

import 'fibonacci.dart';

/// Hasil pengukuran satu indeks. Waktu dalam nanodetik per pemanggilan.
@immutable
class FibonacciMeasurement {
  const FibonacciMeasurement({
    required this.n,
    required this.value,
    required this.calls,
    required this.recursiveNanos,
    required this.iterativeNanos,
  });

  final int n;
  final int value;
  final int calls;

  /// -1 berarti metode rekursif tidak diukur (misalnya n > 32).
  final int recursiveNanos;
  final int iterativeNanos;
}

/// Menjalankan pengukuran di isolate terpisah agar UI tidak tersendat.
Future<FibonacciMeasurement> measureFibonacci({
  required int n,
  bool measureRecursive = true,
  bool measureIterative = true,
}) async {
  final result = await compute(_measureEntry, <String, int>{
    'n': n,
    'recursive': measureRecursive ? 1 : 0,
    'iterative': measureIterative ? 1 : 0,
  });

  return FibonacciMeasurement(
    n: result['n']!,
    value: result['value']!,
    calls: result['calls']!,
    recursiveNanos: result['recursiveNanos']!,
    iterativeNanos: result['iterativeNanos']!,
  );
}

Map<String, int> _measureEntry(Map<String, int> request) {
  final n = request['n']!;
  final measureRecursive = request['recursive'] == 1;
  final measureIterative = request['iterative'] == 1;

  final value = fibonacciIterative(n);
  final calls = fibonacciCallCount(n);

  var recursiveNanos = -1;
  if (measureRecursive) {
    if (n > 34) {
      throw ArgumentError('Pengukuran rekursif naif dibatasi sampai n = 34.');
    }
    // Pemanasan singkat supaya JIT/allocator tidak mendominasi hasil pertama.
    fibonacciRecursive(n <= 20 ? n : 20);
    final repeats = switch (n) {
      <= 14 => 300,
      <= 18 => 80,
      <= 22 => 15,
      <= 26 => 3,
      _ => 1,
    };
    final stopwatch = Stopwatch()..start();
    var sink = 0;
    for (var i = 0; i < repeats; i++) {
      sink += fibonacciRecursive(n);
    }
    stopwatch.stop();
    // Cegah kompiler menganggap loop tidak terpakai.
    if (sink == -1) {
      // ignore: avoid_print
      print('mustahil');
    }
    recursiveNanos = (stopwatch.elapsedMicroseconds * 1000) ~/ repeats;
    if (recursiveNanos < 1) recursiveNanos = 1;
  }

  var iterativeNanos = -1;
  if (measureIterative) {
    final repeats = 2000;
    fibonacciIterative(n); // pemanasan
    final stopwatch = Stopwatch()..start();
    var sink = 0;
    for (var i = 0; i < repeats; i++) {
      sink += fibonacciIterative(n);
    }
    stopwatch.stop();
    if (sink == -1) {
      // ignore: avoid_print
      print('mustahil');
    }
    iterativeNanos = (stopwatch.elapsedMicroseconds * 1000) ~/ repeats;
    if (iterativeNanos < 1) iterativeNanos = 1;
  }

  return <String, int>{
    'n': n,
    'value': value,
    'calls': calls,
    'recursiveNanos': recursiveNanos,
    'iterativeNanos': iterativeNanos,
  };
}
