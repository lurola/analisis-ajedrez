import 'package:flutter/material.dart';
import 'inicio.dart';

const fondo = Color(0xFFF8FAF0);

void main() {
  final redondo =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  runApp(MaterialApp(
    title: 'Análisis de partidas',
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF446732),
      scaffoldBackgroundColor: fondo,
      appBarTheme: const AppBarTheme(backgroundColor: fondo),
      cardTheme: CardThemeData(
          color: Colors.white, elevation: 0, shape: redondo),
      chipTheme: ChipThemeData(shape: redondo),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              shape: redondo, minimumSize: const Size(120, 50))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              shape: redondo,
              minimumSize: const Size(120, 50))),
    ),
    home: const Inicio(),
  ));
}
