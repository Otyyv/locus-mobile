import '../../models/agendamento.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../agendamento_repository.dart';
import '../repository_exception.dart';

/// Simula a falta de internet nos agendamentos, para demonstrar o modo
/// offline enquanto a API não existe. Usado só quando o app roda com:
///   flutter run --dart-define=SIMULAR_OFFLINE=true
class SemConexaoAgendamentoRepository implements AgendamentoRepository {
  const SemConexaoAgendamentoRepository();

  static const _erro = RepositoryException(
    'Sem conexão com a internet. Tente novamente mais tarde.',
  );

  @override
  Future<Agendamento> agendar({
    required int idUsuario,
    required int idServicoHorario,
    String? observacoes,
  }) async => throw _erro;

  @override
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario) async =>
      throw _erro;

  @override
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(
    int idInstituicaoServico,
    DateTime dia,
  ) async => throw _erro;

  @override
  Future<AgendamentoDetalhado> buscar(int idAgendamento) async => throw _erro;

  @override
  Future<void> confirmarPresenca(int idAgendamento) async => throw _erro;

  @override
  Future<void> cancelar(int idAgendamento) async => throw _erro;

  @override
  Future<void> marcarRealizado(int idAgendamento) async => throw _erro;

  @override
  Future<void> marcarFalta(int idAgendamento) async => throw _erro;
}
