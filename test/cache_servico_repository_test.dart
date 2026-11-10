import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/instituicao.dart';
import 'package:locus_mobile/models/instituicao_servico.dart';
import 'package:locus_mobile/models/profissional.dart';
import 'package:locus_mobile/models/servico.dart';
import 'package:locus_mobile/models/visoes/horario_vaga.dart';
import 'package:locus_mobile/models/visoes/servico_oferta.dart';
import 'package:locus_mobile/repositories/cache/armazenamento_local.dart';
import 'package:locus_mobile/repositories/cache/cache_servico_repository.dart';
import 'package:locus_mobile/repositories/cache/sem_conexao_servico_repository.dart';
import 'package:locus_mobile/repositories/cache/servico_oferta_codec.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/repositories/servico_repository.dart';

/// Origem falsa: devolve a lista ou falha, conforme `online`.
class _OrigemFalsa implements ServicoRepository {
  _OrigemFalsa(this.servicos);

  final List<ServicoOferta> servicos;
  bool online = true;

  void _checar() {
    if (!online) throw const RepositoryException('Sem conexão.');
  }

  @override
  Future<List<ServicoOferta>> listarServicos() async {
    _checar();
    return servicos;
  }

  @override
  Future<ServicoOferta> buscarServico(int idInstituicaoServico) async {
    _checar();
    return servicos.firstWhere((s) => s.id == idInstituicaoServico);
  }

  @override
  Future<Instituicao> buscarInstituicao() => throw UnimplementedError();

  @override
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico) =>
      throw UnimplementedError();

  @override
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario) =>
      throw UnimplementedError();

  @override
  Future<void> abrirHorario(int idServicoHorario) => throw UnimplementedError();

  @override
  Future<void> fecharHorario(int idServicoHorario) => throw UnimplementedError();
}

ServicoOferta _exemplo() => const ServicoOferta(
  servico: Servico(
    id: 1,
    nome: 'Psicoterapia infantil',
    categoria: Categoria.psicologia,
    descricao: 'Crianças de 4 a 12 anos',
    orientacoes: 'Traga um documento da criança.',
  ),
  oferta: InstituicaoServico(
    id: 10,
    idInstituicao: 1,
    idServico: 1,
    tipoCusto: TipoCusto.gratuito,
    valor: null,
    publicoAtendido: 'Crianças',
    formaContato: 'Recepção',
    vagasSemestre: 8,
  ),
  profissionais: [
    Profissional(
      id: 5,
      idInstituicaoServico: 10,
      idUsuario: null,
      nome: 'Juliana Costa',
      tipoVinculo: TipoVinculo.estudante,
      registroProfissional: 'Matrícula 202211087',
    ),
  ],
  vagasOcupadas: 3,
  pessoasNaFila: 0,
);

void main() {
  test('codec preserva todos os campos do serviço', () {
    final original = _exemplo();
    final copia = servicoOfertaDeJson(servicoOfertaParaJson(original));
    expect(copia.id, original.id);
    expect(copia.servico.nome, 'Psicoterapia infantil');
    expect(copia.servico.categoria, Categoria.psicologia);
    expect(copia.oferta.tipoCusto, TipoCusto.gratuito);
    expect(copia.oferta.valor, isNull);
    expect(copia.profissionais.single.nome, 'Juliana Costa');
    expect(copia.profissionais.single.tipoVinculo, TipoVinculo.estudante);
    expect(copia.vagasOcupadas, 3);
    expect(copia.pessoasNaFila, 0);
  });

  group('CacheServicoRepository', () {
    late _OrigemFalsa origem;
    late CacheServicoRepository repo;

    setUp(() {
      origem = _OrigemFalsa([_exemplo()]);
      repo = CacheServicoRepository(origem, ArmazenamentoEmMemoria());
    });

    test('com conexão, devolve os dados atuais', () async {
      final lista = await repo.listarServicos();
      expect(lista.single.servico.nome, 'Psicoterapia infantil');
      expect(repo.copiaLocalDesde, isNull);
    });

    test('sem conexão, devolve a cópia salva e informa a data', () async {
      await repo.listarServicos(); // salva a cópia
      origem.online = false;
      final lista = await repo.listarServicos();
      expect(lista.single.servico.nome, 'Psicoterapia infantil');
      expect(repo.copiaLocalDesde, isNotNull);
    });

    test('sem conexão e sem cópia, repassa o erro', () async {
      origem.online = false;
      expect(repo.listarServicos(), throwsA(isA<RepositoryException>()));
    });

    test('ao voltar a conexão, deixa de usar a cópia', () async {
      await repo.listarServicos();
      origem.online = false;
      await repo.listarServicos();
      origem.online = true;
      await repo.listarServicos();
      expect(repo.copiaLocalDesde, isNull);
    });

    test('ficha do serviço também abre sem conexão', () async {
      await repo.listarServicos();
      origem.online = false;
      final s = await repo.buscarServico(10);
      expect(s.servico.nome, 'Psicoterapia infantil');
    });

    test('cópia corrompida é ignorada', () async {
      final armazenamento = ArmazenamentoEmMemoria();
      await armazenamento.gravar(CacheServicoRepository.chave, '{quebrado');
      origem.online = false;
      final r = CacheServicoRepository(origem, armazenamento);
      expect(r.listarServicos(), throwsA(isA<RepositoryException>()));
    });
  });

  test('simulação sem conexão sempre falha', () {
    const r = SemConexaoServicoRepository();
    expect(r.listarServicos(), throwsA(isA<RepositoryException>()));
  });
}
