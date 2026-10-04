import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Botão de um horário ("14:00"). Se `ocupado`, aparece riscado e não
/// pode ser tocado.
class HorarioChip extends StatelessWidget {
  const HorarioChip({
    super.key,
    required this.hora,
    this.legenda,
    required this.selecionado,
    required this.ocupado,
    required this.onTap,
  });

  final String hora;

  /// Texto pequeno abaixo da hora (ex.: nome do profissional).
  final String? legenda;
  final bool selecionado;
  final bool ocupado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fundo;
    final Color corTexto;
    final Color corBorda;
    if (ocupado) {
      fundo = AppColors.fundo;
      corTexto = AppColors.textoDesabilitado;
      corBorda = AppColors.borda;
    } else if (selecionado) {
      fundo = AppColors.verde;
      corTexto = AppColors.textoSobreVerde;
      corBorda = AppColors.verde;
    } else {
      fundo = AppColors.superficie;
      corTexto = AppColors.texto;
      corBorda = AppColors.borda;
    }

    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: corBorda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ocupado ? null : onTap, // null = não clicável
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hora,
                style: AppTextStyles.subtitulo.copyWith(
                  color: corTexto,
                  decoration: ocupado ? TextDecoration.lineThrough : null,
                  decorationColor: corTexto,
                ),
              ),
              Text(
                ocupado ? 'Ocupado' : (legenda ?? ''),
                style: AppTextStyles.legenda.copyWith(color: corTexto),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
