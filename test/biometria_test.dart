import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/instituicao.dart';
import 'package:locus_mobile/models/profissional.dart';
import 'package:locus_mobile/models/usuario.dart';
import 'package:locus_mobile/models/visoes/horario_vaga.dart';
import 'package:locus_mobile/models/visoes/servico_oferta.dart';
import 'package:locus_mobile/providers/sessao_provider.dart';
import 'package:locus_mobile/repositories/auth_repository.dart';
import 'package:locus_mobile/repositories/servico_repository.dart';
import 'package:locus_mobile/repositories/sessao/armazenamento_sessao.dart';
import 'package:locus_mobile/repositories/sessao/biometria.dart';

final _maria = Usuario(
  id: 1,
  nome: 'Maria Silva',
  email: 'maria@exemplo.com',
  telefone: '81999990000',
  tipoUsuario: TipoUsuario.comunidadeExterna,
);

class _AuthFalso implements AuthRepository {
  @override
  Future<Usuario> login({required String email, required String senha}) async =>
      _maria;

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required TipoUsuario tipoUsuario,
  }) async => _maria;

  @override
  Future<void> logout() async {}

  @override
  Future<Usuario> atualizarPerfil({
    required int idUsuario,
    required String nome,
    required String telefone,
  }) async => _maria;

  @override
  Future<void> alterarSenha({
    required int idUsuario,
    required String senhaAtual,
    required String novaSenha,
  }) async {}
}

class _ServicosNaoUsados implements ServicoRepository {
  @override
  Future<Instituicao> buscarInstituicao() => throw UnimplementedError();

  @override
  Future<List<ServicoOferta>> listarServicos() => throw UnimplementedError();

  @override
  Future<ServicoOferta> buscarServico(int idInstituicaoServico) =>
      throw UnimplementedError();

  @override
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico) =>
      throw UnimplementedError();

  @override
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario) =>
      throw UnimplementedError();

  @override
  Future<void> abrirHorario(int idServicoHorario) => throw UnimplementedError();

  @override
  Future<void> fecharHorario(int idServicoHorario) =>
      throw UnimplementedError();
}

/// Digital falsa: controla se o aparelho tem biometria e se ela "reconhece".
class _BiometriaFalsa implements Biometria {
  bool temNoAparelho = true;
  bool reconhece = true;

  @override
  Future<bool> disponivel() async => temNoAparelho;

  @override
  Future<bool> autenticar(String motivo) async => reconhece;
}

void main() {
  late ArmazenamentoSessaoEmMemoria armazenamento;
  late _BiometriaFalsa biometria;

  SessaoProvider novaSessao() => SessaoProvider(
    authRepository: _AuthFalso(),
    servicoRepository: _ServicosNaoUsados(),
    armazenamento: armazenamento,
    biometria: biometria,
  );

  Future<void> entrarEAtivar() async {
    final sessao = novaSessao();
    await sessao.entrar(email: 'maria@exemplo.com', senha: 'x');
    expect(await sessao.definirBiometria(true), isTrue);
  }

  setUp(() {
    armazenamento = ArmazenamentoSessaoEmMemoria();
    biometria = _BiometriaFalsa();
  });

  test('com a digital ativa, reabrir pede desbloqueio', () async {
    await entrarEAtivar();
    final reaberta = novaSessao();
    await reaberta.restaurar();
    expect(reaberta.aguardandoDesbloqueio, isTrue);
    expect(reaberta.logado, isFalse);
    expect(reaberta.usuarioPendente!.nome, 'Maria Silva');
  });

  test('digital reconhecida retoma a sessão', () async {
    await entrarEAtivar();
    final reaberta = novaSessao();
    await reaberta.restaurar();
    expect(await reaberta.desbloquear(), isTrue);
    expect(reaberta.logado, isTrue);
    expect(reaberta.aguardandoDesbloqueio, isFalse);
  });

  test('digital não reconhecida não entra', () async {
    await entrarEAtivar();
    biometria.reconhece = false;
    final reaberta = novaSessao();
    await reaberta.restaurar();
    expect(await reaberta.desbloquear(), isFalse);
    expect(reaberta.logado, isFalse);
    expect(reaberta.aguardandoDesbloqueio, isTrue);
  });

  test('entrar com senha descarta a sessão guardada', () async {
    await entrarEAtivar();
    final reaberta = novaSessao();
    await reaberta.restaurar();
    await reaberta.entrarComSenha();
    expect(reaberta.aguardandoDesbloqueio, isFalse);
    expect(await armazenamento.ler(), isNull);
  });

  test('sem biometria no aparelho, não ativa', () async {
    biometria.temNoAparelho = false;
    final sessao = novaSessao();
    await sessao.entrar(email: 'maria@exemplo.com', senha: 'x');
    expect(await sessao.definirBiometria(true), isFalse);
    expect(sessao.biometriaAtiva, isFalse);
  });

  test('com a digital desligada, reabrir entra direto', () async {
    final sessao = novaSessao();
    await sessao.entrar(email: 'maria@exemplo.com', senha: 'x');
    final reaberta = novaSessao();
    await reaberta.restaurar();
    expect(reaberta.logado, isTrue);
    expect(reaberta.aguardandoDesbloqueio, isFalse);
  });
}
