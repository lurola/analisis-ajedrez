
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


/// Evaluación para las blancas (centipeones) y mejor jugada.
class Eval {
  final int valor;
  final String mejor;
  const Eval(this.valor, this.mejor);
  factory Eval.leer(String s) {
    final p = s.split(',');
    return Eval(int.tryParse(p[0]) ?? 0, p.length > 1 ? p[1] : '');
  }
  String guardar() => '$valor,$mejor';
  @override
  bool operator ==(Object o) =>
      o is Eval && o.valor == valor && o.mejor == mejor;
  @override
  int get hashCode => Object.hash(valor, mejor);
}

class Repaso {
  final int nivel, cuando;
  const Repaso(this.nivel, this.cuando);
}
