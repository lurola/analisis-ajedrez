import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:analisis_ajedrez/datos/almacen.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

Future<Map<String, dynamic>> pedir(String url) async {
  final r = await http.get(Uri.parse(url),
      headers: {'User-Agent': 'AnalisisAjedrez/0.1'}).timeout(
      const Duration(seconds: 20));
  if (r.statusCode == 404) throw 'Usuario no encontrado en chess.com';
  if (r.statusCode != 200) throw 'chess.com respondió ${r.statusCode}';
  return jsonDecode(utf8.decode(r.bodyBytes));
}

// Usa lo guardado y pide a chess.com solo las partidas posteriores.
Future<List<Partida>> ultimasPartidas(String usuario) async {
  final u = usuario.trim().toLowerCase();
  if (!RegExp(r'^[a-z0-9_-]{2,30}$').hasMatch(u)) throw 'Usuario no válido';
  final almacen = await Almacen.abrir();
  final guardadas = almacen.partidas(u);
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
  await almacen.guardarPartidas(u, todas);
  return convertir(todas);
}
