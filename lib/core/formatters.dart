/// Pemformat angka dengan gaya Indonesia: titik untuk ribuan, koma untuk desimal.
library;

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write('.');
    }
  }
  return buffer.toString();
}

String formatIntId(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  return '${negative ? '−' : ''}${_groupThousands(digits)}';
}

String formatDecimalId(double value, {int decimals = 2}) {
  if (!value.isFinite) return '–';
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final whole = _groupThousands(parts[0]);
  final result = parts.length > 1 ? '$whole,${parts[1]}' : whole;
  return '${negative ? '−' : ''}$result';
}

/// Angka penduduk (jiwa) menjadi "juta jiwa" tanpa satuan.
String formatJuta(double jiwa, {int decimals = 2}) => formatDecimalId(jiwa / 1000000, decimals: decimals);

String formatSignedJuta(double jiwa, {int decimals = 2}) {
  final sign = jiwa < 0 ? '−' : '+';
  return '$sign${formatDecimalId(jiwa.abs() / 1000000, decimals: decimals)}';
}

/// Menerima nilai persen (0–100), misalnya 1.69 menjadi "1,69%".
String formatPercent(double percent, {int decimals = 2}) => '${formatDecimalId(percent, decimals: decimals)}%';

String formatSignedPercent(double percent, {int decimals = 2}) {
  final sign = percent < 0 ? '−' : '+';
  return '$sign${formatDecimalId(percent.abs(), decimals: decimals)}%';
}

/// Parameter "tahun per suku Fibonacci": satu angka desimal (35,5).
String formatYearsPerTerm(double value) {
  final rounded = double.parse(value.toStringAsFixed(1));
  return formatDecimalId(rounded, decimals: 1);
}

/// Indeks awal n0: dua angka desimal (2,55).
String formatIndex(double value) => formatDecimalId(value, decimals: 2);

/// Waktu dari nanodetik menjadi satuan yang enak dibaca.
String formatDurationFromNanos(int nanoseconds) {
  if (nanoseconds < 0) return '–';
  if (nanoseconds < 100) return '<0,1 µs';
  if (nanoseconds < 1000) {
    return '${formatDecimalId(nanoseconds / 1000, decimals: 2)} µs';
  }
  if (nanoseconds < 1000000) {
    final micros = nanoseconds / 1000;
    return '${formatDecimalId(micros, decimals: micros < 100 ? 1 : 0)} µs';
  }
  return '${formatDecimalId(nanoseconds / 1000000, decimals: 2)} ms';
}

/// Jumlah panggilan besar diringkas untuk ruang sempit: 2.692.537 -> "2,69 jt".
String formatCompactCount(int value) {
  if (value >= 1000000000) return '${formatDecimalId(value / 1000000000, decimals: 2)} M';
  if (value >= 1000000) return '${formatDecimalId(value / 1000000, decimals: 2)} jt';
  return formatIntId(value);
}
