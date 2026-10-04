import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Título de seção com ação opcional à direita (ex.: "Ver todos").
class SecaoTitulo extends StatelessWidget {
  const SecaoTitulo(this.titulo, {super.key, this.acao, this.onAcao});

  final String titulo;
  final String? acao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(titulo, style: AppTextStyles.subtitulo)),
          if (acao != null)
            TextButton(onPressed: onAcao, child: Text(acao!)),
        ],
      ),
    );
  }
}
