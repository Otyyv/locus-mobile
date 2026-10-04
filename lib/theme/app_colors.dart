import 'package:flutter/material.dart';

/// Paleta de cores do Locus (mesmo design system do sistema web).
///
/// Regra do projeto: nenhuma tela usa `Color(...)` ou `Colors.xxx` direto.
/// Toda cor vem daqui, assim uma mudança de identidade visual é feita
/// em um único lugar.
class AppColors {
  // Construtor privado: a classe serve só para agrupar constantes.
  AppColors._();

  // --- Cores da marca ---
  static const Color verde = Color(0xFF94FB6C); // main-green
  static const Color verdePressionado = Color(0xFF7AD957); // botão pressionado
  static const Color accent = Color(0xFF09114F); // azul-marinho, uso pontual

  // --- Fundos ---
  static const Color fundo = Color(0xFF252525); // dark-grey (fundo das telas)
  static const Color superficie = Color(0xFF2E2E2E); // cartões
  static const Color superficieAlta = Color(
    0xFF383838,
  ); // chips, itens elevados
  static const Color borda = Color(0xFF444444); // contornos discretos
  static const Color linhaCampo = Color(
    0xFF6B6B6B,
  ); // linha inferior dos campos

  // --- Textos ---
  static const Color texto = Color(0xFFF1F1F1); // main-white
  static const Color textoSecundario = Color(0xFFB5B5B5); // subtitle-grey
  static const Color textoDesabilitado = Color(0xFF7A7A7A);
  static const Color textoSobreVerde = fundo; // texto escuro em cima do verde

  // --- Feedback ---
  static const Color erro = Color(0xFFFF7A8A); // vermelho/rosa suave

  // Versões translúcidas (o primeiro par de dígitos hex é a opacidade: 0x1F ≈ 12%)
  static const Color verdeSuave = Color(0x1F94FB6C);
  static const Color erroSuave = Color(0x1FFF7A8A);
}
