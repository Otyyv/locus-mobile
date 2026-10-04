import 'package:flutter/material.dart';

import '../models/visoes/servico_oferta.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';
import 'categoria_icone.dart';
import 'locus_card.dart';
import 'status_chip.dart';

/// Item da lista de serviços: nome, especialidade, custo e vagas.
class ServicoCard extends StatelessWidget {
  const ServicoCard({super.key, required this.servico, required this.onTap});

  final ServicoOferta servico;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LocusCard(
      onTap: onTap,
      child: Row(
        children: [
          CategoriaAvatar(servico.servico.categoria),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(servico.servico.nome, style: AppTextStyles.corpoForte),
                const SizedBox(height: 2),
                Text(
                  '${servico.servico.categoria.label} • '
                  '${Formatadores.custo(servico.oferta)}',
                  style: AppTextStyles.legenda,
                ),
                const SizedBox(height: AppSpacing.xs),
                StatusChip.vagas(servico),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textoSecundario),
        ],
      ),
    );
  }
}
