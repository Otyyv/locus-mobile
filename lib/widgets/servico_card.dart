import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../models/visoes/servico_oferta.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatadores.dart';
import 'categoria_icone.dart';
import 'locus_card.dart';
import 'status_chip.dart';

/// Item da lista de serviços (estilo do Figma): ícone, especialidade em
/// caixa alta, nome, etiqueta de custo e situação das vagas.
class ServicoCard extends StatelessWidget {
  const ServicoCard({super.key, required this.servico, required this.onTap});

  final ServicoOferta servico;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final oferta = servico.oferta;
    final gratuito = oferta.tipoCusto == TipoCusto.gratuito;

    return LocusCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoriaAvatar(servico.servico.categoria, tamanho: 48),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      servico.servico.categoria.label.toUpperCase(),
                      style: AppTextStyles.rotulo,
                    ),
                    const SizedBox(height: 2),
                    Text(servico.servico.nome, style: AppTextStyles.subtitulo),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              // Etiqueta de custo no canto (verde se gratuito).
              StatusChip(
                label: gratuito
                    ? oferta.tipoCusto.label
                    : Formatadores.moeda(oferta.valor ?? 0),
                tom: gratuito ? StatusTom.sucesso : StatusTom.neutro,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            oferta.publicoAtendido,
            style: AppTextStyles.legenda,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              StatusChip.vagas(servico),
              const Spacer(),
              Text(
                'Ver detalhes',
                style: AppTextStyles.corpoForte.copyWith(
                  color: AppColors.verde,
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              const Icon(Icons.arrow_forward, size: 16, color: AppColors.verde),
            ],
          ),
        ],
      ),
    );
  }
}
