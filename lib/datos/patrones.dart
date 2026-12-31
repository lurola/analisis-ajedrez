import 'package:chess/chess.dart' as ch;
import 'package:analisis_ajedrez/datos/almacen.dart';
import 'package:analisis_ajedrez/dominio/analisis.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

class Informe {
  final fases = <String, int>{};
  final piezas = <String, int>{};
  final aperturas = <String, List<int>>{};
}

/// Patrones de tus errores serios en las partidas analizadas.
Future<Informe> patrones(List<Partida> partidas) async {
  final almacen = await Almacen.abrir();
  final r = Informe();
  for (final p in partidas) {
    final e = almacen.analisis(p.id);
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
