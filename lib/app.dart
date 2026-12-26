import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/splash_screen.dart';
import 'state/app_controller.dart';

/// Akar aplikasi: tema, status bar, splash pembuka, lalu shell tiga tab.
///
/// Berikan [controller] yang sudah siap (dipakai di test), atau
/// [loadController] untuk memuat data sambil splash diputar (dipakai di
/// `main.dart`). Status loading disimpan di sini dengan `setState`.
class LajuJabarApp extends StatefulWidget {
  const LajuJabarApp({super.key, this.controller, this.loadController})
      : assert(
          controller != null || loadController != null,
          'Berikan controller atau loadController.',
        );

  final AppController? controller;
  final Future<AppController> Function()? loadController;

  @override
  State<LajuJabarApp> createState() => _LajuJabarAppState();
}

class _LajuJabarAppState extends State<LajuJabarApp> {
  AppController? _controller;
  Object? _error;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
    final loader = widget.loadController;
    if (_controller == null && loader != null) {
      Future.sync(loader).then(
        (controller) {
          if (mounted) setState(() => _controller = controller);
        },
        onError: (Object error) {
          if (mounted) setState(() => _error = error);
        },
      );
    }
  }

  void _handleSplashFinished() {
    setState(() => _splashDone = true);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null && _splashDone) {
      return StartupErrorApp(message: '$error');
    }

    final controller = _controller;
    final Widget child = _splashDone && controller != null
        ? HomeShell(key: const ValueKey('home'), controller: controller)
        : SplashScreen(
            key: const ValueKey('splash'),
            ready: controller != null || error != null,
            onFinished: _handleSplashFinished,
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kSystemOverlayStyle,
      child: MaterialApp(
        title: 'LajuJabar',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        themeMode: ThemeMode.dark,
        // Isi root diganti di tempat (bukan Navigator.push), jadi tombol
        // back dari HomeShell tidak pernah kembali ke splash.
        home: ColoredBox(
          color: AppColors.bg,
          child: AnimatedSwitcher(
            duration: kHomeEnterDuration,
            switchInCurve: kHomeEnterCurve,
            layoutBuilder: (current, previous) => Stack(
              fit: StackFit.expand,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: kHomeEnterScaleFrom, end: 1).animate(animation),
                child: child,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Tampilan darurat bila CSV gagal dibaca — menjelaskan apa yang salah
/// alih-alih menampilkan layar kosong.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LajuJabar',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.table_rows_outlined, color: AppColors.amber, size: 30),
                    const SizedBox(height: 14),
                    const Text(
                      'Data penduduk belum bisa dibaca',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Periksa assets/data/penduduk_jabar.csv. Kolom yang diharapkan: '
                      'tahun, jumlah_jiwa, jenis, sumber.',
                      style: TextStyle(
                        fontFamily: kFontSans,
                        fontSize: 13.5,
                        height: 1.55,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      message,
                      style: appMono(size: 11.5, color: AppColors.textFaint, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
