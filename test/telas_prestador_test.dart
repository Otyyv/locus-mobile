import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/visoes/agendamento_detalhado.dart';
import 'package:locus_mobile/providers/agenda_prestador_provider.dart';
import 'package:locus_mobile/providers/lista_espera_prestador_provider.dart';
import 'package:locus_mobile/providers/sessao_provider.dart';
import 'package:locus_mobile/repositories/agendamento_repository.dart';
import 'package:locus_mobile/repositories/checkin_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_auth_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_checkin_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/servico_repository.dart';
import 'package:locus_mobile/repositories/sessao/armazenamento_sessao.dart';
import 'package:locus_mobile/screens/prestador/agenda_screen.dart';
import 'package:locus_mobile/screens/prestador/atendimento_detalhe_screen.dart';
import 'package:locus_mobile/screens/prestador/horarios_prestador_screen.dart';
import 'package:locus_mobile/screens/prestador/ler_checkin_screen.dart';
import 'package:locus_mobile/screens/prestador/lista_espera_prestador_screen.dart';
import 'package:locus_mobile/utils/checkin_qr.dart';
import 'package:locus_mobile/utils/formatadores.dart';
import 'package:provider/provider.dart';

import 'ajudantes_teste.dart';

// Testes de TELA da Parte 4: montam a tela de verdade e "tocam" nela,
// como um usuário faria. Rode com:
//   flutter test test/telas_prestador_test.dart

const psicoIndividual = 11; // serviço da Carla: esgotado, 3 na fila

