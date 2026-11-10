import '../models/enums.dart';
import '../models/usuario.dart';

/// Login, cadastro e dados da conta.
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

  /// Editar perfil: altera nome e telefone e devolve o usuário atualizado.
  /// O e-mail não muda, porque é o login.
  Future<Usuario> atualizarPerfil({
    required int idUsuario,
    required String nome,
    required String telefone,
  });

  /// Troca a senha. Lança `RepositoryException` se a senha atual
  /// estiver errada.
  Future<void> alterarSenha({
    required int idUsuario,
    required String senhaAtual,
    required String novaSenha,
  });

  Future<void> logout();
}
