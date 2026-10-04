/// Erro "esperado" vindo da camada de dados (regra de negócio violada,
/// login inválido, falha de rede...). A `mensagem` já é amigável e pode
/// ser exibida direto na tela.
class RepositoryException implements Exception {
  const RepositoryException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}
