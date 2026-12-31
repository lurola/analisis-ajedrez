import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/analizador.dart';
import 'package:analisis_ajedrez/datos/patrones.dart';
import 'package:analisis_ajedrez/datos/ejercicios.dart';
import 'package:analisis_ajedrez/datos/repasos.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';
import 'package:analisis_ajedrez/pantallas/entreno.dart';
import 'package:analisis_ajedrez/widgets/tarjetas.dart';

class Patrones extends StatelessWidget {
  final List<Partida> partidas;
  const Patrones(this.partidas, {super.key});

  Future<void> entrenar(BuildContext context, String fase) async {
    final lista = (await buscarEjercicios(partidas))
        .where((e) => e.fase == fase && pendiente(e.id))
        .toList()
      ..shuffle();
    if (!context.mounted) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => PaginaEntreno(lista)));
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, int>>(
        valueListenable: precisiones,
        builder: (context, _, __) => FutureBuilder<Informe>(
          future: patrones(partidas),
          builder: (context, s) {
            final r = s.data;
            if (r == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (r.fases.isEmpty) {
              return const Center(child: Text('Analiza más partidas'));
            }
            final fases = ordenar(r.fases);
            final total = fases.fold<int>(0, (a, f) => a + f.value);
            final peor = fases.first;
            double media(List<int> l) => l.reduce((a, b) => a + b) / l.length;
            final antes = r.aperturas.entries.toList()
              ..sort((a, b) => media(a.value).compareTo(media(b.value)));
            final piezas = ordenar(r.piezas).take(3);
            return ListView(padding: const EdgeInsets.all(12), children: [
              Tarjeta('Tu punto débil', color: const Color(0xFFFFB9A8), [
                Text(peor.key,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.bold)),
                Text('${peor.value} de tus $total errores serios'),
                const SizedBox(height: 10),
                FilledButton(
                    onPressed: () => entrenar(context, peor.key),
                    child: const Text('Entrenar estos errores')),
              ]),
              Tarjeta('Errores por fase', [
                for (final f in fases)
                  Barra(f.key, f.value / total, '${f.value}',
                      color: f.key == peor.key
                          ? const Color(0xFFC4452F)
                          : const Color(0xFFD9A400)),
              ]),
              Tarjeta('Donde fallas antes', [
                for (final a in antes.take(5))
                  Barra(a.key, (media(a.value) / 30).clamp(0.0, 1.0),
                      'jugada ${media(a.value).round()}'),
              ]),
              if (piezas.isNotEmpty) ...[
                const Text('Piezas que pierdes',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Row(children: [
                  for (final x in piezas)
                    Dato('${x.value}', x.key, Colors.white),
                ]),
              ],
            ]);
          },
        ),
      );
}
