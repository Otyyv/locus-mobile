import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/profissional.dart';
import '../models/usuario.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/auth_repository.dart';
import '../repositories/login_google_repository.dart';
import '../repositories/repository_exception.dart';
import '../repositories/servico_repository.dart';
import '../repositories/sessao/armazenamento_sessao.dart';
import '../repositories/sessao/biometria.dart';

/// Guarda quem está logado e avisa o app quando isso muda.
///
/// `ChangeNotifier`: quando chamamos `notifyListeners()`, as telas que
/// "escutam" este provider são reconstruídas, e o go_router reavalia
/// para qual tela redirecionar (login, área do paciente ou do prestador).
///
/// Login seguro:
/// - a sessão fica guardada com criptografia no aparelho
///   (ArmazenamentoSessao), para o app lembrar quem entrou;
/// - depois de [tempoMaximoInativo] sem uso, a pessoa sai sozinha;
/// - com a biometria ativada, a sessão guardada só é retomada depois da
///   digital (tela de desbloqueio); sem ela, a pessoa entra com a senha.
/// - com o Supabase ligado, o paciente também pode entrar com o Google
///   ([entrarComGoogle]); a sessão do Google fica guardada pelo próprio
///   `supabase_flutter`.
class SessaoProvider extends ChangeNotifier {
  SessaoProvider({
    required AuthRepository authRepository,
    required ServicoRepository servicoRepository,
    this._loginGoogle,
    ArmazenamentoSessao? armazenamento,
    this._biometria,
    this.tempoMaximoInativo = const Duration(minutes: 15),
    DateTime Function()? relogio,
  }) : _auth = authRepository,
       _servicos = servicoRepository,
       _armazenamento = armazenamento ?? ArmazenamentoSessaoEmMemoria(),
       _agora = relogio ?? DateTime.now;

  final AuthRepository _auth;
  final ServicoRepository _servicos;
  final LoginGoogleRepository? _loginGoogle;
  final ArmazenamentoSessao _armazenamento;
  final Biometria? _biometria;
  final DateTime Function() _agora;

  /// Tempo sem uso depois do qual a sessão é encerrada.
  final Duration tempoMaximoInativo;

  Usuario? _usuario;
  Profissional? _profissional;
  ServicoOferta? _servicoDoPrestador;
  DateTime? _ultimaAtividade;
  DateTime? _ultimaGravacao;
  bool _saiuPorInatividade = false;
  bool _biometriaAtiva = false;
  Usuario? _pendente;

  Usuario? get usuario => _usuario;
  bool get logado => _usuario != null;
  bool get isPrestador => _usuario?.tipoUsuario.isPrestador ?? false;

  /// `true` quando a última saída foi automática, por inatividade.
  bool get saiuPorInatividade => _saiuPorInatividade;

  /// A pessoa escolheu entrar com a digital neste aparelho.
  bool get biometriaAtiva => _biometriaAtiva;

  /// Há uma sessão guardada esperando a digital para ser retomada.
  bool get aguardandoDesbloqueio => _pendente != null;
  Usuario? get usuarioPendente => _pendente;

  /// Só para prestadores: o registro de profissional e o serviço em que atua.
  Profissional? get profissional => _profissional;
  ServicoOferta? get servicoDoPrestador => _servicoDoPrestador;

  /// Lança `RepositoryException` se o login falhar (a tela mostra o erro).
  Future<void> entrar({required String email, required String senha}) async {
    final usuario = await _auth.login(email: email, senha: senha);
    await _iniciarSessao(usuario);
    await _gravar();
  }

  /// O login com Google está disponível? (só com o Supabase ligado)
  bool get aceitaGoogle => _loginGoogle != null;

