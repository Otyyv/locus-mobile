import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/profissional.dart';
import '../models/usuario.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/auth_repository.dart';
import '../repositories/servico_repository.dart';

/// Guarda quem está logado e avisa o app quando isso muda.
///
/// `ChangeNotifier`: quando chamamos `notifyListeners()`, as telas que
/// "escutam" este provider são reconstruídas, e o go_router reavalia
/// para qual tela redirecionar (login, área do paciente ou do prestador).
class SessaoProvider extends ChangeNotifier {
  SessaoProvider({
    required AuthRepository authRepository,
    required ServicoRepository servicoRepository,
  }) : _auth = authRepository,
       _servicos = servicoRepository;

  final AuthRepository _auth;
  final ServicoRepository _servicos;

  Usuario? _usuario;
  Profissional? _profissional;
  ServicoOferta? _servicoDoPrestador;

  Usuario? get usuario => _usuario;
  bool get logado => _usuario != null;
  bool get isPrestador => _usuario?.tipoUsuario.isPrestador ?? false;

  /// Só para prestadores: o registro de profissional e o serviço em que atua.
  Profissional? get profissional => _profissional;
  ServicoOferta? get servicoDoPrestador => _servicoDoPrestador;

  /// Lança `RepositoryException` se o login falhar (a tela mostra o erro).
  Future<void> entrar({required String email, required String senha}) async {
    final usuario = await _auth.login(email: email, senha: senha);
    await _iniciarSessao(usuario);
  }

  Future<void> cadastrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required TipoUsuario tipoUsuario,
  }) async {
    final usuario = await _auth.cadastrar(
      nome: nome,
      email: email,
      telefone: telefone,
      senha: senha,
      tipoUsuario: tipoUsuario,
    );
    await _iniciarSessao(usuario);
  }

  Future<void> sair() async {
    await _auth.logout();
    _usuario = null;
    _profissional = null;
    _servicoDoPrestador = null;
    notifyListeners();
  }

  Future<void> _iniciarSessao(Usuario usuario) async {
    if (usuario.tipoUsuario.isPrestador) {
      final profissional = await _servicos.buscarProfissionalDoUsuario(
        usuario.id,
      );
      _servicoDoPrestador = await _servicos.buscarServico(
        profissional.idInstituicaoServico,
      );
      _profissional = profissional;
    }
    _usuario = usuario;
    notifyListeners();
  }
}
