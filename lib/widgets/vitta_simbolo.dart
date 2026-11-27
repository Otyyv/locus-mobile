import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Símbolo da marca vitta: o "i" do nome desenhado como um batimento
/// cardíaco (o "sensor de vida"), com o pingo em cima.
///
/// É o mesmo desenho do ícone do app. Desenhado no próprio Flutter, sem
/// pacote de imagem. Sem [color], usa o degradê da marca; com [color],
/// fica de uma cor só.
class VittaSimbolo extends StatelessWidget {
  const VittaSimbolo({super.key, this.size = 32, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SimboloPainter(color)),
    );
  }
}

class _SimboloPainter extends CustomPainter {
  _SimboloPainter(this.cor);

  final Color? cor;

  // Pontos do batimento numa grade de 100 x 100 (pico ao centro-esquerda).
  static const _pontos = [
    Offset(8, 62),
    Offset(30, 62),
    Offset(44, 30),
    Offset(58, 82),
    Offset(68, 62),
    Offset(92, 62),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    desenharPulso(
      canvas,
      pontos: [for (final p in _pontos) p * s],
      espessura: 7 * s,
      pingo: const Offset(44, 14) * s,
      raioPingo: 7 * s,
      area: Offset.zero & size,
      cor: cor,
    );
  }

  @override
  bool shouldRepaint(_SimboloPainter oldDelegate) => oldDelegate.cor != cor;
}

/// Desenha o batimento ([pontos]) e o pingo. Usado pelo símbolo e pelo
/// "i" do logo. Sem [cor], usa o degradê da marca dentro de [area].
void desenharPulso(
  Canvas canvas, {
  required List<Offset> pontos,
  required double espessura,
  required Offset pingo,
  required double raioPingo,
  required Rect area,
  Color? cor,
}) {
  final traco = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = espessura
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  if (cor == null) {
    traco.shader = AppColors.degradeMarca.createShader(area);
  } else {
    traco.color = cor;
  }
  final caminho = Path()..moveTo(pontos.first.dx, pontos.first.dy);
  for (final p in pontos.skip(1)) {
    caminho.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(caminho, traco);
  canvas.drawCircle(
    pingo,
    raioPingo,
    Paint()..color = cor ?? AppColors.verdeAzulado,
  );
}
