import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Palet gelap yang hangat: arang kehijauan, kertas gading, dan tiga aksen data.
abstract final class AppColors {
  static const Color bg = Color(0xFF0E1417);
  static const Color surface = Color(0xFF161E22);
  static const Color surfaceAlt = Color(0xFF1C262B);
  static const Color surfaceAlt2 = Color(0xFF222E34);
  static const Color border = Color(0xFF27343A);
  static const Color borderStrong = Color(0xFF36464E);

  static const Color text = Color(0xFFF2EFE8);
  static const Color textMuted = Color(0xFFA0ADB2);
  static const Color textFaint = Color(0xFF75848B);

  static const Color cyan = Color(0xFF62C7D5);
  static const Color orange = Color(0xFFF08A5D);
  static const Color green = Color(0xFF8AC08C);
  static const Color amber = Color(0xFFE3B45C);
  static const Color danger = Color(0xFFE68078);

  static const Color onAccent = Color(0xFF07171B);

  static const LinearGradient surfaceSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF192328), Color(0xFF151D21)],
  );
}

const String kFontSans = 'PlusJakartaSans';
const String kFontMono = 'JetBrainsMono';

TextStyle appMono({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.textMuted,
  double? height,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: kFontMono,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.cyan,
    onPrimary: AppColors.onAccent,
    secondary: AppColors.orange,
    onSecondary: AppColors.onAccent,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    error: AppColors.danger,
    onError: Colors.white,
    outline: AppColors.borderStrong,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    canvasColor: AppColors.bg,
    fontFamily: kFontSans,
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
          fontFamily: kFontSans,
        )
        .copyWith(
          bodyLarge: const TextStyle(
            fontFamily: kFontSans,
            fontSize: 15,
            height: 1.55,
            color: AppColors.text,
          ),
          bodyMedium: const TextStyle(
            fontFamily: kFontSans,
            fontSize: 13.5,
            height: 1.55,
            color: AppColors.text,
          ),
          bodySmall: const TextStyle(
            fontFamily: kFontSans,
            fontSize: 12,
            height: 1.5,
            color: AppColors.textMuted,
          ),
        ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.cyan,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.surfaceAlt2,
        disabledForegroundColor: AppColors.textFaint,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(
          fontFamily: kFontSans,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        elevation: 0,
        splashFactory: InkRipple.splashFactory,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(
          fontFamily: kFontSans,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 4,
      activeTrackColor: AppColors.cyan,
      inactiveTrackColor: AppColors.borderStrong,
      thumbColor: AppColors.cyan,
      overlayColor: AppColors.cyan.withValues(alpha: 0.14),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5, elevation: 0, pressedElevation: 0),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
      trackShape: const RoundedRectSliderTrackShape(),
      showValueIndicator: ShowValueIndicator.never,
      valueIndicatorColor: AppColors.cyan,
      valueIndicatorTextStyle: const TextStyle(
        fontFamily: kFontSans,
        fontWeight: FontWeight.w700,
        color: AppColors.onAccent,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surfaceAlt,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
      textStyle: const TextStyle(fontFamily: kFontSans, color: AppColors.text, fontSize: 13.5),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceAlt2,
      contentTextStyle: const TextStyle(
        fontFamily: kFontSans,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.text,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.cyan,
      selectionColor: AppColors.cyan.withValues(alpha: 0.28),
      selectionHandleColor: AppColors.cyan,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.cyan,
      linearTrackColor: AppColors.border,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderStrong),
      ),
      textStyle: const TextStyle(fontFamily: kFontSans, fontSize: 11.5, color: AppColors.text),
      waitDuration: const Duration(milliseconds: 500),
    ),
  );
}

/// Supaya status bar dan navigation bar menyatu dengan latar gelap.
const SystemUiOverlayStyle kSystemOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: AppColors.surface,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarDividerColor: AppColors.border,
);
