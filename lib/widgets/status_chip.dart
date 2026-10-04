import 'package:flutter/material.dart';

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
          Icon(icone ?? Icons.circle, size: icone != null ? 14 : 8, color: corTexto),
          const SizedBox(width: AppSpacing.xxs + 2),
          Text(label, style: AppTextStyles.chip.copyWith(color: corTexto)),
        ],
      ),
    );
  }
}
