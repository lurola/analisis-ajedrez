import 'dart:async';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stockfish/stockfish.dart';
import 'main.dart';

// Motor único para toda la app. Las consultas van en cola.
class Motor {
  static Stockfish? _sf;
  static Completer<void>? _fin;
  static int _cp = 0;
  static String _mejor = '';
  static List<String> _pv = [];
  static Future<void> _cola = Future.value();

  static Future<(int, String)> evaluar(String fen) {
    final r = _cola.then((_) => _evaluar(fen));
    _cola = r.then((_) {}, onError: (_) {});
    return r;
  }

  // Continuación que espera el motor después de la jugada [mejor].
  static Future<List<String>> variante(String fen, String mejor) {
    final r = _cola.then((_) async {
      await _evaluar('$fen moves $mejor');
      return List<String>.of(_pv);
    });
    _cola = r.then((_) {}, onError: (_) {});
    return r;
  }

  static Future<(int, String)> _evaluar(String fen) async {
    if (_sf == null) {
      final sf = Stockfish();
      sf.stdout.listen(_leer);
      for (var i = 0; sf.state.value != StockfishState.ready; i++) {
        if (i > 100) throw 'Stockfish no arranca';
        await Future.delayed(const Duration(milliseconds: 100));
      }
      _sf = sf;
    }
    _cp = 0;
    _mejor = '';
    _pv = [];
    _fin = Completer();
    _sf!.stdin = 'position fen $fen';
    _sf!.stdin = 'go depth 12';
    await _fin!.future.timeout(const Duration(seconds: 30));
    // Stockfish puntúa para quien mueve: se pasa a punto de vista de blancas.
    return (fen.split(' ')[1] == 'w' ? _cp : -_cp, _mejor);
  }

  static void _leer(String linea) {
    final m = RegExp(r'score (cp|mate) (-?\d+)').firstMatch(linea);
    if (m != null) {
      final n = int.parse(m[2]!);
      _cp = m[1] == 'cp' ? n.clamp(-1000, 1000) : (n > 0 ? 1000 : -1000);
    }
    final pv = RegExp(r' pv (.+)$').firstMatch(linea);
    if (pv != null) _pv = pv[1]!.trim().split(' ');
    if (linea.startsWith('bestmove')) {
      _mejor = linea.split(' ')[1];
      if (!(_fin?.isCompleted ?? true)) _fin!.complete();
    }
  }
}

class PaginaPartida extends StatefulWidget {
  final Partida partida;
  const PaginaPartida(this.partida, {super.key});
  @override
  State<PaginaPartida> createState() => _PaginaPartidaState();
}

