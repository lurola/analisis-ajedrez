import 'package:flutter/material.dart';

class Tarjeta extends StatelessWidget {
  final String titulo;
  final List<Widget> hijos;
  final Color color;
  const Tarjeta(this.titulo, this.hijos,
      {super.key, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(titulo,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ...hijos,
              ]),
        ),
      );
}

class Barra extends StatelessWidget {
  final String nombre, texto;
  final double valor;
  final Color color;
  const Barra(this.nombre, this.valor, this.texto,
      {super.key, this.color = const Color(0xFF446732)});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(nombre)),
            Text(texto, style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
              value: valor,
              minHeight: 8,
              color: color,
              backgroundColor: const Color(0xFFE6E9DC),
              borderRadius: BorderRadius.circular(4)),
        ]),
      );
}

/// Bloque de color con un dato grande.
class Dato extends StatelessWidget {
  final String grande, texto;
  final Color color;
  const Dato(this.grande, this.texto, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          color: color,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(grande,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              Text(texto),
            ]),
          ),
        ),
      );
}
