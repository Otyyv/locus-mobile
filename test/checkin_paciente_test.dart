import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/agendamento.dart';
import 'package:locus_mobile/providers/agendamentos_paciente_provider.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_checkin_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/screens/paciente/agendamentos_screen.dart';
import 'package:locus_mobile/utils/checkin_qr.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'ajudantes_teste.dart';

// Testes de tela do check-in pelo lado do PACIENTE (passo 2 da proposta em
// docs/propostas/checkin-qrcode.md): o botão "Fazer check-in" em Meus
// agendamentos e o painel com o QR. Rode com:
//   flutter test test/checkin_paciente_test.dart

const maria = 1;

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

  /// Tela do tamanho de um celular (360 x 800).
  void tamanhoDeCelular(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// Abre "Meus agendamentos" do [usuario] (a Maria, se não disser) e
  /// espera carregar.
  Future<void> abrirAgendamentos(
    WidgetTester tester, {
    int usuario = maria,
  }) async {
    tamanhoDeCelular(tester);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AgendamentosPacienteProvider(
          MockAgendamentoRepository(db),
          MockListaEsperaRepository(db),
          usuario,
        ),
        child: const MaterialApp(home: AgendamentosScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Um atendimento ativo da Maria, movido para começar em `agora + diferenca`.
  Agendamento atendimentoDaMaria(Duration diferenca) {
    final alvo = db.agendamentos.firstWhere(
      (a) => a.idUsuario == maria && a.status.isAtivo,
    );
    moverAtendimento(db, alvo.id, agoraSemSegundos().add(diferenca));
    return db.agendamento(alvo.id);
  }

  final botaoCheckin = find.text('FAZER CHECK-IN'); // LocusButton: caixa alta

  testWidgets('dentro da janela: o botão abre o QR com o código certo', (
    tester,
  ) async {
    final alvo = atendimentoDaMaria(const Duration(minutes: 20));

    await abrirAgendamentos(tester);
    expect(botaoCheckin, findsOneWidget);

    await tester.tap(botaoCheckin);
    await tester.pumpAndSettle();

    // O QR desenhado tem exatamente o texto do check-in deste agendamento.
    expect(find.byKey(ValueKey(CheckinQr.conteudo(alvo))), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('Mostre este código'), findsOneWidget);

    // "Fechar" some com o painel.
    await tester.tap(find.text('FECHAR'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('fora da janela: não há botão de check-in', (tester) async {
    atendimentoDaMaria(const Duration(hours: 5));

    await abrirAgendamentos(tester);

    expect(botaoCheckin, findsNothing);
  });

  testWidgets('atrasado (começou há 10 min): o botão aparece em Anteriores', (
    tester,
  ) async {
    atendimentoDaMaria(const Duration(minutes: -10));

    await abrirAgendamentos(tester);
    await tester.tap(find.text('Anteriores'));
    await tester.pumpAndSettle();

    expect(botaoCheckin, findsOneWidget);
  });

  testWidgets('depois do check-in: mostra a hora em vez do botão', (
    tester,
  ) async {
    final alvo = atendimentoDaMaria(const Duration(minutes: 20));
    final chegou = DateTime.now().copyWith(hour: 9, minute: 52);
    db.atualizarAgendamento(alvo.copyWith(dataCheckin: chegou));

    await abrirAgendamentos(tester);

    expect(botaoCheckin, findsNothing);
    expect(find.text('CHECK-IN ÀS 09:52'), findsOneWidget);
  });

  testWidgets('agendamento sem código (ex.: Supabase): sem botão', (
    tester,
  ) async {
    final alvo = atendimentoDaMaria(const Duration(minutes: 20));
    db.atualizarAgendamento(
      Agendamento(
        id: alvo.id,
        idUsuario: alvo.idUsuario,
        idServicoHorario: alvo.idServicoHorario,
        status: alvo.status,
        dataSolicitacao: alvo.dataSolicitacao,
        observacoes: alvo.observacoes,
      ),
    );

    await abrirAgendamentos(tester);

    expect(botaoCheckin, findsNothing);
  });

  // O roteiro da apresentação (docs/DEMONSTRACAO.md), de ponta a ponta:
  // com DEMO_CHECKIN, o João vê o botão, abre o QR e o Lucas aceita o QR.
  testWidgets('modo demonstração: o João mostra o QR e o Lucas aceita', (
    tester,
  ) async {
    const joao = 2;
    const fisioOrtopedica = 13; // serviço do Lucas
    db = criarDadosDeExemplo(demoCheckin: true);

    await abrirAgendamentos(tester, usuario: joao);
    expect(botaoCheckin, findsOneWidget);
    await tester.tap(botaoCheckin);
    await tester.pumpAndSettle();

    final atendimento = db.agendamentos.firstWhere(
      (a) =>
          a.idUsuario == joao &&
          a.status.isAtivo &&
          db.ofertaDoAgendamento(a) == fisioOrtopedica,
    );
    final qr = CheckinQr.conteudo(atendimento);
    expect(find.byKey(ValueKey(qr)), findsOneWidget);

    // runAsync: o repositório roda com o relógio de verdade.
    final resultado = await tester.runAsync(
      () =>
          MockCheckinRepository(db)
              .registrar(idInstituicaoServico: fisioOrtopedica, conteudoQr: qr),
    );
    expect(resultado!.jaTinhaFeito, isFalse);
    expect(resultado.atendimento.paciente.id, joao);
  });
}
