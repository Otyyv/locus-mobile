import '../../data/mock_database.dart';
import '../../models/aviso.dart';
import '../aviso_repository.dart';

class MockAvisoRepository implements AvisoRepository {
  MockAvisoRepository(this._db);

  final MockDatabase _db;

  @override
  Future<List<Aviso>> listar(int idUsuario) async {
    await _db.simularRede();
    return _db.avisos.where((a) => a.idUsuario == idUsuario).toList()
      ..sort((a, b) => b.dataCriacao.compareTo(a.dataCriacao));
  }

  @override
  Future<void> marcarComoLido(int idAviso) async {
    await _db.simularRede();
    for (final aviso in _db.avisos) {
      if (aviso.id == idAviso) {
        _db.atualizarAviso(aviso.copyWith(lido: true));
        return;
      }
    }
  }

  @override
  Future<void> marcarTodosComoLidos(int idUsuario) async {
    await _db.simularRede();
    // Copiamos a lista com toList() porque vamos alterá-la durante o laço.
    for (final aviso in _db.avisos.toList()) {
      if (aviso.idUsuario == idUsuario && !aviso.lido) {
        _db.atualizarAviso(aviso.copyWith(lido: true));
      }
    }
  }
}
