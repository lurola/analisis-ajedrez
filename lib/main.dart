import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'partida.dart';
import 'entreno.dart';

const usuarioInicial = 'lurola';

void main() => runApp(MaterialApp(
      title: 'Análisis de partidas',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF4E7A3A)),
      home: const Inicio(),
    ));

// Identificadores de las partidas con el análisis completo.
final analizadas = ValueNotifier<Set<String>>({});

class Partida {
  final String rival, resultado, ritmo, pgn, apertura, derrota, id;
  final bool blancas;
  final DateTime fecha;

  Partida(this.rival, this.resultado, this.ritmo, this.pgn, this.blancas,
      this.fecha, this.apertura, this.derrota, this.id);

  factory Partida.desdeJson(Map<String, dynamic> j, String usuario) {
    final blancas = (j['white']['username'] as String).toLowerCase() == usuario;
    final yo = j[blancas ? 'white' : 'black'];
    final rival = j[blancas ? 'black' : 'white'];
    const tablas = {
      'agreed', 'repetition', 'stalemate', 'insufficient',
      '50move', 'timevsinsufficient'
    };
    final r = yo['result'] as String;
    return Partida(
      rival['username'],
      r == 'win' ? 'Victoria' : tablas.contains(r) ? 'Tablas' : 'Derrota',
      j['time_class'],
      j['pgn'] ?? '',
      blancas,
      DateTime.fromMillisecondsSinceEpoch(j['end_time'] * 1000),
      familia(j['eco']),
      const {
            'checkmated': 'Jaque mate',
            'resigned': 'Abandono',
            'timeout': 'Tiempo',
            'abandoned': 'Desconexión',
          }[r] ??
          'Otra',
      j['url'],
    );
  }
}

// Saca el nombre de la apertura de la URL que envía chess.com.
String familia(String? url) {
  if (url == null) return 'Sin clasificar';
  final palabras = <String>[];
  for (final p in url.split('/').last.split('-')) {
    if (p.startsWith(RegExp(r'[0-9]'))) break;
    palabras.add(p);
    if (const {'Defense', 'Game', 'Opening', 'Gambit', 'Attack', 'System'}
        .contains(p)) break;
  }
  return palabras.join(' ');
}

Future<Map<String, dynamic>> pedir(String url) async {
  final r = await http.get(Uri.parse(url),
      headers: {'User-Agent': 'AnalisisAjedrez/0.1'});
  if (r.statusCode == 404) throw 'Usuario no encontrado en chess.com';
  if (r.statusCode != 200) throw 'chess.com respondió ${r.statusCode}';
  return jsonDecode(utf8.decode(r.bodyBytes));
}

