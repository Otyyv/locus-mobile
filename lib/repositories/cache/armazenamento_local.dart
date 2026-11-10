import 'package:shared_preferences/shared_preferences.dart';

/// Onde a cópia local é guardada (Parte 2: modo offline).
///
/// É uma interface para que os testes usem a versão em memória, sem
/// depender do armazenamento real do celular.
abstract interface class ArmazenamentoLocal {
  Future<String?> ler(String chave);
  Future<void> gravar(String chave, String valor);
}

/// Implementação real: SharedPreferences do Android/iOS.
class ArmazenamentoPreferencias implements ArmazenamentoLocal {
  ArmazenamentoPreferencias() : _prefs = SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> ler(String chave) => _prefs.getString(chave);

  @override
  Future<void> gravar(String chave, String valor) =>
      _prefs.setString(chave, valor);
}

/// Implementação em memória, usada nos testes.
class ArmazenamentoEmMemoria implements ArmazenamentoLocal {
  final _dados = <String, String>{};

  @override
  Future<String?> ler(String chave) async => _dados[chave];

  @override
  Future<void> gravar(String chave, String valor) async {
    _dados[chave] = valor;
  }
}
