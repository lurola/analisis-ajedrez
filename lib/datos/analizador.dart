import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/almacen.dart';
import 'package:analisis_ajedrez/datos/motor.dart';
import 'package:analisis_ajedrez/dominio/analisis.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

/// Precisión de cada partida analizada, por identificador.
final precisiones = ValueNotifier<Map<String, int>>({});

Future<void> cargarPrecisiones(List<Partida> partidas) async {
  final almacen = await Almacen.abrir();
  precisiones.value = {
    for (final p in partidas)
      if (almacen.completa(p.id))
        p.id: precision(almacen.analisis(p.id), p.blancas)
  };
}

/// Analiza (o continúa) una partida y guarda cada posición.
Future<void> analizar(Partida p,
    {required bool Function() seguir,
    required void Function(List<Eval>, int total) paso}) async {
  final almacen = await Almacen.abrir();
  final fens = recorrido(p).$2;
  final e = almacen.analisis(p.id);
  while (e.length < fens.length && seguir()) {
    final fen = fens[e.length];
    final juego = ch.Chess.fromFEN(fen);
    e.add(juego.in_checkmate
        ? Eval(fen.split(' ')[1] == 'w' ? -1000 : 1000, '')
        : juego.in_draw || juego.in_stalemate
            ? const Eval(0, '')
            : await Motor.evaluar(fen));
    await almacen.guardarAnalisis(p.id, e);
    if (seguir()) paso(List.of(e), fens.length);
  }
  if (e.length >= fens.length) {
    await almacen.marcarCompleta(p.id);
    precisiones.value = {...precisiones.value, p.id: precision(e, p.blancas)};
  }
}
