import 'dart:async';
import 'package:stockfish/stockfish.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

// Motor único para toda la app. Las consultas van en cola.
class Motor {
  static Stockfish? _sf;
  static Completer<void>? _fin;
  static int _cp = 0;
  static String _mejor = '';
  static List<String> _pv = [];
  static Future<void> _cola = Future.value();

  static Future<Eval> evaluar(String fen) {
    final r = _cola.then((_) => _evaluar(fen));
    _cola = r.then((_) {}, onError: (_) {});
    return r;
  }

  // Continuación que espera el motor después de la jugada [mejor].
  static Future<List<String>> variante(String fen, String mejor) {
    final r = _cola.then((_) async {
      await _evaluar('$fen moves $mejor');
      return List<String>.of(_pv);
    });
    _cola = r.then((_) {}, onError: (_) {});
    return r;
  }

  static Future<Eval> _evaluar(String fen) async {
    if (_sf == null) {
      final sf = Stockfish();
      sf.stdout.listen(_leer);
      for (var i = 0; sf.state.value != StockfishState.ready; i++) {
        if (i > 100) throw 'Stockfish no arranca';
        await Future.delayed(const Duration(milliseconds: 100));
      }
      _sf = sf;
    }
    _cp = 0;
    _mejor = '';
    _pv = [];
    _fin = Completer();
    _sf!.stdin = 'position fen $fen';
    _sf!.stdin = 'go depth 12';
    await _fin!.future.timeout(const Duration(seconds: 30));
    // Stockfish puntúa para quien mueve: se pasa a punto de vista de blancas.
    return Eval(fen.split(' ')[1] == 'w' ? _cp : -_cp, _mejor);
  }

  static void _leer(String linea) {
    final m = RegExp(r'score (cp|mate) (-?\d+)').firstMatch(linea);
    if (m != null) {
      final n = int.parse(m[2]!);
      _cp = m[1] == 'cp' ? n.clamp(-1000, 1000) : (n > 0 ? 1000 : -1000);
    }
    final pv = RegExp(r' pv (.+)$').firstMatch(linea);
    if (pv != null) _pv = pv[1]!.trim().split(' ');
    if (linea.startsWith('bestmove')) {
      _mejor = linea.split(' ')[1];
      if (!(_fin?.isCompleted ?? true)) _fin!.complete();
    }
  }
}
