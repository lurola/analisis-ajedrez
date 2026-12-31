import 'package:analisis_ajedrez/dominio/explicacion.dart';
import 'package:analisis_ajedrez/widgets/tablero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra coordenadas e informa de la casilla tocada',
      (tester) async {
    String? tocada;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      Tablero('4k3/8/8/8/8/8/8/4K3 w - - 0 1',
          blancas: true, alTocar: (c) => tocada = c),
    ]))));
    expect(find.text('a'), findsOneWidget);
    await tester.tap(find.text('8'));
    expect(tocada, 'a8');
  });

  test('explica el material que dejas escapar', () {
    expect(
        explicar('4k3/8/8/3q4/8/8/8/3RK3 w - - 0 1', '', 'd1d5', '', 900),
        contains('la dama en d5'));
  });

  test('explicación general si no se pierde material', () {
    expect(
        explicar('4k3/8/8/8/8/8/4P3/4K3 w - - 0 1', '', 'e2e4', '', 100),
        contains('1.0 peones'));
  });
}
