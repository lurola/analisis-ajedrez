import 'dart:convert';
import 'package:analisis_ajedrez/datos/chess_com.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> juego(int fin, {String r = 'win', String reglas = 'chess'}) =>
    {
      'url': 'u$fin',
      'white': {'username': 'Ana', 'result': r},
      'black': {'username': 'rival$fin', 'result': 'x'},
      'time_class': 'blitz',
      'pgn': '1. e4',
      'end_time': fin,
      'eco': 'https://www.chess.com/openings/Sicilian-Defense-2.Nf3',
      'rules': reglas,
    };

Future<List<Partida>> pedirCon(List<Map<String, dynamic>> juegos) =>
    http.runWithClient(
        () => ultimasPartidas(' Ana '),
        () => MockClient((p) async => http.Response(
            jsonEncode(p.url.path.endsWith('archives')
                ? {
                    'archives': [
                      'https://api.chess.com/pub/player/ana/games/2026/12'
                    ]
                  }
                : {'games': juegos}),
            200)));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('convierte el JSON de chess.com', () {
    final p = Partida.desdeJson(juego(1, r: 'checkmated'), 'ana');
    expect(p.blancas, true);
    expect(p.rival, 'rival1');
    expect(p.resultado, 'Derrota');
    expect(p.derrota, 'Jaque mate');
    expect(p.apertura, 'Sicilian Defense');
    expect(Partida.desdeJson(juego(1, r: 'agreed'), 'ana').resultado, 'Tablas');
    expect(familia(null), 'Sin clasificar');
  });

  test('ordena, descarta variantes y solo añade lo nuevo', () async {
    var p = await pedirCon([juego(1), juego(2, reglas: 'chess960'), juego(3)]);
    expect(p.map((x) => x.id), ['u3', 'u1']);
    p = await pedirCon([juego(1), juego(3), juego(4)]);
    expect(p.map((x) => x.id), ['u4', 'u3', 'u1']);
  });

  test('sin conexión devuelve lo guardado', () async {
    await pedirCon([juego(1)]);
    final p = await http.runWithClient(() => ultimasPartidas('ana'),
        () => MockClient((_) async => http.Response('', 500)));
    expect(p.single.id, 'u1');
  });

  test('avisa si el usuario no existe', () {
    expect(
        http.runWithClient(() => ultimasPartidas('nadie'),
            () => MockClient((_) async => http.Response('', 404))),
        throwsA(isA<String>()));
  });
}
