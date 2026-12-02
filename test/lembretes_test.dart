import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/visoes/agendamento_detalhado.dart';
import 'package:locus_mobile/providers/agendamentos_paciente_provider.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/services/lembretes.dart';
import 'package:locus_mobile/utils/lembretes_agendamento.dart';
import 'package:locus_mobile/utils/regras_negocio.dart';

/// Lembretes falsos: só registram o que o app pediu.
class _LembretesFalsos implements Lembretes {
  List<LembreteAgendado>? ultimos;
  bool cancelou = false;

  @override
  Future<void> reagendar(List<LembreteAgendado> lembretes) async {
    ultimos = lembretes;
  }

  @override
  Future<void> cancelarTodos() async {
    cancelou = true;
  }
}

AgendamentoDetalhado _comStatus(AgendamentoDetalhado a, StatusAgendamento s) =>
    AgendamentoDetalhado(
      agendamento: a.agendamento.copyWith(status: s),
      horario: a.horario,
      servico: a.servico,
      oferta: a.oferta,
      profissional: a.profissional,
      paciente: a.paciente,
    );

void main() {
  // Os dados de exemplo usam datas em português, como o app (main.dart).
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
  });

  late AgendamentoDetalhado exemplo;
  late MockAgendamentoRepository mock;
  late MockListaEsperaRepository filas;
  late int idMaria;

  setUp(() async {
    final banco = criarDadosDeExemplo();
    idMaria = banco.usuarios
        .firstWhere((u) => u.email == 'maria@exemplo.com')
        .id;
    mock = MockAgendamentoRepository(banco);
    filas = MockListaEsperaRepository(banco);
    exemplo = (await mock.listarDoPaciente(idMaria)).first;
  });

  test('3 dias antes: confirmação, véspera, 1 hora e 15 minutos antes', () {
    final a = _comStatus(exemplo, StatusAgendamento.agendado);
    final agora = a.inicio.subtract(const Duration(days: 3));
    final lembretes = calcularLembretes([a], agora);
    expect(lembretes.map((l) => l.quando), [
      a.inicio.subtract(const Duration(hours: 48)),
      a.inicio.subtract(const Duration(hours: 26)),
      a.inicio.subtract(const Duration(hours: 1)),
      a.inicio.subtract(const Duration(minutes: 15)),
    ]);
  });

  test('o lembrete da véspera chega com tempo de cancelar', () {
    final a = _comStatus(exemplo, StatusAgendamento.confirmado);
    final agora = a.inicio.subtract(const Duration(days: 3));
    final vespera = calcularLembretes([
      a,
    ], agora).firstWhere((l) => l.id % 10 == 2);
    // Mesmo que o Android atrase a notificação em 1 hora, ainda dá para cancelar.
    expect(
      RegrasNegocio.podeCancelar(
        a.status,
        a.inicio,
        vespera.quando.add(const Duration(hours: 1)),
      ),
      isTrue,
    );
    expect(vespera.texto, contains('cancele pelo app até as'));
  });

  test('40 minutos antes: só o último aviso (15 minutos antes)', () {
    final a = _comStatus(exemplo, StatusAgendamento.confirmado);
    final agora = a.inicio.subtract(const Duration(minutes: 40));
    final lembretes = calcularLembretes([a], agora);
    expect(lembretes, hasLength(1));
    expect(
      lembretes.single.quando,
      a.inicio.subtract(const Duration(minutes: 15)),
    );
    expect(lembretes.single.texto, contains('15 minutos'));
  });

  test('com a confirmação já aberta: véspera e os do dia', () {
    final a = _comStatus(exemplo, StatusAgendamento.agendado);
    final agora = a.inicio.subtract(const Duration(hours: 30));
    final lembretes = calcularLembretes([a], agora);
    expect(lembretes, hasLength(3));
    expect(
      lembretes.first.quando,
      a.inicio.subtract(const Duration(hours: 26)),
    );
  });

  test('presença já confirmada: sem o da confirmação', () {
    final a = _comStatus(exemplo, StatusAgendamento.confirmado);
    final agora = a.inicio.subtract(const Duration(days: 3));
    expect(calcularLembretes([a], agora), hasLength(3));
  });

  test('cancelado ou já passado: nenhum lembrete', () {
    final cancelado = _comStatus(exemplo, StatusAgendamento.cancelado);
    final antes = exemplo.inicio.subtract(const Duration(days: 3));
    expect(calcularLembretes([cancelado], antes), isEmpty);

    final depois = exemplo.inicio.add(const Duration(hours: 1));
    expect(calcularLembretes([exemplo], depois), isEmpty);
  });

  test('notificação não mostra o nome do serviço (privacidade)', () {
    final a = _comStatus(exemplo, StatusAgendamento.agendado);
    final agora = a.inicio.subtract(const Duration(days: 3));
    for (final l in calcularLembretes([a], agora)) {
      expect(l.titulo, tituloLembrete);
      expect(l.titulo, isNot(contains(a.servico.nome)));
      expect(l.texto, isNot(contains(a.servico.nome)));
    }
  });

  test('cada lembrete tem um id diferente', () {
    final a = _comStatus(exemplo, StatusAgendamento.agendado);
    final agora = a.inicio.subtract(const Duration(days: 3));
    final ids = calcularLembretes([a], agora).map((l) => l.id).toSet();
    expect(ids, hasLength(4));
  });

  test('ao carregar a agenda, o app reagenda; ao sair, cancela', () async {
    final lembretes = _LembretesFalsos();
    final provider = AgendamentosPacienteProvider(
      mock,
      filas,
      idMaria,
      lembretes: lembretes,
    );
    await provider.carregar();
    await Future<void>.delayed(Duration.zero);
    expect(lembretes.ultimos, isNotNull);

    provider.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(lembretes.cancelou, isTrue);
  });

  test('sair no meio da busca: os lembretes de quem saiu não voltam', () async {
    final atrasoAntes = MockDatabase.atraso;
    MockDatabase.atraso = const Duration(milliseconds: 100);
    addTearDown(() => MockDatabase.atraso = atrasoAntes);
    final lembretes = _LembretesFalsos();
    final provider = AgendamentosPacienteProvider(
      mock,
      filas,
      idMaria,
      lembretes: lembretes,
    );
    final busca = provider.carregar();
    // A sessão sai (inatividade) antes de a busca terminar.
    provider.dispose();
    await busca;
    await Future<void>.delayed(Duration.zero);

    expect(lembretes.cancelou, isTrue);
    expect(lembretes.ultimos, isNull);
  });
}
