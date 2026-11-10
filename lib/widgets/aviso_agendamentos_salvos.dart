import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/agendamentos_paciente_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'locus_card.dart';

/// Modo offline: aviso de que os agendamentos exibidos são a cópia salva
/// no aparelho. Não aparece quando os dados são atuais.
class AvisoAgendamentosSalvos extends StatelessWidget {
  const AvisoAgendamentosSalvos({super.key, this.margem = EdgeInsets.zero});

  final EdgeInsetsGeometry margem;

  @override
  Widget build(BuildContext context) {
    final desde = context.watch<AgendamentosPacienteProvider>().copiaLocalDesde;
    if (desde == null) return const SizedBox.shrink();

    return Padding(
      padding: margem,
      child: LocusCard(
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Sem conexão. Mostrando seus agendamentos salvos em '
                '${DateFormat("dd/MM 'às' HH:mm").format(desde)}. '
                'Para confirmar ou cancelar, conecte-se à internet.',
                style: AppTextStyles.legenda,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
