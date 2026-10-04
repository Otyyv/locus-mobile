import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'locus_button.dart';

// Os três "estados" padrão de uma tela que busca dados:
// carregando, erro (com "tentar novamente") e vazio.

class EstadoCarregando extends StatelessWidget {
  const EstadoCarregando({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class EstadoErro extends StatelessWidget {
  const EstadoErro({
    super.key,
    required this.mensagem,
    required this.onTentarNovamente,
  });

  final String mensagem;
  final VoidCallback onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return _EstadoBase(
      icone: Icons.wifi_off,
      corIcone: AppColors.erro,
      titulo: 'Algo deu errado',
      mensagem: mensagem,
      acao: LocusButton.secundario(
        label: 'Tentar novamente',
        expandido: false,
        onPressed: onTentarNovamente,
      ),
    );
  }
}

class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    required this.mensagem,
    this.acao,
  });

  final IconData icone;
  final String titulo;
  final String mensagem;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return _EstadoBase(
      icone: icone,
      corIcone: AppColors.textoSecundario,
      titulo: titulo,
      mensagem: mensagem,
      acao: acao,
    );
  }
}

class _EstadoBase extends StatelessWidget {
  const _EstadoBase({
    required this.icone,
    required this.corIcone,
    required this.titulo,
    required this.mensagem,
    this.acao,
  });

  final IconData icone;
  final Color corIcone;
  final String titulo;
  final String mensagem;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 48, color: corIcone),
            const SizedBox(height: AppSpacing.md),
            Text(
              titulo,
              style: AppTextStyles.subtitulo,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              mensagem,
              style: AppTextStyles.legenda,
              textAlign: TextAlign.center,
            ),
            if (acao != null) ...[const SizedBox(height: AppSpacing.lg), acao!],
          ],
        ),
      ),
    );
  }
}
