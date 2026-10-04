import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Caixa de erro em destaque (ex.: "E-mail ou senha incorretos").
class MensagemErro extends StatelessWidget {
  const MensagemErro(this.mensagem, {super.key});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.erroSuave,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.erro),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.erro, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              mensagem,
              style: AppTextStyles.corpo.copyWith(color: AppColors.erro),
            ),
          ),
        ],
      ),
    );
  }
}
