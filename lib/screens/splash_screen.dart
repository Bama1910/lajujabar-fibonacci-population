import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../widgets/common.dart';

// ---------------------------------------------------------------------------
// PENGATURAN WAKTU SPLASH
// Semua waktu dihitung dari awal splash (0 ms). Ubah angka di sini saja.
// ---------------------------------------------------------------------------

/// Panjang total animasi splash, dari muncul sampai selesai fade-out.
const Duration kSplashTotalDuration = Duration(milliseconds: 3200);

/// Saat HomeShell mulai masuk, di tengah fade-out splash supaya keduanya
/// bersilangan mulus. Harus di antara [_kHoldEnd] dan [kSplashTotalDuration].
const Duration kSplashHandoffAt = Duration(milliseconds: 2550);

/// Lama HomeShell fade + scale masuk (2550 + 390 = selesai di 2940 ms).
const Duration kHomeEnterDuration = Duration(milliseconds: 390);
const Curve kHomeEnterCurve = Curves.easeOutCubic;
const double kHomeEnterScaleFrom = 0.98;

// 1. Kilau gradien latar.
const Duration _kSheenStart = Duration.zero;
const Duration _kSheenEnd = Duration(milliseconds: 400);
// 2. BrandMark muncul dan membesar.
const Duration _kLogoStart = Duration(milliseconds: 200);
const Duration _kLogoEnd = Duration(milliseconds: 900);
// 3. Garis pertumbuhan tergambar.
const Duration _kLinesStart = Duration(milliseconds: 600);
const Duration _kLinesEnd = Duration(milliseconds: 1500);
// 4. Wordmark "LajuJabar".
const Duration _kWordmarkStart = Duration(milliseconds: 1500);
const Duration _kWordmarkEnd = Duration(milliseconds: 1950);
// 5. Tagline.
const Duration _kTaglineStart = Duration(milliseconds: 1500);
const Duration _kTaglineEnd = Duration(milliseconds: 2000);
// 6. Jeda diam. Kalau data belum siap, splash berhenti di titik ini.
const Duration _kHoldEnd = Duration(milliseconds: 2300);
// 7. Fade-out + membesar tipis, berakhir di kSplashTotalDuration.

const Curve _kSheenCurve = Curves.easeOut;
const Curve _kLogoCurve = Curves.easeOutCubic;
const Curve _kLinesCurve = Curves.easeInOutCubic;
const Curve _kWordmarkCurve = Curves.easeOutCubic;
const Curve _kTaglineCurve = Curves.easeOut;
const Curve _kExitCurve = Curves.easeInOutCubic;

/// Satu putaran indikator denyut saat menunggu data.
const Duration _kPulsePeriod = Duration(milliseconds: 1200);

const double _kLogoSize = 104;
const double _kLogoScaleFrom = 0.8;
const double _kWordmarkSize = 40;
const double _kWordmarkSpacingFrom = 6;
const double _kWordmarkSpacingTo = -0.8;
const double _kWordmarkRise = 14;
const double _kExitScaleTo = 1.03;
const String _kTagline = 'Fibonacci × Penduduk Jawa Barat';

double _fraction(Duration d) =>
    d.inMicroseconds / kSplashTotalDuration.inMicroseconds;

