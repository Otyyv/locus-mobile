import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Chip de filtro (ex.: "Psicologia", "Gratuito").
/// Selecionado: fundo verde e texto escuro. Não selecionado: contorno discreto.
class LocusFilterChip extends StatelessWidget {
  const LocusFilterChip({
    super.key,
    required this.label,
    required this.selecionado,
    required this.onTap,
  });

  final String label;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borda = BorderRadius.circular(AppRadius.pill);

    return Material(
      color: selecionado ? AppColors.verde : AppColors.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: borda,
        side: BorderSide(
          color: selecionado ? AppColors.verde : AppColors.borda,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md - 2,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            label,
            style: AppTextStyles.filtro.copyWith(
              color: selecionado ? AppColors.textoSobreVerde : AppColors.texto,
            ),
          ),
        ),
      ),
    );
  }
}
