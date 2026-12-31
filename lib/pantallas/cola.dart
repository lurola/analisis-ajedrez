import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/analizador.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';

class PaginaCola extends StatefulWidget {
  final List<Partida> partidas;
  const PaginaCola(this.partidas, {super.key});
  @override
  State<PaginaCola> createState() => _PaginaColaState();
}

class _PaginaColaState extends State<PaginaCola> {
  bool activa = false;
  String estado = 'Elige cuántas de las últimas partidas analizar';
  double avance = 0;

  Future<void> analizarLote(int cuantas) async {
    setState(() => activa = true);
    final lote = widget.partidas.take(cuantas).toList();
    try {
      for (var g = 0; g < lote.length && mounted && activa; g++) {
        await analizar(lote[g],
            seguir: () => mounted && activa,
            paso: (e, total) => setState(() {
                  estado = 'Partida ${g + 1} de ${lote.length}, '
                      'posición ${e.length} de $total';
                  avance = (g + e.length / total) / lote.length;
                }));
      }
      if (mounted && activa) {
        setState(() {
          estado = 'Terminado';
          avance = 1;
        });
      }
    } catch (e) {
      if (mounted) setState(() => estado = '$e');
    }
    if (mounted) setState(() => activa = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Analizar en cola')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(estado, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: avance, minHeight: 8),
              const SizedBox(height: 12),
              if (activa)
                FilledButton(
                    onPressed: () => setState(() {
                          activa = false;
                          estado = 'Detenido. Lo analizado queda guardado';
                        }),
                    child: const Text('Detener'))
              else
                Wrap(spacing: 12, children: [
                  for (final n in [10, 20])
                    FilledButton(
                        onPressed: () => analizarLote(n),
                        child: Text('Últimas $n')),
                ]),
              const SizedBox(height: 12),
              const Text('Deja esta pantalla abierta y el móvil cargando.'),
            ]),
          ),
        ),
      );
}
