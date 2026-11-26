import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/visoes/agendamento_detalhado.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/checkin_qr.dart';
import '../../utils/formatadores.dart';
import '../../utils/regras_negocio.dart';
import '../../widgets/locus_button.dart';

/// Painel (de baixo para cima) com o QR Code do check-in do paciente.
/// O prestador lê este QR na recepção (veja docs/propostas/checkin-qrcode.md).
///
/// Usa o agendamento que já está na tela, então funciona sem internet: o
/// código do QR vem junto da cópia offline dos agendamentos.
class CheckinQrSheet extends StatelessWidget {
  const CheckinQrSheet({super.key, required this.atendimento});

  final AgendamentoDetalhado atendimento;

  /// Abre o painel por cima da tela atual.
  static Future<void> mostrar(
    BuildContext context,
    AgendamentoDetalhado atendimento,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CheckinQrSheet(atendimento: atendimento),
    );
  }

  /// Dá para mostrar o QR agora? (tem código, está na janela e ainda não
  /// fez check-in).
  static bool disponivel(AgendamentoDetalhado a, DateTime agora) =>
      a.agendamento.codigoCheckin != null &&
      !a.agendamento.fezCheckin &&
      RegrasNegocio.podeFazerCheckin(a.status, a.inicio, agora);

  @override
  Widget build(BuildContext context) {
    final a = atendimento;
    final fechamento = a.inicio.add(RegrasNegocio.checkinFechaDepois);
    final conteudo = CheckinQr.conteudo(a.agendamento);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Check-in',
              style: AppTextStyles.titulo,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '${a.servico.nome} · ${Formatadores.dataHora(a.inicio)}',
              style: AppTextStyles.legenda,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            // Quadro claro: a câmera lê melhor com bastante contraste.
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.texto,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: QrImageView(
                  // A key com o conteúdo deixa os testes conferirem o QR.
                  key: ValueKey(conteudo),
                  data: conteudo,
                  size: 240,
                  backgroundColor: AppColors.texto,
                  // "M": o QR continua legível mesmo com a tela um pouco
                  // riscada ou com reflexo.
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: AppColors.fundo,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AppColors.fundo,
                  ),
                  semanticsLabel: 'QR Code do check-in',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Mostre este código ao profissional quando chegar à clínica.',
              style: AppTextStyles.corpoForte,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Deixe o brilho da tela alto. O check-in vale até '
              '${Formatadores.hora(fechamento)}.',
              style: AppTextStyles.legenda,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            LocusButton.secundario(
              label: 'Fechar',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
