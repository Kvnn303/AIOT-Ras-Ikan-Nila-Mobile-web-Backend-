import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Token warna DESIGN.md v2.1 (sumber tunggal untuk mobile) ──────────────────
// Tidak ada warna di luar token ini. Nilai hex identik dengan tabel DESIGN.md.

class AppColors {
  AppColors._();

  // Terang — DESIGN.md 2.1
  static const Color bg = Color(0xFFF4F8F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFE9F1F3);
  static const Color border = Color(0xFFD5E2E5);
  static const Color text = Color(0xFF0F2A2E);
  static const Color muted = Color(0xFF4A6468);
  static const Color primary = Color(0xFF0B6E78);
  static const Color primaryContrast = Color(0xFFFFFFFF);
  static const Color primaryTint = Color(0xFFE2EEEF);

  static const Color normal = Color(0xFF157A43);
  static const Color normalBg = Color(0xFFDDF3E6);
  static const Color normalOn = Color(0xFF0F5C33);

  static const Color warning = Color(0xFF8A5A00);
  static const Color warningBg = Color(0xFFFFF1CC);
  static const Color warningOn = Color(0xFF6B4500);

  static const Color danger = Color(0xFFB3261E);
  static const Color dangerBg = Color(0xFFFDE3E1);
  static const Color dangerOn = Color(0xFF8C1D18);

  static const Color offline = Color(0xFF5F6F73);
  static const Color offlineBg = Color(0xFFE7EDEE);
  static const Color offlineOn = Color(0xFF44575B);

  static const Color chartWarningFill = Color(0xFFE0A100);

  // Gelap — DESIGN.md 2.2
  static const Color bgDark = Color(0xFF0B1A1D);
  static const Color surfaceDark = Color(0xFF12272B);
  static const Color surfaceAltDark = Color(0xFF183338);
  static const Color borderDark = Color(0xFF254249);
  static const Color textDark = Color(0xFFE6F1F2);
  static const Color mutedDark = Color(0xFF9DB5B9);
  static const Color primaryDark = Color(0xFF4FC3CF);
  static const Color primaryContrastDark = Color(0xFF06282C);
  static const Color primaryTintDark = Color(0xFF1C4045);

  static const Color normalDark = Color(0xFF4CC38A);
  static const Color normalBgDark = Color(0xFF123D2A);
  static const Color normalOnDark = Color(0xFF8FE3B4);

  static const Color warningDark = Color(0xFFF2B84B);
  static const Color warningBgDark = Color(0xFF4A3600);
  static const Color warningOnDark = Color(0xFFF6CB72);

  static const Color dangerDark = Color(0xFFFF8A80);
  static const Color dangerBgDark = Color(0xFF4D1B18);
  static const Color dangerOnDark = Color(0xFFFFB4AB);

  static const Color offlineDark = Color(0xFF8FA3A7);
  static const Color offlineBgDark = Color(0xFF263438);
  static const Color offlineOnDark = Color(0xFFB8C7CA);

  static const Color chartWarningFillDark = Color(0xFFE0A100);
}

// ── ThemeExtension: token status + permukaan ─────────────────────────────────

