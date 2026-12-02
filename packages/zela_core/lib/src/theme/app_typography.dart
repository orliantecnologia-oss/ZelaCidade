import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Escala tipográfica semântica ZelaCidade baseada em Montserrat.
abstract final class AppTypography {
  /// Constrói a árvore tipográfica com pesos e entrelinhas otimizados para leitura.
  static TextTheme buildTextTheme({
    required Color primaryText,
    required Color secondaryText,
  }) {
    return TextTheme(
      displaySmall: GoogleFonts.montserrat(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.16,
        letterSpacing: -0.5,
        color: primaryText,
      ),
      headlineMedium: GoogleFonts.montserrat(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -0.3,
        color: primaryText,
      ),
      headlineSmall: GoogleFonts.montserrat(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.26,
        letterSpacing: -0.2,
        color: primaryText,
      ),
      titleLarge: GoogleFonts.montserrat(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.30,
        color: primaryText,
      ),
      titleMedium: GoogleFonts.montserrat(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.34,
        color: primaryText,
      ),
      titleSmall: GoogleFonts.montserrat(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.34,
        color: primaryText,
      ),
      bodyLarge: GoogleFonts.montserrat(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.48,
        color: primaryText,
      ),
      bodyMedium: GoogleFonts.montserrat(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.46,
        color: secondaryText,
      ),
      bodySmall: GoogleFonts.montserrat(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.42,
        color: secondaryText,
      ),
      labelLarge: GoogleFonts.montserrat(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      labelMedium: GoogleFonts.montserrat(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: secondaryText,
      ),
      labelSmall: GoogleFonts.montserrat(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.2,
        color: secondaryText,
      ),
    );
  }
}

/// Extensão para aplicar algarismos tabulares (`tabularFigures`) em protocolos,
/// contagens, prazos SLA e coordenadas sem tremor visual.
extension TabularTextStyleX on TextStyle {
  TextStyle get tabular => copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
