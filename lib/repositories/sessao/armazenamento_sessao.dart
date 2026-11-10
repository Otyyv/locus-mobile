import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Onde a sessão do usuário fica guardada no aparelho (login seguro).
///
/// É uma interface para que os testes usem a versão em memória.
abstract interface class ArmazenamentoSessao {
  Future<String?> ler();
  Future<void> gravar(String valor);
  Future<void> apagar();
}

/// Implementação real: armazenamento criptografado do sistema
/// (Keystore no Android, Keychain no iOS), via flutter_secure_storage.
class ArmazenamentoSessaoSeguro implements ArmazenamentoSessao {
  ArmazenamentoSessaoSeguro() : _storage = const FlutterSecureStorage();

  static const _chave = 'sessao_locus_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> ler() => _storage.read(key: _chave);

  @override
  Future<void> gravar(String valor) =>
      _storage.write(key: _chave, value: valor);

  @override
  Future<void> apagar() => _storage.delete(key: _chave);
}

/// Implementação em memória: usada nos testes e como padrão quando nenhum
/// armazenamento é informado (não guarda nada entre aberturas do app).
class ArmazenamentoSessaoEmMemoria implements ArmazenamentoSessao {
  String? _valor;

  @override
  Future<String?> ler() async => _valor;

  @override
  Future<void> gravar(String valor) async {
    _valor = valor;
  }

  @override
  Future<void> apagar() async {
    _valor = null;
  }
}
