import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/visoes/foto_anexada.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'locus_button.dart';
import 'locus_card.dart';

/// Cartão "Encaminhamento (opcional)": tira foto com a câmera ou escolhe
/// da galeria, mostra a miniatura e permite remover.
///
/// Usa o pacote image_picker: a câmera é o app de câmera do próprio
/// celular, e a galeria é o seletor de fotos do sistema (não precisa de
/// permissão no AndroidManifest).
class AnexoEncaminhamento extends StatefulWidget {
  const AnexoEncaminhamento({
    super.key,
    required this.anexo,
    required this.onAlterado,
  });

  final FotoAnexada? anexo;
  final ValueChanged<FotoAnexada?> onAlterado;

  @override
  State<AnexoEncaminhamento> createState() => _AnexoEncaminhamentoState();
}

class _AnexoEncaminhamentoState extends State<AnexoEncaminhamento> {
  final _picker = ImagePicker();
  bool _abrindo = false;

  Future<void> _escolher(ImageSource origem) async {
    if (_abrindo) return;
    final mensageiro = ScaffoldMessenger.of(context);
    setState(() => _abrindo = true);
    try {
      // Reduz a foto: fica legível e leve para enviar.
      final arquivo = await _picker.pickImage(
        source: origem,
        maxWidth: 1600,
        imageQuality: 75,
      );
      if (arquivo == null) return; // a pessoa desistiu
      final bytes = await arquivo.readAsBytes();
      widget.onAlterado(FotoAnexada(nome: arquivo.name, bytes: bytes));
    } on Exception {
      mensageiro.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir a câmera ou a galeria.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _abrindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final anexo = widget.anexo;

    return LocusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: AppColors.verde),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Encaminhamento (opcional)',
                  style: AppTextStyles.corpo,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Se você tem encaminhamento de um médico ou de outro serviço, '
            'envie uma foto. Assim a clínica recebe antes da consulta.',
            style: AppTextStyles.legenda,
          ),
          if (anexo != null) ...[
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                anexo.bytes,
                height: 180,
                fit: BoxFit.cover,
                semanticLabel: 'Foto do encaminhamento',
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppColors.verde,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Foto anexada (${anexo.tamanhoKb} KB)',
                    style: AppTextStyles.legenda,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => widget.onAlterado(null),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover'),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (_abrindo)
            const Center(child: CircularProgressIndicator())
          else
            Row(
              children: [
                Expanded(
                  child: LocusButton.secundario(
                    label: 'Câmera',
                    icone: Icons.photo_camera_outlined,
                    onPressed: () => _escolher(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: LocusButton.secundario(
                    label: 'Galeria',
                    icone: Icons.photo_library_outlined,
                    onPressed: () => _escolher(ImageSource.gallery),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
