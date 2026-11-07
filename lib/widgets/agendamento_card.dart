import 'package:flutter/material.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';
import 'locus_card.dart';
import 'status_chip.dart';

/// Cartão de um agendamento: serviço, data/hora, profissional (ou
/// paciente, na visão do prestador), status e ações opcionais.
class AgendamentoCard extends StatelessWidget {
  const AgendamentoCard({
    super.key,
    required this.agendamento,
    this.mostrarPaciente = false,
    this.acoes,
    this.onTap,
  });

  final AgendamentoDetalhado agendamento;

  /// Visão do prestador: destaca o nome do paciente.
  final bool mostrarPaciente;

  /// Botões exibidos embaixo (ex.: Confirmar presença / Cancelar).
  final Widget? acoes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final a = agendamento;
    final profissional = a.profissional;

    // Já passou do horário, mas o prestador ainda não registrou.
    final aguardandoRegistro = a.status.isAtivo && !a.isFuturo;

    final tom = aguardandoRegistro
        ? StatusTom.neutro
        : StatusChip.tomDoStatus(a.status);

    return LocusCard(
      onTap: onTap,
      // Faixa à esquerda com a cor do status (como no Figma).
      corLateral: StatusChip.corDoTom(tom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Linha de cima: status + data/hora
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              aguardandoRegistro
                  ? const StatusChip(
                      label: 'Aguardando registro',
                      tom: StatusTom.neutro,
                    )
                  : StatusChip.agendamento(a.status),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.textoSecundario,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    '${Formatadores.dataComDiaSemana(a.inicio)}, '
                    '${Formatadores.hora(a.inicio)}',
                    style: AppTextStyles.legenda,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            mostrarPaciente ? a.paciente.nome : a.servico.nome,
            style: AppTextStyles.subtitulo,
          ),
          const SizedBox(height: 2),
          if (mostrarPaciente)
            Text(a.servico.nome, style: AppTextStyles.legenda)
          else if (profissional != null)
            Text(
              '${profissional.nome} · ${profissional.tipoVinculo.label}',
              style: AppTextStyles.legenda,
            ),
          if (a.agendamento.observacoes != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.notes,
                  size: 16,
                  color: AppColors.textoSecundario,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    a.agendamento.observacoes!,
                    style: AppTextStyles.legenda,
                  ),
                ),
              ],
            ),
          ],
          if (acoes != null) ...[const SizedBox(height: AppSpacing.md), acoes!],
        ],
      ),
    );
  }
}
