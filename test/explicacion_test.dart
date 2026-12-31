import 'package:analisis_ajedrez/dominio/explicacion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pieza que se queda sin defensa', () {
    // El alfil ha ido a d5, donde lo captura el peón de e6.
    expect(
        explicar(
            '4k3/8/4p3/8/8/8/6B1/4K3 w - - 0 1',
            '4k3/8/4p3/3B4/8/8/8/4K3 b - - 1 1',
            'e1d2',
            'e6d5',
            300),
        contains('el alfil en d5'));
  });

  test('mate en una sin ver', () {
    expect(
        explicar(
            '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
            '6k1/5ppp/8/8/8/8/8/1R4K1 b - - 1 1',
            'a1a8',
            '',
            900),
        'Tenías mate en una jugada.');
  });
}
