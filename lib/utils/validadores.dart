/// Validações simples dos formulários. Cada função devolve a mensagem de
/// erro, ou `null` quando o valor é válido (padrão do Flutter).
class Validadores {
  Validadores._();

  static String? obrigatorio(String? valor, [String campo = 'Este campo']) {
    if (valor == null || valor.trim().isEmpty) return '$campo é obrigatório.';
    return null;
  }

  static String? nome(String? valor) {
    final erro = obrigatorio(valor, 'O nome');
    if (erro != null) return erro;
    if (valor!.trim().split(RegExp(r'\s+')).length < 2) {
      return 'Informe nome e sobrenome.';
    }
    return null;
  }

  static String? email(String? valor) {
    final erro = obrigatorio(valor, 'O e-mail');
    if (erro != null) return erro;
    // Formato básico: algo@algo.algo
    final valido = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(valor!.trim());
    return valido ? null : 'Informe um e-mail válido.';
  }

  static String? telefone(String? valor) {
    final erro = obrigatorio(valor, 'O telefone');
    if (erro != null) return erro;
    // Conta só os dígitos: DDD + número (10 ou 11 dígitos).
    final digitos = valor!.replaceAll(RegExp(r'\D'), '');
    if (digitos.length < 10 || digitos.length > 11) {
      return 'Informe o telefone com DDD.';
    }
    return null;
  }

  static String? senha(String? valor) {
    final erro = obrigatorio(valor, 'A senha');
    if (erro != null) return erro;
    if (valor!.length < 6) return 'A senha deve ter pelo menos 6 caracteres.';
    return null;
  }
}
