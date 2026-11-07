import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Linha de um horário na lista (estilo do Figma):
/// "14:00 – 15:00" + quem atende. Selecionado fica verde com ✓;
/// ocupado aparece riscado e não pode ser tocado.
class HorarioItem extends StatelessWidget {
  const HorarioItem({
    super.key,
    required this.faixa,
    required this.profissional,
    required this.selecionado,
    required this.ocupado,
    required this.onTap,
  });

  /// Ex.: "14:00 – 15:00".
  final String faixa;

  /// Ex.: "Ana Beatriz Souza — Estudante". `null` = "A confirmar".
  final String? profissional;
  final bool selecionado;
  final bool ocupado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fundo;
    final Color borda;
    final Color corTexto;
    if (selecionado) {
      fundo = AppColors.verde;
      borda = AppColors.verde;
      corTexto = AppColors.textoSobreVerde;
    } else if (ocupado) {
      fundo = AppColors.fundo;
      borda = AppColors.borda;
      corTexto = AppColors.textoDesabilitado;
    } else {
      fundo = AppColors.superficie;
      borda = AppColors.borda;
      corTexto = AppColors.texto;
    }

    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ocupado ? null : onTap, // null = não clicável
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      faixa,
                      style: AppTextStyles.subtitulo.copyWith(
                        color: corTexto,
                        decoration: ocupado ? TextDecoration.lineThrough : null,
                        decorationColor: corTexto,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ocupado ? 'Ocupado' : (profissional ?? 'A confirmar'),
                      style: AppTextStyles.legenda.copyWith(color: corTexto),
                    ),
                  ],
                ),
              ),
              if (selecionado)
                const Icon(Icons.check, color: AppColors.textoSobreVerde),
            ],
          ),
        ),
      ),
    );
  }
}