Interval _interval(Duration start, Duration end, Curve curve) =>
    Interval(_fraction(start), _fraction(end), curve: curve);

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// Animasi pembuka. Diputar sekali; [onFinished] dipanggil satu kali saat
/// splash siap diganti HomeShell. Kalau [ready] masih false ketika jeda
/// selesai, splash menunggu dengan indikator denyut sampai [ready] true.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.ready, required this.onFinished});

  final bool ready;
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _sheen;
  late final Animation<double> _logo;
  late final Animation<double> _logoScale;
  late final Animation<double> _lines;
  late final Animation<double> _wordmark;
  late final Animation<double> _tagline;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _exitScale;

  final double _holdT = _fraction(_kHoldEnd);
  final double _handoffT = _fraction(kSplashHandoffAt);

  bool _waiting = false;
  bool _handedOff = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: kSplashTotalDuration);

    _sheen = CurvedAnimation(
      parent: _controller,
      curve: _interval(_kSheenStart, _kSheenEnd, _kSheenCurve),
    );
    _logo = CurvedAnimation(
      parent: _controller,
      curve: _interval(_kLogoStart, _kLogoEnd, _kLogoCurve),
    );
    _logoScale = Tween<double>(begin: _kLogoScaleFrom, end: 1).animate(_logo);
    _lines = CurvedAnimation(
      parent: _controller,
      curve: _interval(_kLinesStart, _kLinesEnd, _kLinesCurve),
    );
    _wordmark = CurvedAnimation(
      parent: _controller,
      curve: _interval(_kWordmarkStart, _kWordmarkEnd, _kWordmarkCurve),
    );
    _tagline = CurvedAnimation(
      parent: _controller,
      curve: _interval(_kTaglineStart, _kTaglineEnd, _kTaglineCurve),
    );
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero).animate(_tagline);

    final exit = CurvedAnimation(
      parent: _controller,
      curve: _interval(_kHoldEnd, kSplashTotalDuration, _kExitCurve),
    );
    _exitOpacity = Tween<double>(begin: 1, end: 0).animate(exit);
    _exitScale = Tween<double>(begin: 1, end: _kExitScaleTo).animate(exit);

    _controller
      ..addListener(_onTick)
      ..forward();
  }

  void _onTick() {
    final value = _controller.value;

    // Data belum siap: berhenti tepat di akhir jeda dan tampilkan denyut.
    if (!widget.ready && !_waiting && value >= _holdT) {
      setState(() => _waiting = true);
      _controller.value = _holdT; // sekaligus menghentikan controller
      return;
    }

    if (!_handedOff && value >= _handoffT) {
      _handedOff = true;
      widget.onFinished();
    }
  }

  @override
  void didUpdateWidget(covariant SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && _waiting) {
      _waiting = false;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bg,
      child: FadeTransition(
        opacity: _exitOpacity,
        child: ScaleTransition(
          scale: _exitScale,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _SplashSheen(reveal: _sheen, drift: _controller),
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 280,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildLogo(),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 248,
                              height: 76,
                              child: CustomPaint(
                                painter: _GrowthLinesPainter(progress: _lines),
                              ),
                            ),
                            const SizedBox(height: 22),
                            _buildWordmark(),
                            const SizedBox(height: 10),
                            FadeTransition(
                              opacity: _tagline,
                              child: SlideTransition(
                                position: _taglineSlide,
                                child: Text(
                                  _kTagline,
                                  maxLines: 1,
                                  softWrap: false,
                                  textAlign: TextAlign.center,
                                  style: appMono(
                                    size: 11.5,
                                    color: AppColors.textMuted,
                                    letterSpacing: 0.4,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 12,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                child: _waiting ? const _WaitingPulse() : const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return SizedBox(
      width: 170,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          FadeTransition(
            opacity: _logo,
            child: Container(
              width: 170,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.cyan.withValues(alpha: 0.20),
                    AppColors.orange.withValues(alpha: 0.05),
                    AppColors.cyan.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: _logo,
            child: ScaleTransition(
              scale: _logoScale,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_kLogoSize * 0.3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cyan.withValues(alpha: 0.16),
                      blurRadius: 36,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const BrandMark(size: _kLogoSize),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWordmark() {
    return AnimatedBuilder(
      animation: _wordmark,
      builder: (context, _) {
        final t = _wordmark.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * _kWordmarkRise),
            child: Text.rich(
              const TextSpan(
                children: [
                  TextSpan(text: 'Laju', style: TextStyle(color: AppColors.text)),
                  TextSpan(text: 'Jabar', style: TextStyle(color: AppColors.cyan)),
                ],
              ),
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: kFontSans,
                fontSize: _kWordmarkSize,
                fontWeight: FontWeight.w700,
                height: 1.15,
                letterSpacing: _lerp(_kWordmarkSpacingFrom, _kWordmarkSpacingTo, t),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Dua kilau radial lembut (cyan kiri atas, oranye kanan bawah) yang bergeser
/// pelan selama splash.
class _SplashSheen extends StatelessWidget {
  const _SplashSheen({required this.reveal, required this.drift});

  final Animation<double> reveal;
  final Animation<double> drift;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: reveal,
      child: AnimatedBuilder(
        animation: drift,
        builder: (context, _) {
          final d = drift.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.lerp(
                      const Alignment(-0.95, -0.95),
                      const Alignment(-0.55, -0.6),
                      d,
                    )!,
                    radius: 1.05,
                    colors: [
                      AppColors.cyan.withValues(alpha: 0.13),
                      AppColors.cyan.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.lerp(
                      const Alignment(0.95, 0.95),
                      const Alignment(0.6, 0.55),
                      d,
                    )!,
                    radius: 1.0,
                    colors: [
                      AppColors.orange.withValues(alpha: 0.10),
                      AppColors.orange.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kurva Fibonacci (oranye) dan garis data (cyan) yang tergambar bertahap
/// dari kiri bawah ke kanan atas, senada dengan [BrandMark].
class _GrowthLinesPainter extends CustomPainter {
  _GrowthLinesPainter({required this.progress}) : super(repaint: progress);

  final Animation<double> progress;

  static const double _stagger = 0.12;
  static const double _phi = 1.6180339887;

  static const List<Offset> _dataPoints = [
    Offset(0.03, 0.80),
    Offset(0.18, 0.75),
    Offset(0.33, 0.68),
    Offset(0.48, 0.59),
    Offset(0.62, 0.49),
    Offset(0.76, 0.37),
    Offset(0.87, 0.26),
    Offset(0.95, 0.17),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    if (t <= 0) return;
    final w = size.width;
    final h = size.height;

    canvas.drawLine(
      Offset(0, h - 0.5),
      Offset(w * t, h - 0.5),
      Paint()
        ..color = AppColors.border.withValues(alpha: 0.9)
        ..strokeWidth = 1,
    );

    // Kurva Fibonacci: tumbuh sebanding φ^x, dari kiri bawah ke kanan atas.
    const k = 4.2;
    final denom = math.pow(_phi, k) - 1;
    final fib = Path()..moveTo(w * 0.03, h * 0.90);
    for (var i = 1; i <= 48; i++) {
      final x = i / 48;
      final y = (math.pow(_phi, x * k) - 1) / denom;
      fib.lineTo(_lerp(w * 0.03, w * 0.95, x), _lerp(h * 0.90, h * 0.12, y));
    }

    final data = Path()..moveTo(_dataPoints.first.dx * w, _dataPoints.first.dy * h);
    for (final p in _dataPoints.skip(1)) {
      data.lineTo(p.dx * w, p.dy * h);
    }

    final fibT = const Interval(0, 1 - _stagger).transform(t);
    final dataT = const Interval(_stagger, 1).transform(t);

    _drawPartial(canvas, fib, fibT, AppColors.orange);
    _drawPartial(canvas, data, dataT, AppColors.cyan);

    // Titik ujung data muncul saat garis cyan hampir selesai.
    final dot = Curves.easeOutBack.transform(((dataT - 0.85) / 0.15).clamp(0.0, 1.0));
    if (dot > 0) {
      final end = Offset(_dataPoints.last.dx * w, _dataPoints.last.dy * h);
      canvas.drawCircle(end, 9 * dot, Paint()..color = AppColors.cyan.withValues(alpha: 0.18));
      canvas.drawCircle(end, 4.4 * dot, Paint()..color = AppColors.cyan);
    }
  }

  void _drawPartial(Canvas canvas, Path path, double t, Color color) {
    if (t <= 0) return;
    for (final metric in path.computeMetrics()) {
      final length = metric.length * t;
      final partial = metric.extractPath(0, length);

      canvas.drawPath(
        partial,
        Paint()
          ..color = color.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        partial,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Kepala garis yang bercahaya selama masih tergambar.
      if (t < 1) {
        final tip = metric.getTangentForOffset(length);
        if (tip != null) {
          canvas.drawCircle(
            tip.position,
            5,
            Paint()
              ..color = color.withValues(alpha: 0.45)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthLinesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Tiga titik cyan yang berdenyut, hanya tampil selama menunggu data.
class _WaitingPulse extends StatefulWidget {
  const _WaitingPulse();

  @override
  State<_WaitingPulse> createState() => _WaitingPulseState();
}

class _WaitingPulseState extends State<_WaitingPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: _kPulsePeriod,
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat data',
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 7),
                _dot((math.sin((_pulse.value - i * 0.18) * 2 * math.pi) + 1) / 2),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _dot(double wave) {
    return Transform.scale(
      scale: 0.8 + 0.3 * wave,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.cyan.withValues(alpha: 0.25 + 0.75 * wave),
        ),
      ),
    );
  }
}
