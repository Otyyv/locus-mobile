import 'package:flutter/widgets.dart';

/// Espaçamentos padronizados (múltiplos de 4) para manter o ritmo visual.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Margem interna padrão das telas.
  static const EdgeInsets tela = EdgeInsets.all(md);
}

/// Raios de arredondamento dos cantos.
class AppRadius {
  AppRadius._();

  static const double sm = 6; // botões e campos ("levemente arredondados")
  static const double md = 12; // cartões
  static const double pill = 100; // chips em formato de pílula
}
