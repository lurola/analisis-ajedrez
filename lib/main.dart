import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const usuarioInicial = 'lurola';

void main() => runApp(MaterialApp(
      title: 'Análisis de partidas',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF4E7A3A)),
      home: const Inicio(),
    ));

class Partida {
  final String rival, resultado, ritmo, pgn;
  final bool blancas;
  final DateTime fecha;

  Partida(this.rival, this.resultado, this.ritmo, this.pgn, this.blancas,
      this.fecha);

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
    );
  }
}

Future<Map<String, dynamic>> pedir(String url) async {
  final r = await http.get(Uri.parse(url),
      headers: {'User-Agent': 'AnalisisAjedrez/0.1'});
  if (r.statusCode == 404) throw 'Usuario no encontrado en chess.com';
  if (r.statusCode != 200) throw 'chess.com respondió ${r.statusCode}';
  return jsonDecode(utf8.decode(r.bodyBytes));
}

Future<List<Partida>> ultimasPartidas(String usuario) async {
  final u = usuario.trim().toLowerCase();
  final archivos =
      await pedir('https://api.chess.com/pub/player/$u/games/archives');
  final partidas = <Partida>[];
  // Del mes más reciente al más antiguo, una petición cada vez.
  for (final mes in (archivos['archives'] as List).reversed) {
    final datos = await pedir(mes);
    for (final j in (datos['games'] as List).reversed) {
      if (j['rules'] != 'chess') continue;
      partidas.add(Partida.desdeJson(j, u));
      if (partidas.length == 100) return partidas;
    }
  }
  return partidas;
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final campo = TextEditingController(text: usuarioInicial);
  late Future<List<Partida>> futuro = ultimasPartidas(usuarioInicial);

  void cargar() => setState(() {
        futuro = ultimasPartidas(campo.text);
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis últimas 100 partidas')),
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
                return lista(s.data!);
              },
            ),
          ),
        ]),
      ),
    );
  }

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