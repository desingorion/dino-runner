# Dino Runner 3D — La Ruta Arcoíris
## Versión 2.0.0-preview.2
Primera edición jugable de historia y audio sobre el commit bc90819d329b05971e38edaa6ba48ab2fc92ff99.

## Premisa
Brin quiere llegar a una fiesta que conecta 17 mundos. Pero los sellos del mapa se dispersaron cuando el carrito de Rulo estornudó confeti. Con Luma como guía, Brin sigue las pistas, junta monedas de luz y reúne los sellos. Las monedas alimentan las luces de la ruta; las moradas y doradas crean un escudo arcoíris. El turbo impulsa el viaje y abre puertas que necesitan una ráfaga de energía. Los obstáculos son juguetes y decoraciones fuera de lugar. Si el reloj termina, pueden volver a intentarlo. Al reunir los sellos, empieza la fiesta y aparecen nuevos caminos.

## Personajes
- Brin: dinosaurio curioso, generoso y feliz de saltar por sus amigos.
- Luma: luciérnaga guía; cuenta pistas con bromas y frases cortas.
- Rulo: organizador despistado que parece causar problemas; solo quería invitar a todos.

## Hilo conductor
Los sellos y las huellas del carrito enlazan las misiones. En la misión 9 descubrimos la buena intención de Rulo. En la 10 se une al grupo. Las misiones 11–15 preparan la fiesta; en la 16 se abre la gran puerta y en la 17 se enciende la ruta. Después se usan textos nuevos de exploración infinita, sin volver a presentar a Rulo como un misterio.

## Incluido
- 17 capítulos en scripts/config/dino_story.gd, con límites de caracteres verificados.
- Introducción, guía, éxito, extra, reintento y enlace narrativo integrados.
- La pantalla de éxito espera al jugador, sin avanzar a los seis segundos.
- Se conservan exactamente las 17 definiciones de objetivos y recompensas.
- Seis temas musicales por mundo con transición de 0.6 s y loops por muestras.
- Monedas verde, morada y dorada con sonidos diferenciados; salto, turbo y arpegio de cambio.
- Jingles de misión, desbloqueo y reintento. El desbloqueo suena después del jingle de victoria solo si se abrió una misión nueva.
- Modelo original del dinosaurio y recursos originales preservados.

## Música
Todos los temas tienen 16 compases en 2/4. Esta elección mantiene cada WAV debajo de 700,000 bytes a 22,050 Hz, mono y PCM16. Un tema de 16 compases en 4/4 no cabe en ese límite a 120–160 BPM.
Motivo común original: grados 1–3–5–6–5–3–2–1. Secciones de cuatro compases con energía 80%, 92%, 100%, 88%; bajo en negras, melodía en corcheas y percusión suave. Eco circular para conservar las colas al repetir.

| Tema | Mundos | BPM | Tonalidad | Acordes | Timbre |
|---|---|---:|---|---|---|
| Pradera | 1, 5 | 128 | Do mayor | C–G–Am–F | Flauta sintética cálida |
| Desierto | 2, 8, 10 | 136 | Re mayor | D–A–Bm–G | Cuerda pulsada sintética |
| Agua | 3, 7 | 144 | Fa mayor | F–C–Dm–Bb | Marimba de burbujas |
| Hielo | 4, 14 | 132 | Sol mayor | G–D–Em–C | Campanas suaves |
| Volcán | 6, 11 | 152 | La mayor | A–E–F#m–D | Sintetizador redondo |
| Fantasía | 9, 12, 13, 15, 16, 17 | 160 | Si mayor | B–F#–G#m–E | Celesta sintética |

Audio nuevo: 4,088,772 bytes. Cada loop: 529,244–661,544 bytes. Pico: -3 dBFS. Mayor diferencia entre última y primera muestra: 0.003723 (límite solicitado: 0.05).
El archivo antiguo turbo_loop.wav sigue en el proyecto como recurso anterior, pero no se reproduce: aun contándolo, todo el audio ocupa menos de 5 MB.
Para regenerar: desde la raíz del proyecto ejecutar `python tools/generate_audio.py`. No requiere instalaciones adicionales.

## Probar
- Windows: abrir DinoRunner_RutaArcoiris_V2.exe en el paquete de Windows.
- Editor: importar project.godot con Godot 4.7.2 o posterior y pulsar F5.
- Controles: Espacio/↑/W para saltar, ←→/A D para moverse, Shift para turbo y Enter/Esc/P para pausa.
- Validación funcional: `godot --path . -- --smoke-test`.
- Validación de historia/audio: `godot --path . -- --story-test`.
Los argumentos de prueba usan dino_runner_test.cfg; la partida normal conserva dino_runner.cfg y el mismo nombre de aplicación.

## Revisión visual y controles de audio
- 31 modelos GLB del Nature Kit de Kenney, CC0 y aptos para uso comercial.
- Tres assets reales por cada uno de los 17 mundos, integrados en la generación de pista.
- Selección completa: 371,131 bytes; máximo 564 triángulos por pieza.
- La geometría procedural se conserva como relleno eficiente y los modelos sustituyen parte de los props repetitivos.
- Botones de bajar, subir y silenciar sonido en menú, HUD y pausa.
- Volumen guardado entre sesiones en `user://dino_audio.cfg`.
- HUD compacto para conservar visible la pista: la introducción es ahora una franja de dos líneas que desaparece en 1.5 segundos y no repite los objetivos.

La tabla completa de assets, archivos, pesos, polígonos y prioridades está en `ASSET_SELECTION.md`.