class _PaginaPartidaState extends State<PaginaPartida> {
  final jugadas = <String>[];
  final posiciones = <String>[];
  final evaluaciones = <(int, String)>[];
  int i = 0;
  int paso = 0; // 0 = tu partida; 1.. = jugada de la línea recomendada
  List<String> linea = [];
  bool buscando = false;
  final scroll = ScrollController();
  bool analizando = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final juego = ch.Chess();
    posiciones.add(juego.fen);
    final texto = widget.partida.pgn
        .replaceAll(RegExp(r'\[[^\]]*\]\s*\n'), '')
        .replaceAll(RegExp(r'\{[^}]*\}'), '')
        .replaceAll(RegExp(r'\d+\.+'), '');
    for (final san in texto.split(RegExp(r'\s+'))) {
      if (san.isEmpty || const {'1-0', '0-1', '1/2-1/2', '*'}.contains(san)) {
        continue;
      }
      if (!juego.move(san)) break;
      jugadas.add(san);
      posiciones.add(juego.fen);
    }
    cargarAnalisis();
  }

  String get clave => 'analisis12:${widget.partida.id}';

  Future<void> cargarAnalisis() async {
    final prefs = await SharedPreferences.getInstance();
    final datos = prefs.getStringList(clave);
    if (datos == null || !mounted || evaluaciones.isNotEmpty) return;
    setState(() {
      for (final d in datos) {
        final p = d.split(',');
        evaluaciones.add((int.parse(p[0]), p[1]));
      }
    });
    if (evaluaciones.length == posiciones.length) await marcarCompleta();
  }

  Future<void> analizar() async {
    setState(() {
      analizando = true;
      error = null;
    });
    try {
      while (mounted && evaluaciones.length < posiciones.length) {
        final fen = posiciones[evaluaciones.length];
        final juego = ch.Chess.fromFEN(fen);
        final e = juego.in_checkmate
            ? (fen.split(' ')[1] == 'w' ? -1000 : 1000, '')
            : juego.in_draw || juego.in_stalemate
                ? (0, '')
                : await Motor.evaluar(fen);
        if (!mounted) break;
        setState(() => evaluaciones.add(e));
        // Se guarda cada paso: si sales a medias, luego continúa.
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(
            clave, [for (final x in evaluaciones) '${x.$1},${x.$2}']);
        if (evaluaciones.length == posiciones.length) await marcarCompleta();
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    if (mounted) setState(() => analizando = false);
  }

  Future<void> marcarCompleta() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completa:${widget.partida.id}', true);
    analizadas.value = {...analizadas.value, widget.partida.id};
  }

  String nombre(int n) =>
      '${(n + 1) ~/ 2}${n.isOdd ? '.' : '...'} ${jugadas[n - 1]}${marca(n)}';

  // Rojo: grave. Naranja: error. Amarillo: inexactitud.
  Color colorError(String m) => switch (m) {
        '??' => const Color(0xFFEF9A9A),
        '?' => const Color(0xFFFFCC80),
        _ => const Color(0xFFFFF59D),
      };

  // Botones que llevan a cada una de tus jugadas marcadas.
  Widget listaErrores() => Wrap(spacing: 8, children: [
        for (var n = widget.partida.blancas ? 1 : 2;
            n <= jugadas.length;
            n += 2)
          if (marca(n) != '')
            ChoiceChip(
              label: Text(nombre(n)),
              selected: i == n,
              backgroundColor: colorError(marca(n)),
              selectedColor: colorError(marca(n)),
              labelStyle: const TextStyle(color: Colors.black),
              checkmarkColor: Colors.black,
              side: BorderSide(
                  color: i == n ? Colors.black : Colors.black26,
                  width: i == n ? 2 : 1),
              onSelected: (_) {
                setState(() {
                  i = n;
                  paso = 0;
                });
                scroll.jumpTo(0);
              },
            ),
      ]);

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

  // Marca de la jugada n (la que lleva a la posición n).
  String marca(int n) {
    if (n == 0 || n >= evaluaciones.length) return '';
    final signo = n.isOdd ? 1 : -1;
    final perdida = (evaluaciones[n - 1].$1 - evaluaciones[n].$1) * signo;
    return perdida >= 300
        ? '??'
        : perdida >= 150
            ? '?'
            : perdida >= 80
                ? '?!'
                : '';
  }

  int errores(String m) {
    var total = 0;
    for (var n = widget.partida.blancas ? 1 : 2; n <= jugadas.length; n += 2) {
      if (marca(n) == m) total++;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    var info = i == 0
        ? 'Posición inicial'
        : nombre(i);
    if (i < evaluaciones.length) {
      info += '   (${(evaluaciones[i].$1 / 100).toStringAsFixed(1)})';
    }
    final mejor = i > 0 && i - 1 < evaluaciones.length && marca(i) != ''
        ? evaluaciones[i - 1].$2
        : '';
    return Scaffold(
      appBar: AppBar(title: Text('Contra ${widget.partida.rival}')),
      body: SafeArea(
        child: ListView(controller: scroll, children: [
          paso > 0
              ? tablero(posicionLinea(), linea[paso - 1])
              : tablero(posiciones[i]),
          // Justo bajo el tablero, que tiene altura fija.
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            boton(Icons.first_page, 0),
            boton(Icons.chevron_left, i - 1),
            boton(Icons.chevron_right, i + 1),
            boton(Icons.last_page, jugadas.length),
          ]),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(info, style: const TextStyle(fontSize: 18)),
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
                  onPressed: analizando ? null : analizar,
                  child: Text(analizando
                      ? 'Analizando ${evaluaciones.length}/${posiciones.length}'
                      : 'Analizar con Stockfish'),
                )
              else ...[
                Text('Tus errores: ${errores('??')} graves, ${errores('?')} '
                    'errores, ${errores('?!')} inexactitudes'),
                listaErrores(),
              ],
              if (error != null) Text(error!),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget boton(IconData icono, int destino) => IconButton(
        iconSize: 36,
        icon: Icon(icono),
        onPressed: destino < 0 || destino > jugadas.length || destino == i
            ? null
            : () => setState(() {
                  i = destino;
                  paso = 0;
                }),
      );

  // Android dibuja el peón como emoji e ignora el color del texto,
  // así que cada figura se tiñe con un filtro.
  Widget figura(String simbolo, double lado, Color color) => ColorFiltered(
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        child: Text('$simbolo\uFE0E',
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: lado * 0.7, color: Colors.black)),
      );

  // Con [jugada] (por ejemplo "d1b3") se dibuja la pieza sombreada en destino.
  Widget tablero(String fen, [String? jugada]) {
    const piezas = {'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟'};
    final casillas = <String>[];
    for (final c in fen.split(' ')[0].replaceAll('/', '').split('')) {
      final vacias = int.tryParse(c);
      casillas.addAll(vacias == null ? [c] : List.filled(vacias, ''));
    }
    int casilla(int pos) =>
        (8 - int.parse(jugada![pos + 1])) * 8 + 'abcdefgh'.indexOf(jugada[pos]);
    final origen = jugada == null ? -1 : casilla(0);
    final destino = jugada == null ? -1 : casilla(2);
    final antes = <String>[];
    if (i > 0) {
      for (final c in posiciones[i - 1].split(' ')[0].replaceAll('/', '').split('')) {
        final vacias = int.tryParse(c);
        antes.addAll(vacias == null ? [c] : List.filled(vacias, ''));
      }
    }
    final lado = MediaQuery.of(context).size.width / 8;
    return GridView.count(
      crossAxisCount: 8,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      children: List.generate(64, (n) {
        final k = widget.partida.blancas ? n : 63 - n;
        final sombra = k == destino;
        var p = casillas[k];
        if (sombra) {
          p = casillas[origen];
          if (jugada!.length == 5) {
            p = p == 'P' ? jugada[4].toUpperCase() : jugada[4];
          }
        }
        final blanca = p == p.toUpperCase();
        final clara = (k ~/ 8 + k % 8).isEven;
        final movida = jugada == null && i > 0 && antes[k] != p;
        final letra = TextStyle(
            fontSize: lado * 0.22,
            fontWeight: FontWeight.bold,
            color: Colors.black87);
        final pieza = Center(
          child: p.isEmpty
              ? null
              : Stack(children: [
                  // Borde negro para las piezas blancas.
                  if (blanca)
                    for (final d in const [
                      Offset(-1.2, 0),
                      Offset(1.2, 0),
                      Offset(0, -1.2),
                      Offset(0, 1.2)
                    ])
                      Transform.translate(
                          offset: d,
                          child: figura(piezas[p.toLowerCase()]!, lado,
                              Colors.black)),
                  figura(piezas[p.toLowerCase()]!, lado,
                      blanca ? Colors.white : Colors.black),
                ]),
        );
        return Container(
          decoration: BoxDecoration(
            color: k == origen || k == destino
                ? const Color(0xFF82C7E8)
                : movida
                ? const Color(0xFFF6F669)
                : clara
                    ? const Color(0xFFEEEED2)
                    : const Color(0xFF769656),
            border: Border.all(color: Colors.black38, width: 0.5),
          ),
          child: Stack(children: [
            Opacity(opacity: sombra ? 0.5 : 1, child: pieza),
            if (n % 8 == 0)
              Positioned(
                  left: 2,
                  top: 1,
                  child: Text('${8 - k ~/ 8}', style: letra)),
            if (n >= 56)
              Positioned(
                  right: 2,
                  bottom: 0,
                  child: Text('abcdefgh'[k % 8], style: letra)),
          ]),
        );
      }),
    );
  }
}
