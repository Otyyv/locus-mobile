import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/profissional.dart';
import '../models/usuario.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/auth_repository.dart';
import '../repositories/servico_repository.dart';
import '../repositories/sessao/armazenamento_sessao.dart';

/// Guarda quem está logado e avisa o app quando isso muda.
///
/// `ChangeNotifier`: quando chamamos `notifyListeners()`, as telas que
/// "escutam" este provider são reconstruídas, e o go_router reavalia
/// para qual tela redirecionar (login, área do paciente ou do prestador).
///
/// Login seguro:
/// - a sessão fica guardada com criptografia no aparelho
///   (ArmazenamentoSessao), para o app lembrar quem entrou;
/// - depois de [tempoMaximoInativo] sem uso, a pessoa sai sozinha.
/// Quando a API existir, o token de acesso também será guardado aqui.
class SessaoProvider extends ChangeNotifier {
  SessaoProvider({
    required AuthRepository authRepository,
    required ServicoRepository servicoRepository,
    ArmazenamentoSessao? armazenamento,
    this.tempoMaximoInativo = const Duration(minutes: 15),
    DateTime Function()? relogio,
  }) : _auth = authRepository,
       _servicos = servicoRepository,
       _armazenamento = armazenamento ?? ArmazenamentoSessaoEmMemoria(),
       _agora = relogio ?? DateTime.now;

  final AuthRepository _auth;
  final ServicoRepository _servicos;
  final ArmazenamentoSessao _armazenamento;
  final DateTime Function() _agora;

  /// Tempo sem uso depois do qual a sessão é encerrada.
  final Duration tempoMaximoInativo;

  Usuario? _usuario;
  Profissional? _profissional;
  ServicoOferta? _servicoDoPrestador;
  DateTime? _ultimaAtividade;
  DateTime? _ultimaGravacao;
  bool _saiuPorInatividade = false;

  Usuario? get usuario => _usuario;
  bool get logado => _usuario != null;
  bool get isPrestador => _usuario?.tipoUsuario.isPrestador ?? false;

  /// `true` quando a última saída foi automática, por inatividade.
  bool get saiuPorInatividade => _saiuPorInatividade;

  /// Só para prestadores: o registro de profissional e o serviço em que atua.
  Profissional? get profissional => _profissional;
  ServicoOferta? get servicoDoPrestador => _servicoDoPrestador;

  /// Lança `RepositoryException` se o login falhar (a tela mostra o erro).
  Future<void> entrar({required String email, required String senha}) async {
    final usuario = await _auth.login(email: email, senha: senha);
    await _iniciarSessao(usuario);
    await _gravar();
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
    await _gravar();
  }

  Future<void> sair() async {
    await _auth.logout();
    await _encerrar();
  }

  /// Chamado na abertura do app: retoma a sessão guardada, se ainda for
  /// válida. Sessão vencida por inatividade é apagada.
  Future<void> restaurar() async {
    final salva = await _lerSalva();
    if (salva == null) return;
    if (_agora().difference(salva.ultimoUso) > tempoMaximoInativo) {
      _saiuPorInatividade = true;
      await _apagarSalva();
      return;
    }
    try {
      await _iniciarSessao(salva.usuario);
      await _gravar();
    } on Exception {
      // Não deu para retomar (ex.: sem conexão para dados do prestador).
      _limpar();
      await _apagarSalva();
    }
  }

  /// Chamado a cada toque na tela: conta como uso do app.
  void registrarAtividade() {
    if (!logado) return;
    _ultimaAtividade = _agora();
    final ultima = _ultimaGravacao;
    // Não grava a cada toque: no máximo uma vez por minuto.
    if (ultima == null ||
        _agora().difference(ultima) > const Duration(minutes: 1)) {
      unawaited(_gravar());
    }
  }

  /// Encerra a sessão se o app ficou parado por mais que o limite.
  Future<void> verificarInatividade() async {
    final ultima = _ultimaAtividade;
    if (!logado || ultima == null) return;
    if (_agora().difference(ultima) > tempoMaximoInativo) {
      _saiuPorInatividade = true;
      await _auth.logout();
      await _encerrar();
    }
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
    _ultimaAtividade = _agora();
    _saiuPorInatividade = false;
    notifyListeners();
  }

  Future<void> _encerrar() async {
    _limpar();
    await _apagarSalva();
    notifyListeners();
  }

  void _limpar() {
    _usuario = null;
    _profissional = null;
    _servicoDoPrestador = null;
    _ultimaAtividade = null;
  }

  Future<void> _gravar() async {
    final usuario = _usuario;
    final ultimoUso = _ultimaAtividade;
    if (usuario == null || ultimoUso == null) return;
    _ultimaGravacao = _agora();
    try {
      await _armazenamento.gravar(
        jsonEncode({
          'usuario': usuario.toJson(),
          'ultimo_uso': ultimoUso.toIso8601String(),
          // Quando a API existir: 'token': tokenDeAcesso,
        }),
      );
    } on Exception {
      // Falhar ao guardar a sessão não pode impedir o uso do app.
    }
  }

  Future<({Usuario usuario, DateTime ultimoUso})?> _lerSalva() async {
    try {
      final texto = await _armazenamento.ler();
      if (texto == null) return null;
      final json = jsonDecode(texto) as Map<String, dynamic>;
      return (
        usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
        ultimoUso: DateTime.parse(json['ultimo_uso'] as String),
      );
    } on Object {
      // Sessão corrompida ou de formato antigo: tratamos como inexistente.
      await _apagarSalva();
      return null;
    }
  }

  Future<void> _apagarSalva() async {
    try {
      await _armazenamento.apagar();
    } on Exception {
      // Se não der para apagar agora, a próxima gravação sobrescreve.
    }
  }
}
