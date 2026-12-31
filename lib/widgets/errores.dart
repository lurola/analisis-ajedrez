import 'package:flutter/material.dart';

Color colorError(String m) => switch (m) {
      '??' => const Color(0xFFEF9A9A),
      '?' => const Color(0xFFFFCC80),
      _ => const Color(0xFFFFF59D),
    };

/// Botones que llevan a cada jugada marcada.
class ListaErrores extends StatelessWidget {
  final Map<int, String> marcas;
  final String Function(int) nombre;
  final int actual;
  final void Function(int) alTocar;
  const ListaErrores(
      {super.key,
      required this.marcas,
      required this.nombre,
      required this.actual,
      required this.alTocar});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: [
        for (final m in marcas.entries)
          ChoiceChip(
            label: Text(nombre(m.key)),
            selected: actual == m.key,
            backgroundColor: colorError(m.value),
            selectedColor: colorError(m.value),
            labelStyle: const TextStyle(color: Colors.black),
            checkmarkColor: Colors.black,
            onSelected: (_) => alTocar(m.key),
          ),
      ]);
}

/// Jugadas de la línea que recomienda el motor.
class LineaMotor extends StatelessWidget {
  final List<String> linea;
  final int paso;
  final void Function(int) alTocar;
  const LineaMotor(this.linea, this.paso, this.alTocar, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: [
        for (var k = 0; k < linea.length; k++)
          ChoiceChip(
            label: Text('${k.isEven ? 'Tú' : 'Rival'}: '
                '${linea[k].substring(0, 2)} → ${linea[k].substring(2, 4)}'),
            selected: paso == k + 1,
            onSelected: (_) => alTocar(k + 1),
          ),
      ]);
}

/// Flechas de avance.
class Controles extends StatelessWidget {
  final int actual, total;
  final void Function(int) ir;
  const Controles(this.actual, this.total, this.ir, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget boton(IconData icono, int destino) => IconButton.filled(
          style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF446732),
              fixedSize: const Size(76, 48),
              shape: const RoundedRectangleBorder()),
          iconSize: 30,
          icon: Icon(icono),
          onPressed:
              destino < 0 || destino > total ? null : () => ir(destino),
        );
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      boton(Icons.first_page, 0),
      boton(Icons.chevron_left, actual - 1),
      boton(Icons.chevron_right, actual + 1),
      boton(Icons.last_page, total),
    ]);
  }
}
