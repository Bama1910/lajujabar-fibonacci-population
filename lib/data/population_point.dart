import 'package:flutter/foundation.dart';

/// Sumber angka untuk satu titik penduduk.
enum DataCategory {
  sensus('Sensus'),
  supas('SUPAS'),
  proyeksi('Proyeksi BPS');

  const DataCategory(this.label);

  final String label;
}

/// Satu baris data penduduk Jawa Barat.
@immutable
class PopulationPoint {
  const PopulationPoint({
    required this.year,
    required this.population,
    required this.category,
    required this.source,
  });

  final int year;
  final int population;
  final DataCategory category;
  final String source;

  bool get isCensus => category == DataCategory.sensus || category == DataCategory.supas;

  @override
  String toString() => 'PopulationPoint($year, $population, ${category.name})';
}