@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.muted,
    required this.primary,
    required this.primaryContrast,
    required this.primaryTint,
    required this.normalColor,
    required this.normalContainer,
    required this.normalOn,
    required this.warningColor,
    required this.warningContainer,
    required this.warningOn,
    required this.dangerColor,
    required this.dangerContainer,
    required this.dangerOn,
    required this.offlineColor,
    required this.offlineContainer,
    required this.offlineOn,
    required this.chartNormalBand,
    required this.chartLine,
    required this.chartWarningFill,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color text;
  final Color muted;
  final Color primary;
  final Color primaryContrast;
  final Color primaryTint;

  final Color normalColor;
  final Color normalContainer;
  final Color normalOn;

  final Color warningColor;
  final Color warningContainer;
  final Color warningOn;

  final Color dangerColor;
  final Color dangerContainer;
  final Color dangerOn;

  final Color offlineColor;
  final Color offlineContainer;
  final Color offlineOn;

  final Color chartNormalBand;
  final Color chartLine;
  final Color chartWarningFill;

  static const StatusColors light = StatusColors(
    bg: AppColors.bg,
    surface: AppColors.surface,
    surfaceAlt: AppColors.surfaceAlt,
    border: AppColors.border,
    text: AppColors.text,
    muted: AppColors.muted,
    primary: AppColors.primary,
    primaryContrast: AppColors.primaryContrast,
    primaryTint: AppColors.primaryTint,
    normalColor: AppColors.normal,
    normalContainer: AppColors.normalBg,
    normalOn: AppColors.normalOn,
    warningColor: AppColors.warning,
    warningContainer: AppColors.warningBg,
    warningOn: AppColors.warningOn,
    dangerColor: AppColors.danger,
    dangerContainer: AppColors.dangerBg,
    dangerOn: AppColors.dangerOn,
    offlineColor: AppColors.offline,
    offlineContainer: AppColors.offlineBg,
    offlineOn: AppColors.offlineOn,
    chartNormalBand: AppColors.normal,
    chartLine: AppColors.primary,
    chartWarningFill: AppColors.chartWarningFill,
  );

  static const StatusColors dark = StatusColors(
    bg: AppColors.bgDark,
    surface: AppColors.surfaceDark,
    surfaceAlt: AppColors.surfaceAltDark,
    border: AppColors.borderDark,
    text: AppColors.textDark,
    muted: AppColors.mutedDark,
    primary: AppColors.primaryDark,
    primaryContrast: AppColors.primaryContrastDark,
    primaryTint: AppColors.primaryTintDark,
    normalColor: AppColors.normalDark,
    normalContainer: AppColors.normalBgDark,
    normalOn: AppColors.normalOnDark,
    warningColor: AppColors.warningDark,
    warningContainer: AppColors.warningBgDark,
    warningOn: AppColors.warningOnDark,
    dangerColor: AppColors.dangerDark,
    dangerContainer: AppColors.dangerBgDark,
    dangerOn: AppColors.dangerOnDark,
    offlineColor: AppColors.offlineDark,
    offlineContainer: AppColors.offlineBgDark,
    offlineOn: AppColors.offlineOnDark,
    chartNormalBand: AppColors.normalDark,
    chartLine: AppColors.primaryDark,
    chartWarningFill: AppColors.chartWarningFillDark,
  );

  /// Warna dasar status. `no_data` memakai token Offline (DESIGN.md 2.1).
  Color baseFor(String? level) => switch (level) {
    'normal' => normalColor,
    'warning' => warningColor,
    'danger' => dangerColor,
    'offline' => offlineColor,
    'no_data' => offlineColor,
    _ => muted,
  };

  Color bgFor(String? level) => switch (level) {
    'normal' => normalContainer,
    'warning' => warningContainer,
    'danger' => dangerContainer,
    'offline' => offlineContainer,
    'no_data' => offlineContainer,
    _ => surfaceAlt,
  };

  Color onFor(String? level) => switch (level) {
    'normal' => normalOn,
    'warning' => warningOn,
    'danger' => dangerOn,
    'offline' => offlineOn,
    'no_data' => offlineOn,
    _ => muted,
  };

  /// Latar kartu status 40% di atas permukaan (DESIGN.md 6.2).
  Color cardTintFor(String? level) {
    if (level == null || level == 'normal') return surface;
    return Color.alphaBlend(bgFor(level).withValues(alpha: 0.4), surface);
  }

  @override
  StatusColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? text,
    Color? muted,
    Color? primary,
    Color? primaryContrast,
    Color? primaryTint,
    Color? normalColor,
    Color? normalContainer,
    Color? normalOn,
    Color? warningColor,
    Color? warningContainer,
    Color? warningOn,
    Color? dangerColor,
    Color? dangerContainer,
    Color? dangerOn,
    Color? offlineColor,
    Color? offlineContainer,
    Color? offlineOn,
    Color? chartNormalBand,
    Color? chartLine,
    Color? chartWarningFill,
  }) =>
      StatusColors(
        bg: bg ?? this.bg,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        border: border ?? this.border,
        text: text ?? this.text,
        muted: muted ?? this.muted,
        primary: primary ?? this.primary,
        primaryContrast: primaryContrast ?? this.primaryContrast,
        primaryTint: primaryTint ?? this.primaryTint,
        normalColor: normalColor ?? this.normalColor,
        normalContainer: normalContainer ?? this.normalContainer,
        normalOn: normalOn ?? this.normalOn,
        warningColor: warningColor ?? this.warningColor,
        warningContainer: warningContainer ?? this.warningContainer,
        warningOn: warningOn ?? this.warningOn,
        dangerColor: dangerColor ?? this.dangerColor,
        dangerContainer: dangerContainer ?? this.dangerContainer,
        dangerOn: dangerOn ?? this.dangerOn,
        offlineColor: offlineColor ?? this.offlineColor,
        offlineContainer: offlineContainer ?? this.offlineContainer,
        offlineOn: offlineOn ?? this.offlineOn,
        chartNormalBand: chartNormalBand ?? this.chartNormalBand,
        chartLine: chartLine ?? this.chartLine,
        chartWarningFill: chartWarningFill ?? this.chartWarningFill,
      );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return StatusColors(
      bg: mix(bg, other.bg),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      border: mix(border, other.border),
      text: mix(text, other.text),
      muted: mix(muted, other.muted),
      primary: mix(primary, other.primary),
      primaryContrast: mix(primaryContrast, other.primaryContrast),
      primaryTint: mix(primaryTint, other.primaryTint),
      normalColor: mix(normalColor, other.normalColor),
      normalContainer: mix(normalContainer, other.normalContainer),
      normalOn: mix(normalOn, other.normalOn),
      warningColor: mix(warningColor, other.warningColor),
      warningContainer: mix(warningContainer, other.warningContainer),
      warningOn: mix(warningOn, other.warningOn),
      dangerColor: mix(dangerColor, other.dangerColor),
      dangerContainer: mix(dangerContainer, other.dangerContainer),
      dangerOn: mix(dangerOn, other.dangerOn),
      offlineColor: mix(offlineColor, other.offlineColor),
      offlineContainer: mix(offlineContainer, other.offlineContainer),
      offlineOn: mix(offlineOn, other.offlineOn),
      chartNormalBand: mix(chartNormalBand, other.chartNormalBand),
      chartLine: mix(chartLine, other.chartLine),
      chartWarningFill: mix(chartWarningFill, other.chartWarningFill),
    );
  }
}

