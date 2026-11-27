import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum LocusButtonVariante { primario, secundario }

/// Botão padrão do Vitta.
///
/// - `LocusButton(...)`: primário (fundo com o degradê da marca).
/// - `LocusButton.secundario(...)`: ghost (borda verde, fundo transparente).
///
/// O texto é sempre exibido em CAIXA ALTA. Com `carregando: true` o botão
/// mostra um indicador de progresso e fica desabilitado (evita toque duplo).
class LocusButton extends StatelessWidget {
  const LocusButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icone,
    this.carregando = false,
    this.expandido = true,
  }) : variante = LocusButtonVariante.primario;

  const LocusButton.secundario({
    super.key,
    required this.label,
    required this.onPressed,
    this.icone,
    this.carregando = false,
    this.expandido = true,
  }) : variante = LocusButtonVariante.secundario;

  final String label;

  /// Se for `null`, o botão aparece desabilitado.
  final VoidCallback? onPressed;
  final IconData? icone;
  final bool carregando;

  /// Ocupa toda a largura disponível (padrão) ou só o tamanho do texto.
  final bool expandido;
  final LocusButtonVariante variante;

  bool get _primario => variante == LocusButtonVariante.primario;

  @override
  Widget build(BuildContext context) {
    final conteudo = carregando
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _primario ? AppColors.textoSobreVerde : AppColors.verde,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[
                Icon(icone, size: 20),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final acao = carregando ? null : onPressed;

    // As cores e formatos vêm do tema (lib/theme/app_theme.dart). O botão
    // primário habilitado ganha o degradê da marca por baixo, e o fundo do
    // tema fica transparente para o degradê aparecer.
    final Widget botao;
    if (!_primario) {
      botao = OutlinedButton(onPressed: acao, child: conteudo);
    } else if (acao == null) {
      botao = ElevatedButton(onPressed: acao, child: conteudo);
    } else {
      botao = DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.degradeMarca,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
        ),
        child: ElevatedButton(
          onPressed: acao,
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith(
              (estados) => estados.contains(WidgetState.pressed)
                  ? AppColors.toqueEscuro
                  : AppColors.transparente,
            ),
            shadowColor: const WidgetStatePropertyAll(AppColors.transparente),
          ),
          child: conteudo,
        ),
      );
    }

    return expandido ? SizedBox(width: double.infinity, child: botao) : botao;
  }
}
