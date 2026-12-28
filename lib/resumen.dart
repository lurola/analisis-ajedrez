import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analisis.dart';
import 'entreno.dart';
import 'modelos.dart';
import 'tarjetas.dart';

class Informe {
  final fases = <String, int>{};
  final piezas = <String, int>{};
  final aperturas = <String, List<int>>{};
}

/// Patrones de tus errores serios en las partidas analizadas.
Future<Informe> patrones(List<Partida> partidas) async {
  final prefs = await SharedPreferences.getInstance();
  final r = Informe();
  for (final p in partidas) {
    final e = cargar(prefs, p.id);
    if (e.length < 2) continue;
    final (jugadas, fens) = recorrido(p);
    var primero = true;
    for (var n = p.blancas ? 1 : 2; n < e.length; n += 2) {
      if (perdida(e, n) < 150) continue;
      final fase = faseDe(fens[n - 1]);
      r.fases[fase] = (r.fases[fase] ?? 0) + 1;
      if (primero) (r.aperturas[p.apertura] ??= []).add((n + 1) ~/ 2);
      primero = false;
      // Pieza que te capturan justo después del error.
      if (n < jugadas.length && jugadas[n].contains('x')) {
        final destino = RegExp('[a-h][1-8]').firstMatch(jugadas[n])?[0];
        final tipo = destino == null
            ? null
            : ch.Chess.fromFEN(fens[n]).get(destino)?.type.name;
        final nombre = const {
          'p': '♟\uFE0E Peón',
          'n': '♞\uFE0E Caballo',
          'b': '♝\uFE0E Alfil',
          'r': '♜\uFE0E Torre',
          'q': '♛\uFE0E Dama'
        }[tipo];
        if (nombre != null) r.piezas[nombre] = (r.piezas[nombre] ?? 0) + 1;
      }
    }
  }
  return r;
}

List<MapEntry<String, int>> ordenar(Map<String, int> m) =>
    m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

class Patrones extends StatelessWidget {
  final List<Partida> partidas;
  const Patrones(this.partidas, {super.key});

  Future<void> entrenar(BuildContext context, String fase) async {
    final lista = (await buscarEjercicios(partidas))
        .where((e) => e.fase == fase && !resueltos.value.contains(e.id))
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
