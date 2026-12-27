import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'modelos.dart';
import 'motor.dart';

/// Evaluación para las blancas (centipeones) y mejor jugada.
typedef Eval = (int, String);

/// Precisión de cada partida analizada, por identificador.
final precisiones = ValueNotifier<Map<String, int>>({});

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
    (e[n - 1].$1 - e[n].$1) * (n.isOdd ? 1 : -1);

String marca(List<Eval> e, int n) {
  if (n == 0 || n >= e.length) return '';
  final p = perdida(e, n);
  return p >= 300 ? '??' : p >= 150 ? '?' : p >= 80 ? '?!' : '';
}

Color colorError(String m) => switch (m) {
      '??' => const Color(0xFFEF9A9A),
      '?' => const Color(0xFFFFCC80),
      _ => const Color(0xFFFFF59D),
    };

/// Precisión estimada a partir de la probabilidad de ganar perdida.
int precision(List<Eval> e, bool blancas) {
  double ganar(int cp) => 100 / (1 + exp(-0.00368208 * cp));
  var suma = 0.0, total = 0;
  for (var n = blancas ? 1 : 2; n < e.length; n += 2) {
    final caida = max(0.0,
        (ganar(e[n - 1].$1) - ganar(e[n].$1)) * (blancas ? 1 : -1));
    suma += (103.1668 * exp(-0.04354 * caida) - 3.1669).clamp(0.0, 100.0);
    total++;
  }
  return total == 0 ? 100 : (suma / total).round();
}

List<Eval> cargar(SharedPreferences prefs, String id) => [
      for (final d in prefs.getStringList('analisis12:$id') ?? <String>[])
        (int.parse(d.split(',')[0]), d.split(',')[1])
    ];

Future<void> cargarPrecisiones(List<Partida> partidas) async {
  final prefs = await SharedPreferences.getInstance();
  precisiones.value = {
    for (final p in partidas)
      if (prefs.getBool('completa:${p.id}') ?? false)
        p.id: precision(cargar(prefs, p.id), p.blancas)
  };
}

/// Analiza (o continúa) una partida y guarda cada posición.
Future<void> analizar(Partida p,
    {required bool Function() seguir,
    required void Function(List<Eval>, int total) paso}) async {
  final prefs = await SharedPreferences.getInstance();
  final fens = recorrido(p).$2;
  final e = cargar(prefs, p.id);
  while (e.length < fens.length && seguir()) {
    final fen = fens[e.length];
    final juego = ch.Chess.fromFEN(fen);
    e.add(juego.in_checkmate
        ? (fen.split(' ')[1] == 'w' ? -1000 : 1000, '')
        : juego.in_draw || juego.in_stalemate
            ? (0, '')
            : await Motor.evaluar(fen));
    await prefs.setStringList(
        'analisis12:${p.id}', [for (final x in e) '${x.$1},${x.$2}']);
    if (seguir()) paso(List.of(e), fens.length);
  }
  if (e.length >= fens.length) {
    await prefs.setBool('completa:${p.id}', true);
    precisiones.value = {...precisiones.value, p.id: precision(e, p.blancas)};
  }
}
