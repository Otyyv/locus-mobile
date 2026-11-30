import '../models/visoes/agendamento_detalhado.dart';

/// "Cheguei": o paciente avisa pelo app que chegou à clínica. O prestador
/// recebe um alerta e confirma a chegada lendo o QR do check-in
/// (CheckinRepository).
abstract class ChegadaRepository {
  /// Registra o aviso de chegada e devolve o atendimento atualizado
  /// (`agendamento.dataChegada`). Avisar de novo não é erro.
  ///
  /// Lança RepositoryException se o atendimento não estiver ativo ou se
  /// estiver fora da janela do check-in (de 1 hora antes até 30 minutos
  /// depois do início).
  Future<AgendamentoDetalhado> avisarChegada(AgendamentoDetalhado atendimento);

  /// Hora em que o paciente avisou a chegada, quando ela não vem junto com
  /// o agendamento (no Supabase, o aviso não é gravado no banco).
  DateTime? chegadaAvisada(int idAgendamento) => null;

  /// Modo demonstração (DEMO_ALERTAS): o "Cheguei" aparece no próximo
  /// atendimento mesmo fora do horário do check-in, e o "prestador"
  /// confirma sozinho. Assim os alertas podem ser mostrados a qualquer hora,
  /// sem depender dos horários que estão no banco.
  bool get demonstracao => false;
}
