import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/providers/agenda_prestador_provider.dart';
import 'package:locus_mobile/providers/lista_espera_prestador_provider.dart';
import 'package:locus_mobile/providers/sessao_provider.dart';
import 'package:locus_mobile/repositories/agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_auth_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/servico_repository.dart';
import 'package:locus_mobile/repositories/sessao/armazenamento_sessao.dart';
import 'package:locus_mobile/screens/prestador/atendimento_detalhe_screen.dart';
import 'package:locus_mobile/screens/prestador/horarios_prestador_screen.dart';
import 'package:locus_mobile/screens/prestador/lista_espera_prestador_screen.dart';
import 'package:provider/provider.dart';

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
  });

  group('HorariosPrestadorScreen', () {
    testWidgets('sair antes de terminar de carregar não dá erro', (
      tester,
    ) async {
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
      MockDatabase.atraso = const Duration(milliseconds: 600);

      await abrir(tester, const HorariosPrestadorScreen(), sessao: sessao);
      await sairAntesDeCarregar(tester);

      expect(tester.takeException(), isNull);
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

      // Deixa a mensagem de baixo (SnackBar) sumir antes de terminar.
      await tester.pump(const Duration(seconds: 5));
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
}
