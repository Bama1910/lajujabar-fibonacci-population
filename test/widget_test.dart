import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurva_penduduk/app.dart';
import 'package:kurva_penduduk/data/population_csv.dart';
import 'package:kurva_penduduk/screens/splash_screen.dart';
import 'package:kurva_penduduk/state/app_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Memuat font aplikasi ke test agar lebar teks mirip perangkat asli
/// (bukan font kotak bawaan flutter_test).
Future<void> _loadAppFonts() async {
  final jakarta = FontLoader('PlusJakartaSans');
  for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
  }
  await jakarta.load();

  final mono = FontLoader('JetBrainsMono');
  for (final name in ['Regular', 'Medium']) {
    mono.addFont(rootBundle.load('assets/fonts/JetBrainsMono-$name.ttf'));
  }
  await mono.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppController controller;

  setUpAll(() async {
    await _loadAppFonts();
  });

  setUp(() {
    final points = parsePopulationCsv(
      File('assets/data/penduduk_jabar.csv').readAsStringSync(),
    );
    controller = AppController(points);
  });

  void setScreen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Memajukan waktu melewati seluruh splash dan transisi masuk HomeShell.
  Future<void> pumpPastSplash(WidgetTester tester) async {
    await tester.pump(kSplashTotalDuration);
    await tester.pump(kHomeEnterDuration);
    // Satu frame lagi supaya AnimatedSwitcher membuang splash yang keluar.
    await tester.pump(const Duration(milliseconds: 16));
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(412, 915),
  }) async {
    setScreen(tester, size);
    await tester.pumpWidget(LajuJabarApp(controller: controller));
    await pumpPastSplash(tester);
  }

  testWidgets('splash LajuJabar tampil dulu, lalu masuk halaman Model', (tester) async {
    setScreen(tester, const Size(412, 915));
    await tester.pumpWidget(LajuJabarApp(controller: controller));
    await tester.pump();

    expect(find.text('LajuJabar'), findsOneWidget);
    expect(find.text('Fibonacci × Penduduk Jawa Barat'), findsOneWidget);
    expect(find.text('Pengaturan model'), findsNothing);

    // Di tengah animasi, HomeShell belum dibangun.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Pengaturan model'), findsNothing);
    expect(tester.takeException(), isNull);

    await pumpPastSplash(tester);
    expect(find.text('Pengaturan model'), findsOneWidget);
    expect(find.text('LajuJabar'), findsNothing);
    expect(find.byType(SplashScreen), findsNothing);

    // Kembali dari background tidak memutar ulang splash.
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pump(kSplashTotalDuration);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('Pengaturan model'), findsOneWidget);
  });

  testWidgets('splash menunggu data yang lambat lalu masuk halaman Model', (tester) async {
    setScreen(tester, const Size(412, 915));
    final completer = Completer<AppController>();
    await tester.pumpWidget(LajuJabarApp(loadController: () => completer.future));

    // Animasi sudah lewat, tapi data belum siap: tetap di splash.
    await tester.pump(kSplashTotalDuration);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('LajuJabar'), findsOneWidget);
    expect(find.text('Pengaturan model'), findsNothing);

    completer.complete(controller);
    await tester.pump();
    await pumpPastSplash(tester);
    expect(find.text('Pengaturan model'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('data gagal dimuat menampilkan StartupErrorApp setelah splash', (tester) async {
    setScreen(tester, const Size(412, 915));
    await tester.pumpWidget(
      LajuJabarApp(
        loadController: () async => throw const FormatException('CSV rusak'),
      ),
    );
    await tester.pump();
    expect(find.text('LajuJabar'), findsOneWidget);

    await pumpPastSplash(tester);
    expect(find.byType(StartupErrorApp), findsOneWidget);
    expect(find.text('Data penduduk belum bisa dibaca'), findsOneWidget);
    expect(find.textContaining('CSV rusak'), findsWidgets);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('splash aman di layar sempit 320 px', (tester) async {
    setScreen(tester, const Size(320, 640));
    await tester.pumpWidget(LajuJabarApp(controller: controller));
    for (var ms = 0; ms <= 2800; ms += 200) {
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: 'splash pada $ms ms');
    }
    await pumpPastSplash(tester);
    expect(find.text('Pengaturan model'), findsOneWidget);
  });

  testWidgets('halaman Model menampilkan kartu utama dan prediksi 2027', (tester) async {
    await pumpApp(tester);

    expect(find.text('Fibonacci penduduk Jawa Barat'), findsOneWidget);
    expect(find.text('Pengaturan model'), findsOneWidget);
    expect(find.text('Cek tahun'), findsOneWidget);
    expect(find.text('Proyeksi Fibonacci'), findsOneWidget);
    // Angka utama 2027: 51,85 juta jiwa (fibonacci), 52,48 juta (eksponensial).
    expect(find.text('51,85'), findsOneWidget);
    expect(find.textContaining('52,48'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Gulir ke bawah: metrik ikut dirender.
    await tester.drag(find.byType(ListView).first, const Offset(0, -1400));
    await tester.pump();
    expect(find.textContaining('bukan klaim bahwa Fibonacci'), findsNothing);
    expect(find.text('RMSE Fibonacci'), findsOneWidget);
    expect(find.text('MAPE Fibonacci'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('memilih tahun lewat chip dan mengetik tahun', (tester) async {
    await pumpApp(tester);

    // Chip cepat 2020 -> data BPS persis (proyeksi berbasis SP2010).
    await tester.tap(find.text('2020'));
    await tester.pumpAndSettle();
    expect(find.text('49,94'), findsOneWidget);
    expect(find.text('Proyeksi BPS'), findsOneWidget);
    expect(find.textContaining('SP2010'), findsWidgets);

    // Data tahunan 2010–2025: tiap tahun di rentang itu adalah titik BPS persis.
    await tester.enterText(find.byType(TextField), '2016');
    await tester.pump();
    expect(find.text('47,38'), findsOneWidget);
    expect(find.text('Proyeksi BPS'), findsOneWidget);

    // Tahun sebelum data pertama -> proyeksi model.
    await tester.enterText(find.byType(TextField), '2005');
    await tester.pump();
    expect(find.text('Proyeksi Fibonacci'), findsOneWidget);

    // Tahun setelah data terakhir -> proyeksi model.
    await tester.enterText(find.byType(TextField), '2030');
    await tester.pump();
    expect(find.text('Proyeksi Fibonacci'), findsOneWidget);

    // Tahun di luar rentang -> pesan galat, bukan crash.
    await tester.enterText(find.byType(TextField), '2090');
    await tester.pump();
    expect(find.text('Tahun di luar rentang 2000–2050.'), findsOneWidget);
    expect(controller.selectedYear, 2030);

    // Kembali ke tahun data pertama.
    await tester.enterText(find.byType(TextField), '2010');
    await tester.pump();
    expect(find.text('Tahun di luar rentang 2000–2050.'), findsNothing);
    expect(find.text('43,23'), findsOneWidget);
    expect(find.text('Proyeksi BPS'), findsOneWidget);
  });

  testWidgets('mode tanpa titik Sensus/SUPAS tetap aman dan memakai semua data', (tester) async {
    await pumpApp(tester);

    // Ganti dataset lewat menu dropdown seperti interaksi pengguna.
    await tester.tap(find.text('Jawa Barat · BPS 2010–2025'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tanpa sensus · 2010–2025').last);
    await tester.pumpAndSettle();
    expect(controller.mode, SeriesMode.sensus);
    expect(controller.hasCensusSubset, isFalse);
    expect(controller.activePoints, hasLength(16));
    expect(find.text('49,2 th'), findsOneWidget);

    await tester.tap(find.text('2027 · prediksi'));
    await tester.pump();
    expect(find.text('51,85'), findsOneWidget);
    expect(find.text('Proyeksi Fibonacci'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab Data menampilkan tabel dan sumber', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Data dan rumus'), findsOneWidget);
    expect(find.text('Batas & kejujuran'), findsNothing);
    expect(find.text('Ringkasan data aktif'), findsOneWidget);
    expect(find.text('Tabel penduduk Jawa Barat'), findsOneWidget);
    expect(find.text('50.759.000'), findsOneWidget);
    expect(find.text('43.227.107'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab Algoritma menampilkan pembanding dua metode', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.account_tree_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Menghitung Fibonacci, dua cara'), findsOneWidget);
    expect(find.text('Uji satu indeks'), findsOneWidget);
    expect(find.text('Rekursif naif'), findsOneWidget);
    expect(find.text('Iteratif'), findsOneWidget);
    expect(find.text('Tabel benchmark'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('layar sempit 320 px tidak overflow saat digulir', (tester) async {
    await pumpApp(tester, size: const Size(320, 640));

    expect(find.text('Pengaturan model'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'setelah geser ke-$i');
    }

    await tester.tap(find.byIcon(Icons.table_chart_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'tab Data di layar sempit');

    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -320));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Data geser ke-$i');
    }

    // Mode alternatif juga harus aman di layar 320 px.
    controller.setMode(SeriesMode.sensus);
    controller.selectYear(2044);
    await tester.tap(find.byIcon(Icons.query_stats_rounded));
    await tester.pump();
    expect(controller.mode, SeriesMode.sensus);
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, 320));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Model mode alternatif geser ke-$i');
    }
    await tester.pumpAndSettle();
    expect(find.text('Tanpa sensus · 2010–2025'), findsOneWidget);
    // Eyebrow "LajuJabar · …" dua baris di 320 px, jadi chip sedikit lebih
    // ke bawah; gulir sampai chip terlihat sebelum dicek.
    await tester.dragUntilVisible(
      find.text('2025'),
      find.byType(ListView).first,
      const Offset(0, -80),
    );
    expect(find.text('2025'), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Model mode sensus turun ke-$i');
    }
  });
}
