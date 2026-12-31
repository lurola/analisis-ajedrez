import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:analisis_ajedrez/dominio/modelos.dart';

(List<String>, List<String>) recorrido(Partida p) {
  final juego = ch.Chess();
  final jugadas = <String>[], fens = [juego.fen];
  final texto = p.pgn
      .replaceAll(RegExp(r'\[[^\]]*\]\s*\n'), '')
      .replaceAll(RegExp(r'\{[^}]*\}'), '')
      .replaceAll(RegExp(r'\d+\.+'), '');
  for (final san in texto.split(RegExp(r'\s+'))) {
    if (san.isEmpty || const {'1-0', '0-1', '1/2-1/2', '*'}.contains(san)) {
      continue;
    }
    if (!juego.move(san)) break;
    jugadas.add(san);
    fens.add(juego.fen);
  }
  return (jugadas, fens);
}

/// Notación española: R, D, T, A, C.
String enEspanol(String san) => san.replaceAllMapped(RegExp('[KQRBN]'),
    (m) => const {'K': 'R', 'Q': 'D', 'R': 'T', 'B': 'A', 'N': 'C'}[m[0]]!);

/// Fase de la partida según el turno y las piezas que quedan.
String faseDe(String fen) {
  final campos = fen.split(' ');
  final mayores =
      RegExp('[qrbn]', caseSensitive: false).allMatches(campos[0]).length;
  return int.parse(campos.last) <= 10
      ? 'Apertura'
      : mayores <= 6 ? 'Final' : 'Medio juego';
}

/// Centipeones perdidos en la jugada n.
int perdida(List<Eval> e, int n) =>
    (e[n - 1].valor - e[n].valor) * (n.isOdd ? 1 : -1);

String marca(List<Eval> e, int n) {
  if (n == 0 || n >= e.length) return '';
  final p = perdida(e, n);
  return p >= 300 ? '??' : p >= 150 ? '?' : p >= 80 ? '?!' : '';
}

/// Precisión estimada a partir de la probabilidad de ganar perdida.
int precision(List<Eval> e, bool blancas) {
  double ganar(int cp) => 100 / (1 + exp(-0.00368208 * cp));
  var suma = 0.0, total = 0;
  for (var n = blancas ? 1 : 2; n < e.length; n += 2) {
    final caida = max(0.0,
        (ganar(e[n - 1].valor) - ganar(e[n].valor)) * (blancas ? 1 : -1));
    suma += (103.1668 * exp(-0.04354 * caida) - 3.1669).clamp(0.0, 100.0);
    total++;
  }
  return total == 0 ? 100 : (suma / total).round();
}
