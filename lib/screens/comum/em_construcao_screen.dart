import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Tela provisória para as abas que ainda serão construídas.
class EmConstrucaoScreen extends StatelessWidget {
  const EmConstrucaoScreen({
    super.key,
    required this.titulo,
    required this.etapa,
  });

  final String titulo;
  final int etapa;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Center(
        child: Padding(
          padding: AppSpacing.tela,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.construction, size: 48, color: AppColors.verde),
              const SizedBox(height: AppSpacing.md),
              Text('Em construção', style: AppTextStyles.subtitulo),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Esta tela será feita na etapa $etapa.',
                style: AppTextStyles.legenda,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
