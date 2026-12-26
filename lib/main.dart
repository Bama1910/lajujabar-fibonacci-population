import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/theme.dart';
import 'data/population_csv.dart';
import 'state/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(kSystemOverlayStyle);

  // runApp langsung dipanggil supaya splash tampil secepat mungkin; CSV dimuat
  // bersamaan dengan animasi. Kalau gagal, LajuJabarApp menampilkan
  // StartupErrorApp setelah splash.
  runApp(const LajuJabarApp(loadController: loadAppController));
}

/// Membaca CSV penduduk lalu menyiapkan [AppController].
Future<AppController> loadAppController() async {
  final points = await loadPopulationFromAsset();
  return AppController(points);
}
