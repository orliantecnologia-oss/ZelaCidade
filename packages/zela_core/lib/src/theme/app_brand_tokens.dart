import 'package:flutter/material.dart';

/// Paleta canônica ZelaCidade — Tema Claro / Itaperuna com contraste WCAG AA/AAA
/// e composição escura independente (nunca inversão mecânica).
abstract final class AppColors {
  // Light Theme (Identidade visual Light / Itaperuna moderna e respirável)
  static const Color lightCanvas = Color(0xFFF5F7FB);
  static const Color lightCivicTint = Color(0xFFEDF4FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightCivicBorder = Color(0xFFBFDBFE);

  static const Color lightPrimary = Color(0xFF0D47A1); // Azul Itaperuna
  static const Color lightPrimaryInteractive = Color(0xFF1565C0);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimarySoft = Color(0xFFE3F2FD); // Azul Claro

  static const Color accentYellow = Color(0xFFFFC107); // Amarelo Cidade
  static const Color onAccentYellow = Color(0xFF0F172A);
  static const Color accentYellowSoft = Color(0xFFFFF8E1);

  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF475569);
  static const Color lightControlOutline = Color(0xFF64748B); // Cinza Neutro

  // Dark Theme (Composto independentemente)
  static const Color darkCanvas = Color(0xFF0B0F17);
  static const Color darkCivicTint = Color(0xFF101B33);
  static const Color darkSurface = Color(0xFF131A2A);
  static const Color darkSurfaceMuted = Color(0xFF1E293B);
  static const Color darkBorder = Color(0x1FFFFFFF);
  static const Color darkCivicBorder = Color(0xFF1E3A8A);
  static const Color darkControlOutline = Color(0xFF94A3B8);

  static const Color darkPrimary = Color(0xFF60A5FA);
  static const Color darkPrimaryInteractive = Color(0xFF93C5FD);
  static const Color darkOnPrimary = Color(0xFF0B0F17);
  static const Color darkPrimarySoft = Color(0xFF172554);

  static const Color darkAccentYellow = Color(0xFFFBBF24);
  static const Color darkAccentYellowSoft = Color(0xFF451A03);

  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Semântica compartilhada com superfícies tonais acessíveis
  static const Color success = Color(0xFF047857);
  static const Color successLightBg = Color(0xFFECFDF5);
  static const Color successDark = Color(0xFF34D399);
  static const Color successDarkBg = Color(0xFF064E3B);

  static const Color warning = Color(0xFFB45309);
  static const Color warningLightBg = Color(0xFFFFFBEB);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color warningDarkBg = Color(0xFF451A03);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerLightBg = Color(0xFFFEF2F2);
  static const Color dangerDark = Color(0xFFF87171);
  static const Color dangerDarkBg = Color(0xFF450A0A);

  static const Color info = Color(0xFF0D47A1);
  static const Color infoLightBg = Color(0xFFE3F2FD);
  static const Color infoDark = Color(0xFF60A5FA);
  static const Color infoDarkBg = Color(0xFF172554);
}

/// Tokens semânticos da marca expostos via `context.tokens`.
@immutable
class AppBrandTokens extends ThemeExtension<AppBrandTokens> {
  const AppBrandTokens({
    required this.canvas,
    required this.civicTint,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.borderSubtle,
    required this.civicBorder,
    required this.primaryInteractive,
    required this.primarySoft,
    required this.accentYellow,
    required this.accentYellowSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.successBg,
    required this.warning,
    required this.warningBg,
    required this.danger,
    required this.dangerBg,
    required this.info,
    required this.infoBg,
    this.cardRadius = 18,
    this.controlRadius = 16,
    this.spaceXs = 4,
    this.spaceSm = 8,
    this.spaceMd = 16,
    this.spaceLg = 24,
    this.spaceXl = 32,
  });

