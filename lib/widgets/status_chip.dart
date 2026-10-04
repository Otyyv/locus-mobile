import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../models/visoes/servico_oferta.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// "Tom" do chip: define a cor de acordo com o significado do status.
enum StatusTom {
  sucesso, // ex.: presença confirmada, vagas disponíveis
  info, // ex.: agendado, lista de espera
  erro, // ex.: falta, cancelado
  neutro, // ex.: realizado, encerrado
}

/// Etiqueta pequena em formato de pílula para mostrar status.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.tom,
    this.icone,
  });

  /// Chip pronto para o status de um agendamento.
  factory StatusChip.agendamento(StatusAgendamento status, {Key? key}) {
    final tom = switch (status) {
      StatusAgendamento.agendado => StatusTom.info,
      StatusAgendamento.confirmado => StatusTom.sucesso,
      StatusAgendamento.realizado => StatusTom.neutro,
      StatusAgendamento.falta => StatusTom.erro,
      StatusAgendamento.cancelado => StatusTom.erro,
    };
    return StatusChip(key: key, label: status.label, tom: tom);
  }

  /// Chip "Vagas disponíveis" ou "Lista de espera" de um serviço.
  factory StatusChip.vagas(ServicoOferta servico, {Key? key}) {
    return servico.temVagaLivre
        ? StatusChip(
            key: key,
            label: 'Vagas disponíveis',
            tom: StatusTom.sucesso,
          )
        : StatusChip(
            key: key,
            label: 'Lista de espera',
            tom: StatusTom.info,
            icone: Icons.hourglass_empty,
          );
  }

  final String label;
  final StatusTom tom;
  final IconData? icone;

  // Cor de fundo para cada tom.
  Color get _corFundo => switch (tom) {
    StatusTom.sucesso => AppColors.verdeSuave,
    StatusTom.info => AppColors.accent,
    StatusTom.erro => AppColors.erroSuave,
    StatusTom.neutro => AppColors.superficieAlta,
  };

  // Cor do texto (e da bolinha) para cada tom.
  Color get _corTexto => switch (tom) {
    StatusTom.sucesso => AppColors.verde,
    StatusTom.info => AppColors.texto,
    StatusTom.erro => AppColors.erro,
    StatusTom.neutro => AppColors.textoSecundario,
  };

  @override
  Widget build(BuildContext context) {
    final fundo = _corFundo;
    final corTexto = _corTexto;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm - 2,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icone ?? Icons.circle,
            size: icone != null ? 14 : 8,
            color: corTexto,
          ),
          const SizedBox(width: AppSpacing.xxs + 2),
          Text(label, style: AppTextStyles.chip.copyWith(color: corTexto)),
        ],
      ),
    );
  }
}
