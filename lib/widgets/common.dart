import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Kartu dasar dengan permukaan sedikit bergradasi dan garis tepi tipis.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient: AppColors.surfaceSheen,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: child,
    );
  }
}

/// Header halaman: eyebrow kecil, judul, dan aksesori di kanan.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: appMono(
                  size: 10.5,
                  weight: FontWeight.w500,
                  color: AppColors.cyan,
                  letterSpacing: 1.25,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: kFontSans,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  height: 1.16,
                  letterSpacing: -0.55,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: trailing,
          ),
        ],
      ],
    );
  }
}

/// Label kecil bergaya pil untuk kategori/sumber.
class TagPill extends StatelessWidget {
  const TagPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 9.5, vertical: dense ? 3.5 : 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: kFontSans,
              fontSize: dense ? 10.2 : 10.8,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.15,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol ikon persegi-bulat kecil dengan area sentuh yang nyaman.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.size = 38,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: Material(
          color: AppColors.surfaceAlt,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                size: 19,
                color: enabled ? AppColors.text : AppColors.textFaint.withValues(alpha: 0.55),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo kecil: dua kurva dan satu titik, menggambarkan tema aplikasi.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.surfaceSheen,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: CustomPaint(painter: _BrandMarkPainter()),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.65)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(w * 0.26, h * 0.68), Offset(w * 0.74, h * 0.68), gridPaint);
    canvas.drawLine(Offset(w * 0.26, h * 0.34), Offset(w * 0.26, h * 0.72), gridPaint);

    final fibPaint = Paint()
      ..color = AppColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    final fib = Path()
      ..moveTo(w * 0.24, h * 0.70)
      ..cubicTo(w * 0.42, h * 0.67, w * 0.52, h * 0.4, w * 0.76, h * 0.25);
    canvas.drawPath(fib, fibPaint);

    final dataPaint = Paint()
      ..color = AppColors.cyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final data = Path()
      ..moveTo(w * 0.24, h * 0.60)
      ..lineTo(w * 0.43, h * 0.53)
      ..lineTo(w * 0.59, h * 0.40)
      ..lineTo(w * 0.76, h * 0.27);
    canvas.drawPath(data, dataPaint);

    canvas.drawCircle(
      Offset(w * 0.76, h * 0.27),
      w * 0.065,
      Paint()..color = AppColors.cyan,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Pembatas tipis dengan label kecil di kiri.
class ThinSectionLabel extends StatelessWidget {
  const ThinSectionLabel(this.label, {super.key, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label.toUpperCase(),
          style: appMono(
            size: 10,
            weight: FontWeight.w500,
            color: AppColors.textFaint,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Divider(height: 1, color: AppColors.border)),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          Text(
            trailing!,
            style: appMono(size: 10, color: AppColors.textFaint, letterSpacing: 0.4),
          ),
        ],
      ],
    );
  }
}
