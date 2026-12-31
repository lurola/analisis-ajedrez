import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/analizador.dart';
import 'package:analisis_ajedrez/datos/ejercicios.dart';
import 'package:analisis_ajedrez/datos/repasos.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';
import 'package:analisis_ajedrez/pantallas/entreno.dart';

class ListaEjercicios extends StatelessWidget {
  final List<Partida> partidas;
  const ListaEjercicios(this.partidas, {super.key});

  String estado(String id) {
    final r = repasos.value[id];
    if (r == null) return 'pendiente';
    if (pendiente(id)) return 'toca repasar';
    final horas = DateTime.fromMillisecondsSinceEpoch(r.cuando)
        .difference(DateTime.now())
        .inHours;
    return 'vuelve en ${(horas / 24).ceil()} d';
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, int>>(
        valueListenable: precisiones,
        builder: (context, _, __) => FutureBuilder<List<Ejercicio>>(
          future: buscarEjercicios(partidas),
          builder: (context, s) {
            final lista = s.data ?? const <Ejercicio>[];
            if (lista.isEmpty) {
              return const Center(child: Text('Analiza antes algunas partidas'));
            }
            return ValueListenableBuilder<Map<String, Repaso>>(
              valueListenable: repasos,
              builder: (context, _, __) => Column(children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                      '${lista.where((e) => pendiente(e.id)).length} '
                      'para hoy de ${lista.length}'),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: lista.length,
                    itemBuilder: (context, i) {
                      final e = lista[i];
                      final campos = e.fen.split(' ');
                      final toca = pendiente(e.id);
                      return Card(
                        child: ListTile(
                          leading: Icon(
                              toca
                                  ? Icons.radio_button_unchecked
                                  : Icons.check_circle,
                              color: toca ? Colors.orange : Colors.green),
                          title: Text('Contra ${e.rival}'),
                          subtitle: Text('Jugada ${campos.last}, '
                              '${campos[1] == 'w' ? 'blancas' : 'negras'}, '
                              '${estado(e.id)}'),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PaginaEntreno([e]))),
                        ),
                      );
                    },
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
