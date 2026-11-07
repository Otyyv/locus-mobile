import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';

/// Faixa horizontal de datas ("seg 05 out", "ter 06 out"...).
///
/// `ativo` diz se o dia tem vaga: dias com vaga ganham contorno verde e os
/// sem vaga aparecem apagados (mas continuam tocáveis). Sem `ativo`, todos
/// os dias ficam iguais.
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
            // null = sem destaque (ex.: agenda do prestador)
            comVaga: ativo?.call(dia),
            onTap: () => onSelecionar(dia),
          );
        },
      ),
    );
  }
}

/// Legenda "● Com vaga  ● Sem vaga" exibida abaixo da faixa.
class LegendaVagas extends StatelessWidget {
  const LegendaVagas({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(Color cor, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: cor),
        const SizedBox(width: AppSpacing.xxs),
        Text(texto, style: AppTextStyles.legenda),
      ],
    );
    return Row(
      children: [
        item(AppColors.verde, 'Com vaga'),
        const SizedBox(width: AppSpacing.md),
        item(AppColors.textoDesabilitado, 'Sem vaga'),
      ],
    );
  }
}

class _DiaItem extends StatelessWidget {
  const _DiaItem({
    required this.dia,
    required this.selecionado,
    required this.comVaga,
    required this.onTap,
  });

  final DateTime dia;
  final bool selecionado;

  /// true = dia com vaga (contorno verde), false = sem vaga (apagado),
  /// null = sem destaque.
  final bool? comVaga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Três aparências possíveis, como no calendário do Figma.
    Color fundo = AppColors.superficie;
    Color borda = AppColors.borda;
    Color corTexto = AppColors.texto;
    if (selecionado) {
      fundo = AppColors.verde;
      borda = AppColors.verde;
      corTexto = AppColors.textoSobreVerde;
    } else if (comVaga == true) {
      fundo = AppColors.verdeSuave;
      borda = AppColors.verdeBorda;
    } else if (comVaga == false) {
      fundo = AppColors.fundo;
      corTexto = AppColors.textoDesabilitado;
    }

    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
