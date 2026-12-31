import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';
import 'package:analisis_ajedrez/pantallas/vista_partidas.dart';
import 'package:analisis_ajedrez/widgets/tarjetas.dart';

class VistaEstadisticas extends StatelessWidget {
  final List<Partida> p;
  const VistaEstadisticas(this.p, {super.key});

  void abrir(BuildContext context, Widget pagina) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => pagina));

  @override
  Widget build(BuildContext context) {
    if (p.isEmpty) return const Center(child: Text('No hay partidas'));
    int cuenta(String r) => p.where((x) => x.resultado == r).length;
    final derrotas = p.where((x) => x.resultado == 'Derrota').toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      Row(children: [
        Dato('${cuenta('Victoria')}', 'victorias', const Color(0xFFD7E8CD)),
        Dato('${cuenta('Tablas')}', 'tablas', const Color(0xFFFFD66B)),
        Dato('${derrotas.length}', 'derrotas', const Color(0xFFFFB9A8)),
      ]),
      grupo(context, 'Por color', p, (x) => x.blancas ? 'Blancas' : 'Negras'),
      grupo(context, 'Por ritmo', p, (x) => x.ritmo),
      grupo(context, 'Aperturas con blancas', p.where((x) => x.blancas).toList(),
          (x) => x.apertura),
      grupo(context, 'Aperturas con negras', p.where((x) => !x.blancas).toList(),
          (x) => x.apertura),
      if (derrotas.isNotEmpty)
        Tarjeta('Cómo pierdes', [
          for (final g in agrupar(derrotas, (x) => x.derrota))
            Barra(g.key, g.value.length / derrotas.length,
                '${g.value.length}'),
        ]),
    ]);
  }

  // Tarjeta con el porcentaje de puntos de cada grupo; al tocar, sus partidas.
  Widget grupo(
          BuildContext context,
          String nombre, List<Partida> p, String Function(Partida) clave) =>
      Tarjeta(nombre, [
        for (final g in agrupar(p, clave).take(6))
          InkWell(
            onTap: () => abrir(context, Scaffold(
                appBar: AppBar(title: Text(g.key)),
                body: SafeArea(child: VistaPartidas(g.value)))),
            child: Barra('${g.key} · ${g.value.length} ›', puntos(g.value),
                '${(puntos(g.value) * 100).round()} %'),
          ),
      ]);

  double puntos(List<Partida> p) =>
      (p.where((x) => x.resultado == 'Victoria').length +
          p.where((x) => x.resultado == 'Tablas').length / 2) /
      p.length;

  // Grupos ordenados de más a menos partidas.
  List<MapEntry<String, List<Partida>>> agrupar(
      List<Partida> p, String Function(Partida) clave) {
    final m = <String, List<Partida>>{};
    for (final x in p) {
      m.putIfAbsent(clave(x), () => []).add(x);
    }
    return m.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
  }
}
