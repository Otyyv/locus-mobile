import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Cartão padrão: fundo um pouco mais claro que a tela, borda fina e
/// cantos arredondados.
///
/// - `onTap`: torna o cartão clicável (com efeito de toque).
/// - `destaque`: borda verde, para chamar atenção (ex.: próximo agendamento).
/// - `corLateral`: faixa colorida à esquerda (ex.: cor do status).
class LocusCard extends StatelessWidget {
  const LocusCard({
    super.key,
    required this.child,
    this.onTap,
    this.destaque = false,
    this.corLateral,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool destaque;
  final Color? corLateral;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    // Material + InkWell = fundo do cartão + efeito de "onda" ao tocar.
    return Material(
      color: AppColors.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: destaque ? AppColors.verde : AppColors.borda,
          width: destaque ? 1.5 : 1,
        ),
      ),
      // Recorta o conteúdo (e a faixa lateral) nos cantos arredondados.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: corLateral == null
              ? null
              : BoxDecoration(
                  border: Border(
                    left: BorderSide(color: corLateral!, width: 4),
                  ),
                ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
