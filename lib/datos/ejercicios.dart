import 'package:analisis_ajedrez/datos/almacen.dart';
import 'package:analisis_ajedrez/datos/repasos.dart';
import 'package:analisis_ajedrez/dominio/analisis.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

class Ejercicio {
  final String fen, mejor, rival;
  Ejercicio(this.fen, this.mejor, this.rival);
  String get id => '$fen $mejor';
  String get fase => faseDe(fen);
}

// Tus errores y errores graves de las partidas ya analizadas.
Future<List<Ejercicio>> buscarEjercicios(List<Partida> partidas) async {
  final almacen = await Almacen.abrir();
  final lista = <Ejercicio>[];
  cargarRepasos(almacen);
  for (final p in partidas) {
    final e = almacen.analisis(p.id);
    if (e.length < 2) continue;
    final fens = recorrido(p).$2;
    for (var n = p.blancas ? 1 : 2; n < e.length; n += 2) {
      if (perdida(e, n) >= 150 && e[n - 1].mejor.length >= 4) {
        lista.add(Ejercicio(fens[n - 1], e[n - 1].mejor, p.rival));
      }
    }
  }
  return lista;
}
