import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/avisos_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'locus_card.dart';

/// Modo offline: aviso de que a lista de avisos é a cópia salva no
/// aparelho. Não aparece quando os dados são atuais.
class AvisoAvisosSalvos extends StatelessWidget {
  const AvisoAvisosSalvos({super.key, this.margem = EdgeInsets.zero});

  final EdgeInsetsGeometry margem;

  @override
  Widget build(BuildContext context) {
    final desde = context.watch<AvisosProvider>().copiaLocalDesde;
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
                'Sem conexão. Mostrando seus avisos salvos em '
                '${DateFormat("dd/MM 'às' HH:mm").format(desde)}.',
                style: AppTextStyles.legenda,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