  /// Entra com a conta Google. Sempre como paciente.
  /// Lança `RepositoryException` se não der certo (a tela mostra o erro).
  Future<void> entrarComGoogle() async {
    final google = _loginGoogle;
    if (google == null) {
      throw const RepositoryException(
        'O login com Google não está disponível nesta versão do app.',
      );
    }
    final usuario = await google.entrar();
    if (usuario.tipoUsuario.isPrestador) {
      // Regra: prestadores entram com e-mail e senha.
      await google.sair();
      throw const RepositoryException('Prestadores entram com e-mail e senha.');
    }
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

  /// Editar perfil: grava o novo nome e telefone e atualiza a sessão
  /// guardada, para o app reabrir com os dados certos.
  /// Lança `RepositoryException` se não der certo (a tela mostra o erro).
  Future<void> atualizarPerfil({
    required String nome,
    required String telefone,
  }) async {
    final atual = _usuarioObrigatorio();
    _usuario = await _auth.atualizarPerfil(
      idUsuario: atual.id,
      nome: nome,
      telefone: telefone,
    );
    await _gravar();
    notifyListeners();
  }

  /// Troca a senha de quem está logado.
  /// Lança `RepositoryException` se a senha atual estiver errada.
  Future<void> alterarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    final atual = _usuarioObrigatorio();
    await _auth.alterarSenha(
      idUsuario: atual.id,
      senhaAtual: senhaAtual,
      novaSenha: novaSenha,
    );
  }

  Usuario _usuarioObrigatorio() {
    final atual = _usuario;
    if (atual == null) {
      throw const RepositoryException('Sessão encerrada. Entre novamente.');
    }
    return atual;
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
    _biometriaAtiva = salva.biometria;
    if (_biometriaAtiva && _biometria != null) {
      // Só entra depois da digital (tela de desbloqueio).
      _pendente = salva.usuario;
      notifyListeners();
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

  /// O aparelho tem digital/rosto cadastrado?
  Future<bool> biometriaDisponivel() async =>
      await _biometria?.disponivel() ?? false;

  /// Liga ou desliga o acesso com a digital. Para ligar, pede a digital
  /// uma vez. Devolve `false` se não foi possível.
  Future<bool> definirBiometria(bool ativar) async {
    if (!logado) return false;
    if (ativar) {
      final biometria = _biometria;
      if (biometria == null || !await biometria.disponivel()) return false;
      final ok = await biometria.autenticar(
        'Confirme sua digital para ativar o acesso rápido ao Vitta',
      );
      if (!ok) return false;
    }
    _biometriaAtiva = ativar;
    await _gravar();
    notifyListeners();
    return true;
  }

  /// Tela de desbloqueio: pede a digital e, se der certo, retoma a sessão.
  Future<bool> desbloquear() async {
    final pendente = _pendente;
    final biometria = _biometria;
    if (pendente == null || biometria == null) return false;
    final ok = await biometria.autenticar(
      'Use sua digital para entrar no Vitta',
    );
    if (!ok) return false;
    try {
      _pendente = null;
      await _iniciarSessao(pendente);
      await _gravar();
      return true;
    } on Exception {
      _limpar();
      await _apagarSalva();
      notifyListeners();
      return false;
    }
  }

  /// Na tela de desbloqueio, a pessoa preferiu entrar com e-mail e senha.
  Future<void> entrarComSenha() async {
    _pendente = null;
    _biometriaAtiva = false;
    await _apagarSalva();
    notifyListeners();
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
    // Sair (ou sair por inatividade) também encerra a sessão do Google.
    try {
      await _loginGoogle?.sair();
    } on Exception {
      // Não pode impedir a saída.
    }
    _limpar();
    await _apagarSalva();
    notifyListeners();
  }

  void _limpar() {
    _pendente = null;
    _biometriaAtiva = false;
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
          'biometria': _biometriaAtiva,
          // Quando a API existir: 'token': tokenDeAcesso,
        }),
      );
    } on Exception {
      // Falhar ao guardar a sessão não pode impedir o uso do app.
    }
  }

  Future<({Usuario usuario, DateTime ultimoUso, bool biometria})?>
  _lerSalva() async {
    try {
      final texto = await _armazenamento.ler();
      if (texto == null) return null;
      final json = jsonDecode(texto) as Map<String, dynamic>;
      return (
        usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
        ultimoUso: DateTime.parse(json['ultimo_uso'] as String),
        biometria: json['biometria'] as bool? ?? false,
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
