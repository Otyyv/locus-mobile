import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Campo de texto padrão: label pequena em caixa alta acima e só a linha
/// inferior. As cores de foco/erro vêm do `inputDecorationTheme` do tema.
///
/// Com `senha: true` o texto fica oculto e aparece um botão de "olho"
/// para mostrar/esconder.
class LocusTextField extends StatefulWidget {
  const LocusTextField({
    super.key,
    required this.label,
    this.controller,
    this.dica,
    this.icone,
    this.validator,
    this.onChanged,
    this.tipoTeclado,
    this.acaoTeclado,
    this.senha = false,
    this.maxLinhas = 1,
    this.habilitado = true,
  });

  final String label;
  final TextEditingController? controller;

  /// Texto de exemplo exibido quando o campo está vazio.
  final String? dica;
  final IconData? icone;

  /// Retorna a mensagem de erro, ou `null` se o valor for válido.
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextInputType? tipoTeclado;
  final TextInputAction? acaoTeclado;
  final bool senha;
  final int maxLinhas;
  final bool habilitado;

  @override
  State<LocusTextField> createState() => _LocusTextFieldState();
}

class _LocusTextFieldState extends State<LocusTextField> {
  // Só é usado quando o campo é de senha.
  bool _ocultarTexto = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label.toUpperCase(), style: AppTextStyles.rotulo),
        const SizedBox(height: AppSpacing.xxs),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          onChanged: widget.onChanged,
          keyboardType: widget.tipoTeclado,
          textInputAction: widget.acaoTeclado,
          enabled: widget.habilitado,
          obscureText: widget.senha && _ocultarTexto,
          maxLines: widget.senha ? 1 : widget.maxLinhas,
          style: AppTextStyles.campo,
          decoration: InputDecoration(
            hintText: widget.dica,
            prefixIcon: widget.icone != null ? Icon(widget.icone) : null,
            suffixIcon: widget.senha
                ? IconButton(
                    tooltip: _ocultarTexto ? 'Mostrar senha' : 'Ocultar senha',
                    icon: Icon(
                      _ocultarTexto ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _ocultarTexto = !_ocultarTexto),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
