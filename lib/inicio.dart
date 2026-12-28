import 'package:flutter/material.dart';
import 'analisis.dart';
import 'chess_com.dart';
import 'cola.dart';
import 'detalle.dart';
import 'entreno.dart';
import 'modelos.dart';
import 'resumen.dart';
import 'tarjetas.dart';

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
                      0 => lista(p, cabecera: panel(p)),
                      1 => estadisticas(p),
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

  // Los cuatro bloques de la pantalla principal.
  Widget panel(List<Partida> p) => ValueListenableBuilder<Map<String, int>>(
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
                abrir(PaginaEntreno(todos
                    .where((e) => !resueltos.value.contains(e.id))
                    .toList()
                  ..shuffle()));
              }),
              bloque(const Color(0xFFD7E8CD), media, 'precisión',
                  () => setState(() => pestana = 1)),
            ]),
            Row(children: [
              bloque(const Color(0xFFD7E8CD), 'Analizar', 'en cola',
                  () => abrir(PaginaCola(p))),
              bloque(const Color(0xFFFFB9A8), 'Patrones', 'puntos débiles',
                  () => setState(() => pestana = 2)),
            ]),
          ]);
        },
      );

  Widget bloque(Color color, String grande, String texto, VoidCallback f) =>
      Expanded(
        child: Card(
          color: color,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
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

  Widget estadisticas(List<Partida> p) {
    if (p.isEmpty) return const Center(child: Text('No hay partidas'));
    int cuenta(String r) => p.where((x) => x.resultado == r).length;
    final derrotas = p.where((x) => x.resultado == 'Derrota').toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      Row(children: [
        Dato('${cuenta('Victoria')}', 'victorias', const Color(0xFFD7E8CD)),
        Dato('${cuenta('Tablas')}', 'tablas', const Color(0xFFFFD66B)),
        Dato('${derrotas.length}', 'derrotas', const Color(0xFFFFB9A8)),
      ]),
      grupo('Por color', p, (x) => x.blancas ? 'Blancas' : 'Negras'),
      grupo('Por ritmo', p, (x) => x.ritmo),
      grupo('Aperturas con blancas', p.where((x) => x.blancas).toList(),
          (x) => x.apertura),
      grupo('Aperturas con negras', p.where((x) => !x.blancas).toList(),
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
          String nombre, List<Partida> p, String Function(Partida) clave) =>
      Tarjeta(nombre, [
        for (final g in agrupar(p, clave).take(6))
          InkWell(
            onTap: () => abrir(Scaffold(
                appBar: AppBar(title: Text(g.key)),
                body: SafeArea(child: lista(g.value)))),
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

  void abrir(Widget pagina) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => pagina));

  Widget lista(List<Partida> p, {Widget? cabecera}) {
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
              onTap: () => abrir(PaginaPartida(x)),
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
