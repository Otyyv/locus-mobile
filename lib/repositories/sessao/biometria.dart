import 'package:local_auth/local_auth.dart';

/// Leitura de digital/rosto do aparelho (login seguro).
///
/// É uma interface para que os testes usem uma versão falsa.
abstract interface class Biometria {
  /// O aparelho tem biometria cadastrada e pode usá-la?
  Future<bool> disponivel();

  /// Pede a digital. Devolve `true` só se a pessoa for reconhecida.
  Future<bool> autenticar(String motivo);
}

/// Implementação real, com o pacote local_auth.
class BiometriaDoAparelho implements Biometria {
  final _auth = LocalAuthentication();

  @override
  Future<bool> disponivel() async {
    try {
      return await _auth.canCheckBiometrics && await _auth.isDeviceSupported();
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> autenticar(String motivo) async {
    try {
      return await _auth.authenticate(localizedReason: motivo);
    } on Exception {
      // Cancelada, bloqueada por tentativas ou indisponível.
      return false;
    }
  }
}
