import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/almacen.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

// Repaso espaciado de los ejercicios.
final repasos = ValueNotifier<Map<String, Repaso>>({});
const dias = [3, 7, 21, 60];

int _dentroDe(int d) =>
    DateTime.now().add(Duration(days: d)).millisecondsSinceEpoch;

bool pendiente(String id) =>
    (repasos.value[id]?.cuando ?? 0) <= DateTime.now().millisecondsSinceEpoch;

void cargarRepasos(Almacen almacen) {
  final antiguos = almacen.sacarResueltos();
  repasos.value = {
    for (final id in antiguos) id: Repaso(1, _dentroDe(3)),
    ...almacen.repasos(),
  };
  if (antiguos.isNotEmpty) almacen.guardarRepasos(repasos.value);
}

/// A la primera y sin pista se aleja el repaso; si no, vuelve mañana.
Future<void> programar(String id, bool limpio) async {
  final nivel = limpio ? (repasos.value[id]?.nivel ?? 0) + 1 : 0;
  final espera = limpio ? dias[(nivel - 1).clamp(0, dias.length - 1)] : 1;
  repasos.value = {...repasos.value, id: Repaso(nivel, _dentroDe(espera))};
  await (await Almacen.abrir()).guardarRepasos(repasos.value);
}
