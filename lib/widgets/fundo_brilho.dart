import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Fundo com um brilho verde suave no canto superior esquerdo
/// (como nas telas de login/cadastro do Figma). O conteúdo fica por cima.
class FundoBrilho extends StatelessWidget {
  const FundoBrilho({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-1.2, -1.1), // um pouco fora do canto
          radius: 1.1,
          colors: [
            AppColors.verde.withAlpha(46), // ~18% de opacidade
            AppColors.fundo.withAlpha(0), // transparente
          ],
        ),
      ),
      child: child,
    );
  }
}
