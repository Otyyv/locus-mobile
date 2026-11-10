import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/agendamentos_paciente_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'locus_card.dart';
import 'mensagem_erro.dart';

/// Modo offline: avisa que os agendamentos exibidos são a cópia salva no
/// aparelho, quantas ações esperam a conexão voltar e quais o servidor
/// recusou ao sincronizar. Não aparece quando está tudo em dia.
class AvisoAgendamentosSalvos extends StatelessWidget {
  const AvisoAgendamentosSalvos({super.key, this.margem = EdgeInsets.zero});

  final EdgeInsetsGeometry margem;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AgendamentosPacienteProvider>();
    final desde = provider.copiaLocalDesde;
    final pendentes = provider.pendentes;
    final falhas = provider.falhasSincronizacao;
    if (desde == null && pendentes == 0 && falhas.isEmpty) {
      return const SizedBox.shrink();
    }

    final textos = [
      if (desde != null)
        'Sem conexão. Mostrando seus agendamentos salvos em '
            '${DateFormat("dd/MM 'às' HH:mm").format(desde)}.',
      if (pendentes == 1)
        '1 ação aguardando a internet voltar para ser enviada.'
      else if (pendentes > 1)
        '$pendentes ações aguardando a internet voltar para serem enviadas.',
    ];

    return Padding(
      padding: margem,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (textos.isNotEmpty)
            LocusCard(
              child: Row(
                children: [
                  Icon(
                    desde != null
                        ? Icons.cloud_off_outlined
                        : Icons.cloud_upload_outlined,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(textos.join(' '), style: AppTextStyles.legenda),
                  ),
                ],
              ),
            ),
          for (final falha in falhas) ...[
            const SizedBox(height: AppSpacing.xs),
            MensagemErro(falha),
          ],
        ],
      ),
    );
  }
}
