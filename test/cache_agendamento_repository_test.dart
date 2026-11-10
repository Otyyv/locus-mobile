import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/agendamento.dart';
import 'package:locus_mobile/models/visoes/agendamento_detalhado.dart';
import 'package:locus_mobile/providers/agendamentos_paciente_provider.dart';
import 'package:locus_mobile/repositories/agendamento_repository.dart';
import 'package:locus_mobile/repositories/cache/agendamento_detalhado_codec.dart';
import 'package:locus_mobile/repositories/cache/armazenamento_local.dart';
import 'package:locus_mobile/repositories/cache/cache_agendamento_repository.dart';
import 'package:locus_mobile/repositories/cache/sem_conexao_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';

/// Origem que usa o mock do projeto, mas pode "perder a conexão".
class _OrigemAlternavel implements AgendamentoRepository {
  _OrigemAlternavel(this._mock);

  final AgendamentoRepository _mock;
  bool online = true;

  AgendamentoRepository get _atual =>
      online ? _mock : const SemConexaoAgendamentoRepository();

  @override
  Future<Agendamento> agendar({
    required int idUsuario,
    required int idServicoHorario,
    String? observacoes,
  }) => _atual.agendar(
    idUsuario: idUsuario,
    idServicoHorario: idServicoHorario,
    observacoes: observacoes,
  );

  @override
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario) =>
      _atual.listarDoPaciente(idUsuario);

  @override
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(
    int idInstituicaoServico,
    DateTime dia,
  ) => _atual.listarDoServicoNoDia(idInstituicaoServico, dia);

  @override
  Future<AgendamentoDetalhado> buscar(int idAgendamento) =>
      _atual.buscar(idAgendamento);

  @override
  Future<void> confirmarPresenca(int idAgendamento) =>
      _atual.confirmarPresenca(idAgendamento);

  @override
  Future<void> cancelar(int idAgendamento) => _atual.cancelar(idAgendamento);

  @override
  Future<void> marcarRealizado(int idAgendamento) =>
      _atual.marcarRealizado(idAgendamento);

  @override
  Future<void> marcarFalta(int idAgendamento) =>
      _atual.marcarFalta(idAgendamento);
}

void main() {
  // Os dados de exemplo usam datas em portugues, como o app (main.dart).
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
  });

  final salvoEm = DateTime(2026, 11, 10, 9, 30);

  late MockDatabase banco;
  late int idMaria;
  late _OrigemAlternavel origem;
  late ArmazenamentoEmMemoria armazenamento;
  late CacheAgendamentoRepository repositorio;

  setUp(() {
    banco = criarDadosDeExemplo();
    idMaria = banco.usuarios
        .firstWhere((u) => u.email == 'maria@exemplo.com')
        .id;
    origem = _OrigemAlternavel(MockAgendamentoRepository(banco));
    armazenamento = ArmazenamentoEmMemoria();
    repositorio = CacheAgendamentoRepository(
      origem,
      armazenamento,
      relogio: () => salvoEm,
    );
  });

  test('codec preserva os dados do agendamento', () async {
    final lista = await origem.listarDoPaciente(idMaria);
    expect(lista, isNotEmpty);
    for (final a in lista) {
      final volta = agendamentoDetalhadoDeJson(agendamentoDetalhadoParaJson(a));
      expect(volta.id, a.id);
      expect(volta.status, a.status);
      expect(volta.inicio, a.inicio);
      expect(volta.servico.nome, a.servico.nome);
      expect(volta.oferta.id, a.oferta.id);
      expect(volta.profissional?.nome, a.profissional?.nome);
      expect(volta.paciente.email, a.paciente.email);
      expect(volta.agendamento.observacoes, a.agendamento.observacoes);
    }
  });

  test('com conexão, devolve os dados atuais', () async {
    final lista = await repositorio.listarDoPaciente(idMaria);
    expect(lista, isNotEmpty);
    expect(repositorio.copiaLocalDesde, isNull);
  });

  test('sem conexão, devolve a cópia salva e informa a data', () async {
    final atuais = await repositorio.listarDoPaciente(idMaria);
    origem.online = false;
    final copia = await repositorio.listarDoPaciente(idMaria);
    expect(copia.map((a) => a.id), atuais.map((a) => a.id));
    expect(repositorio.copiaLocalDesde, salvoEm);
  });

  test('sem conexão e sem cópia, repassa o erro', () async {
    origem.online = false;
    await expectLater(
      repositorio.listarDoPaciente(idMaria),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('a cópia é de cada paciente', () async {
    await repositorio.listarDoPaciente(idMaria);
    origem.online = false;
    await expectLater(
      repositorio.listarDoPaciente(idMaria + 9999),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('ao voltar a conexão, deixa de usar a cópia', () async {
    await repositorio.listarDoPaciente(idMaria);
    origem.online = false;
    await repositorio.listarDoPaciente(idMaria);
    origem.online = true;
    await repositorio.listarDoPaciente(idMaria);
    expect(repositorio.copiaLocalDesde, isNull);
  });

  test('confirmar e cancelar exigem conexão', () async {
    final lista = await repositorio.listarDoPaciente(idMaria);
    origem.online = false;
    await expectLater(
      repositorio.cancelar(lista.first.id),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      repositorio.confirmarPresenca(lista.first.id),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('cópia corrompida é ignorada', () async {
    await armazenamento.gravar(
      CacheAgendamentoRepository.chave(idMaria),
      '{isto não é json',
    );
    origem.online = false;
    await expectLater(
      repositorio.listarDoPaciente(idMaria),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('tela recebe a cópia e a data quando não há conexão', () async {
    final provider = AgendamentosPacienteProvider(
      repositorio,
      MockListaEsperaRepository(banco),
      idMaria,
    );
    await provider.carregar();
    final total = provider.proximos.length + provider.anteriores.length;
    expect(provider.copiaLocalDesde, isNull);

    origem.online = false;
    await provider.carregar();
    expect(provider.proximos.length + provider.anteriores.length, total);
    expect(provider.copiaLocalDesde, salvoEm);
  });
}
