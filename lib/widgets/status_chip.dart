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

/// Etiqueta pequena e retangular, em CAIXA ALTA, para mostrar status
/// (estilo das telas mobile do Figma).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.tom,
    this.icone,
  });

  /// Chip pronto para o status de um agendamento.
  factory StatusChip.agendamento(StatusAgendamento status, {Key? key}) {
    return StatusChip(key: key, label: status.label, tom: tomDoStatus(status));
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

  /// Qual tom cada status de agendamento usa.
  static StatusTom tomDoStatus(StatusAgendamento status) => switch (status) {
    StatusAgendamento.agendado => StatusTom.info,
    StatusAgendamento.confirmado => StatusTom.sucesso,
    StatusAgendamento.realizado => StatusTom.neutro,
    StatusAgendamento.falta => StatusTom.erro,
    StatusAgendamento.cancelado => StatusTom.erro,
  };

  /// Cor forte de cada tom (texto do chip e faixas laterais dos cartões).
  static Color corDoTom(StatusTom tom) => switch (tom) {
    StatusTom.sucesso => AppColors.verde,
    StatusTom.info => AppColors.info,
    StatusTom.erro => AppColors.erro,
    StatusTom.neutro => AppColors.textoSecundario,
  };

  final String label;
  final StatusTom tom;
  final IconData? icone;

  // Fundo escuro "tingido" de cada tom.
  Color get _corFundo => switch (tom) {
    StatusTom.sucesso => AppColors.verdeSuave,
    StatusTom.info => AppColors.infoSuave,
    StatusTom.erro => AppColors.erroSuave,
    StatusTom.neutro => AppColors.superficieAlta,
  };

  @override
  Widget build(BuildContext context) {
    final corTexto = corDoTom(tom);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: _corFundo,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 12, color: corTexto),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label.toUpperCase(),
            style: AppTextStyles.chip.copyWith(color: corTexto),
          ),
        ],
      ),
    );
  }
}
