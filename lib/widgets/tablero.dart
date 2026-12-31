import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';

class Tablero extends StatelessWidget {
  final String fen;
  final bool blancas;
  final String? anterior, fantasma; // fantasma: "d1b3"
  final String? origen, pista;
  final void Function(String)? alTocar;
  const Tablero(this.fen,
      {super.key,
      required this.blancas,
      this.anterior,
      this.fantasma,
      this.origen,
      this.pista,
      this.alTocar});

  @override
  Widget build(BuildContext context) {
    final juego = ch.Chess.fromFEN(fen);
    final previo = anterior == null ? null : ch.Chess.fromFEN(anterior!);
    final lado = (MediaQuery.of(context).size.width - 24) / 8;
    final coordenada = TextStyle(
        fontSize: lado * 0.22,
        fontWeight: FontWeight.bold,
        color: Colors.black87);
    const simbolos = {'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟'};
    // Se tiñe con filtro: Android pinta el peón como emoji.
    Widget figura(String tipo, Color color) => ColorFiltered(
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          child: Text('${simbolos[tipo]}\uFE0E',
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: lado * 0.7, color: Colors.black)),
        );
    final rejilla = GridView.count(
      crossAxisCount: 8,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      children: List.generate(64, (i) {
        final k = blancas ? i : 63 - i;
        final casilla = '${'abcdefgh'[k % 8]}${8 - k ~/ 8}';
        final sombra = fantasma?.substring(2, 4) == casilla;
        final azul = sombra ||
            fantasma?.substring(0, 2) == casilla ||
            origen == casilla;
        final pieza = juego.get(sombra ? fantasma!.substring(0, 2) : casilla);
        final antes = previo?.get(casilla);
        final movida = previo != null &&
            fantasma == null &&
            (antes?.type != pieza?.type || antes?.color != pieza?.color);
        final blanca = pieza?.color == ch.Color.WHITE;
        final tipo = sombra && fantasma!.length == 5
            ? fantasma![4]
            : pieza?.type.name;
        return GestureDetector(
          onTap: alTocar == null ? null : () => alTocar!(casilla),
          child: Container(
            decoration: BoxDecoration(
              color: pista == casilla && !azul
                  ? const Color(0xFFFFB74D)
                  : azul
                  ? const Color(0xFF82C7E8)
                  : movida
                      ? const Color(0xFFF6F669)
                      : (k ~/ 8 + k % 8).isEven
                          ? const Color(0xFFEEEED2)
                          : const Color(0xFF769656),
              border: Border.all(color: Colors.black38, width: 0.5),
            ),
            child: Stack(children: [
              if (tipo != null)
                Opacity(
                  opacity: sombra ? 0.5 : 1,
                  child: Center(
                    child: Stack(children: [
                      if (blanca)
                        for (final d in const [
                          Offset(-1.2, 0),
                          Offset(1.2, 0),
                          Offset(0, -1.2),
                          Offset(0, 1.2)
                        ])
                          Transform.translate(
                              offset: d, child: figura(tipo, Colors.black)),
                      figura(tipo, blanca ? Colors.white : Colors.black),
                    ]),
                  ),
                ),
              if (i % 8 == 0)
                Positioned(
                    left: 2, top: 1, child: Text(casilla[1], style: coordenada)),
              if (i >= 56)
                Positioned(
                    right: 2,
                    bottom: 0,
                    child: Text(casilla[0], style: coordenada)),
            ]),
          ),
        );
      }),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: rejilla,
    );
  }
}
