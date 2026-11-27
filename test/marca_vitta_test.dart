import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:locus_mobile/theme/app_colors.dart';
import 'package:locus_mobile/widgets/locus_button.dart';
import 'package:locus_mobile/widgets/locus_logo.dart';
import 'package:locus_mobile/widgets/vitta_simbolo.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false; // sem internet nos testes
  });

  Widget app(Widget filho) => MaterialApp(
    home: Scaffold(body: Center(child: filho)),
  );

  test('cores da marca: degradê do logo e verde do meio no resto', () {
    expect(AppColors.verdeClaro, const Color(0xFF8BE37A));
    expect(AppColors.verdeAzulado, const Color(0xFF2BB3A6));
    expect(AppColors.verde, const Color(0xFF5BCB90));
    // Todos os verdes do app têm a mesma tonalidade do verde do logo.
    for (final c in [
      AppColors.verdePressionado,
      AppColors.verdeSuave,
      AppColors.verdeBorda,
    ]) {
      expect(c.withAlpha(255), AppColors.verde);
    }
    expect(AppColors.degradeMarca.colors, [
      AppColors.verdeClaro,
      AppColors.verdeAzulado,
    ]);
  });

  testWidgets('logo: "V" + i de batimento + "tta", lidos como "Vitta"', (
    tester,
  ) async {
    await tester.pumpWidget(app(const LocusLogo(tamanho: 40)));
    expect(find.text('V'), findsOneWidget);
    expect(find.text('tta'), findsOneWidget);
    expect(find.bySemanticsLabel('Vitta'), findsOneWidget);
    // O "i" ocupa o espaço entre o "V" e o "tta".
    final v = tester.getRect(find.text('V'));
    final tta = tester.getRect(find.text('tta'));
    expect(tta.left - v.right, closeTo(40 * 0.42, 0.5));
  });

  testWidgets('logo pequeno (barra do topo) mantém o mesmo desenho', (
    tester,
  ) async {
    await tester.pumpWidget(app(const LocusLogo(tamanho: 22)));
    expect(find.bySemanticsLabel('Vitta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('símbolo sozinho é quadrado', (tester) async {
    await tester.pumpWidget(app(const VittaSimbolo(size: 48)));
    expect(tester.getSize(find.byType(VittaSimbolo)), const Size(48, 48));
  });

  testWidgets('botão principal usa o degradê da marca', (tester) async {
    await tester.pumpWidget(
      app(LocusButton(label: 'Entrar', onPressed: () {})),
    );
    final caixa = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(LocusButton),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      (caixa.decoration as BoxDecoration).gradient,
      AppColors.degradeMarca,
    );
  });

  testWidgets('botão desabilitado fica sem degradê', (tester) async {
    await tester.pumpWidget(
      app(const LocusButton(label: 'Entrar', onPressed: null)),
    );
    final degrades = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(LocusButton),
            matching: find.byType(DecoratedBox),
          ),
        )
        .where((d) => d.decoration is BoxDecoration)
        .where((d) => (d.decoration as BoxDecoration).gradient != null);
    expect(degrades, isEmpty);
  });
}
