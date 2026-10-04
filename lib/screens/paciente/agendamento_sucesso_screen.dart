import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/visoes/escolha_horario.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../utils/regras_negocio.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';

/// Tela exibida depois que o agendamento é confirmado.
class AgendamentoSucessoScreen extends StatelessWidget {
  const AgendamentoSucessoScreen({super.key, required this.escolha});

  final EscolhaHorario escolha;

  @override
  Widget build(BuildContext context) {
    final inicio = escolha.horario.inicio;
    final horasConfirmacao = RegrasNegocio.janelaConfirmacaoPresenca.inHours;
    final horasCancelamento =
        RegrasNegocio.antecedenciaMinimaCancelamento.inHours;

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.verde,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                size: 56,
                color: AppColors.textoSobreVerde,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Agendamento confirmado!',
            style: AppTextStyles.tituloGrande,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Seu horário já está reservado. Não é preciso esperar resposta '
            'da clínica.',
            style: AppTextStyles.legenda,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          LocusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  escolha.servico.servico.nome,
                  style: AppTextStyles.subtitulo,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${Formatadores.dataPorExtenso(inicio)} às '
                  '${Formatadores.hora(inicio)}',
                  style: AppTextStyles.corpo,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LocusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PRÓXIMOS PASSOS', style: AppTextStyles.rotulo),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '• Confirme sua presença pelo app a partir de '
                  '$horasConfirmacao horas antes do atendimento.\n'
                  '• Se não puder ir, cancele com pelo menos '
                  '$horasCancelamento horas de antecedência para liberar a '
                  'vaga para outra pessoa.',
                  style: AppTextStyles.corpo,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          LocusButton(
            label: 'Ver meus agendamentos',
            onPressed: () => context.go(Rotas.pacienteAgendamentos),
          ),
          const SizedBox(height: AppSpacing.sm),
          LocusButton.secundario(
            label: 'Voltar ao início',
            onPressed: () => context.go(Rotas.pacienteInicio),
          ),
        ],
      ),
    );
  }
}
