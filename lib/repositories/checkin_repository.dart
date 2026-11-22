import '../models/visoes/agendamento_detalhado.dart';

/// Resultado da leitura de um QR Code de check-in.
class ResultadoCheckin {
  const ResultadoCheckin({
    required this.atendimento,
    required this.jaTinhaFeito,
  });

  /// O atendimento, já com a hora do check-in (`agendamento.dataCheckin`).
  final AgendamentoDetalhado atendimento;

  /// `true` se o QR já tinha sido lido antes. A hora continua a primeira.
  final bool jaTinhaFeito;
}

/// Check-in por QR Code: o paciente mostra o QR e o prestador lê.
/// Veja docs/propostas/checkin-qrcode.md.
abstract class CheckinRepository {
  /// O prestador do serviço [idInstituicaoServico] leu o QR do paciente
  /// ([conteudoQr] é o texto que estava dentro do QR).
  ///
  /// Lança RepositoryException se o QR for inválido, de outro serviço,
  /// fora da janela de horário ou de um atendimento que não está ativo.
  Future<ResultadoCheckin> registrar({
    required int idInstituicaoServico,
    required String conteudoQr,
  });
}
