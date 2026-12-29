import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analisis.dart';
import 'explicacion.dart';
import 'grafica.dart';
import 'modelos.dart';
import 'motor.dart';
import 'tablero.dart';

class PaginaPartida extends StatefulWidget {
  final Partida partida;
  const PaginaPartida(this.partida, {super.key});
  @override
  State<PaginaPartida> createState() => _PaginaPartidaState();
}

class _PaginaPartidaState extends State<PaginaPartida> {
  late final List<String> jugadas, posiciones;
  List<Eval> evaluaciones = [];
  int i = 0;
  int paso = 0; // 0 = tu partida; 1.. = jugada de la línea recomendada
  List<String> linea = [];
  bool buscando = false;
  final scroll = ScrollController();
  bool analizando = false;
  String? error;

  String? libre; // posición de tu variante
  String? elegida;
  int? evalLibre;

  @override
  void initState() {
    super.initState();
    final r = recorrido(widget.partida);
    jugadas = r.$1;
    posiciones = r.$2;
    SharedPreferences.getInstance().then((prefs) {
      if (mounted && evaluaciones.isEmpty) {
        setState(() => evaluaciones = cargar(prefs, widget.partida.id));
      }
    });
  }

  Future<void> analizarPartida() async {
    setState(() {
      analizando = true;
      error = null;
    });
    try {
      await analizar(widget.partida,
          seguir: () => mounted,
          paso: (e, _) => setState(() => evaluaciones = e));
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    if (mounted) setState(() => analizando = false);
  }

  void ir(int n) => setState(() {
        i = n;
        paso = 0;
        libre = elegida = null;
        evalLibre = null;
      });

  // Mover libremente para probar variantes.
  Future<void> tocar(String casilla) async {
    final juego = ch.Chess.fromFEN(libre ?? posiciones[i]);
    if (juego.get(casilla)?.color == juego.turn) {
      setState(() => elegida = casilla);
      return;
    }
    if (elegida == null ||
        !juego.move({'from': elegida, 'to': casilla, 'promotion': 'q'})) {
      return;
    }
    final fen = juego.fen;
    setState(() {
      libre = fen;
      elegida = null;
      evalLibre = null;
      paso = 0;
    });
    if (juego.game_over) return;
    final e = await Motor.evaluar(fen);
    if (mounted && libre == fen) setState(() => evalLibre = e.$1);
  }

  Future<void> cargarLinea(String mejor) async {
    final n = i;
    setState(() => buscando = true);
    try {
      final resto = await Motor.variante(posiciones[n - 1], mejor);
      if (mounted && i == n) {
        setState(() {
          linea = [mejor, ...resto.take(5)];
          paso = 1;
        });
        scroll.jumpTo(0);
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    if (mounted) setState(() => buscando = false);
  }

  // Posición tras las primeras jugadas de la línea recomendada.
  String posicionLinea() {
    final juego = ch.Chess.fromFEN(posiciones[i - 1]);
    for (final m in linea.take(paso - 1)) {
      juego.move({
        'from': m.substring(0, 2),
        'to': m.substring(2, 4),
        if (m.length == 5) 'promotion': m[4],
      });
    }
    return juego.fen;
  }

  String nombre(int n) => '${(n + 1) ~/ 2}${n.isOdd ? '.' : '...'} '
      '${enEspanol(jugadas[n - 1])}${marca(evaluaciones, n)}';

  Iterable<int> get mias sync* {
    for (var n = widget.partida.blancas ? 1 : 2; n <= jugadas.length; n += 2) {
      if (marca(evaluaciones, n) != '') yield n;
    }
  }

  Widget listaErrores() => Wrap(spacing: 8, children: [
        for (final n in mias)
          ChoiceChip(
            label: Text(nombre(n)),
            selected: i == n,
            backgroundColor: colorError(marca(evaluaciones, n)),
            selectedColor: colorError(marca(evaluaciones, n)),
            labelStyle: const TextStyle(color: Colors.black),
            checkmarkColor: Colors.black,
            onSelected: (_) {
              ir(n);
              scroll.jumpTo(0);
            },
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    var info = i == 0
        ? 'Posición inicial'
        : nombre(i);
    if (i < evaluaciones.length) {
      info += '   (${(evaluaciones[i].$1 / 100).toStringAsFixed(1)})';
    }
    final mejor = i > 0 && i - 1 < evaluaciones.length && marca(evaluaciones, i) != ''
        ? evaluaciones[i - 1].$2
        : '';
    return Scaffold(
      appBar: AppBar(title: Text('Contra ${widget.partida.rival}')),
      body: SafeArea(
        child: ListView(controller: scroll, children: [
          Tablero(
              paso > 0 ? posicionLinea() : libre ?? posiciones[i],
              blancas: widget.partida.blancas,
              anterior: libre == null && i > 0 ? posiciones[i - 1] : null,
              fantasma: paso > 0 ? linea[paso - 1] : null,
              origen: elegida,
              alTocar: paso > 0 ? null : tocar),
          Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.zero,
              child: BarraEvaluacion(libre != null
                  ? evalLibre
                  : i < evaluaciones.length
                      ? evaluaciones[i].$1
                      : null),
            ),
          ),
          // Justo bajo el tablero, que tiene altura fija.
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            boton(Icons.first_page, 0),
            boton(Icons.chevron_left, i - 1),
            boton(Icons.chevron_right, i + 1),
            boton(Icons.last_page, jugadas.length),
          ]),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(info, style: const TextStyle(fontSize: 18)),
              if (libre == null &&
                  paso == 0 &&
                  i > 0 &&
                  i < evaluaciones.length &&
                  i.isOdd == widget.partida.blancas &&
                  marca(evaluaciones, i) != '')
                Card(
                  color: colorError(marca(evaluaciones, i)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(explicar(
                        posiciones[i - 1],
                        posiciones[i],
                        evaluaciones[i - 1].$2,
                        evaluaciones[i].$2,
                        perdida(evaluaciones, i))),
                  ),
                ),
              if (libre != null)
                TextButton(
                    onPressed: () => ir(i),
                    child: const Text('Salir de tu variante')),
              if (mejor.length >= 4)
                FilledButton.tonalIcon(
                  icon: Icon(paso > 0 ? Icons.undo : Icons.visibility),
                  label: Text(paso > 0
                      ? 'Volver a tu jugada'
                      : buscando
                          ? 'Calculando…'
                          : 'Mejor era ${mejor.substring(0, 2)} → '
                              '${mejor.substring(2, 4)}'),
                  onPressed: buscando
                      ? null
                      : paso > 0
                          ? () => setState(() => paso = 0)
                          : () => cargarLinea(mejor),
                ),
              if (paso > 0)
                Wrap(spacing: 8, children: [
                  for (var k = 0; k < linea.length; k++)
                    ChoiceChip(
                      label: Text('${k.isEven ? 'Tú' : 'Rival'}: '
                          '${linea[k].substring(0, 2)} → '
                          '${linea[k].substring(2, 4)}'),
                      selected: paso == k + 1,
                      onSelected: (_) {
                        setState(() => paso = k + 1);
                        scroll.jumpTo(0);
                      },
                    ),
                ]),
              if (evaluaciones.length < posiciones.length)
                FilledButton(
                  onPressed: analizando ? null : analizarPartida,
                  child: Text(analizando
                      ? 'Analizando ${evaluaciones.length}/${posiciones.length}'
                      : 'Analizar con Stockfish'),
                )
              else ...[
                Text('Precisión estimada: '
                    '${precision(evaluaciones, widget.partida.blancas)} %'),
                if (evaluaciones.length > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: Grafica(
                          [for (final e in evaluaciones) e.$1], i, ir),
                    ),
                  ),
                listaErrores(),
              ],
              if (error != null) Text(error!),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget boton(IconData icono, int destino) => IconButton.filled(
        style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF446732),
            fixedSize: const Size(76, 48),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.zero)),
        iconSize: 30,
        icon: Icon(icono),
        onPressed: destino < 0 || destino > jugadas.length
            ? null
            : () => ir(destino),
      );
}