void main() {
  late MockDatabase db;
  late MockAgendamentoRepository agendamentos;
  late MockServicoRepository servicos;
  late MockListaEsperaRepository filas;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
    // Nos testes não há internet: as fontes não são baixadas.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    MockDatabase.atraso = Duration.zero;
    db = criarDadosDeExemplo();
    agendamentos = MockAgendamentoRepository(db);
    servicos = MockServicoRepository(db);
    filas = MockListaEsperaRepository(db);
  });

  /// Tela do tamanho de um celular (360 x 800).
  void tamanhoDeCelular(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// Monta a tela com os mesmos "providers" que o app usa para o prestador.
  Future<void> abrir(
    WidgetTester tester,
    Widget tela, {
    SessaoProvider? sessao,
  }) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AgendamentoRepository>.value(value: agendamentos),
          Provider<ServicoRepository>.value(value: servicos),
          Provider<CheckinRepository>.value(value: MockCheckinRepository(db)),
          if (sessao != null) ChangeNotifierProvider.value(value: sessao),
          ChangeNotifierProvider(
            create: (_) =>
                AgendaPrestadorProvider(agendamentos, psicoIndividual),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                ListaEsperaPrestadorProvider(filas, servicos, psicoIndividual),
          ),
        ],
        child: MaterialApp(home: tela),
      ),
    );
  }

  /// Fecha a tela (troca por uma vazia) e deixa o tempo passar,
  /// como se os dados chegassem depois que o prestador saiu.
  Future<void> sairAntesDeCarregar(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(MockDatabase.atraso * 2);
  }

  /// Sessão com a Carla (prestadora da Psicoterapia individual) logada.
  Future<SessaoProvider> sessaoDaCarla(WidgetTester tester) async {
    final sessao = SessaoProvider(
      authRepository: MockAuthRepository(db),
      servicoRepository: servicos,
      armazenamento: ArmazenamentoSessaoEmMemoria(),
    );
    // runAsync: o login roda com o relógio de verdade (fora do relógio
    // de mentirinha do teste de tela), senão ele esperaria para sempre.
    await tester.runAsync(
      () => sessao.entrar(email: 'carla@exemplo.com', senha: '123456'),
    );
    expect(sessao.servicoDoPrestador?.id, psicoIndividual);
    return sessao;
  }

  /// Um atendimento ativo da Carla que já começou (pode marcar
  /// realizado ou falta) ou que ainda vai acontecer.
  AgendamentoDetalhado atendimentoDaCarla({required bool jaComecou}) {
    final agora = DateTime.now();
    return db.agendamentos
        .map(db.montarAgendamento)
        .firstWhere(
          (a) =>
              a.oferta.id == psicoIndividual &&
              a.status.isAtivo &&
              a.inicio.isBefore(agora) == jaComecou,
        );
  }

  /// Espera a mensagem de baixo (SnackBar) sumir antes de o teste terminar.
  Future<void> esperarMensagemSumir(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  group('AtendimentoDetalheScreen', () {
    testWidgets('mostra o paciente depois de carregar', (tester) async {
      tamanhoDeCelular(tester);
      final atendimento = db.montarAgendamento(db.agendamentos.first);

      await abrir(
        tester,
        AtendimentoDetalheScreen(idAgendamento: atendimento.id),
      );
      await tester.pumpAndSettle();

      expect(find.text(atendimento.paciente.nome), findsOneWidget);
    });

    testWidgets('sair antes de terminar de carregar não dá erro', (
      tester,
    ) async {
      MockDatabase.atraso = const Duration(milliseconds: 600);

      await abrir(
        tester,
        AtendimentoDetalheScreen(idAgendamento: db.agendamentos.first.id),
      );
      await sairAntesDeCarregar(tester);

      // Se a tela tentasse se atualizar depois de fechada, o Flutter
      // lançaria "setState() called after dispose()" e o teste falharia.
      expect(tester.takeException(), isNull);
    });

    testWidgets('marcar falta pede confirmação e registra a falta', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final alvo = atendimentoDaCarla(jaComecou: true);
      await abrir(tester, AtendimentoDetalheScreen(idAgendamento: alvo.id));
      await tester.pumpAndSettle();

      await tester.tap(find.text('MARCAR FALTA'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar falta?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Registrar falta'));
      await tester.pumpAndSettle();

      expect(find.text('Falta registrada.'), findsOneWidget);
      expect(find.text('FALTA'), findsOneWidget); // etiqueta de status
      expect(find.text('MARCAR FALTA'), findsNothing); // botões somem
      expect(db.agendamento(alvo.id).status, StatusAgendamento.falta);
      await esperarMensagemSumir(tester);
    });

    testWidgets('"Voltar" na pergunta de falta não registra nada', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final alvo = atendimentoDaCarla(jaComecou: true);
      await abrir(tester, AtendimentoDetalheScreen(idAgendamento: alvo.id));
      await tester.pumpAndSettle();

      await tester.tap(find.text('MARCAR FALTA'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('MARCAR FALTA'), findsOneWidget);
      expect(db.agendamento(alvo.id).status, alvo.status);
    });

    testWidgets('marcar como realizado registra na hora', (tester) async {
      tamanhoDeCelular(tester);
      final alvo = atendimentoDaCarla(jaComecou: true);
      await abrir(tester, AtendimentoDetalheScreen(idAgendamento: alvo.id));
      await tester.pumpAndSettle();

      await tester.tap(find.text('MARCAR COMO REALIZADO'));
      await tester.pumpAndSettle();

      expect(find.text('Atendimento realizado.'), findsOneWidget);
      expect(find.text('REALIZADO'), findsOneWidget);
      expect(db.agendamento(alvo.id).status, StatusAgendamento.realizado);
      await esperarMensagemSumir(tester);
    });

    testWidgets('atendimento que ainda não começou não tem os botões', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final alvo = atendimentoDaCarla(jaComecou: false);
      await abrir(tester, AtendimentoDetalheScreen(idAgendamento: alvo.id));
      await tester.pumpAndSettle();

      expect(find.text('MARCAR FALTA'), findsNothing);
      expect(find.text('MARCAR COMO REALIZADO'), findsNothing);
      expect(
        find.textContaining('Você poderá registrar presença ou falta'),
        findsOneWidget,
      );
    });
  });

  group('HorariosPrestadorScreen', () {
    testWidgets('sair antes de terminar de carregar não dá erro', (
      tester,
    ) async {
      final sessao = await sessaoDaCarla(tester);
      MockDatabase.atraso = const Duration(milliseconds: 600);

      await abrir(tester, const HorariosPrestadorScreen(), sessao: sessao);
      await sairAntesDeCarregar(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('fechar e reabrir um horário livre pelo interruptor', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);
      // A tela abre no primeiro dia com horários pela frente. Dependendo da
      // hora do teste, esse dia pode não ter nenhum livre (ex.: sexta às 15h,
      // só o das 16h, já reservado). Um horário livre daqui a 5 minutos
      // garante que o dia aberto tenha pelo menos um.
      criarHorarioLivre(
        db,
        psicoIndividual,
        agoraSemSegundos().add(const Duration(minutes: 5)),
      );
      await abrir(tester, const HorariosPrestadorScreen(), sessao: sessao);
      await tester.pumpAndSettle();

      // O primeiro interruptor ligado e que pode ser mexido = horário livre.
      final interruptores = tester
          .widgetList<Switch>(find.byType(Switch))
          .toList();
      final i = interruptores.indexWhere((s) => s.value && s.onChanged != null);
      expect(i, isNot(-1), reason: 'o dia aberto deveria ter horário livre');
      final livresAntes = find.text('LIVRE').evaluate().length;
      final fechadosAntes = find.text('FECHADO').evaluate().length;

      // Fecha.
      await tester.tap(find.byType(Switch).at(i));
      await tester.pumpAndSettle();
      expect(find.textContaining('horário fechado'), findsOneWidget);
      expect(find.text('LIVRE'), findsNWidgets(livresAntes - 1));
      expect(find.text('FECHADO'), findsNWidgets(fechadosAntes + 1));
      await esperarMensagemSumir(tester);

      // Reabre.
      await tester.tap(find.byType(Switch).at(i));
      await tester.pumpAndSettle();
      expect(find.textContaining('horário aberto'), findsOneWidget);
      expect(find.text('LIVRE'), findsNWidgets(livresAntes));
      expect(find.text('FECHADO'), findsNWidgets(fechadosAntes));
      await esperarMensagemSumir(tester);
    });
  });

  group('ListaEsperaPrestadorScreen', () {
    final botaoTirar = find.byTooltip('Tirar da fila');

    testWidgets('tirar da fila: confirma e o paciente some da lista', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      await abrir(tester, const ListaEsperaPrestadorScreen());
      await tester.pumpAndSettle();
      expect(botaoTirar, findsNWidgets(3));
      // Direto do banco de exemplo (sem "await": dentro do teste de tela o
      // relógio é de mentirinha e uma espera aqui travaria o teste).
      final primeiro = db.montarItemFila(db.fila(psicoIndividual).first);

      await tester.tap(botaoTirar.first);
      await tester.pumpAndSettle();
      expect(find.text('Tirar da fila?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Tirar da fila'));
      await tester.pumpAndSettle();

      expect(botaoTirar, findsNWidgets(2));
      expect(find.text(primeiro.paciente.nome), findsNothing);
      expect(
        find.text('${primeiro.paciente.primeiroNome} saiu da fila.'),
        findsOneWidget,
      );

      await esperarMensagemSumir(tester);
    });

    testWidgets('"Voltar" na pergunta não tira ninguém', (tester) async {
      tamanhoDeCelular(tester);
      await abrir(tester, const ListaEsperaPrestadorScreen());
      await tester.pumpAndSettle();

      await tester.tap(botaoTirar.first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('Tirar da fila?'), findsNothing);
      expect(botaoTirar, findsNWidgets(3));
    });
  });

  // ------------------------- Check-in por QR Code -------------------------

  /// Põe um atendimento ativo da Carla dentro da janela do check-in,
  /// hoje, e devolve o id dele.
  int atendimentoNaJanela() {
    final agora = agoraSemSegundos();
    final alvo = atendimentoDaCarla(jaComecou: false);
    // Perto da meia-noite, "daqui a 20 min" já seria amanhã.
    final inicio = agora.hour >= 23
        ? agora.subtract(const Duration(minutes: 10))
        : agora.add(const Duration(minutes: 20));
    moverAtendimento(db, alvo.id, inicio);
    return alvo.id;
  }

  /// No lugar da câmera: um botão para cada QR que o teste quer "ler".
  ConstrutorLeitor leitorFalso(Map<String, String> qrPorBotao) =>
      (context, aoLer) => Column(
        children: [
          for (final e in qrPorBotao.entries)
            TextButton(onPressed: () => aoLer(e.value), child: Text(e.key)),
        ],
      );

  /// Avisos de check-in que o paciente do agendamento recebeu.
  int avisosDeCheckin(int idAgendamento) {
    final paciente = db.agendamento(idAgendamento).idUsuario;
    return db.avisos
        .where(
          (a) =>
              a.idUsuario == paciente &&
              a.tipo == TipoAviso.atendimento &&
              a.mensagem.startsWith('Check-in feito'),
        )
        .length;
  }

  group('LerCheckinScreen', () {
    testWidgets('QR válido: mostra que o paciente chegou', (tester) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);
      final id = atendimentoNaJanela();
      final qr = CheckinQr.conteudo(db.agendamento(id));
      final paciente = db.montarAgendamento(db.agendamento(id)).paciente;

      await abrir(
        tester,
        LerCheckinScreen(leitor: leitorFalso({'Ler': qr})),
        sessao: sessao,
      );
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();

      expect(find.textContaining('${paciente.nome} chegou às'), findsOneWidget);
      expect(db.agendamento(id).fezCheckin, isTrue);
    });

    testWidgets('o mesmo QR visto de novo logo em seguida é ignorado', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);
      final id = atendimentoNaJanela();
      final qr = CheckinQr.conteudo(db.agendamento(id));

      await abrir(
        tester,
        LerCheckinScreen(leitor: leitorFalso({'Ler': qr})),
        sessao: sessao,
      );
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ler')); // a câmera "viu" de novo
      await tester.pumpAndSettle();

      // Continua mostrando "chegou" (não "já tinha feito") e só 1 aviso.
      expect(find.textContaining('chegou às'), findsOneWidget);
      expect(find.textContaining('já tinha feito'), findsNothing);
      expect(avisosDeCheckin(id), 1);
    });

    testWidgets(
      'depois de dar certo, a câmera parada no QR não troca a mensagem',
      (tester) async {
        tamanhoDeCelular(tester);
        final sessao = await sessaoDaCarla(tester);
        final id = atendimentoNaJanela();
        final qr = CheckinQr.conteudo(db.agendamento(id));

        await abrir(
          tester,
          LerCheckinScreen(leitor: leitorFalso({'Ler': qr})),
          sessao: sessao,
        );
        await tester.tap(find.text('Ler'));
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(
            LerCheckinScreen.intervaloMesmoQr +
                const Duration(milliseconds: 200),
          ),
        );
        await tester.tap(find.text('Ler')); // a câmera ainda vê o mesmo QR
        await tester.pumpAndSettle();

        expect(find.textContaining('chegou às'), findsOneWidget);
        expect(find.textContaining('já tinha feito'), findsNothing);
      },
    );

    testWidgets('depois de um erro, o mesmo QR pode ser lido de novo', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);
      final id = atendimentoNaJanela();
      final qr = CheckinQr.conteudo(db.agendamento(id));
      // Primeiro, cedo demais: o atendimento é só daqui a 3 horas.
      final inicioCerto = db.montarAgendamento(db.agendamento(id)).inicio;
      moverAtendimento(
        db,
        id,
        agoraSemSegundos().add(const Duration(hours: 3)),
      );

      await abrir(
        tester,
        LerCheckinScreen(leitor: leitorFalso({'Ler': qr})),
        sessao: sessao,
      );
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();
      expect(find.textContaining('O check-in abre às'), findsOneWidget);

      // O atendimento volta para a janela e o paciente mostra o mesmo QR.
      moverAtendimento(db, id, inicioCerto);
      await tester.runAsync(
        () => Future<void>.delayed(
          LerCheckinScreen.intervaloMesmoQr + const Duration(milliseconds: 200),
        ),
      );
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();

      expect(find.textContaining('chegou às'), findsOneWidget);
      expect(db.agendamento(id).fezCheckin, isTrue);
    });

    testWidgets('QR já usado antes: avisa a hora da primeira leitura', (
      tester,
    ) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);
      final id = atendimentoNaJanela();
      final chegou = DateTime.now().copyWith(hour: 9, minute: 52);
      db.atualizarAgendamento(db.agendamento(id).copyWith(dataCheckin: chegou));
      final qr = CheckinQr.conteudo(db.agendamento(id));

      await abrir(
        tester,
        LerCheckinScreen(leitor: leitorFalso({'Ler': qr})),
        sessao: sessao,
      );
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('já tinha feito check-in às 09:52'),
        findsOneWidget,
      );
    });

    testWidgets('QR que não é do Vitta: mostra o erro', (tester) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);

      await abrir(
        tester,
        LerCheckinScreen(leitor: leitorFalso({'Ler': 'https://www.unit.br'})),
        sessao: sessao,
      );
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();

      expect(find.textContaining('QR Code inválido'), findsOneWidget);
    });
  });

  group('"Chegou" para o prestador', () {
    /// Atendimento de hoje com check-in às 09:52.
    int atendimentoQueChegou() {
      final id = atendimentoNaJanela();
      final chegou = DateTime.now().copyWith(hour: 9, minute: 52);
      db.atualizarAgendamento(db.agendamento(id).copyWith(dataCheckin: chegou));
      return id;
    }

    testWidgets('Agenda: botão de ler QR e etiqueta no cartão', (tester) async {
      tamanhoDeCelular(tester);
      final sessao = await sessaoDaCarla(tester);
      atendimentoQueChegou();

      await abrir(tester, const AgendaScreen(), sessao: sessao);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Ler QR Code (check-in)'), findsOneWidget);
      expect(find.textContaining('1 chegou'), findsOneWidget);

      // Em dia útil a lista do dia é longa e o cartão pode estar fora da
      // tela (o Flutter só desenha o que aparece). Rola até ele, como uma
      // pessoa faria.
      final etiqueta = find.text('CHEGOU ÀS 09:52');
      await tester.scrollUntilVisible(
        etiqueta,
        300,
        scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );
      expect(etiqueta, findsOneWidget);
    });

    testWidgets('Atendimento: mostra a hora do check-in', (tester) async {
      tamanhoDeCelular(tester);
      final id = atendimentoQueChegou();

      await abrir(tester, AtendimentoDetalheScreen(idAgendamento: id));
      await tester.pumpAndSettle();

      expect(find.text('Chegou às 09:52'), findsOneWidget);
    });

    testWidgets('Atendimento sem check-in não mostra a linha', (tester) async {
      tamanhoDeCelular(tester);
      final id = atendimentoNaJanela();

      await abrir(tester, AtendimentoDetalheScreen(idAgendamento: id));
      await tester.pumpAndSettle();

      expect(find.text('CHECK-IN'), findsNothing);
      expect(
        find.textContaining(Formatadores.dataPorExtenso(DateTime.now())),
        findsOneWidget,
      );
    });
  });
}
