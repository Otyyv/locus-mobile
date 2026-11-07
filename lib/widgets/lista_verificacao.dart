import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Lista com ✓ em cada item (como os "Requisitos de Acesso" do Figma).
///
/// Recebe um texto corrido e quebra em itens a cada frase:
/// "Use roupas leves. Traga exames." vira dois itens.
class ListaVerificacao extends StatelessWidget {
  const ListaVerificacao(this.texto, {super.key});

  final String texto;

  /// Separa as frases (após ".", "!" ou "?" seguidos de espaço).
  static List<String> frases(String texto) => texto
      .split(RegExp(r'(?<=[.!?])\s+'))
      .map((f) => f.trim())
      .where((f) => f.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final frase in frases(texto))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: AppColors.verde,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: Text(frase, style: AppTextStyles.corpo)),
              ],
            ),
          ),
      ],
    );
  }
}
