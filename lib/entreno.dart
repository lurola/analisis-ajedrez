import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analisis.dart';
import 'modelos.dart';
import 'motor.dart';
import 'tablero.dart';

// Repaso espaciado: por ejercicio, (nivel, cuándo vuelve a salir).
final repasos = ValueNotifier<Map<String, (int, int)>>({});
const dias = [3, 7, 21, 60];

int _dentroDe(int d) =>
    DateTime.now().add(Duration(days: d)).millisecondsSinceEpoch;

bool pendiente(String id) =>
    (repasos.value[id]?.$2 ?? 0) <= DateTime.now().millisecondsSinceEpoch;

void cargarRepasos(SharedPreferences prefs) {
  repasos.value = {
    for (final l in prefs.getStringList('repaso') ?? <String>[])
      l.split('|')[0]: (int.parse(l.split('|')[1]), int.parse(l.split('|')[2])),
  };
  // Los resueltos con la versión anterior vuelven en 3 días (se migra una vez).
  final antiguos = prefs.getStringList('resueltos');
  if (antiguos != null) {
    repasos.value = {
      for (final id in antiguos) id: (1, _dentroDe(3)),
      ...repasos.value,
    };
    prefs.remove('resueltos');
    guardarRepasos(prefs);
  }
}

Future<void> guardarRepasos(SharedPreferences prefs) =>
    prefs.setStringList('repaso', [
      for (final r in repasos.value.entries)
        '${r.key}|${r.value.$1}|${r.value.$2}'
    ]);

/// A la primera y sin pista se aleja el repaso; si no, vuelve mañana.
Future<void> programar(String id, bool limpio) async {
  final nivel = limpio ? (repasos.value[id]?.$1 ?? 0) + 1 : 0;
  final espera = limpio ? dias[(nivel - 1).clamp(0, dias.length - 1)] : 1;
  repasos.value = {...repasos.value, id: (nivel, _dentroDe(espera))};
  await guardarRepasos(await SharedPreferences.getInstance());
}

class Ejercicio {
  final String fen, mejor, rival;
  Ejercicio(this.fen, this.mejor, this.rival);
  String get id => '$fen $mejor';
  String get fase => faseDe(fen);
}

// Tus errores y errores graves de las partidas ya analizadas.
Future<List<Ejercicio>> buscarEjercicios(List<Partida> partidas) async {
  final prefs = await SharedPreferences.getInstance();
  final lista = <Ejercicio>[];
  cargarRepasos(prefs);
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
  return lista;
}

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
    return (await Motor.evaluar(juego.fen)).$1;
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

class ListaEjercicios extends StatelessWidget {
  final List<Partida> partidas;
  const ListaEjercicios(this.partidas, {super.key});

  String estado(String id) {
    final r = repasos.value[id];
    if (r == null) return 'pendiente';
    if (pendiente(id)) return 'toca repasar';
    final horas = DateTime.fromMillisecondsSinceEpoch(r.$2)
        .difference(DateTime.now())
        .inHours;
    return 'vuelve en ${(horas / 24).ceil()} d';
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, int>>(
        valueListenable: precisiones,
        builder: (context, _, __) => FutureBuilder<List<Ejercicio>>(
          future: buscarEjercicios(partidas),
          builder: (context, s) {
            final lista = s.data ?? const <Ejercicio>[];
            if (lista.isEmpty) {
              return const Center(child: Text('Analiza antes algunas partidas'));
            }
            return ValueListenableBuilder<Map<String, (int, int)>>(
              valueListenable: repasos,
              builder: (context, _, __) => Column(children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                      '${lista.where((e) => pendiente(e.id)).length} '
                      'para hoy de ${lista.length}'),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: lista.length,
                    itemBuilder: (context, i) {
                      final e = lista[i];
                      final campos = e.fen.split(' ');
                      final toca = pendiente(e.id);
                      return Card(
                        child: ListTile(
                          leading: Icon(
                              toca
                                  ? Icons.radio_button_unchecked
                                  : Icons.check_circle,
                              color: toca ? Colors.orange : Colors.green),
                          title: Text('Contra ${e.rival}'),
                          subtitle: Text('Jugada ${campos.last}, '
                              '${campos[1] == 'w' ? 'blancas' : 'negras'}, '
                              '${estado(e.id)}'),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PaginaEntreno([e]))),
                        ),
                      );
                    },
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
