import '../models/usuario.dart';

/// Login com a conta Google (Parte 1).
///
/// Só existe com o banco real (Supabase): sem o `supabase.json`, o app
/// não tem esta opção e a tela de login esconde o botão.
/// Quem entra com o Google é sempre **paciente**; prestadores continuam
/// com e-mail e senha, porque são cadastrados pela clínica.
/// Erros são lançados como `RepositoryException`.
abstract class LoginGoogleRepository {
  /// Abre a tela do Google e devolve o paciente logado.
  Future<Usuario> entrar();

  /// Encerra a sessão do Google no app (chamado ao sair).
  Future<void> sair();
}
