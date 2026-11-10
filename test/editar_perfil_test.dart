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

const _maria = Usuario(
  id: 1,
  nome: 'Maria Silva',
  email: 'maria@exemplo.com',
  telefone: '81999990000',
  tipoUsuario: TipoUsuario.comunidadeExterna,
);

/// "Servidor" falso: guarda o usuário e a senha em memória.
class _AuthFalso implements AuthRepository {
  Usuario usuario = _maria;
  String senha = 'Senha123';

  @override
  Future<Usuario> login({required String email, required String senha}) async {
    if (senha != this.senha) {
      throw const RepositoryException('E-mail ou senha incorretos.');
    }
    return usuario;
  }

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required TipoUsuario tipoUsuario,
  }) async => usuario;

  @override
  Future<Usuario> atualizarPerfil({
    required int idUsuario,
    required String nome,
    required String telefone,
  }) async {
    usuario = usuario.copyWith(nome: nome.trim(), telefone: telefone.trim());
    return usuario;
  }

  @override
  Future<void> alterarSenha({
    required int idUsuario,
    required String senhaAtual,
    required String novaSenha,
  }) async {
    if (senhaAtual != senha) {
      throw const RepositoryException('A senha atual está incorreta.');
    }
    senha = novaSenha;
  }

  @override
  Future<void> logout() async {}
}

/// Paciente não usa o repositório de serviços nestes testes.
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
  late _AuthFalso auth;
  late ArmazenamentoSessaoEmMemoria armazenamento;

  SessaoProvider novaSessao() => SessaoProvider(
    authRepository: auth,
    servicoRepository: _ServicosNaoUsados(),
    armazenamento: armazenamento,
  );

  Future<SessaoProvider> logada() async {
    final sessao = novaSessao();
    await sessao.entrar(email: 'maria@exemplo.com', senha: auth.senha);
    return sessao;
  }

  setUp(() {
    auth = _AuthFalso();
    armazenamento = ArmazenamentoSessaoEmMemoria();
  });

  test('copyWith muda só nome e telefone', () {
    final outra = _maria.copyWith(nome: 'Maria Souza', telefone: '81988887777');
    expect(outra.nome, 'Maria Souza');
    expect(outra.telefone, '81988887777');
    expect(outra.id, _maria.id);
    expect(outra.email, _maria.email);
    expect(outra.tipoUsuario, _maria.tipoUsuario);
  });

  test('atualizar perfil muda o usuário da sessão e avisa as telas', () async {
    final sessao = await logada();
    var avisou = false;
    sessao.addListener(() => avisou = true);

    await sessao.atualizarPerfil(nome: 'Maria Souza', telefone: '81988887777');

    expect(sessao.usuario!.nome, 'Maria Souza');
    expect(sessao.usuario!.primeiroNome, 'Maria');
    expect(sessao.usuario!.telefone, '81988887777');
    expect(avisou, isTrue);
  });

  test('dados novos ficam na sessão guardada ao reabrir o app', () async {
    final sessao = await logada();
    await sessao.atualizarPerfil(nome: 'Ana Maria', telefone: '81988887777');

    final reaberta = novaSessao();
    await reaberta.restaurar();
    expect(reaberta.usuario!.nome, 'Ana Maria');
    expect(reaberta.usuario!.primeiroNome, 'Ana');
  });

  test('alterar senha com a senha atual certa', () async {
    final sessao = await logada();
    await sessao.alterarSenha(senhaAtual: 'Senha123', novaSenha: 'NovaSenha9');
    expect(auth.senha, 'NovaSenha9');
  });

  test('senha atual errada não altera a senha', () async {
    final sessao = await logada();
    await expectLater(
      sessao.alterarSenha(senhaAtual: 'errada', novaSenha: 'NovaSenha9'),
      throwsA(isA<RepositoryException>()),
    );
    expect(auth.senha, 'Senha123');
  });

  test('sem login, editar perfil dá erro', () async {
    final sessao = novaSessao();
    await expectLater(
      sessao.atualizarPerfil(nome: 'Maria Souza', telefone: '81988887777'),
      throwsA(isA<RepositoryException>()),
    );
  });
}
