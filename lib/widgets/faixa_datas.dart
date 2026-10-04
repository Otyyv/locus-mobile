import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';

/// Faixa horizontal de datas ("seg 05 out", "ter 06 out"...).
///
/// `ativo` diz se o dia tem algo para mostrar (ex.: horários livres);
/// dias inativos aparecem apagados, mas continuam tocáveis.
class FaixaDatas extends StatelessWidget {
  const FaixaDatas({
    super.key,
    required this.dias,
    required this.selecionado,
    required this.onSelecionar,
    this.ativo,
    this.controller,
  });

  final List<DateTime> dias;
  final DateTime selecionado;
  final ValueChanged<DateTime> onSelecionar;
  final bool Function(DateTime dia)? ativo;

  /// Opcional: controla a rolagem (ex.: abrir já posicionado em "hoje").
  final ScrollController? controller;

  /// Largura de cada dia + espaço entre eles (para calcular a rolagem).
  static const larguraItem = 60.0 + AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: dias.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, i) {
          final dia = dias[i];
          return _DiaItem(
            dia: dia,
            selecionado: Formatadores.mesmoDia(dia, selecionado),
            ativo: ativo?.call(dia) ?? true,
            onTap: () => onSelecionar(dia),
          );
        },
      ),
    );
  }
}

class _DiaItem extends StatelessWidget {
  const _DiaItem({
    required this.dia,
    required this.selecionado,
    required this.ativo,
    required this.onTap,
  });

  final DateTime dia;
  final bool selecionado;
  final bool ativo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color corTexto;
    if (selecionado) {
      corTexto = AppColors.textoSobreVerde;
    } else if (ativo) {
      corTexto = AppColors.texto;
    } else {
      corTexto = AppColors.textoDesabilitado;
    }

    return Material(
      color: selecionado ? AppColors.verde : AppColors.superficie,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          width: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                Formatadores.diaSemanaCurto(dia),
                style: AppTextStyles.legenda.copyWith(color: corTexto),
              ),
              Text(
                dia.day.toString().padLeft(2, '0'),
                style: AppTextStyles.titulo.copyWith(color: corTexto),
              ),
              Text(
                Formatadores.mesCurto(dia),
                style: AppTextStyles.legenda.copyWith(color: corTexto),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