  factory AppBrandTokens.light() => const AppBrandTokens(
        canvas: AppColors.lightCanvas,
        civicTint: AppColors.lightCivicTint,
        surfaceElevated: AppColors.lightSurface,
        surfaceMuted: AppColors.lightSurfaceMuted,
        borderSubtle: AppColors.lightBorder,
        civicBorder: AppColors.lightCivicBorder,
        primaryInteractive: AppColors.lightPrimaryInteractive,
        primarySoft: AppColors.lightPrimarySoft,
        accentYellow: AppColors.accentYellow,
        accentYellowSoft: AppColors.accentYellowSoft,
        textPrimary: AppColors.lightTextPrimary,
        textSecondary: AppColors.lightTextSecondary,
        textMuted: AppColors.lightTextMuted,
        success: AppColors.success,
        successBg: AppColors.successLightBg,
        warning: AppColors.warning,
        warningBg: AppColors.warningLightBg,
        danger: AppColors.danger,
        dangerBg: AppColors.dangerLightBg,
        info: AppColors.info,
        infoBg: AppColors.infoLightBg,
      );

  factory AppBrandTokens.dark() => const AppBrandTokens(
        canvas: AppColors.darkCanvas,
        civicTint: AppColors.darkCivicTint,
        surfaceElevated: AppColors.darkSurface,
        surfaceMuted: AppColors.darkSurfaceMuted,
        borderSubtle: AppColors.darkBorder,
        civicBorder: AppColors.darkCivicBorder,
        primaryInteractive: AppColors.darkPrimaryInteractive,
        primarySoft: AppColors.darkPrimarySoft,
        accentYellow: AppColors.darkAccentYellow,
        accentYellowSoft: AppColors.darkAccentYellowSoft,
        textPrimary: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        textMuted: AppColors.darkTextMuted,
        success: AppColors.successDark,
        successBg: AppColors.successDarkBg,
        warning: AppColors.warningDark,
        warningBg: AppColors.warningDarkBg,
        danger: AppColors.dangerDark,
        dangerBg: AppColors.dangerDarkBg,
        info: AppColors.infoDark,
        infoBg: AppColors.infoDarkBg,
      );

  final Color canvas;
  final Color civicTint;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color borderSubtle;
  final Color civicBorder;
  final Color primaryInteractive;
  final Color primarySoft;
  final Color accentYellow;
  final Color accentYellowSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color successBg;
  final Color warning;
  final Color warningBg;
  final Color danger;
  final Color dangerBg;
  final Color info;
  final Color infoBg;
  final double cardRadius;
  final double controlRadius;
  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;

  @override
  AppBrandTokens copyWith({
    Color? canvas,
    Color? civicTint,
    Color? surfaceElevated,
    Color? surfaceMuted,
    Color? borderSubtle,
    Color? civicBorder,
    Color? primaryInteractive,
    Color? primarySoft,
    Color? accentYellow,
    Color? accentYellowSoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? success,
    Color? successBg,
    Color? warning,
    Color? warningBg,
    Color? danger,
    Color? dangerBg,
    Color? info,
    Color? infoBg,
  }) {
    return AppBrandTokens(
      canvas: canvas ?? this.canvas,
      civicTint: civicTint ?? this.civicTint,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      civicBorder: civicBorder ?? this.civicBorder,
      primaryInteractive: primaryInteractive ?? this.primaryInteractive,
      primarySoft: primarySoft ?? this.primarySoft,
      accentYellow: accentYellow ?? this.accentYellow,
      accentYellowSoft: accentYellowSoft ?? this.accentYellowSoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      successBg: successBg ?? this.successBg,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
      info: info ?? this.info,
      infoBg: infoBg ?? this.infoBg,
      cardRadius: cardRadius,
      controlRadius: controlRadius,
      spaceXs: spaceXs,
      spaceSm: spaceSm,
      spaceMd: spaceMd,
      spaceLg: spaceLg,
      spaceXl: spaceXl,
    );
  }

  @override
  AppBrandTokens lerp(ThemeExtension<AppBrandTokens>? other, double t) {
    if (other is! AppBrandTokens) return this;
    return AppBrandTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      civicTint: Color.lerp(civicTint, other.civicTint, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      civicBorder: Color.lerp(civicBorder, other.civicBorder, t)!,
      primaryInteractive:
          Color.lerp(primaryInteractive, other.primaryInteractive, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accentYellow: Color.lerp(accentYellow, other.accentYellow, t)!,
      accentYellowSoft:
          Color.lerp(accentYellowSoft, other.accentYellowSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
    );
  }
}

/// Acesso direto aos tokens semânticos da marca a partir de qualquer `BuildContext`.
extension AppBrandTokensX on BuildContext {
  AppBrandTokens get tokens =>
      Theme.of(this).extension<AppBrandTokens>() ?? AppBrandTokens.light();
}
