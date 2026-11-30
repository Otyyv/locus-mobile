import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/agendamento.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/usuario.dart';
import 'package:locus_mobile/providers/agendamentos_paciente_provider.dart';
import 'package:locus_mobile/repositories/chegada_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_chegada_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/repositories/supabase/supabase_chegada_repository.dart';
import 'package:locus_mobile/screens/paciente/agendamentos_screen.dart';
import 'package:locus_mobile/services/lembretes.dart';
import 'package:locus_mobile/services/monitor_alertas.dart';
import 'package:locus_mobile/utils/alertas_atendimento.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'ajudantes_teste.dart';

// Alertas com som e vibração: "Cheguei" do paciente (alerta para o
// prestador) e check-in confirmado (alerta para o paciente, com o tempo
// de espera). Rode com:
//   flutter test test/alertas_atendimento_test.dart

const maria = 1;

/// Alertas falsos: só registram o que o app pediu para tocar.
class _AlertasFalsos implements AlertaImediato {
  final tocados = <String>[];

  @override
  Future<void> pedirPermissao() async {}

  @override
  Future<void> alertar({
    required int id,
    required String titulo,
    required String texto,
  }) async {
    tocados.add('$titulo|$texto');
  }
}

void main() {
  late MockDatabase db;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
    GoogleFonts.config.allowRuntimeFetching = false; // sem internet nos testes
  });

  setUp(() {
    MockDatabase.atraso = Duration.zero;
    db = criarDadosDeExemplo();
  });

  /// Um atendimento ativo da Maria, movido para começar em `agora + diferenca`.
  Agendamento atendimentoDaMaria(Duration diferenca) {
    final alvo = db.agendamentos.firstWhere(
      (a) => a.idUsuario == maria && a.status.isAtivo,
    );
    moverAtendimento(db, alvo.id, agoraSemSegundos().add(diferenca));
    return db.agendamento(alvo.id);
  }

  /// Um prestador com login no app e o serviço em que atende.
  ({Usuario usuario, int idOferta}) umPrestador() {
    final p = db.profissionais.firstWhere((p) => p.idUsuario != null);
    return (
      usuario: db.usuarios.firstWhere((u) => u.id == p.idUsuario),
      idOferta: p.idInstituicaoServico,
    );
  }

  group('tempo de espera', () {
    final inicio = DateTime(2026, 12, 1, 14);

    test('minutos antes', () {
      expect(
        tempoDeEspera(inicio, DateTime(2026, 12, 1, 13, 48)),
        'Seu atendimento começa em 12 min (às 14:00).',
      );
    });

    test('mais de uma hora antes', () {
      expect(
        tempoDeEspera(inicio, DateTime(2026, 12, 1, 12, 50)),
        'Seu atendimento começa em 1h10 (às 14:00).',
      );
      expect(
        tempoDeEspera(inicio, DateTime(2026, 12, 1, 13)),
        'Seu atendimento começa em 1h (às 14:00).',
      );
    });

    test('dias antes (demonstração fora do horário)', () {
      expect(
        tempoDeEspera(inicio, DateTime(2026, 11, 29, 20)),
        'Seu atendimento é em 01/12, às 14:00.',
      );
    });

    test('na hora ou atrasado', () {
      expect(tempoDeEspera(inicio, inicio), contains('em instantes'));
      expect(
        tempoDeEspera(inicio, DateTime(2026, 12, 1, 14, 10)),
        contains('em instantes'),
      );
    });
  });

  group('quem recebe o alerta', () {
    test('paciente chegou: só o prestador do serviço', () {
      final a = db.montarAgendamento(
        atendimentoDaMaria(const Duration(minutes: 20)),
      );
      final p = umPrestador();
      final agora = DateTime.now();

      final doServico = alertaParaMudanca(
        atendimento: a,
        chegadaNova: true,
        checkinNovo: false,
        usuario: p.usuario,
        idOfertaPrestador: a.oferta.id,
        agora: agora,
      );
      expect(doServico, isNotNull);
      expect(doServico!.titulo, tituloChegadaPrestador);
      expect(doServico.texto, contains(a.paciente.primeiroNome));

      final deOutroServico = alertaParaMudanca(
        atendimento: a,
        chegadaNova: true,
        checkinNovo: false,
        usuario: p.usuario,
        idOfertaPrestador: a.oferta.id + 999,
        agora: agora,
      );
      expect(deOutroServico, isNull);

      // O próprio paciente não recebe o alerta da chegada.
      expect(
        alertaParaMudanca(
          atendimento: a,
          chegadaNova: true,
          checkinNovo: false,
          usuario: a.paciente,
          agora: agora,
        ),
        isNull,
      );
    });

    test('check-in confirmado: o paciente, com o tempo de espera', () {
      final a = db.montarAgendamento(
        atendimentoDaMaria(const Duration(minutes: 20)),
      );
      final alerta = alertaParaMudanca(
        atendimento: a,
        chegadaNova: false,
        checkinNovo: true,
        usuario: a.paciente,
        agora: a.inicio.subtract(const Duration(minutes: 20)),
      );
      expect(alerta, isNotNull);
      expect(alerta!.titulo, tituloCheckinConfirmado);
      expect(alerta.texto, contains('começa em 20 min'));
    });

    test('alerta não mostra o nome do serviço (privacidade)', () {
      final a = db.montarAgendamento(
        atendimentoDaMaria(const Duration(minutes: 20)),
      );
      for (final texto in [
        tituloChegadaPrestador,
        tituloCheckinConfirmado,
        textoChegadaPrestador(a),
        textoCheckinConfirmado(a, DateTime.now()),
      ]) {
        expect(texto, isNot(contains(a.servico.nome)));
      }
    });

    test('ids não batem com os dos lembretes (final 1 a 4)', () {
      final a = db.montarAgendamento(
        atendimentoDaMaria(const Duration(minutes: 20)),
      );
      final alerta = alertaParaMudanca(
        atendimento: a,
        chegadaNova: false,
        checkinNovo: true,
        usuario: a.paciente,
        agora: DateTime.now(),
      )!;
      expect(alerta.id % 10, 8);
    });
  });

  group('MockChegadaRepository', () {
    test('avisa a chegada e cria o aviso para o prestador', () async {
      final alvo = atendimentoDaMaria(const Duration(minutes: 20));
      final repo = MockChegadaRepository(db);
      final antes = db.avisos.length;

      final r = await repo.avisarChegada(db.montarAgendamento(alvo));

      expect(r.agendamento.avisouChegada, isTrue);
      expect(db.agendamento(alvo.id).dataChegada, isNotNull);
      // Um aviso para cada profissional do serviço que tem login no app.
      final comLogin = db.profissionais
          .where(
            (p) => p.idInstituicaoServico == r.oferta.id && p.idUsuario != null,
          )
          .length;
      expect(db.avisos.length, antes + comLogin);
      if (comLogin > 0) {
        expect(db.avisos.last.mensagem, contains('chegou'));
      }
    });

    test('avisar de novo não é erro e não repete o aviso', () async {
      final alvo = atendimentoDaMaria(const Duration(minutes: 20));
      final repo = MockChegadaRepository(db);
      await repo.avisarChegada(db.montarAgendamento(alvo));
      final depoisDoPrimeiro = db.avisos.length;

      await repo.avisarChegada(db.montarAgendamento(alvo));
      expect(db.avisos.length, depoisDoPrimeiro);
    });

    test('cedo demais: diz a partir de quando pode avisar', () async {
      final alvo = atendimentoDaMaria(const Duration(hours: 5));
      final repo = MockChegadaRepository(db);
      await expectLater(
        repo.avisarChegada(db.montarAgendamento(alvo)),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            startsWith('Você pode avisar a chegada a partir das'),
          ),
        ),
      );
    });

    test('demonstração: vale fora do horário do check-in', () async {
      final alvo = atendimentoDaMaria(const Duration(hours: 5));
      final alertas = _AlertasFalsos();
      final repo = MockChegadaRepository(
        db,
        alerta: alertas,
        simularConfirmacao: true,
        esperaConfirmacao: Duration.zero,
      );
      expect(repo.demonstracao, isTrue);
      await repo.avisarChegada(db.montarAgendamento(alvo));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(alertas.tocados, hasLength(2));
    });

    test('demonstração: toca os dois alertas no mesmo celular', () async {
      final alvo = atendimentoDaMaria(const Duration(minutes: 20));
      final alertas = _AlertasFalsos();
      final repo = MockChegadaRepository(
        db,
        alerta: alertas,
        simularConfirmacao: true,
        esperaConfirmacao: Duration.zero,
      );

      await repo.avisarChegada(db.montarAgendamento(alvo));
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(alertas.tocados, hasLength(2));
      expect(alertas.tocados.first, startsWith(tituloChegadaPrestador));
      expect(alertas.tocados.last, startsWith(tituloCheckinConfirmado));
      expect(alertas.tocados.last, contains('começa em'));
      expect(db.agendamento(alvo.id).fezCheckin, isTrue);
    });
  });

  group('tela Meus agendamentos', () {
    Future<void> abrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ChegadaRepository?>.value(
              value: MockChegadaRepository(db),
            ),
            ChangeNotifierProvider(
              create: (_) => AgendamentosPacienteProvider(
                MockAgendamentoRepository(db),
                MockListaEsperaRepository(db),
                maria,
              ),
            ),
          ],
          child: const MaterialApp(home: AgendamentosScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('"Cheguei à clínica" avisa e vira a hora do aviso', (
      tester,
    ) async {
      final alvo = atendimentoDaMaria(const Duration(minutes: 20));
      await abrir(tester);

      final cheguei = find.text('CHEGUEI À CLÍNICA');
      expect(cheguei, findsOneWidget);
      expect(find.text('FAZER CHECK-IN'), findsOneWidget);

      await tester.tap(cheguei);
      await tester.pumpAndSettle();

      expect(db.agendamento(alvo.id).avisouChegada, isTrue);
      expect(cheguei, findsNothing);
      expect(find.textContaining('CHEGUEI ÀS'), findsOneWidget);
      expect(find.textContaining('Avisamos o profissional'), findsOneWidget);
      // O QR continua disponível para o prestador confirmar.
      expect(find.text('FAZER CHECK-IN'), findsOneWidget);
    });
  });

  group('mensagens entre celulares (Broadcast)', () {
    test('canais: um por serviço (prestadores) e um por paciente', () {
      expect(canalDoServico(13), 'vitta-servico-13');
      expect(canalDoPaciente(2), 'vitta-paciente-2');
    });

    test('lê a mensagem no formato do Supabase e no direto', () {
      final m = mensagemAlerta(tipoChegada, 1042);
      expect(lerMensagemAlerta(m), (tipo: 'chegada', idAgendamento: 1042));
      expect(
        lerMensagemAlerta({
          'type': 'broadcast',
          'event': eventoAlerta,
          'payload': mensagemAlerta(tipoCheckin, 7),
        }),
        (tipo: 'checkin', idAgendamento: 7),
      );
    });

    test('mensagem estranha é ignorada', () {
      expect(lerMensagemAlerta({'tipo': 'outro', 'id_agendamento': 1}), isNull);
      expect(
        lerMensagemAlerta({'tipo': 'chegada', 'id_agendamento': '1'}),
        isNull,
      );
      expect(lerMensagemAlerta({}), isNull);
    });

    test('a mensagem não leva nome nem serviço (privacidade)', () {
      final m = mensagemAlerta(tipoChegada, 1042);
      expect(m.keys.toSet(), {'tipo', 'id_agendamento'});
    });

    test('mesmas regras de horário do check-in', () {
      final inicio = DateTime(2026, 12, 1, 14);
      expect(
        motivoChegadaRecusada(
          StatusAgendamento.agendado,
          inicio,
          DateTime(2026, 12, 1, 9),
        ),
        'Você pode avisar a chegada a partir das 13:00 de 01/12.',
      );
      expect(
        motivoChegadaRecusada(
          StatusAgendamento.agendado,
          inicio,
          DateTime(2026, 12, 1, 15),
        ),
        'O horário deste atendimento já passou.',
      );
      expect(
        motivoChegadaRecusada(StatusAgendamento.cancelado, inicio, inicio),
        'Este atendimento está como "Cancelado".',
      );
    });
  });

  group('SupabaseChegadaRepository', () {
    // Endereço que não existe: se o repositório fosse à internet, daria erro
    // de conexão. As regras de horário são conferidas antes.
    SupabaseChegadaRepository repo() => SupabaseChegadaRepository(
      MonitorAlertas(
        SupabaseClient('http://127.0.0.1:9', 'chave-de-teste'),
        MockAgendamentoRepository(db),
        _AlertasFalsos(),
        db,
      ),
    );

    test('cedo demais: recusa sem ir à internet', () async {
      final alvo = atendimentoDaMaria(const Duration(hours: 5));
      final r = repo();
      await expectLater(
        r.avisarChegada(db.montarAgendamento(alvo)),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            startsWith('Você pode avisar a chegada a partir das'),
          ),
        ),
      );
      expect(r.chegadaAvisada(alvo.id), isNull);
    });

    test('check-in já feito: não manda nada e mostra a hora', () async {
      final alvo = atendimentoDaMaria(const Duration(minutes: 20));
      final chegou = DateTime.now();
      db.atualizarAgendamento(alvo.copyWith(dataCheckin: chegou));
      final r = await repo().avisarChegada(
        db.montarAgendamento(db.agendamento(alvo.id)),
      );
      expect(r.agendamento.dataChegada, chegou);
    });
  });

  group('tela no modo demonstração', () {
    testWidgets('"Cheguei" no próximo atendimento, mesmo fora do horário', (
      tester,
    ) async {
      atendimentoDaMaria(const Duration(hours: 5));
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ChegadaRepository?>.value(
              value: MockChegadaRepository(
                db,
                alerta: _AlertasFalsos(),
                simularConfirmacao: true,
                esperaConfirmacao: const Duration(hours: 1),
              ),
            ),
            ChangeNotifierProvider(
              create: (_) => AgendamentosPacienteProvider(
                MockAgendamentoRepository(db),
                MockListaEsperaRepository(db),
                maria,
              ),
            ),
          ],
          child: const MaterialApp(home: AgendamentosScreen()),
        ),
      );
      await tester.pumpAndSettle();
      // Um botão só (no próximo atendimento) e sem o QR, que continua
      // valendo só no horário do check-in.
      expect(find.text('CHEGUEI À CLÍNICA'), findsOneWidget);
      expect(find.text('FAZER CHECK-IN'), findsNothing);
    });
  });

  group('sem o "Cheguei"', () {
    testWidgets('sem o "Cheguei": só o botão de check-in, como antes', (
      tester,
    ) async {
      atendimentoDaMaria(const Duration(minutes: 20));
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ChegadaRepository?>.value(value: null),
            ChangeNotifierProvider(
              create: (_) => AgendamentosPacienteProvider(
                MockAgendamentoRepository(db),
                MockListaEsperaRepository(db),
                maria,
              ),
            ),
          ],
          child: const MaterialApp(home: AgendamentosScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('CHEGUEI À CLÍNICA'), findsNothing);
      expect(find.text('FAZER CHECK-IN'), findsOneWidget);
    });
  });
}
