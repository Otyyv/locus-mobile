import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'vitta_simbolo.dart';

/// Logo do vitta: batimento que termina num coração + "Vitta" em Sora (com o "a" verde).
/// `tamanho` é o tamanho da fonte; o ícone acompanha proporcionalmente.
class LocusLogo extends StatelessWidget {
  const LocusLogo({super.key, this.tamanho = 28});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        VittaSimbolo(size: tamanho * 1.15, color: AppColors.verde),
        SizedBox(width: tamanho * 0.15),
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'Vitt'),
              TextSpan(
                text: 'a',
                style: TextStyle(color: AppColors.verde),
              ),
            ],
          ),
          style: AppTextStyles.logo.copyWith(fontSize: tamanho),
        ),
      ],
    );
  }
}
