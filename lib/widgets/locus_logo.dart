import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import 'vitta_simbolo.dart';

/// Logo do Vitta: o nome com o "V" maiúsculo e o "i" desenhado como um
/// batimento cardíaco (o "sensor de vida") e o pingo em cima, no degradê
/// da marca. O símbolo fica dentro do nome, sem ocupar espaço ao lado.
///
/// `tamanho` é o tamanho da fonte do nome.
class LocusLogo extends StatelessWidget {
  const LocusLogo({super.key, this.tamanho = 28});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final estilo = AppTextStyles.logo.copyWith(
      fontSize: tamanho,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.02 * tamanho,
      height: 1,
    );
    return Semantics(
      label: 'Vitta',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('V', style: estilo),
            SizedBox(
              width: tamanho * 0.42,
              height: tamanho,
              child: CustomPaint(painter: _IPulsoPainter(estilo)),
            ),
            Text('tta', style: estilo),
          ],
        ),
      ),
    );
  }
}

/// Desenha o "i" de batimento alinhado à linha de base do texto.
class _IPulsoPainter extends CustomPainter {
  _IPulsoPainter(this.estilo);

  final TextStyle estilo;

  /// Altura das letras minúsculas (x), em fração do tamanho da fonte.
  static const _alturaX = 0.54;

  @override
  void paint(Canvas canvas, Size size) {
    final u = estilo.fontSize ?? size.height;
    // Mede a linha de base na hora de pintar (a fonte já está carregada).
    final medida = TextPainter(
      text: TextSpan(text: 'V', style: estilo),
      textDirection: TextDirection.ltr,
    )..layout();
    final base = medida.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    medida.dispose();
    final topoX = base - _alturaX * u;
    desenharPulso(
      canvas,
      pontos: [
        Offset(0.02 * u, base),
        Offset(0.10 * u, base),
        Offset(0.18 * u, topoX),
        Offset(0.255 * u, base + 0.16 * u),
        Offset(0.31 * u, base),
        Offset(0.37 * u, base),
      ],
      espessura: 0.085 * u,
      pingo: Offset(0.18 * u, topoX - 0.19 * u),
      raioPingo: 0.072 * u,
      area: Offset.zero & size,
    );
  }

  @override
  bool shouldRepaint(_IPulsoPainter oldDelegate) =>
      oldDelegate.estilo != estilo;
}
