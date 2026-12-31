import 'package:flutter/material.dart';

/// Barra de ventaja: la parte blanca es la de las blancas.
class BarraEvaluacion extends StatelessWidget {
  final int? cp;
  const BarraEvaluacion(this.cp, {super.key});
  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
      minHeight: 10,
      value: cp == null ? 0.5 : (0.5 + cp! / 1200).clamp(0.02, 0.98),
      color: Colors.white,
      backgroundColor: Colors.black87);
}

/// Evolución de la partida. Al tocar salta a la jugada.
class Grafica extends StatelessWidget {
  final List<int> valores;
  final int actual;
  final void Function(int) alTocar;
  const Grafica(this.valores, this.actual, this.alTocar, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => GestureDetector(
          onTapDown: (d) => alTocar(
              (d.localPosition.dx / c.maxWidth * (valores.length - 1))
                  .round()
                  .clamp(0, valores.length - 1)),
          child: CustomPaint(
              size: Size(c.maxWidth, 90), painter: _Pintor(valores, actual)),
        ),
      );
}

class _Pintor extends CustomPainter {
  final List<int> v;
  final int actual;
  _Pintor(this.v, this.actual);
  @override
  void paint(Canvas canvas, Size s) {
    double x(int i) => i * s.width / (v.length - 1);
    double y(int i) => s.height / 2 - v[i] / 1000 * s.height / 2;
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF555555));
    final area = Path()..moveTo(0, s.height);
    for (var i = 0; i < v.length; i++) {
      area.lineTo(x(i), y(i));
    }
    area
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(area, Paint()..color = Colors.white);
    canvas.drawLine(Offset(x(actual), 0), Offset(x(actual), s.height),
        Paint()
          ..color = Colors.orange
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_Pintor o) => o.actual != actual || o.v.length != v.length;
}