extension AppTokensContext on BuildContext {
  StatusColors get tokens => Theme.of(this).extension<StatusColors>()!;
}

// ── AppTheme ──────────────────────────────────────────────────────────────────

class AppTheme {
  AppTheme._();

  static const double radiusCard = 16;
  static const double radiusTile = 12;
  static const double radiusChip = 999;
  static const double radiusButton = 12;

  /// Lebar konten maksimum semua layar mobile (DESIGN.md 7).
  static const double maxContentWidth = 480;

  static ColorScheme _scheme(StatusColors t, Brightness brightness) {
    return ColorScheme.fromSeed(
      seedColor: t.primary,
      brightness: brightness,
    ).copyWith(
      primary: t.primary,
      onPrimary: t.primaryContrast,
      primaryContainer: t.primaryTint,
      onPrimaryContainer: t.primary,
      secondary: t.primary,
      onSecondary: t.primaryContrast,
      secondaryContainer: t.primaryTint,
      onSecondaryContainer: t.primary,
      surface: t.surface,
      onSurface: t.text,
      onSurfaceVariant: t.muted,
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.surface,
      surfaceContainer: t.surface,
      surfaceContainerHigh: t.surfaceAlt,
      surfaceContainerHighest: t.surfaceAlt,
      error: t.dangerColor,
      onError: t.primaryContrast,
      errorContainer: t.dangerContainer,
      onErrorContainer: t.dangerOn,
      outline: t.muted,
      outlineVariant: t.border,
    );
  }

  static TextTheme _textTheme(StatusColors t) {
    final base = t.text == AppColors.text
        ? Typography.material2021().black
        : Typography.material2021().white;
    final family = GoogleFonts.inter().fontFamily;
    return base.apply(fontFamily: family, bodyColor: t.text, displayColor: t.text).copyWith(
      headlineLarge: TextStyle(fontFamily: family, fontSize: 32, fontWeight: FontWeight.w700, color: t.text, height: 1.15),
      headlineMedium: TextStyle(fontFamily: family, fontSize: 28, fontWeight: FontWeight.w700, color: t.text, height: 1.15),
      headlineSmall: TextStyle(fontFamily: family, fontSize: 22, fontWeight: FontWeight.w600, color: t.text, height: 1.2),
      titleLarge: TextStyle(fontFamily: family, fontSize: 22, fontWeight: FontWeight.w600, color: t.text, height: 1.2),
      titleMedium: TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w600, color: t.text, height: 1.25),
      titleSmall: TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600, color: t.text, height: 1.25),
      bodyLarge: TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w400, color: t.text, height: 1.4),
      bodyMedium: TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w400, color: t.text, height: 1.4),
      bodySmall: TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w400, color: t.muted, height: 1.35),
      labelLarge: TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600, color: t.text),
      labelMedium: TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w600, color: t.text),
      labelSmall: TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w400, color: t.muted),
    );
  }

  static ThemeData _build(StatusColors t, Brightness brightness) {
    final scheme = _scheme(t, brightness);
    final textTheme = _textTheme(t);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: GoogleFonts.inter().fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[t],
      dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        elevation: 0,
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: t.border),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.bg,
        foregroundColor: t.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.primaryTint,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: GoogleFonts.inter().fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? t.primary : t.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? t.primary : t.muted,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.primary,
          foregroundColor: t.primaryContrast,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: t.primary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surface,
        selectedColor: t.primaryTint,
        side: BorderSide(color: t.border),
        labelStyle: textTheme.labelMedium,
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.text,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: t.surface),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: t.primary),
    );
  }

  static ThemeData light() => _build(StatusColors.light, Brightness.light);

  static ThemeData dark() => _build(StatusColors.dark, Brightness.dark);
}
