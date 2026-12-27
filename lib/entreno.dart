import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'partida.dart';

List<String> posicionesDe(Partida p) {
  final juego = ch.Chess();
  final lista = [juego.fen];
  final texto = p.pgn
      .replaceAll(RegExp(r'\[[^\]]*\]\s*\n'), '')
      .replaceAll(RegExp(r'\{[^}]*\}'), '')
      .replaceAll(RegExp(r'\d+\.+'), '');
  for (final san in texto.split(RegExp(r'\s+'))) {
    if (san.isEmpty || const {'1-0', '0-1', '1/2-1/2', '*'}.contains(san)) {
      continue;
    }
    if (!juego.move(san)) break;
    lista.add(juego.fen);
  }
  return lista;
}

class PaginaCola extends StatefulWidget {
  final List<Partida> partidas;
  const PaginaCola(this.partidas, {super.key});
  @override
  State<PaginaCola> createState() => _PaginaColaState();
}

class _PaginaColaState extends State<PaginaCola> {
  bool activa = false;
  String estado = 'Elige cuántas de las últimas partidas analizar';
  double avance = 0;

  Future<void> analizar(int cuantas) async {
    setState(() => activa = true);
    final lote = widget.partidas.take(cuantas).toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      for (var g = 0; g < lote.length && mounted && activa; g++) {
        final p = lote[g];
        final fens = posicionesDe(p);
        final clave = 'analisis12:${p.id}';
        final datos = prefs.getStringList(clave) ?? <String>[];
        while (datos.length < fens.length && mounted && activa) {
          setState(() {
            estado = 'Partida ${g + 1} de ${lote.length}, '
                'posición ${datos.length + 1} de ${fens.length}';
            avance = (g + datos.length / fens.length) / lote.length;
          });
          final fen = fens[datos.length];
          final juego = ch.Chess.fromFEN(fen);
          final e = juego.in_checkmate
              ? (fen.split(' ')[1] == 'w' ? -1000 : 1000, '')
              : juego.in_draw || juego.in_stalemate
                  ? (0, '')
                  : await Motor.evaluar(fen);
          datos.add('${e.$1},${e.$2}');
          await prefs.setStringList(clave, datos);
        }
        if (datos.length >= fens.length) {
          await prefs.setBool('completa:${p.id}', true);
          analizadas.value = {...analizadas.value, p.id};
        }
      }
      if (mounted && activa) {
        setState(() {
          estado = 'Terminado';
          avance = 1;
        });
      }
    } catch (e) {
      if (mounted) setState(() => estado = '$e');
    }
    if (mounted) setState(() => activa = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Analizar en cola')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(estado, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: avance, minHeight: 8),
              const SizedBox(height: 12),
              if (activa)
                FilledButton(
                    onPressed: () => setState(() {
                          activa = false;
                          estado = 'Detenido. Lo analizado queda guardado';
                        }),
                    child: const Text('Detener'))
              else
                Wrap(spacing: 12, children: [
                  for (final n in [10, 20])
                    FilledButton(
                        onPressed: () => analizar(n),
                        child: Text('Últimas $n')),
                ]),
              const SizedBox(height: 12),
              const Text('Deja esta pantalla abierta y el móvil cargando.'),
            ]),
          ),
        ),
      );
}

class Ejercicio {
  final String fen, mejor, rival;
  Ejercicio(this.fen, this.mejor, this.rival);
}

// Tus errores y errores graves de las partidas ya analizadas.
Future<List<Ejercicio>> buscarEjercicios(List<Partida> partidas) async {
  final prefs = await SharedPreferences.getInstance();
  final lista = <Ejercicio>[];
  for (final p in partidas) {
    final datos = prefs.getStringList('analisis12:${p.id}');
    if (datos == null) continue;
    final fens = posicionesDe(p);
    for (var n = p.blancas ? 1 : 2;
        n < datos.length && n < fens.length;
        n += 2) {
      final antes = datos[n - 1].split(',');
      final perdida = (int.parse(antes[0]) -
              int.parse(datos[n].split(',')[0])) *
          (p.blancas ? 1 : -1);
      if (perdida >= 150 && antes[1].length >= 4) {
        lista.add(Ejercicio(fens[n - 1], antes[1], p.rival));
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

  Widget figura(String simbolo, double lado, Color color) => ColorFiltered(
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        child: Text('$simbolo\uFE0E',
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: lado * 0.7, color: Colors.black)),
      );

  @override
  Widget build(BuildContext context) {
    if (widget.ejercicios.isEmpty) {
      return Scaffold(
          appBar: AppBar(title: const Text('Entrenamiento')),
          body: const Center(child: Text('Analiza antes algunas partidas')));
    }
    final e = widget.ejercicios[n];
    final juego = ch.Chess.fromFEN(e.fen);
    final blancas = e.fen.split(' ')[1] == 'w';
    final lado = MediaQuery.of(context).size.width / 8;
    const piezas = {'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟'};
    final coordenada = TextStyle(
        fontSize: lado * 0.22,
        fontWeight: FontWeight.bold,
        color: Colors.black87);
    return Scaffold(
      appBar: AppBar(title: Text('Contra ${e.rival}')),
      body: SafeArea(
        child: ListView(children: [
          GridView.count(
            crossAxisCount: 8,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: List.generate(64, (i) {
              final k = blancas ? i : 63 - i;
              final casilla = '${'abcdefgh'[k % 8]}${8 - k ~/ 8}';
              final p = juego.get(casilla);
              final marcada = casilla == origen ||
                  (resuelto &&
                      (casilla == e.mejor.substring(0, 2) ||
                          casilla == e.mejor.substring(2, 4)));
              return GestureDetector(
                onTap: () => tocar(casilla),
                child: Container(
                  color: marcada
                      ? const Color(0xFF82C7E8)
                      : (k ~/ 8 + k % 8).isEven
                          ? const Color(0xFFEEEED2)
                          : const Color(0xFF769656),
                  child: Stack(children: [
                    if (p != null)
                      Center(
                        child: Stack(children: [
                          if (p.color == ch.Color.WHITE)
                            for (final d in const [
                              Offset(-1.2, 0),
                              Offset(1.2, 0),
                              Offset(0, -1.2),
                              Offset(0, 1.2)
                            ])
                              Transform.translate(
                                  offset: d,
                                  child: figura(piezas[p.type.name]!, lado,
                                      Colors.black)),
                          figura(
                              piezas[p.type.name]!,
                              lado,
                              p.color == ch.Color.WHITE
                                  ? Colors.white
                                  : Colors.black),
                        ]),
                      ),
                    // Coordenadas solo en los bordes, como en el detalle.
                    if (i % 8 == 0)
                      Positioned(
                          left: 2,
                          top: 1,
                          child: Text(casilla[1], style: coordenada)),
                    if (i >= 56)
                      Positioned(
                          right: 2,
                          bottom: 0,
                          child: Text(casilla[0], style: coordenada)),
                  ]),
                ),
              );
            }),
          ),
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
