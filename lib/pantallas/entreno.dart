import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/ejercicios.dart';
import 'package:analisis_ajedrez/datos/repasos.dart';
import 'package:analisis_ajedrez/datos/motor.dart';
import 'package:analisis_ajedrez/widgets/tablero.dart';

class PaginaEntreno extends StatefulWidget {
  final List<Ejercicio> ejercicios;
  const PaginaEntreno(this.ejercicios, {super.key});
  @override
  State<PaginaEntreno> createState() => _PaginaEntrenoState();
}

class _PaginaEntrenoState extends State<PaginaEntreno> {
  int n = 0, aciertos = 0;
  String? origen, jugada; // jugada: la que se dibuja sombreada
  String mensaje = 'Toca tu pieza y después el destino';
  bool resuelto = false, fallado = false, pista = false, comprobando = false;

  // Valor para las blancas tras una jugada.
  Future<int> valorTras(String fen, String uci) async {
    final juego = ch.Chess.fromFEN(fen);
    juego.move({
      'from': uci.substring(0, 2),
      'to': uci.substring(2, 4),
      'promotion': uci.length == 5 ? uci[4] : 'q'
    });
    if (juego.in_checkmate) return juego.turn == ch.Color.WHITE ? -1000 : 1000;
    if (juego.in_draw || juego.in_stalemate) return 0;
    return (await Motor.evaluar(juego.fen)).valor;
  }

  Future<void> tocar(String casilla) async {
    if (resuelto || comprobando) return;
    final e = widget.ejercicios[n];
    final juego = ch.Chess.fromFEN(e.fen);
    final blancas = juego.turn == ch.Color.WHITE;
    if (juego.get(casilla)?.color == juego.turn) {
      setState(() => origen = casilla);
      return;
    }
    final desde = origen;
    if (desde == null ||
        !juego.move({'from': desde, 'to': casilla, 'promotion': 'q'})) {
      return;
    }
    final mia = '$desde$casilla';
    var vale = mia == e.mejor.substring(0, 4);
    setState(() {
      origen = null;
      comprobando = !vale;
      if (!vale) mensaje = 'Comprobando tu jugada…';
    });
    if (!vale) {
      try {
        // Vale si pierde menos de medio peón frente a la del motor.
        final mejor = await valorTras(e.fen, e.mejor);
        final tuya = await valorTras(e.fen, mia);
        vale = (mejor - tuya) * (blancas ? 1 : -1) <= 50;
      } catch (error) {
        if (mounted) {
          setState(() {
            comprobando = false;
            mensaje = 'No se pudo comprobar: $error';
          });
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      comprobando = false;
      if (vale) {
        resuelto = true;
        jugada = mia;
        final limpio = !fallado && !pista;
        if (limpio) aciertos++;
        programar(e.id, limpio);
        mensaje = mia == e.mejor.substring(0, 4)
            ? '¡Correcto!'
            : '¡Bien! También vale. El motor prefería '
                '${e.mejor.substring(0, 2)} → ${e.mejor.substring(2, 4)}';
      } else {
        fallado = true;
        mensaje = 'No es suficientemente buena, prueba otra vez';
      }
    });
  }

  void solucion() {
    final e = widget.ejercicios[n];
    programar(e.id, false);
    setState(() {
      resuelto = true;
      jugada = e.mejor;
      mensaje = 'Era ${e.mejor.substring(0, 2)} → ${e.mejor.substring(2, 4)}';
    });
  }

  void siguiente() => setState(() {
        n++;
        origen = jugada = null;
        resuelto = fallado = pista = false;
        mensaje = 'Encuentra la mejor jugada';
      });

  @override
  Widget build(BuildContext context) {
    if (widget.ejercicios.isEmpty) {
      return Scaffold(
          appBar: AppBar(title: const Text('Entrenamiento')),
          body: const Center(
              child: Text('No hay ejercicios pendientes por hoy')));
    }
    final e = widget.ejercicios[n];
    final blancas = e.fen.split(' ')[1] == 'w';
    return Scaffold(
      appBar: AppBar(title: Text('Contra ${e.rival}')),
      body: SafeArea(
        child: ListView(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: LinearProgressIndicator(
                value: (n + 1) / widget.ejercicios.length, minHeight: 8),
          ),
          Tablero(e.fen,
              blancas: blancas,
              origen: origen,
              pista: pista && !resuelto ? e.mejor.substring(0, 2) : null,
              fantasma: jugada,
              alTocar: tocar),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Card(
                color: const Color(0xFFD7E8CD),
                child: ListTile(
                  title: Text(mensaje),
                  subtitle: Text(
                      'Juegan ${blancas ? 'blancas' : 'negras'}. '
                      '${n + 1} de ${widget.ejercicios.length}, '
                      '$aciertos a la primera'),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.lightbulb_outline),
                  onPressed: resuelto || pista
                      ? null
                      : () => setState(() => pista = true),
                  label: const Text('Pista'),
                ),
                OutlinedButton(
                  onPressed: resuelto || comprobando ? null : solucion,
                  child: const Text('Ver solución'),
                ),
                FilledButton(
                  onPressed:
                      comprobando || n + 1 >= widget.ejercicios.length
                          ? null
                          : siguiente,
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
