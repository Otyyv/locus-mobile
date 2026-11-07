import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Ícone de cada especialidade. Fica na camada de widgets (e não no
/// modelo) porque é um detalhe visual.
extension CategoriaIcone on Categoria {
  IconData get icone => switch (this) {
    Categoria.psicologia => Icons.psychology_outlined,
    Categoria.fisioterapia => Icons.accessibility_new,
    Categoria.estetica => Icons.spa_outlined,
    Categoria.odontologia => Icons.sentiment_satisfied_alt,
  };
}

/// Ícone da especialidade num quadrado arredondado (estilo do Figma).
class CategoriaAvatar extends StatelessWidget {
  const CategoriaAvatar(this.categoria, {super.key, this.tamanho = 44});

  final Categoria categoria;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: AppColors.superficieAlta,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.borda),
      ),
      child: Icon(categoria.icone, color: AppColors.verde, size: tamanho * 0.5),
    );
  }
}
