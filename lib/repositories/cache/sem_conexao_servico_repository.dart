import '../../models/instituicao.dart';
import '../../models/profissional.dart';
import '../../models/visoes/horario_vaga.dart';
import '../../models/visoes/servico_oferta.dart';
import '../repository_exception.dart';
import '../servico_repository.dart';

/// Simula a falta de internet, para demonstrar o modo offline enquanto
/// a API não existe. Usado só quando o app roda com:
///   flutter run --dart-define=SIMULAR_OFFLINE=true
class SemConexaoServicoRepository implements ServicoRepository {
  const SemConexaoServicoRepository();

  static const _erro = RepositoryException(
    'Sem conexão com a internet. Tente novamente mais tarde.',
  );

  @override
  Future<Instituicao> buscarInstituicao() async => throw _erro;

  @override
  Future<List<ServicoOferta>> listarServicos() async => throw _erro;

  @override
  Future<ServicoOferta> buscarServico(int idInstituicaoServico) async =>
      throw _erro;

  @override
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico) async =>
      throw _erro;

  @override
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario) async =>
      throw _erro;

  @override
  Future<void> abrirHorario(int idServicoHorario) async => throw _erro;

  @override
  Future<void> fecharHorario(int idServicoHorario) async => throw _erro;
}
