import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analisis.dart';
import 'modelos.dart';

/// Patrones de tus errores serios en las partidas analizadas.
Future<List<(String, List<String>)>> patrones(List<Partida> partidas) async {
  final prefs = await SharedPreferences.getInstance();
  final fases = <String, int>{}, piezas = <String, int>{};
  final aperturas = <String, List<int>>{};
  for (final p in partidas) {
    final e = cargar(prefs, p.id);
    if (e.length < 2) continue;
    final (jugadas, fens) = recorrido(p);
    var primero = true;
    for (var n = p.blancas ? 1 : 2; n < e.length; n += 2) {
      if (perdida(e, n) < 150) continue;
      final turno = (n + 1) ~/ 2;
      final mayores =
          RegExp('[qrbn]', caseSensitive: false).allMatches(fens[n].split(' ')[0]);
      final fase = turno <= 10
          ? 'Apertura'
          : mayores.length <= 6 ? 'Final' : 'Medio juego';
      fases[fase] = (fases[fase] ?? 0) + 1;
      if (primero) (aperturas[p.apertura] ??= []).add(turno);
      primero = false;
      // Pieza que te capturan justo después del error.
      if (n < jugadas.length && jugadas[n].contains('x')) {
        final destino = RegExp('[a-h][1-8]').firstMatch(jugadas[n])?[0];
        final tipo = destino == null
            ? null
            : ch.Chess.fromFEN(fens[n]).get(destino)?.type.name;
        final nombre = const {'p': 'Peón', 'n': 'Caballo', 'b': 'Alfil',
          'r': 'Torre', 'q': 'Dama'}[tipo];
        if (nombre != null) piezas[nombre] = (piezas[nombre] ?? 0) + 1;
      }
    }
  }
  List<String> ordenar(Map<String, int> m) => [
        for (final x in m.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
          '${x.key}: ${x.value}'
      ];
  double media(List<int> l) => l.reduce((a, b) => a + b) / l.length;
  final antes = aperturas.entries.toList()
    ..sort((a, b) => media(a.value).compareTo(media(b.value)));
  return [
    ('Errores por fase', ordenar(fases)),
    ('Aperturas donde fallas antes', [
      for (final a in antes.take(5))
        '${a.key}: jugada ${media(a.value).round()} (${a.value.length} partidas)'
    ]),
    ('Piezas que pierdes tras un error', ordenar(piezas)),
  ];
}

class Patrones extends StatelessWidget {
  final List<Partida> partidas;
  const Patrones(this.partidas, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: precisiones,
        builder: (context, _, __) =>
            FutureBuilder<List<(String, List<String>)>>(
          future: patrones(partidas),
          builder: (context, s) => ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final (titulo, filas) in s.data ?? const <(String, List<String>)>[]) ...[
                Text(titulo,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                if (filas.isEmpty) const Text('Analiza más partidas'),
                for (final f in filas) Text(f),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      );
}
