import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Logo do Locus: pin de localização verde + "Locus" em Sora.
/// `tamanho` é o tamanho da fonte; o ícone acompanha proporcionalmente.
class LocusLogo extends StatelessWidget {
  const LocusLogo({super.key, this.tamanho = 28});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.location_on, color: AppColors.verde, size: tamanho * 1.15),
        SizedBox(width: tamanho * 0.15),
        Text('Locus', style: AppTextStyles.logo.copyWith(fontSize: tamanho)),
      ],
    );
  }
}
