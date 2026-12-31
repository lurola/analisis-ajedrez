import 'package:flutter/material.dart';
import 'package:analisis_ajedrez/pantallas/inicio.dart';

const fondo = Color(0xFFF8FAF0);

void main() {
  final recto =
      RoundedRectangleBorder(borderRadius: BorderRadius.zero);
  runApp(MaterialApp(
    title: 'Análisis de partidas',
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF446732),
      scaffoldBackgroundColor: fondo,
      appBarTheme: const AppBarTheme(backgroundColor: fondo),
      cardTheme: CardThemeData(
          color: Colors.white, elevation: 0, shape: recto),
      chipTheme: ChipThemeData(shape: recto),
      textButtonTheme:
          TextButtonThemeData(style: TextButton.styleFrom(shape: recto)),
      navigationBarTheme: NavigationBarThemeData(indicatorShape: recto),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              shape: recto, minimumSize: const Size(120, 50))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              shape: recto,
              minimumSize: const Size(120, 50))),
    ),
    home: const Inicio(),
  ));
}
