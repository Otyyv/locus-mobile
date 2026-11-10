import '../repository_exception.dart';

/// Erro de falta de conexão (e não de regra de negócio).
///
/// Separar os dois casos permite ao modo offline decidir: sem conexão, a
/// ação pode ir para a fila e ser enviada depois; já um erro de regra
/// (ex.: prazo de cancelamento vencido) é mostrado na hora.
class SemConexaoException extends RepositoryException {
  const SemConexaoException([
    super.mensagem = 'Sem conexão com a internet. Tente novamente mais tarde.',
  ]);
}
