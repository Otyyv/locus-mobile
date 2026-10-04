import 'package:flutter/material.dart';

import '../models/aviso.dart';
import '../models/enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';
import 'locus_card.dart';

/// Um aviso na lista: ícone do tipo, mensagem, há quanto tempo e
/// uma bolinha verde se ainda não foi lido.
class AvisoTile extends StatelessWidget {
  const AvisoTile({super.key, required this.aviso, this.onTap});

  final Aviso aviso;
  final VoidCallback? onTap;

  static IconData _icone(TipoAviso tipo) => switch (tipo) {
        TipoAviso.confirmacao => Icons.event_available,
        TipoAviso.lembrete => Icons.alarm,
        TipoAviso.cancelamento => Icons.event_busy,
        TipoAviso.vagaLiberada => Icons.celebration_outlined,
        TipoAviso.atendimento => Icons.assignment_outlined,
        TipoAviso.listaEspera => Icons.hourglass_empty,
      };

  @override
  Widget build(BuildContext context) {
    final destaque = aviso.tipo == TipoAviso.vagaLiberada && !aviso.lido;

    return LocusCard(
      onTap: onTap,
      destaque: destaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _icone(aviso.tipo),
            color: aviso.lido ? AppColors.textoSecundario : AppColors.verde,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  aviso.tipo.label.toUpperCase(),
                  style: AppTextStyles.rotulo,
                ),
                const SizedBox(height: 2),
                Text(
                  aviso.mensagem,
                  style: aviso.lido
                      ? AppTextStyles.corpo.copyWith(
                          color: AppColors.textoSecundario,
                        )
                      : AppTextStyles.corpo,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  Formatadores.tempoRelativo(aviso.dataCriacao),
                  style: AppTextStyles.legenda,
                ),
              ],
            ),
          ),
          if (!aviso.lido)
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(left: AppSpacing.xs, top: 4),
              decoration: const BoxDecoration(
                color: AppColors.verde,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
