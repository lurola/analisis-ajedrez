import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

/// Único sitio que conoce las claves guardadas.
class Almacen {
  final SharedPreferences _p;
  Almacen._(this._p);
  static Future<Almacen> abrir() async =>
      Almacen._(await SharedPreferences.getInstance());

  List<Map<String, dynamic>> partidas(String usuario) {
    try {
      return (jsonDecode(_p.getString('partidas:$usuario') ?? '[]') as List)
          .cast<Map<String, dynamic>>();
    } on FormatException {
      return [];
    }
  }

  Future<void> guardarPartidas(String usuario, List<Map<String, dynamic>> l) =>
      _p.setString('partidas:$usuario', jsonEncode(l));

  List<Eval> analisis(String id) => [
        for (final d in _p.getStringList('analisis12:$id') ?? <String>[])
          Eval.leer(d)
      ];
  Future<void> guardarAnalisis(String id, List<Eval> e) => _p
      .setStringList('analisis12:$id', [for (final x in e) x.guardar()]);
  bool completa(String id) => _p.getBool('completa:$id') ?? false;
  Future<void> marcarCompleta(String id) => _p.setBool('completa:$id', true);

  Map<String, Repaso> repasos() => {
        for (final l in _p.getStringList('repaso') ?? <String>[])
          if (l.split('|') case [final id, final n, final c])
            id: Repaso(int.tryParse(n) ?? 0, int.tryParse(c) ?? 0)
      };
  Future<void> guardarRepasos(Map<String, Repaso> m) =>
      _p.setStringList('repaso', [
        for (final r in m.entries)
          '${r.key}|${r.value.nivel}|${r.value.cuando}'
      ]);

  /// Formato antiguo de ejercicios resueltos: se lee una vez y se borra.
  List<String> sacarResueltos() {
    final l = _p.getStringList('resueltos') ?? <String>[];
    _p.remove('resueltos');
    return l;
  }
}
