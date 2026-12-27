import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analisis.dart';
import 'modelos.dart';
import 'tablero.dart';

class Ejercicio {
  final String fen, mejor, rival;
  Ejercicio(this.fen, this.mejor, this.rival);
}

// Tus errores y errores graves de las partidas ya analizadas.
Future<List<Ejercicio>> buscarEjercicios(List<Partida> partidas) async {
  final prefs = await SharedPreferences.getInstance();
  final lista = <Ejercicio>[];
  for (final p in partidas) {
    final e = cargar(prefs, p.id);
    if (e.length < 2) continue;
    final fens = recorrido(p).$2;
    for (var n = p.blancas ? 1 : 2; n < e.length; n += 2) {
      if (perdida(e, n) >= 150 && e[n - 1].$2.length >= 4) {
        lista.add(Ejercicio(fens[n - 1], e[n - 1].$2, p.rival));
      }
    }
  }
  return lista..shuffle();
}

class PaginaEntreno extends StatefulWidget {
  final List<Ejercicio> ejercicios;
  const PaginaEntreno(this.ejercicios, {super.key});
  @override
  State<PaginaEntreno> createState() => _PaginaEntrenoState();
}

class _PaginaEntrenoState extends State<PaginaEntreno> {
  int n = 0, aciertos = 0;
  String? origen;
  String mensaje = 'Toca tu pieza y después la casilla de destino';
  bool resuelto = false, fallado = false;

  void tocar(String casilla) {
    final e = widget.ejercicios[n];
    if (resuelto) return;
    final juego = ch.Chess.fromFEN(e.fen);
    final pieza = juego.get(casilla);
    setState(() {
      if (pieza != null && pieza.color == juego.turn) {
        origen = casilla;
      } else if (origen != null) {
        if ('$origen$casilla' == e.mejor.substring(0, 4)) {
          resuelto = true;
          if (!fallado) aciertos++;
          mensaje = '¡Correcto!';
        } else {
          fallado = true;
          mensaje = 'No es la del motor, prueba otra vez';
        }
        origen = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ejercicios.isEmpty) {
      return Scaffold(
          appBar: AppBar(title: const Text('Entrenamiento')),
          body: const Center(child: Text('Analiza antes algunas partidas')));
    }
    final e = widget.ejercicios[n];
    final blancas = e.fen.split(' ')[1] == 'w';
    return Scaffold(
      appBar: AppBar(title: Text('Contra ${e.rival}')),
      body: SafeArea(
        child: ListView(children: [
          Tablero(e.fen,
              blancas: blancas,
              origen: origen,
              fantasma: resuelto ? e.mejor : null,
              alTocar: tocar),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text('Juegan ${blancas ? 'blancas' : 'negras'}. $mensaje',
                  textAlign: TextAlign.center),
              Text('${n + 1} de ${widget.ejercicios.length}, '
                  '$aciertos a la primera'),
              const SizedBox(height: 8),
              Wrap(spacing: 12, children: [
                OutlinedButton(
                  onPressed: resuelto
                      ? null
                      : () => setState(() {
                            resuelto = true;
                            mensaje = 'Era ${e.mejor.substring(0, 2)} → '
                                '${e.mejor.substring(2, 4)}';
                          }),
                  child: const Text('Ver solución'),
                ),
                FilledButton(
                  onPressed: n + 1 >= widget.ejercicios.length
                      ? null
                      : () => setState(() {
                            n++;
                            origen = null;
                            resuelto = fallado = false;
                            mensaje = 'Encuentra la mejor jugada';
                          }),
                  child: const Text('Siguiente'),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
