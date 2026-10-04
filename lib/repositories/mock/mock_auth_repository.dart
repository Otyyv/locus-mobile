import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/usuario.dart';
import '../auth_repository.dart';
import '../repository_exception.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._db);

  final MockDatabase _db;

  @override
  Future<Usuario> login({required String email, required String senha}) async {
    await _db.simularRede();

    final emailNormalizado = email.trim().toLowerCase();
    for (final usuario in _db.usuarios) {
      if (usuario.email.toLowerCase() == emailNormalizado &&
          _db.senhas[usuario.id] == senha) {
        return usuario;
      }
    }
    // Mensagem genérica de propósito: não revela se o e-mail existe.
    throw const RepositoryException('E-mail ou senha incorretos.');
  }

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required TipoUsuario tipoUsuario,
  }) async {
    await _db.simularRede();

    final emailNormalizado = email.trim().toLowerCase();
    final jaExiste = _db.usuarios.any(
      (u) => u.email.toLowerCase() == emailNormalizado,
    );
    if (jaExiste) {
      throw const RepositoryException('Já existe uma conta com este e-mail.');
    }
    // Pelo app só se cadastram pacientes; prestadores são criados pela clínica.
    if (!TipoUsuario.tiposPaciente.contains(tipoUsuario)) {
      throw const RepositoryException('Tipo de usuário inválido.');
    }

    final usuario = Usuario(
      id: _db.novoId(),
      nome: nome.trim(),
      email: emailNormalizado,
      telefone: telefone.trim(),
      tipoUsuario: tipoUsuario,
    );
    _db.usuarios.add(usuario);
    _db.senhas[usuario.id] = senha;
    return usuario;
  }

  @override
  Future<void> logout() async {
    // No mock não há sessão no "servidor"; só simulamos a chamada.
    await Future.delayed(const Duration(milliseconds: 200));
  }
}
