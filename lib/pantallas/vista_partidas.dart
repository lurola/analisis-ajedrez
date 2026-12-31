import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/analizador.dart';
import 'package:analisis_ajedrez/datos/ejercicios.dart';
import 'package:analisis_ajedrez/datos/repasos.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';
import 'package:analisis_ajedrez/pantallas/cola.dart';
import 'package:analisis_ajedrez/pantallas/detalle.dart';
import 'package:analisis_ajedrez/pantallas/entreno.dart';

/// Lista de partidas; con [alCambiar] muestra además los bloques de acceso.
class VistaPartidas extends StatelessWidget {
  final List<Partida> p;
  final void Function(int)? alCambiar;
  const VistaPartidas(this.p, {super.key, this.alCambiar});

  void abrir(BuildContext context, Widget pagina) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => pagina));

  // Los cuatro bloques de la pantalla principal.
  Widget panel(BuildContext context) => ValueListenableBuilder<Map<String, int>>(
        valueListenable: precisiones,
        builder: (context, m, _) {
          final v = [for (final x in p) if (m[x.id] != null) m[x.id]!];
          final media = v.isEmpty
              ? '–'
              : '${(v.reduce((a, b) => a + b) / v.length).round()} %';
          return Column(children: [
            Row(children: [
              bloque(const Color(0xFFFFD66B), 'Entrenar', 'mis errores',
                  () async {
                final todos = await buscarEjercicios(p);
                abrir(context, PaginaEntreno(todos
                    .where((e) => pendiente(e.id))
                    .toList()
                  ..shuffle()));
              }),
              bloque(const Color(0xFFD7E8CD), media, 'precisión',
                  () => alCambiar!(1)),
            ]),
            Row(children: [
              bloque(const Color(0xFFD7E8CD), 'Analizar', 'en cola',
                  () => abrir(context, PaginaCola(p))),
              bloque(const Color(0xFFFFB9A8), 'Patrones', 'puntos débiles',
                  () => alCambiar!(2)),
            ]),
          ]);
        },
      );

  Widget bloque(Color color, String grande, String texto, VoidCallback f) =>
      Expanded(
        child: Card(
          color: color,
          child: InkWell(
            borderRadius: BorderRadius.zero,
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(grande,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    Text(texto),
                  ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cabecera = alCambiar == null ? null : panel(context);
    if (p.isEmpty) return const Center(child: Text('No hay partidas'));
    int cuenta(String r) => p.where((x) => x.resultado == r).length;
    return Column(children: [
      Text('${cuenta('Victoria')} victorias, ${cuenta('Tablas')} tablas, '
          '${cuenta('Derrota')} derrotas'),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: p.length + (cabecera == null ? 0 : 1),
          itemBuilder: (context, i) {
            if (cabecera != null && i == 0) return cabecera;
            final x = p[cabecera == null ? i : i - 1];
            return Card(child: ListTile(
              onTap: () => abrir(context, PaginaPartida(x)),
              trailing: ValueListenableBuilder<Map<String, int>>(
                valueListenable: precisiones,
                builder: (context, m, _) =>
                    Text(m[x.id] == null ? '' : '${m[x.id]} %'),
              ),
              leading: Icon(Icons.circle,
                  color: x.resultado == 'Victoria'
                      ? Colors.green
                      : x.resultado == 'Derrota'
                          ? Colors.red
                          : Colors.grey),
              title: Text('${x.resultado} contra ${x.rival}'),
              subtitle: Text('${x.blancas ? 'Blancas' : 'Negras'}, ${x.ritmo}, '
                  '${x.fecha.day}/${x.fecha.month}/${x.fecha.year}'),
            ));
          },
        ),
      ),
    ]);
  }
}
