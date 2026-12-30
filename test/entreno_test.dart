import 'package:analisis_ajedrez/analisis.dart';
import 'package:analisis_ajedrez/entreno.dart';
import 'package:analisis_ajedrez/modelos.dart';
import 'package:analisis_ajedrez/resumen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final partida = Partida('rival', 'Derrota', 'blitz', '1. e4 e5', true,
    DateTime(2026), 'Italian Game', 'Abandono', 'id');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'analisis12:id': ['0,d2d4', '-200,e7e5', '-200,g1f3'],
      'completa:id': true,
    });
    repasos.value = {};
    precisiones.value = {};
  });

  test('lee el análisis guardado y calcula la precisión', () async {
    final prefs = await SharedPreferences.getInstance();
    expect(cargar(prefs, 'id').first, (0, 'd2d4'));
    expect(cargar(prefs, 'otra'), isEmpty);
    await cargarPrecisiones([partida]);
    expect(precisiones.value['id'], lessThan(100));
  });

  test('crea ejercicios y patrones a partir de los errores', () async {
    final e = (await buscarEjercicios([partida])).single;
    expect(e.mejor, 'd2d4');
    expect(e.fase, 'Apertura');
    final r = await patrones([partida]);
    expect(r.fases, {'Apertura': 1});
    expect(r.aperturas['Italian Game'], [1]);
  });

  test('el repaso se aleja al acertar y vuelve al fallar', () async {
    expect(pendiente('x'), true);
    await programar('x', true);
    expect(repasos.value['x']!.$1, 1);
    expect(pendiente('x'), false);
    await programar('x', true);
    expect(repasos.value['x']!.$1, 2);
    await programar('x', false);
    expect(repasos.value['x']!.$1, 0);
  });

  test('migra los ejercicios resueltos antiguos', () async {
    SharedPreferences.setMockInitialValues({
      'resueltos': ['a']
    });
    final prefs = await SharedPreferences.getInstance();
    cargarRepasos(prefs);
    expect(pendiente('a'), false);
    expect(prefs.getStringList('resueltos'), isNull);
  });
}
