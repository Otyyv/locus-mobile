import '../models/agendamento.dart';
import '../models/visoes/agendamento_detalhado.dart';

/// Agendamentos do paciente e agenda do prestador.
abstract class AgendamentoRepository {
  /// Reserva o horário na hora (sem esperar resposta da clínica).
  Future<Agendamento> agendar({
    required int idUsuario,
    required int idServicoHorario,
    String? observacoes,
  });

  /// Todos os agendamentos do paciente (próximos e anteriores).
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario);

  /// Agenda de um serviço em um dia (visão do prestador).
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(
    int idInstituicaoServico,
    DateTime dia,
  );

  Future<AgendamentoDetalhado> buscar(int idAgendamento);

  // Ações do paciente
  Future<void> confirmarPresenca(int idAgendamento);
  Future<void> cancelar(int idAgendamento);

  // Ações exclusivas do prestador
  Future<void> marcarRealizado(int idAgendamento);
  Future<void> marcarFalta(int idAgendamento);
}
