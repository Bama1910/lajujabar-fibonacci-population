import 'package:flutter/services.dart';

import 'population_point.dart';

/// Lokasi berkas CSV yang dipaketkan bersama aplikasi.
///
/// Kalau data BPS diperbarui, cukup ganti isi berkas ini dengan kolom yang sama:
/// `tahun,jumlah_jiwa,jenis,sumber`.
const String kPopulationCsvAsset = 'assets/data/penduduk_jabar.csv';

/// Membaca CSV penduduk dari asset.
Future<List<PopulationPoint>> loadPopulationFromAsset([
  String assetPath = kPopulationCsvAsset,
]) async {
  final text = await rootBundle.loadString(assetPath);
  return parsePopulationCsv(text);
}

/// Parser CSV kecil yang mendukung tanda kutip ganda dan baris CRLF/LF.
List<PopulationPoint> parsePopulationCsv(String csv) {
  final rows = _parseRows(csv);
  final points = <PopulationPoint>[];
  final seenYears = <int>{};

  for (var i = 0; i < rows.length; i++) {
    final row = rows[i].map((cell) => cell.trim()).toList();
    if (row.every((cell) => cell.isEmpty)) continue;

    // Lewati baris header.
    if (row.first.toLowerCase() == 'tahun') continue;

    if (row.length < 4) {
      throw FormatException('Baris ${i + 1}: kolom harus 4 (tahun, jumlah_jiwa, jenis, sumber).');
    }

    final year = int.tryParse(row[0]);
    // Terima pemisah ribuan gaya Indonesia ("48.274.162") atau spasi.
    final population = int.tryParse(row[1].replaceAll(RegExp(r'[.\s]'), ''));
    if (year == null || population == null || population <= 0) {
      throw FormatException('Baris ${i + 1}: tahun atau jumlah penduduk tidak valid.');
    }
    if (!seenYears.add(year)) {
      throw FormatException('Baris ${i + 1}: tahun $year muncul lebih dari sekali.');
    }

    final category = _parseCategory(row[2], i + 1);
    points.add(
      PopulationPoint(
        year: year,
        population: population,
        category: category,
        source: row[3],
      ),
    );
  }

  if (points.isEmpty) {
    throw const FormatException('CSV penduduk tidak berisi data.');
  }

  points.sort((a, b) => a.year.compareTo(b.year));
  return points;
}

DataCategory _parseCategory(String value, int line) {
  switch (value.toLowerCase()) {
    case 'sensus':
      return DataCategory.sensus;
    case 'supas':
      return DataCategory.supas;
    case 'proyeksi':
      return DataCategory.proyeksi;
    default:
      throw FormatException('Baris $line: jenis data "$value" tidak dikenal (Sensus/SUPAS/Proyeksi).');
  }
}

List<List<String>> _parseRows(String input) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < input.length; i++) {
    final char = input[i];
    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(char);
      }
      continue;
    }

    if (char == '"') {
      inQuotes = true;
    } else if (char == ',') {
      endField();
    } else if (char == '\n') {
      endRow();
    } else if (char == '\r') {
      // Abaikan CR; baris diakhiri oleh LF (atau CR tunggal).
      if (i + 1 < input.length && input[i + 1] == '\n') {
        continue;
      }
      endRow();
    } else {
      field.write(char);
    }
  }

  if (inQuotes) {
    throw const FormatException('CSV memiliki tanda kutip yang tidak ditutup.');
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    endRow();
  }
  return rows;
}
