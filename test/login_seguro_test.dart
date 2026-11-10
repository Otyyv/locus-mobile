import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/instituicao.dart';
import 'package:locus_mobile/models/profissional.dart';
import 'package:locus_mobile/models/usuario.dart';
import 'package:locus_mobile/models/visoes/horario_vaga.dart';
import 'package:locus_mobile/models/visoes/servico_oferta.dart';
import 'package:locus_mobile/providers/sessao_provider.dart';
import 'package:locus_mobile/repositories/auth_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/repositories/servico_repository.dart';
import 'package:locus_mobile/repositories/sessao/armazenamento_sessao.dart';
import 'package:locus_mobile/utils/validadores.dart';

final _maria = Usuario(
  id: 1,
  nome: 'Maria Silva',
  email: 'maria@exemplo.com',
  telefone: '81999990000',
  tipoUsuario: TipoUsuario.comunidadeExterna,
);

class _AuthFalso implements AuthRepository {
  @override
  Future<Usuario> login({required String email, required String senha}) async {
    if (senha != 'Senha123') {
      throw const RepositoryException('E-mail ou senha incorretos.');
    }
    return _maria;
  }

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

/// Paciente não usa o repositório de serviços no login.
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

void main() {
  group('Senha forte', () {
    test('vazia é obrigatória', () {
      expect(Validadores.senha(''), isNotNull);
    });

    test('curta pede 8 caracteres', () {
      expect(Validadores.senha('Ab1'), contains('pelo menos 8 caracteres'));
    });

    test('lista tudo o que falta', () {
      final msg = Validadores.senha('abcdefgh');
      expect(msg, contains('uma letra maiúscula'));
      expect(msg, contains('um número'));
      expect(msg, isNot(contains('minúscula')));
    });

    test('a senha antiga de 6 números não serve mais', () {
      expect(Validadores.senha('123456'), isNotNull);
    });

    test('senha forte é aceita', () {
      expect(Validadores.senha('Locus2026'), isNull);
    });
  });

  group('Sessão segura', () {
    late ArmazenamentoSessaoEmMemoria armazenamento;
    late DateTime agora;

    SessaoProvider novaSessao() => SessaoProvider(
      authRepository: _AuthFalso(),
      servicoRepository: _ServicosNaoUsados(),
      armazenamento: armazenamento,
      relogio: () => agora,
    );

    setUp(() {
      armazenamento = ArmazenamentoSessaoEmMemoria();
      agora = DateTime(2026, 11, 9, 10);
    });

    test('lembra quem entrou ao reabrir o app', () async {
      await novaSessao().entrar(email: 'maria@exemplo.com', senha: 'Senha123');
      final reaberta = novaSessao();
      await reaberta.restaurar();
      expect(reaberta.logado, isTrue);
      expect(reaberta.usuario!.email, 'maria@exemplo.com');
    });

    test('ao sair, a sessão guardada é apagada', () async {
      final sessao = novaSessao();
      await sessao.entrar(email: 'maria@exemplo.com', senha: 'Senha123');
      await sessao.sair();
      expect(await armazenamento.ler(), isNull);
      final reaberta = novaSessao();
      await reaberta.restaurar();
      expect(reaberta.logado, isFalse);
    });

    test('sessão parada há muito tempo não é retomada', () async {
      await novaSessao().entrar(email: 'maria@exemplo.com', senha: 'Senha123');
      agora = agora.add(const Duration(minutes: 16));
      final reaberta = novaSessao();
      await reaberta.restaurar();
      expect(reaberta.logado, isFalse);
      expect(reaberta.saiuPorInatividade, isTrue);
    });

    test('sai sozinha depois do limite sem uso', () async {
      final sessao = novaSessao();
      await sessao.entrar(email: 'maria@exemplo.com', senha: 'Senha123');
      agora = agora.add(const Duration(minutes: 16));
      await sessao.verificarInatividade();
      expect(sessao.logado, isFalse);
      expect(sessao.saiuPorInatividade, isTrue);
    });

    test('usar o app adia a saída automática', () async {
      final sessao = novaSessao();
      await sessao.entrar(email: 'maria@exemplo.com', senha: 'Senha123');
      agora = agora.add(const Duration(minutes: 10));
      sessao.registrarAtividade();
      agora = agora.add(const Duration(minutes: 10));
      await sessao.verificarInatividade();
      expect(sessao.logado, isTrue);
    });

    test('sessão corrompida é ignorada', () async {
      await armazenamento.gravar('{quebrado');
      final sessao = novaSessao();
      await sessao.restaurar();
      expect(sessao.logado, isFalse);
    });

    test('senha errada não grava sessão', () async {
      final sessao = novaSessao();
      await expectLater(
        sessao.entrar(email: 'maria@exemplo.com', senha: 'errada'),
        throwsA(isA<RepositoryException>()),
      );
      expect(await armazenamento.ler(), isNull);
    });
  });
}
