import 'package:supabase_flutter/supabase_flutter.dart';

import '../cache/sem_conexao_exception.dart';
import '../repository_exception.dart';

/// Converte os erros do Supabase nos erros que as telas já conhecem.
///
/// - Regra de negócio recusada pelo banco (`raise exception` nas funções
///   do schema.sql) vira [RepositoryException] com a mesma mensagem.
/// - Qualquer outra falha (sem internet, servidor fora) vira
///   [SemConexaoException], para o modo offline do app funcionar.
Future<T> chamarSupabase<T>(Future<T> Function() acao) async {
  try {
    return await acao();
  } on PostgrestException catch (e) {
    throw RepositoryException(e.message);
  } on RepositoryException {
    rethrow;
  } on Exception {
    throw const SemConexaoException();
  }
}
