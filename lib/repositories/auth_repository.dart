import '../models/enums.dart';
import '../models/usuario.dart';

/// Login e cadastro.
/// Erros são lançados como `RepositoryException`.
abstract class AuthRepository {
  Future<Usuario> login({required String email, required String senha});

  /// Cadastra um paciente e já devolve o usuário logado.
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required TipoUsuario tipoUsuario,
  });

  Future<void> logout();
}
