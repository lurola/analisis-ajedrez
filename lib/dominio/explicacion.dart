import 'package:chess/chess.dart' as ch;

const _valor = {'p': 1, 'n': 3, 'b': 3, 'r': 5, 'q': 9, 'k': 100};
const _nombre = {
  'p': 'el peón',
  'n': 'el caballo',
  'b': 'el alfil',
  'r': 'la torre',
  'q': 'la dama',
  'k': 'el rey'
};
final _casillas = [
  for (final c in 'abcdefgh'.split(''))
    for (var f = 1; f <= 8; f++) '$c$f'
];

bool _mover(ch.Chess j, String uci) => j.move({
      'from': uci.substring(0, 2),
      'to': uci.substring(2, 4),
      'promotion': uci.length == 5 ? uci[4] : 'q'
    });

bool _puedeCapturar(ch.Chess j, String destino) => _casillas
    .any((c) => _mover(ch.Chess.fromFEN(j.fen), '$c$destino'));

/// Material que gana la captura [uci], contando la recaptura.
(int, String?) _ganancia(String fen, String uci) {
  final j = ch.Chess.fromFEN(fen);
  final destino = uci.substring(2, 4);
  final victima = j.get(destino)?.type.name;
  final atacante = j.get(uci.substring(0, 2))?.type.name;
  if (victima == null || atacante == null || !_mover(j, uci)) return (0, null);
  final coste = _puedeCapturar(j, destino) ? _valor[atacante]! : 0;
  return (_valor[victima]! - coste, victima);
}

/// Explica tu error a partir de la posición anterior, tu jugada, la mejor
/// del motor y la mejor respuesta del rival.
String explicar(String antes, String despues, String mejor, String respuesta,
    int perdida) {
  final ideal = ch.Chess.fromFEN(antes);
  if (mejor.length >= 4 && _mover(ideal, mejor) && ideal.in_checkmate) {
    return 'Tenías mate en una jugada.';
  }
  if (respuesta.length >= 4) {
    final tras = ch.Chess.fromFEN(despues);
    final rival = tras.turn;
    final destino = respuesta.substring(2, 4);
    final (ganado, victima) = _ganancia(despues, respuesta);
    if (_mover(tras, respuesta)) {
      if (tras.in_checkmate) return 'Permites mate en una jugada.';
      // Lo que tú habías capturado compensa parte de la pérdida.
      final previo = ch.Chess.fromFEN(antes);
      var tuyo = 0;
      for (final c in _casillas) {
        final a = previo.get(c);
        if (a != null &&
            a.color == rival &&
            ch.Chess.fromFEN(despues).get(c)?.color != rival) {
          tuyo += _valor[a.type.name]!;
        }
      }
      if (victima != null && ganado - tuyo > 0) {
        return 'Pierdes material: el rival captura ${_nombre[victima]} '
            'en $destino.';
      }
      // Ataque doble: la pieza del rival amenaza dos objetivos.
      final campos = tras.fen.split(' ');
      campos[1] = campos[1] == 'w' ? 'b' : 'w';
      campos[3] = '-';
      final turnoRival = campos.join(' ');
      var objetivos = tras.in_check ? 1 : 0;
      for (final c in _casillas) {
        final pieza = tras.get(c);
        if (pieza != null &&
            pieza.color != rival &&
            pieza.type.name != 'k' &&
            _valor[pieza.type.name]! >= 3 &&
            _mover(ch.Chess.fromFEN(turnoRival), '$destino$c')) {
          objetivos++;
        }
      }
      if (objetivos >= 2) {
        return 'Permites un ataque doble desde $destino.';
      }
    }
  }
  if (mejor.length >= 4) {
    final (ganado, victima) = _ganancia(antes, mejor);
    if (victima != null && ganado > 0) {
      return 'Dejas escapar material: podías capturar ${_nombre[victima]} '
          'en ${mejor.substring(2, 4)}.';
    }
  }
  return 'Empeora tu posición en ${(perdida / 100).toStringAsFixed(1)} '
      'peones, sin perder material de inmediato.';
}
