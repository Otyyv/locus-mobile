import 'package:flutter/material.dart';

/// Símbolo da marca vitta: um batimento que termina num coração.
///
/// Desenhado no próprio Flutter (sem pacote de imagem), com a mesma
/// geometria do ícone do app. Por padrão usa a cor primária do tema.
class VittaSimbolo extends StatelessWidget {
  const VittaSimbolo({super.key, this.size = 32, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cor = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _VittaPainter(cor)),
    );
  }
}

class _VittaPainter extends CustomPainter {
  _VittaPainter(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final batimento = Path()
      ..moveTo(6 * s, 52 * s)
      ..lineTo(22 * s, 52 * s)
      ..lineTo(30 * s, 36 * s)
      ..lineTo(40 * s, 68 * s)
      ..lineTo(48 * s, 50 * s)
      ..lineTo(56 * s, 50 * s);
    canvas.drawPath(batimento, traco);
    final coracao = Path()
      ..moveTo(78 * s, 70 * s)
      ..cubicTo(60 * s, 58 * s, 58 * s, 40 * s, 68 * s, 40 * s)
      ..cubicTo(73 * s, 40 * s, 76 * s, 43 * s, 78 * s, 47 * s)
      ..cubicTo(80 * s, 43 * s, 83 * s, 40 * s, 88 * s, 40 * s)
      ..cubicTo(98 * s, 40 * s, 96 * s, 58 * s, 78 * s, 70 * s)
      ..close();
    canvas.drawPath(coracao, Paint()..color = cor);
  }

  @override
  bool shouldRepaint(_VittaPainter oldDelegate) => oldDelegate.cor != cor;
}
