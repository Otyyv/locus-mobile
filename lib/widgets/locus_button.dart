import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum LocusButtonVariante { primario, secundario }

/// Botão padrão do Locus.
///
/// - `LocusButton(...)`: primário (fundo verde).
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

    // As cores e formatos vêm do tema (lib/theme/app_theme.dart).
    final botao = _primario
        ? ElevatedButton(onPressed: acao, child: conteudo)
        : OutlinedButton(onPressed: acao, child: conteudo);

    return expandido ? SizedBox(width: double.infinity, child: botao) : botao;
  }
}