// Usa lo guardado y pide a chess.com solo las partidas posteriores.
Future<List<Partida>> ultimasPartidas(String usuario) async {
  final u = usuario.trim().toLowerCase();
  final prefs = await SharedPreferences.getInstance();
  final clave = 'partidas:$u';
  analizadas.value = {
    for (final k in prefs.getKeys())
      if (k.startsWith('completa:')) k.substring('completa:'.length)
  };
  final guardadas = (jsonDecode(prefs.getString(clave) ?? '[]') as List)
      .cast<Map<String, dynamic>>();
  List<Partida> convertir(List<Map<String, dynamic>> l) =>
      [for (final j in l) Partida.desdeJson(j, u)];
  final ultima = guardadas.isEmpty ? 0 : guardadas.first['end_time'] as int;
  final nuevas = <Map<String, dynamic>>[];
  try {
    final archivos =
        await pedir('https://api.chess.com/pub/player/$u/games/archives');
    meses:
    for (final mes in (archivos['archives'] as List).reversed) {
      final datos = await pedir(mes);
      for (final j in (datos['games'] as List).reversed) {
        if (j['end_time'] <= ultima) break meses;
        if (j['rules'] != 'chess') continue;
        nuevas.add({
          for (final k in ['url', 'white', 'black', 'time_class', 'pgn',
              'end_time', 'eco'])
            k: j[k]
        });
        if (nuevas.length == 100) break meses;
      }
    }
  } catch (e) {
    // Sin conexión se muestra lo guardado.
    if (guardadas.isEmpty) rethrow;
    return convertir(guardadas);
  }
  final todas = [...nuevas, ...guardadas].take(100).toList();
  await prefs.setString(clave, jsonEncode(todas));
  return convertir(todas);
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final campo = TextEditingController(text: usuarioInicial);
  late Future<List<Partida>> futuro = ultimasPartidas(usuarioInicial);

  String? ritmo; // null = todos

  void cargar() => setState(() {
        ritmo = null;
        futuro = ultimasPartidas(campo.text);
      });

  Future<List<Partida>> filtradas() async => (await futuro)
      .where((x) => ritmo == null || x.ritmo == ritmo)
      .toList();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Mis partidas'),
        actions: [
          IconButton(
              tooltip: 'Analizar en cola',
              icon: const Icon(Icons.playlist_play),
              onPressed: () async => abrir(PaginaCola(await filtradas()))),
          IconButton(
              tooltip: 'Entrenar',
              icon: const Icon(Icons.fitness_center),
              onPressed: () async => abrir(PaginaEntreno(
                  await buscarEjercicios(await filtradas())))),
          IconButton(icon: const Icon(Icons.refresh), onPressed: cargar)
        ],
        bottom: const TabBar(
            tabs: [Tab(text: 'Partidas'), Tab(text: 'Estadísticas')]),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: campo,
              onSubmitted: (_) => cargar(),
              decoration: InputDecoration(
                labelText: 'Usuario de chess.com',
                suffixIcon: IconButton(
                    icon: const Icon(Icons.search), onPressed: cargar),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Partida>>(
              future: futuro,
              builder: (context, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) return Center(child: Text('${s.error}'));
                final todas = s.data!;
                final p = todas
                    .where((x) => ritmo == null || x.ritmo == ritmo)
                    .toList();
                return Column(children: [
                  Wrap(spacing: 8, children: [
                    for (final r in <String?>[null, ...todas.map((x) => x.ritmo).toSet()])
                      ChoiceChip(
                        label: Text(r ?? 'todos'),
                        selected: ritmo == r,
                        onSelected: (_) => setState(() => ritmo = r),
                      ),
                  ]),
                  Expanded(
                    child: TabBarView(
                        children: [lista(p), estadisticas(p)]),
                  ),
                ]);
              },
            ),
          ),
        ]),
      ),
      ),
    );
  }

  Widget estadisticas(List<Partida> p) {
    if (p.isEmpty) return const Center(child: Text('No hay partidas'));
    final derrotas = p.where((x) => x.resultado == 'Derrota').toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      ...seccion('Por color', p, (x) => x.blancas ? 'Blancas' : 'Negras'),
      ...seccion('Por ritmo', p, (x) => x.ritmo),
      ...seccion('Aperturas con blancas',
          p.where((x) => x.blancas).toList(), (x) => x.apertura),
      ...seccion('Aperturas con negras',
          p.where((x) => !x.blancas).toList(), (x) => x.apertura),
      titulo('Cómo pierdes'),
      for (final g in agrupar(derrotas, (x) => x.derrota))
        barra(g.key, g.value.length / derrotas.length,
            '${g.value.length} derrotas'),
    ]);
  }

  // Grupos ordenados de más a menos partidas.
  List<MapEntry<String, List<Partida>>> agrupar(
      List<Partida> p, String Function(Partida) clave) {
    final m = <String, List<Partida>>{};
    for (final x in p) {
      m.putIfAbsent(clave(x), () => []).add(x);
    }
    return m.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
  }

  List<Widget> seccion(
      String nombre, List<Partida> p, String Function(Partida) clave) {
    return [
      titulo(nombre),
      for (final g in agrupar(p, clave).take(6)) fila(g.key, g.value),
    ];
  }

  Widget fila(String nombre, List<Partida> p) {
    final v = p.where((x) => x.resultado == 'Victoria').length;
    final t = p.where((x) => x.resultado == 'Tablas').length;
    final puntos = (v + t / 2) / p.length;
    return InkWell(
      onTap: () => abrir(Scaffold(
          appBar: AppBar(title: Text(nombre)),
          body: SafeArea(child: lista(p)))),
      child: barra(nombre, puntos,
          '${p.length} partidas, ${(puntos * 100).round()} % de puntos ›'),
    );
  }

  void abrir(Widget pagina) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => pagina));

  Widget titulo(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      );

  Widget barra(String nombre, double valor, String detalle) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$nombre: $detalle'),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: valor, minHeight: 8),
        ]),
      );

  Widget lista(List<Partida> p) {
    if (p.isEmpty) return const Center(child: Text('No hay partidas'));
    int cuenta(String r) => p.where((x) => x.resultado == r).length;
    return Column(children: [
      Text('${cuenta('Victoria')} victorias, ${cuenta('Tablas')} tablas, '
          '${cuenta('Derrota')} derrotas'),
      Expanded(
        child: ListView.builder(
          itemCount: p.length,
          itemBuilder: (context, i) {
            final x = p[i];
            return ListTile(
              onTap: () => abrir(PaginaPartida(x)),
              trailing: ValueListenableBuilder<Set<String>>(
                valueListenable: analizadas,
                builder: (context, ids, _) => ids.contains(x.id)
                    ? const Icon(Icons.analytics, semanticLabel: 'Analizada')
                    : const SizedBox.shrink(),
              ),
              leading: Icon(Icons.circle,
                  color: x.resultado == 'Victoria'
                      ? Colors.green
                      : x.resultado == 'Derrota'
                          ? Colors.red
                          : Colors.grey),
              title: Text('${x.resultado} contra ${x.rival}'),
              subtitle: Text('${x.blancas ? 'Blancas' : 'Negras'}, ${x.ritmo}, '
                  '${x.fecha.day}/${x.fecha.month}/${x.fecha.year}'),
            );
          },
        ),
      ),
    ]);
  }
}
