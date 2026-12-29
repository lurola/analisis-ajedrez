import 'package:analisis_ajedrez/analisis.dart';
import 'package:analisis_ajedrez/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notación en español', () {
    expect(enEspanol('Nf3'), 'Cf3');
    expect(enEspanol('Rxe8=Q+'), 'Txe8=D+');
    expect(enEspanol('O-O'), 'O-O');
  });

  test('marcas según los centipeones perdidos', () {
    expect(marca([(0, ''), (-50, '')], 1), '');
    expect(marca([(0, ''), (-80, '')], 1), '?!');
    expect(marca([(0, ''), (-150, '')], 1), '?');
    expect(marca([(0, ''), (-300, '')], 1), '??');
    // En la jugada de las negras, subir la evaluación es perder.
    expect(perdida([(0, ''), (0, ''), (200, '')], 2), 200);
  });

  test('precisión sin pérdidas y con un error grave', () {
    expect(precision([(0, ''), (0, '')], true), 100);
    expect(precision([(0, ''), (-600, '')], true), lessThan(30));
  });

  test('fase de la partida', () {
    expect(faseDe('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1'),
        'Apertura');
    expect(faseDe('4k3/8/8/8/8/8/4P3/4K2R w K - 0 40'), 'Final');
  });

  test('lee las jugadas de un PGN con cabeceras y relojes', () {
    final partida = Partida(
        'rival',
        'Victoria',
        'blitz',
        '[Event "Live"]\n\n1. e4 {[%clk 0:03:00]} 1... e5 2. Nf3 1-0',
        true,
        DateTime(2026),
        'Sin clasificar',
        'Otra',
        'id');
    final (jugadas, posiciones) = recorrido(partida);
    expect(jugadas, ['e4', 'e5', 'Nf3']);
    expect(posiciones.length, 4);
  });
}
