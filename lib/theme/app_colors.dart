import 'package:flutter/material.dart';

/// Paleta de cores do vitta.
///
/// Identidade visual: o degradê da marca (verde claro #8BE37A para
/// verde-azulado #2BB3A6), o mesmo do "i" de batimento do logo, sobre fundos
/// em cinza quase preto, levemente esverdeado, com bordas finas.
///
/// O degradê pinta o logo, os ícones e os botões principais. Textos, ícones
/// pequenos e bordas usam [verde], o tom do meio do degradê, para combinar.
///
/// Regra do projeto: nenhuma tela usa `Color(...)` ou `Colors.xxx` direto.
/// Toda cor vem daqui, assim uma mudança de identidade visual é feita
/// em um único lugar.
class AppColors {
  // Construtor privado: a classe serve só para agrupar constantes.
  AppColors._();

  // --- Cores da marca ---
  static const Color verdeClaro = Color(0xFF8BE37A); // início do degradê
  static const Color verdeAzulado = Color(0xFF2BB3A6); // fim do degradê
  // Tom do meio do degradê: textos, ícones e bordas verdes. Os tons
  // "derivados" abaixo são o mesmo verde com transparência.
  static const Color verde = Color(0xFF5BCB90);
  static const Color verdePressionado = Color(0xD95BCB90); // botão pressionado

  /// Escurece de leve o botão com degradê enquanto ele é pressionado.
  static const Color toqueEscuro = Color(0x26000000);
  static const Color accent = Color(0xFF09114F); // azul-marinho (uso pontual)

  /// Degradê da marca: "i" de batimento do logo, ícones e botões principais.
  static const LinearGradient degradeMarca = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [verdeClaro, verdeAzulado],
  );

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

  // Fundos "tingidos" para chips e destaques: o mesmo verde, transparente.
  static const Color verdeSuave = Color(0x335BCB90); // ~20%
  static const Color verdeBorda = Color(0x995BCB90); // ~60%: dias com vaga
  static const Color infoSuave = Color(0xFF15333A);
  static const Color erroSuave = Color(0xFF3A1E22);

  /// Transparente (ex.: deixar aparecer o brilho de fundo).
  static const Color transparente = Color(0x00000000);
}
