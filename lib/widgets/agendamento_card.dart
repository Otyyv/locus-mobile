import 'package:flutter/material.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';
import 'categoria_icone.dart';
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

    return LocusCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoriaAvatar(a.servico.categoria, tamanho: 40),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mostrarPaciente ? a.paciente.nome : a.servico.nome,
                      style: AppTextStyles.corpoForte,
                    ),
                    Text(
                      '${Formatadores.dataComDiaSemana(a.inicio)} • '
                      '${Formatadores.hora(a.inicio)}',
                      style: AppTextStyles.corpo,
                    ),
                    if (mostrarPaciente)
                      Text(a.servico.nome, style: AppTextStyles.legenda)
                    else if (profissional != null)
                      Text(
                        '${profissional.nome} '
                        '(${profissional.tipoVinculo.label.toLowerCase()})',
                        style: AppTextStyles.legenda,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          aguardandoRegistro
              ? const StatusChip(
                  label: 'Aguardando registro',
                  tom: StatusTom.neutro,
                  icone: Icons.pending_outlined,
                )
              : StatusChip.agendamento(a.status),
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
