import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/visoes/agendamento_detalhado.dart';
import 'package:locus_mobile/providers/agenda_prestador_provider.dart';
import 'package:locus_mobile/repositories/agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';

// Testes da Parte 4: o "cérebro" da aba Agenda do prestador.
// Rode só este arquivo com: flutter test test/agenda_prestador_test.dart

const psicoIndividual = 11; // serviço da Carla

/// Repositório em que o TESTE decide quando cada dia "chega da internet".
/// Serve para simular respostas que chegam fora de ordem.
class _AgendaControlada implements AgendamentoRepository {
  final pedidos = <DateTime, Completer<List<AgendamentoDetalhado>>>{};

  @override
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(
    int idInstituicaoServico,
    DateTime dia,
  ) {
    final pedido = Completer<List<AgendamentoDetalhado>>();
    pedidos[dia] = pedido;
    return pedido.future;
  }

  // Os outros métodos não são usados nestes testes.
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

DateTime _hoje() {
  final agora = DateTime.now();
  return DateTime(agora.year, agora.month, agora.day);
}

DateTime _diaDe(DateTime d) => DateTime(d.year, d.month, d.day);

void main() {
  late MockDatabase db;
  late MockAgendamentoRepository agendamentos;
  late AgendaPrestadorProvider agenda;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    MockDatabase.atraso = Duration.zero; // testes sem espera
  });

  setUp(() {
    db = criarDadosDeExemplo();
    agendamentos = MockAgendamentoRepository(db);
    agenda = AgendaPrestadorProvider(agendamentos, psicoIndividual);
  });

  tearDown(() {
    MockDatabase.simularFalhaDeRede = false;
    agenda.dispose();
  });

  /// Atendimentos ativos da Psicoterapia individual que já começaram
  /// (o prestador pode marcar realizado ou falta).
  AgendamentoDetalhado atendimentoParaRegistrar() => db.agendamentos
      .map(db.montarAgendamento)
      .firstWhere(
        (a) =>
            a.oferta.id == psicoIndividual &&
            a.status.isAtivo &&
            a.inicio.isBefore(DateTime.now()),
      );

  group('AgendaPrestadorProvider (com o mock)', () {
    test('começa no dia de hoje, sem hora', () {
      expect(agenda.dia, _hoje());
    });

    test('carregar traz só atendimentos do serviço e do dia', () async {
      final alvo = atendimentoParaRegistrar();

      await agenda.selecionarDia(_diaDe(alvo.inicio));

      expect(agenda.erro, isNull);
      expect(agenda.carregando, isFalse);
      expect(agenda.atendimentos.map((a) => a.id), contains(alvo.id));
      for (final a in agenda.atendimentos) {
        expect(a.oferta.id, psicoIndividual);
        expect(_diaDe(a.inicio), _diaDe(alvo.inicio));
      }
    });

    test('irParaHoje volta para o dia de hoje', () async {
      await agenda.selecionarDia(_hoje().add(const Duration(days: 3)));

      await agenda.irParaHoje();

      expect(agenda.dia, _hoje());
    });

    test('marcar falta atualiza a lista do dia', () async {
      final alvo = atendimentoParaRegistrar();
      await agenda.selecionarDia(_diaDe(alvo.inicio));

      await agenda.marcarFalta(alvo.id);

      final naLista = agenda.atendimentos.firstWhere((a) => a.id == alvo.id);
      expect(naLista.status, StatusAgendamento.falta);
    });

    test('marcar realizado atualiza a lista do dia', () async {
      final alvo = atendimentoParaRegistrar();
      await agenda.selecionarDia(_diaDe(alvo.inicio));

      await agenda.marcarRealizado(alvo.id);

      final naLista = agenda.atendimentos.firstWhere((a) => a.id == alvo.id);
      expect(naLista.status, StatusAgendamento.realizado);
    });

    test('falha de rede vira mensagem de erro para a tela', () async {
      MockDatabase.simularFalhaDeRede = true;

      await agenda.carregar();

      expect(agenda.erro, isNotNull);
      expect(agenda.carregando, isFalse);
    });
  });

  // O prestador pode tocar em vários dias seguidos na faixa de datas.
  // As respostas podem chegar fora de ordem: a tela tem que mostrar
  // sempre o ÚLTIMO dia escolhido.
  group('AgendaPrestadorProvider (respostas fora de ordem)', () {
    late _AgendaControlada controlada;
    final segunda = DateTime(2026, 11, 23);
    final terca = DateTime(2026, 11, 24);

    setUp(() {
      controlada = _AgendaControlada();
      agenda.dispose(); // descarta a agenda do mock, criada no setUp de fora
      agenda = AgendaPrestadorProvider(controlada, psicoIndividual);
    });

    test('resposta atrasada de um dia antigo é ignorada', () async {
      final atendimentosDeTerca = [db.montarAgendamento(db.agendamentos.first)];
      final atendimentosDeSegunda = [
        db.montarAgendamento(db.agendamentos[1]),
        db.montarAgendamento(db.agendamentos[2]),
      ];

      final pedidoSegunda = agenda.selecionarDia(segunda);
      final pedidoTerca = agenda.selecionarDia(terca);

      // A terça chega primeiro; a segunda chega depois, atrasada.
      controlada.pedidos[terca]!.complete(atendimentosDeTerca);
      await pedidoTerca;
      controlada.pedidos[segunda]!.complete(atendimentosDeSegunda);
      await pedidoSegunda;

      expect(agenda.dia, terca);
      expect(agenda.atendimentos, atendimentosDeTerca);
      expect(agenda.carregando, isFalse);
    });

    test('erro atrasado de um dia antigo não aparece na tela', () async {
      final pedidoSegunda = agenda.selecionarDia(segunda);
      final pedidoTerca = agenda.selecionarDia(terca);

      // A terça carrega certinho; depois a segunda falha, atrasada.
      controlada.pedidos[terca]!.complete([]);
      await pedidoTerca;
      controlada.pedidos[segunda]!.completeError(
        const RepositoryException('Sem conexão.'),
      );
      await pedidoSegunda;

      expect(agenda.dia, terca);
      expect(agenda.erro, isNull);
    });
  });
}
