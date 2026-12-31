import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/datos/chess_com.dart';
import 'package:analisis_ajedrez/datos/analizador.dart';
import 'package:analisis_ajedrez/dominio/modelos.dart';
import 'package:analisis_ajedrez/pantallas/vista_partidas.dart';
import 'package:analisis_ajedrez/pantallas/vista_estadisticas.dart';
import 'package:analisis_ajedrez/pantallas/patrones.dart';
import 'package:analisis_ajedrez/pantallas/lista_ejercicios.dart';

const usuarioInicial = 'lurola';

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final campo = TextEditingController(text: usuarioInicial);
  late Future<List<Partida>> futuro = traer(usuarioInicial);

  String? ritmo; // null = todos
  int pestana = 0;
  bool buscar = false;

  Future<List<Partida>> traer(String usuario) async {
    final p = await ultimasPartidas(usuario);
    await cargarPrecisiones(p);
    return p;
  }

  void cargar() => setState(() {
        ritmo = null;
        futuro = traer(campo.text);
      });

  Future<List<Partida>> filtradas() async => (await futuro)
      .where((x) => ritmo == null || x.ritmo == ritmo)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(pestana == 0
            ? '¡Hola, ${campo.text}!'
            : const ['Estadísticas', 'Patrones', 'Ejercicios'][pestana - 1]),
        actions: [
          IconButton(
              tooltip: 'Cambiar usuario',
              icon: const Icon(Icons.person_search),
              onPressed: () => setState(() => buscar = !buscar)),
          IconButton(icon: const Icon(Icons.refresh), onPressed: cargar)
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: pestana,
        onDestinationSelected: (n) => setState(() => pestana = n),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list), label: 'Partidas'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart), label: 'Estadísticas'),
          NavigationDestination(icon: Icon(Icons.insights), label: 'Patrones'),
          NavigationDestination(
              icon: Icon(Icons.fitness_center), label: 'Ejercicios'),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          if (buscar)
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: campo,
                onSubmitted: (_) => cargar(),
                decoration: const InputDecoration(
                    labelText: 'Usuario de chess.com'),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<Partida>>(
              future: futuro,
              builder: (context, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) return Center(child: Text('${s.error}'));
                final todas = s.data!;
                final p = todas
                    .where((x) => ritmo == null || x.ritmo == ritmo)
                    .toList();
                return Column(children: [
                  Wrap(spacing: 8, children: [
                    for (final r in <String?>[
                      null,
                      ...todas.map((x) => x.ritmo).toSet()
                    ])
                      ChoiceChip(
                        label: Text(r ?? 'todos'),
                        selected: ritmo == r,
                        onSelected: (_) => setState(() => ritmo = r),
                      ),
                  ]),
                  Expanded(
                    child: switch (pestana) {
                      0 => VistaPartidas(p,
                          alCambiar: (n) => setState(() => pestana = n)),
                      1 => VistaEstadisticas(p),
                      2 => Patrones(p),
                      _ => ListaEjercicios(p),
                    },
                  ),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}
