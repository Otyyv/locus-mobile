import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Cartão padrão: fundo um pouco mais claro que a tela e cantos arredondados.
///
/// - `onTap`: torna o cartão clicável (com efeito de toque).
/// - `destaque`: borda verde, para chamar atenção (ex.: próximo agendamento).
class LocusCard extends StatelessWidget {
  const LocusCard({
    super.key,
    required this.child,
    this.onTap,
    this.destaque = false,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool destaque;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final borda = BorderRadius.circular(AppRadius.md);

    // Material + InkWell = fundo do cartão + efeito de "onda" ao tocar.
    return Material(
      color: AppColors.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: borda,
        side: destaque
            ? const BorderSide(color: AppColors.verde, width: 1.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
