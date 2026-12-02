import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/agendamento.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/horario_disponivel.dart';
import 'package:locus_mobile/models/servico_horario.dart';
import 'package:locus_mobile/models/visoes/agendamento_detalhado.dart';
import 'package:locus_mobile/providers/agendamentos_paciente_provider.dart';
import 'package:locus_mobile/repositories/agendamento_repository.dart';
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

  /// Quantas vezes o app pediu para cancelar cada agendamento.
  final cancelamentos = <int, int>{};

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
  Future<void> cancelar(int idAgendamento) {
    if (online) {
      cancelamentos[idAgendamento] = (cancelamentos[idAgendamento] ?? 0) + 1;
    }
    return _atual.cancelar(idAgendamento);
  }

  @override
  Future<void> marcarRealizado(int idAgendamento) =>
      _atual.marcarRealizado(idAgendamento);

  @override
  Future<void> marcarFalta(int idAgendamento) =>
      _atual.marcarFalta(idAgendamento);
}

void main() {
  // Os dados de exemplo usam datas em português, como o app (main.dart).
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
  });

  late MockDatabase banco;
  late MockAgendamentoRepository mock;
  late int idMaria;
  late _OrigemAlternavel origem;
  late CacheAgendamentoRepository repositorio;

  setUp(() {
    banco = criarDadosDeExemplo();
    idMaria = banco.usuarios
        .firstWhere((u) => u.email == 'maria@exemplo.com')
        .id;
    mock = MockAgendamentoRepository(banco);
    origem = _OrigemAlternavel(mock);
    repositorio = CacheAgendamentoRepository(origem, ArmazenamentoEmMemoria());
  });

  /// Carrega com conexão (salva a cópia) e devolve a lista.
  Future<List<AgendamentoDetalhado>> carregarOnline() =>
      repositorio.listarDoPaciente(idMaria);

  /// Muda o próximo atendimento da Maria para daqui a 3 horas, dentro da
  /// janela de confirmação (48h), e devolve o id dele.
  ///
  /// Sem isso o teste dependeria do dia da semana: de sexta à noite até
  /// domingo, o próximo horário cai na segunda, a mais de 48h.
  int proximoAtendimentoDaquiA3Horas() {
    final agora = DateTime.now();
    final proximo = banco.agendamentos
        .where(
          (a) =>
              a.idUsuario == idMaria && a.status == StatusAgendamento.agendado,
        )
        .map(banco.montarAgendamento)
        .where((d) => d.inicio.isAfter(agora))
        .reduce((a, b) => a.inicio.isBefore(b.inicio) ? a : b);

    // Horário novo só para este atendimento (os outros serviços que
    // usam o horário antigo não mudam).
    final inicio = agora.add(const Duration(hours: 3));
    String hora(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
    final novoHorario = HorarioDisponivel(
      id: banco.novoId(),
      data: DateTime(inicio.year, inicio.month, inicio.day),
      horaInicio: hora(inicio),
      horaFim: hora(inicio.add(const Duration(hours: 1))),
    );
    banco.horarios.add(novoHorario);

    final antigo = banco.servicoHorario(proximo.agendamento.idServicoHorario);
    banco.atualizarServicoHorario(
      ServicoHorario(
        id: antigo.id,
        idInstituicaoServico: antigo.idInstituicaoServico,
        idHorario: novoHorario.id,
        idProfissional: antigo.idProfissional,
        status: antigo.status,
      ),
    );
    return proximo.id;
  }

  test('cancelar sem conexão vai para a fila e a cópia já mostra', () async {
    final alvo = (await carregarOnline()).firstWhere((a) => a.podeCancelar);
    origem.online = false;

    await repositorio.cancelar(alvo.id);
    expect(repositorio.ultimaAcaoFoiParaFila, isTrue);
    expect(repositorio.operacoesPendentes, 1);

    final copia = await repositorio.listarDoPaciente(idMaria);
    expect(
      copia.firstWhere((a) => a.id == alvo.id).status,
      StatusAgendamento.cancelado,
    );
  });

  test('ao voltar a conexão, a fila é enviada ao servidor', () async {
    final alvo = (await carregarOnline()).firstWhere((a) => a.podeCancelar);
    origem.online = false;
    await repositorio.cancelar(alvo.id);

    origem.online = true;
    final atual = await repositorio.listarDoPaciente(idMaria);
    expect(repositorio.operacoesPendentes, 0);
    expect(repositorio.retirarFalhasSincronizacao(), isEmpty);
    expect(
      atual.firstWhere((a) => a.id == alvo.id).status,
      StatusAgendamento.cancelado,
    );
  });

  test('confirmar presença sem conexão também vai para a fila', () async {
    final idAlvo = proximoAtendimentoDaquiA3Horas();
    final alvo = (await carregarOnline()).firstWhere((a) => a.id == idAlvo);
    expect(alvo.podeConfirmarPresenca, isTrue);
    origem.online = false;
    await repositorio.confirmarPresenca(alvo.id);
    expect(repositorio.operacoesPendentes, 1);

    origem.online = true;
    final atual = await repositorio.listarDoPaciente(idMaria);
    expect(
      atual.firstWhere((a) => a.id == alvo.id).status,
      StatusAgendamento.confirmado,
    );
  });

  test('regras são conferidas antes de aceitar a ação na fila', () async {
    final alvo = (await carregarOnline()).firstWhere(
      (a) => !a.podeConfirmarPresenca,
    );
    origem.online = false;
    await expectLater(
      repositorio.confirmarPresenca(alvo.id),
      throwsA(isA<RepositoryException>()),
    );
    expect(repositorio.operacoesPendentes, 0);
  });

  test('com conexão, erro de regra não vai para a fila', () async {
    final alvo = (await carregarOnline()).firstWhere(
      (a) => !a.podeConfirmarPresenca,
    );
    await expectLater(
      repositorio.confirmarPresenca(alvo.id),
      throwsA(isA<RepositoryException>()),
    );
    expect(repositorio.ultimaAcaoFoiParaFila, isFalse);
    expect(repositorio.operacoesPendentes, 0);
  });

  test('ação recusada pelo servidor ao sincronizar vira aviso', () async {
    final alvo = (await carregarOnline()).firstWhere((a) => a.podeCancelar);
    origem.online = false;
    await repositorio.cancelar(alvo.id);

    // Enquanto o celular estava sem conexão, o agendamento foi cancelado
    // por outro caminho: o servidor vai recusar o cancelamento da fila.
    await mock.cancelar(alvo.id);

    origem.online = true;
    await repositorio.listarDoPaciente(idMaria);
    final falhas = repositorio.retirarFalhasSincronizacao();
    expect(falhas, hasLength(1));
    expect(falhas.first, contains(alvo.servico.nome));
    expect(repositorio.operacoesPendentes, 0);
  });

  test('duas telas sincronizando ao mesmo tempo enviam a ação uma vez só', () async {
    final alvo = (await carregarOnline()).firstWhere((a) => a.podeCancelar);
    origem.online = false;
    await repositorio.cancelar(alvo.id);

    // A conexão volta e duas telas buscam os agendamentos juntas.
    origem.online = true;
    await Future.wait([
      repositorio.listarDoPaciente(idMaria),
      repositorio.listarDoPaciente(idMaria),
    ]);

    expect(origem.cancelamentos[alvo.id], 1);
    expect(repositorio.retirarFalhasSincronizacao(), isEmpty);
    expect(repositorio.operacoesPendentes, 0);
  });

  test('tela informa ações na fila e pendências', () async {
    final provider = AgendamentosPacienteProvider(
      repositorio,
      MockListaEsperaRepository(criarDadosDeExemplo()),
      idMaria,
    );
    await provider.carregar();
    final alvo = provider.proximos.firstWhere((a) => a.podeCancelar);

    origem.online = false;
    await provider.cancelar(alvo.id);
    expect(provider.ultimaAcaoNaFila, isTrue);
    expect(provider.pendentes, 1);

    origem.online = true;
    await provider.carregar();
    expect(provider.pendentes, 0);
  });
}
