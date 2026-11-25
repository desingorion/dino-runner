# Dino Runner Kids 3D — La Ruta Arcoíris

Versión **2.0.0-preview.2**. Historia integrada de 17 capítulos, seis temas musicales, nuevos efectos, modelos externos y volumen configurable. Consulta [VERSION_2.md](VERSION_2.md) para cambios, controles y regeneración del audio.

La revisión visual incorpora 31 modelos GLB CC0 de Kenney, tres por mundo, controles persistentes de volumen en menú, HUD y pausa, y un HUD compacto cuyo aviso inicial desaparece sin tapar la carrera. Consulta [ASSET_SELECTION.md](ASSET_SELECTION.md) para archivos, pesos, triángulos y uso.

## Base: Edición Studio

## Novedades de la edición Misiones

- **17 misiones**, una por mundo, con objetivos claros: recorrer distancia, reunir monedas, esquivar obstáculos, usar el turbo y contrarreloj, más un objetivo **extra** (sin chocar, terminar a tiempo o monedas) que duplica la recompensa.
- Objetivo al comenzar, progreso y cronómetro durante la carrera y pantalla de **¡Misión completada!** con confeti. Tras la misión 17 el juego sigue en el Reino Infinito con metas mayores.
- Selector de misiones desbloqueadas en el menú principal.
- Nuevos obstáculos: tronco para saltar (desde el mundo 2) y pelota saltarina (desde el mundo 6); 9 variantes visuales según el mundo (tocón, cactus, pico de hielo, seta, lava, cristal, coral, hueso y columna).
- **Pausa**: Enter alterna pausa/reanudar (también Esc y P), botón naranja visible para ratón y pantalla táctil. Menú: Continuar, Reiniciar misión y Menú principal.
- Identidad visual propia para cada uno de los 17 mundos: cielo, niebla, sol, luz ambiental, decorado, bordillos, montañas lejanas, nubes y partículas ambientales (nieve, brasas, luciérnagas, burbujas...). Dos mundos nocturnos con elementos luminosos.
- Escudo arcoíris de inmunidad, estelas de turbo, destellos al recoger monedas y polvo del color de cada pista. Cámara con arco en la transición, inercia, inclinación y retroceso con turbo.
- Rendimiento: decorado con MultiMesh, mallas y materiales compartidos y sombras de 2 cortes. Detalles en `ASSET_CREDITS.md` para los recursos usados.

## Mejoras visuales de esta edición

- Dinosaurio original modelado en Blender: anatomía estilizada, expresión, ojos ámbar, cresta, garras y materiales diferenciados.
- Seis familias de decoración 3D: pinos por capas, vegetación de jungla, cristales, cactus, rocas y ruinas.
- Atmósfera, cielo, niebla y paletas específicas para los biomas.
- Pista con bordes luminosos y marcas de velocidad.
- Iluminación principal y de relleno, tonemapping ACES, contraste y saturación ajustados.
- Partículas de polvo y estelas de turbo; monedas con aro metálico.
- Fuente editable del dinosaurio incluida en `source_assets/dino_professional.blend` dentro del paquete del proyecto.

Corredor infinito 3D para Godot 4.7+ (versión estándar, no .NET). Proyecto completo, editable y sin dependencias externas.

## Jugar

- **Windows:** ejecuta `build/DinoRunnerKids3D.exe`.
- **Godot:** importa `project.godot` y pulsa **F5**.

## Controles

| Acción | Teclas |
|---|---|
| Saltar (salto variable) | Espacio / ↑ / W |
| Movimiento lateral | ← → / A D |
| Turbo | Mantener Shift |
| Pausa / reanudar | Enter / Esc / P o botón naranja (II) |

## Novedades

- Turbo con velocidad ×1,55, energía recargable y recarga extra al recoger monedas.
- Puertas de turbo periódicas: debes cruzarlas acelerando; otorgan 300 puntos y energía completa.
- Secuencias y arcos de monedas; verdes, moradas y doradas con recompensas distintas.
- Obstáculos gigantes y barras móviles, además de cactus y rocas.
- 17 mundos con nombre, paleta y dificultad propios.
- Salto variable, aceleración lateral, coyote time y búfer de salto.
- Música original de 150 BPM y siete efectos de sonido integrados.
- Registro de jugador, récord persistente y ranking local de cinco posiciones.
- Interfaz adaptada con medidores de turbo e inmunidad y avisos de desafío.
- Pista reciclada y recursos compartidos para mantener un coste de memoria acotado.

## Persistencia

El nombre, récord, monedas acumuladas, misiones desbloqueadas y ranking se guardan en `user://dino_runner.cfg`.

## Pruebas

Con Godot disponible en PATH:

```sh
godot --headless --path . -- --smoke-test
godot --path . -- --visual-test
godot --path . --disable-vsync -- --perf-test --label=prueba
```

Los resultados se guardan en `tests/results.json`; las capturas y la medición de rendimiento, en `user://captures/` y `user://perf_*.png`. Las pruebas usan `user://dino_runner_test.cfg` para no tocar el récord real.

## Estructura

- `scripts/config/game_config.gd`: balance, monedas, velocidad y mundos.
- `scripts/autoload/`: estado, persistencia, desafíos y audio.
- `scripts/player/`: movimiento y animación.
- `scripts/world/`: generación, reciclaje, obstáculos y monedas.
- `scripts/ui/`: menú, HUD, pausa, resultados y ranking.
- `assets/audio/`: música y efectos WAV originales.
- `tests/`: pruebas automatizadas y validación visual.

## Exportar

Incluye el preajuste **Windows Desktop**. En Godot: Proyecto → Exportar → Windows Desktop → Exportar proyecto.
