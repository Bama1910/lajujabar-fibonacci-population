/// Implementasi barisan Fibonacci untuk indeks bulat.
///
/// Kedua fungsi mengembalikan nilai yang sama untuk n >= 0:
/// F(0) = 0, F(1) = 1, F(n) = F(n-1) + F(n-2).
library;

/// Versi rekursif naif tanpa memoization.
///
/// Setiap panggilan bercabang menjadi dua panggilan lain, sehingga waktu
/// komputasinya tumbuh eksponensial: O(2^n) (lebih tepatnya Theta(phi^n)).
int fibonacciRecursive(int n) {
  if (n < 0) {
    throw ArgumentError.value(n, 'n', 'Indeks Fibonacci tidak boleh negatif.');
  }
  if (n < 2) return n;
  return fibonacciRecursive(n - 1) + fibonacciRecursive(n - 2);
}

/// Versi rekursif yang menghitung setiap pemanggilan fungsi, termasuk basis.
///
/// Dipakai untuk membuktikan bahwa jumlah pemanggilan = 2 * F(n + 1) - 1.
int fibonacciRecursiveCounted(int n, List<int> counter) {
  counter[0]++;
  if (n < 0) {
    throw ArgumentError.value(n, 'n', 'Indeks Fibonacci tidak boleh negatif.');
  }
  if (n < 2) return n;
  return fibonacciRecursiveCounted(n - 1, counter) + fibonacciRecursiveCounted(n - 2, counter);
}

/// Versi iteratif: satu putaran, dua variabel bantu.
///
/// Waktu O(n), ruang tambahan O(1).
int fibonacciIterative(int n) {
  if (n < 0) {
    throw ArgumentError.value(n, 'n', 'Indeks Fibonacci tidak boleh negatif.');
  }
  if (n < 2) return n;

  var previous = 0;
  var current = 1;
  for (var i = 2; i <= n; i++) {
    final next = previous + current;
    previous = current;
    current = next;
  }
  return current;
}

/// Jumlah pemanggilan fungsi pada [fibonacciRecursive] untuk indeks [n].
///
/// Rekurensinya C(n) = C(n-1) + C(n-2) + 1 dengan C(0) = C(1) = 1,
/// sehingga C(n) = 2 * F(n + 1) - 1.
int fibonacciCallCount(int n) {
  if (n < 0) {
    throw ArgumentError.value(n, 'n', 'Indeks Fibonacci tidak boleh negatif.');
  }
  return 2 * fibonacciIterative(n + 1) - 1;
}
