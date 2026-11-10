import '../../models/aviso.dart';
import '../aviso_repository.dart';
import 'sem_conexao_exception.dart';

/// Simula a falta de internet nos avisos, para demonstrar o modo offline
/// enquanto a API não existe. Usado só quando o app roda com:
///   flutter run --dart-define=SIMULAR_OFFLINE=true
class SemConexaoAvisoRepository implements AvisoRepository {
  const SemConexaoAvisoRepository();

  static const _erro = SemConexaoException();

  @override
  Future<List<Aviso>> listar(int idUsuario) async => throw _erro;

  @override
  Future<void> marcarComoLido(int idAviso) async => throw _erro;

  @override
  Future<void> marcarTodosComoLidos(int idUsuario) async => throw _erro;
}
