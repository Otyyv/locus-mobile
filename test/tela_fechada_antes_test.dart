import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/servico_repository.dart';
import 'package:locus_mobile/screens/paciente/horarios_screen.dart';
import 'package:provider/provider.dart';

// Parte 2: se a pessoa volta antes de a busca terminar, a tela já foi
// fechada. Ela não pode tentar se atualizar depois disso
// ("setState() called after dispose()").

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('horários: voltar antes de carregar não dá erro', (tester) async {
    final atrasoAntes = MockDatabase.atraso;
    MockDatabase.atraso = const Duration(milliseconds: 300);
    addTearDown(() => MockDatabase.atraso = atrasoAntes);
    final servicos = MockServicoRepository(criarDadosDeExemplo());

    await tester.pumpWidget(
      Provider<ServicoRepository>.value(
        value: servicos,
        child: const MaterialApp(home: HorariosScreen(idOferta: 11)),
      ),
    );
    // A busca ainda está no meio: a pessoa volta e a tela é fechada.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());

    // A busca termina com a tela já fechada.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
