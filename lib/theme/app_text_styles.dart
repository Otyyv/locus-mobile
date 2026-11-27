import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Estilos de texto do vitta.
///
/// Sora (primária): títulos, logo e botões.
/// Inter (secundária): textos corridos, legendas e campos.
class AppTextStyles {
  AppTextStyles._();

  // --- Sora ---
  static TextStyle get logo => GoogleFonts.sora(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.texto,
  );

  static TextStyle get tituloGrande => GoogleFonts.sora(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.texto,
  );

  static TextStyle get titulo => GoogleFonts.sora(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.texto,
  );

  static TextStyle get subtitulo => GoogleFonts.sora(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.texto,
  );

  static TextStyle get botao => GoogleFonts.sora(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 1,
  );

  // --- Inter ---
  static TextStyle get corpo =>
      GoogleFonts.inter(fontSize: 14, height: 1.4, color: AppColors.texto);

  static TextStyle get corpoForte => GoogleFonts.inter(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.texto,
  );

  static TextStyle get legenda => GoogleFonts.inter(
    fontSize: 12,
    height: 1.4,
    color: AppColors.textoSecundario,
  );

  /// Label pequena em caixa alta, usada acima dos campos de texto.
  static TextStyle get rotulo => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
    color: AppColors.textoSecundario,
  );

  /// Texto digitado dentro dos campos.
  static TextStyle get campo =>
      GoogleFonts.inter(fontSize: 16, color: AppColors.texto);

  /// Texto dos chips de status (usado em CAIXA ALTA).
  static TextStyle get chip => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
  );

  /// Texto dos chips de filtro e das abas inferiores.
  static TextStyle get filtro =>
      GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600);
}
