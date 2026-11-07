import 'package:flutter/material.dart';

/// Paleta de cores do Locus.
///
/// Base: design system do sistema web (verde, branco, cinzas, Sora/Inter).
/// Fundos e superfícies seguem as telas mobile do Figma do time
/// (cinza quase preto, levemente esverdeado, com bordas finas).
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
  static const Color accent = Color(0xFF09114F); // azul-marinho (uso pontual)

  // --- Fundos (Figma mobile) ---
  static const Color fundo = Color(0xFF121412); // fundo das telas
  static const Color superficie = Color(0xFF1A1C1A); // cartões
  static const Color superficieAlta = Color(0xFF222522); // itens sobre cartões
  static const Color borda = Color(0xFF2E312E); // contorno fino dos cartões
  static const Color linhaCampo = Color(0xFF5E615E); // linha dos campos

  // --- Textos ---
  static const Color texto = Color(0xFFF1F1F1); // main-white
  static const Color textoSecundario = Color(0xFFB5B5B5); // subtitle-grey
  static const Color textoDesabilitado = Color(0xFF7E817E);
  static const Color textoSobreVerde = fundo; // texto escuro em cima do verde

  // --- Feedback ---
  static const Color erro = Color(0xFFFF7A8A); // vermelho/rosa suave
  static const Color info = Color(0xFF6FD6E6); // ciano: agendado, fila...

  // Fundos escuros "tingidos" para chips e destaques.
  static const Color verdeSuave = Color(0xFF1E3A18);
  static const Color verdeBorda = Color(0xFF4E7A3A); // dias com vaga
  static const Color infoSuave = Color(0xFF15333A);
  static const Color erroSuave = Color(0xFF3A1E22);

  /// Transparente (ex.: deixar aparecer o brilho de fundo).
  static const Color transparente = Color(0x00000000);
}
