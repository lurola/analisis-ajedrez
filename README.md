# ♞ Análisis de Ajedrez: analiza tus partidas de chess.com con Stockfish

[![Generar APK](https://github.com/lurola/analisis-ajedrez/actions/workflows/apk.yml/badge.svg)](https://github.com/lurola/analisis-ajedrez/actions/workflows/apk.yml)
![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter)
![Stockfish](https://img.shields.io/badge/motor-Stockfish-446732)

App Android hecha con **Flutter** que descarga tus últimas 100 partidas de **chess.com**, las analiza con **Stockfish en el propio móvil** y convierte tus errores en **ejercicios de entrenamiento**.

> **In English:** a Flutter Android app that downloads your latest chess.com games, analyzes them on-device with Stockfish and turns your mistakes into training puzzles. The interface is in Spanish.

## Funciones

### Partidas y análisis
- Descarga incremental: solo pide las partidas nuevas y funciona sin conexión con las guardadas.
- Filtro por ritmo (bullet, blitz, rapid, daily).
- Análisis partida a partida o **en cola** (últimas 10 o 20).
- Marcas de inexactitud `?!`, error `?` y error grave `??`.
- **Explicación del error** en lenguaje claro: material perdido, mate, ataque doble u oportunidad desaprovechada.
- Mejor jugada con pieza sombreada y continuación de varios movimientos.
- Barra de evaluación, gráfica de la partida, precisión estimada y notación española.
- Movimiento libre de piezas para probar variantes.

### Entrenamiento
- Ejercicios creados a partir de **tus propios errores**.
- Modo **pista**, que señala la pieza candidata.
- Acepta jugadas casi tan buenas como la del motor.
- **Repaso espaciado**: 3, 7, 21 y 60 días.
- Listado de ejercicios con su estado.

### Estadísticas y patrones
- Resultados por color, ritmo y apertura, y cómo pierdes.
- Tu fase débil (apertura, medio juego o final), con entrenamiento directo.
- Aperturas donde fallas antes y piezas que pierdes tras un error.

## Instalación

No hace falta ordenador: GitHub Actions genera el APK.

1. Haz un *fork* del repositorio.
2. Crea una clave de firma propia y guárdala en el secreto `DEBUG_KEYSTORE_BASE64` (**Settings > Secrets and variables > Actions**):

   ```bash
   keytool -genkeypair -keystore debug.keystore -storetype PKCS12 \
     -storepass android -keypass android -alias androiddebugkey \
     -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=yo"
   base64 -w0 debug.keystore
   ```

3. En **Actions**, ejecuta **Generar APK**.
4. Descarga el artefacto `apk`, descomprímelo e instálalo. Solo para móviles **arm64**.

La clave es de depuración: sirve para uso personal, no para publicar en una tienda.

## Uso
Escribe tu usuario de chess.com, abre una partida y pulsa **Analizar con Stockfish**. Cuando haya partidas analizadas, aparecerán tus ejercicios y patrones.

## Arquitectura

```
lib/
├── dominio/    # Modelos y reglas de análisis
├── datos/      # chess.com, motor, almacenamiento y repaso
├── pantallas/  # Interfaz
└── widgets/    # Tablero, gráfica y componentes
test/           # Tests unitarios y de widgets
```

Cada compilación ejecuta `flutter analyze` y `flutter test` con cobertura.

## Privacidad
Los datos se guardan solo en el móvil. La app se conecta a la API pública de chess.com y no usa cuentas ni contraseñas.

## Hoja de ruta
- [ ] Copia de seguridad de análisis y ejercicios
- [ ] Análisis automático de partidas nuevas
- [ ] Evolución de precisión y Elo
- [ ] Migración a `material_ui`
- [ ] Firma de publicación y versiones fijadas

## Contribuir
Las ideas y los errores son bienvenidos en *Issues*.

## Créditos
- [Stockfish](https://stockfishchess.org), motor de ajedrez bajo licencia GPL v3.
- [API pública de chess.com](https://www.chess.com/news/view/published-data-api).

Proyecto independiente, sin relación con chess.com.
