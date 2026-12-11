# Dino Runner V19 — Diagnóstico, correcciones y pruebas

Base: copia de `DinoRunner3D_v18_etapaC.zip` (el Excel V16 no se modificó). Motor de pruebas: Godot 4.3 headless.

## 1. Diagnóstico de V18 frente a Excel V16

Comprobado leyendo el código del proyecto (no solo las constantes): una función "existe" solo si algo la llama.

| # | Hallazgo en V18 | Evidencia | Estado en V19 |
|---|---|---|---|
| 1 | Los mundos duraban 15 s (`SECONDS_PER_WORLD = 15`) y el ciclo se repetía | `game_config.gd`, `game_manager.gd` | 60 s, se queda en el 17 |
| 2 | **No había crecimiento**: `set_size_factor()` existía pero nadie lo llamaba | búsqueda de llamadas | +4% acumulativo, escala + hitbox + cámara |
| 3 | `_squash()` no existe (se eliminó en la etapa B); no hay animación que anule la escala | búsqueda | la escala es permanente; sin squash |
| 4 | **No había billetes** (solo 3 monedas de color) | no hay tipos 4-6 | verde 7x, morado VUELO, copa ORO |
| 5 | **No había vuelo**: solo las constantes de entrada/duración | sin lógica de vuelo | vuelo de 45 s |
| 6 | **No había inmunidad**: `activate_invincibility()` sin ninguna llamada | búsqueda | copa ORO = 60 s |
| 7 | Todo choque era muerte (`hit_obstacle` → `end_run`) | `player.gd` | reglas del VBA |
| 8 | No había bloque "?", noche ni escalera topo | no existían | implementados |
| 9 | Paletas genéricas: `palette_for_world()` solo rotaba el tono | `game_config.gd` | 17 paletas del VBA + decoración propia |
| 10 | `ground_segment.gd` (citado en el encargo) no existe desde la etapa B: el suelo lo genera `world_generator.gd` | listado de archivos | sin cambios (no hay nada que corregir) |
| 11 | En el VBA la escalera topo existe (`CrearEscaleraRescate`) pero **nunca se llama**; caer = fin | `Dino.bas` | activada por decisión del usuario |

## 2. Decisiones que difieren del VBA o de tu texto

| Tema | Tu texto | VBA V16 | Qué hice |
|---|---|---|---|
| Duración de cada mundo | 60 s | 15 s | 60 s (V19) |
| Inmunidad del refresco | 60 s | 40 s | 60 s (V19), en `IMMUNITY_SECONDS` |
| Billete morado "ventana de 12 s" | 12 s | **no existe**; 12 s es la aparición del primer billete **verde**. El morado: uno al inicio (columna 14), luego a los 90 s y cada 60-80 s | respeté el VBA; no inventé una ventana |
| Inicio de la noche | segundo 15 | la "Noche" es el 4.º tema (45-60 s) | segundo 15, independiente de los mundos; duración asumida: noche de 30 s en ciclo de 60 s |
| Escalera topo | solo al caer | código muerto | aparece al caer, 5 peldaños hacia delante; la caída cuesta el tamaño (decisión V19, sin esto el agujero no tendría penalización) |
| Crecimiento | `size *= 1.04` | igual, con tope 3× (más allá, cada moneda encoge 4%) | conservé el tope del VBA |

## 3. Archivos modificados / nuevos respecto a la etapa C

Modificados: `project.godot`, `resources/theme.tres`, `scenes/main.tscn`, `scenes/player/player.tscn`, `scenes/ui/hud.tscn`, `scenes/world/coin.tscn`, `scripts/autoload/game_manager.gd`, `scripts/camera/follow_camera.gd`, `scripts/config/game_config.gd`, `scripts/player/player.gd`, `scripts/ui/hud.gd`, `scripts/world/coin.gd`, `scripts/world/obstacle.gd`, `scripts/world/world_environment.gd`, `scripts/world/world_generator.gd`.
Nuevos: `scripts/world/bonus_block.gd`, `scenes/world/bonus_block.tscn`, `scripts/world/world_scenery.gd`, `tests/*`, `README.md`, `CHANGELOG.md`, este informe.
Sin cambios: `scripts/world/sky_platform.gd` (etapa C), menús, `scripts/main.gd`.

## 4. Correcciones realizadas (resumen)
- Todas las reglas viven en `GameManager` (tiempo, tamaño, vuelo, inmunidad, protección, golpes) y todos los números en `GameConfig`; el jugador solo las aplica.
- Un solo cronómetro de partida (`play_time`) que solo corre en PLAYING; vuelo, inmunidad y protección cuentan con él, así que la pausa los congela.
- Un golpe se consume una vez (`_hit` en el obstáculo + protección de 1.5 s).
- Zona libre alrededor del agujero: la mayor entre 14 columnas y 1.8 s de carrera (el salto grande dura 1.76 s); mientras hay un agujero pendiente no salen obstáculos.
- El vuelo no termina sobre un agujero (se alarga hasta 4 s) y al acabar da 1.5 s de protección.
- Contorno oscuro y brillo nocturno en obstáculos para que se vean en cualquier mundo.

## 5. Resultados de las pruebas (ejecutadas en Godot 4.3)

| # | Prueba | Resultado |
|---|---|---|
| 1 | Primer escenario dura 60 s | **OK**: cambio al mundo 2 en 60.02 s (corrida real de 1030 s) |
| 2 | Los 17 mundos duran 60 s | **OK**: inicios en 60, 120, … 960 s (±0.02 s); tras el 17 se queda en el 17 |
| 3 | Pausar congela cronómetros | **OK**: tiempo, vuelo, inmunidad y reloj de mundo sin cambios; reanudan al volver |
| 4 | Crecimiento 4% con 1, 5, 10 y 20 monedas | **OK**: 1.04, 1.2167, 1.4802, 2.1911; escala visual = hitbox = 0.889·tamaño; base en y = 0 |
| 5 | El aterrizaje no cancela el crecimiento | **OK** (y no existe `_squash`) |
| 6 | Los billetes aparecen y funcionan | **OK**: verde → 7× y feroz; morado → vuelo 45 s; copa → inmunidad 60 s; tienen geometría y etiqueta |
| 7 | Billete morado y su "12 s" | **OK con salvedad**: el primer verde sale a los 12.02 s; el morado a los 90.03 s. No hay ventana de 12 s para el morado en el VBA |
| 8 | Vuelo de 45 s | **OK**: 44.983 s medidos (activación 3 fotogramas antes del inicio de la medida) |
| 9 | Subir y bajar en vuelo | **OK**: sube, queda suspendido sin gravedad, baja y se mueve a 9 col/s |
| 10 | Refresco = 60 s de inmunidad | **OK**: 59.983 s; sin penalización durante el efecto |
| 11 | Plataformas cada 40 s | **OK**: 25 eventos en 1030 s, en 40.02, 80.02, 120.02, 160.00… |
| 12 | Escalera topo | **OK**: 31 caídas recuperadas en la corrida larga; prueba dirigida (caída al centro y junto al borde de pantalla): 5 peldaños, mundo detenido, sale fuera del agujero, escalera desaparece, no vuelve a caer |
| 13 | Penalizaciones del VBA | **OK**: >1.1× → 1× + 1.5 s de protección y el obstáculo desaparece; 1× y 1.08× → fin; en vuelo se corta el vuelo; inmune no penaliza; sin doble penalización |
| 14 | El cambio de mundo conserva efectos | **OK**: vuelo, inmunidad, monedas, tamaño y puntos intactos |
| 15 | Reiniciar limpia los estados | **OK**: tamaño, vuelo, inmunidad, protección, monedas, billetes y copas a cero |
| 16 | Sin errores de GDScript ni referencias rotas | **OK**: el juego normal arranca sin errores y los logs de todas las pruebas no tienen errores (salvo el aviso conocido del modo `--script`, ver `tests/README.md`) |

Otras pruebas: noche desde el s 15 hasta el 45 con transición de 3 s; el dino brilla de noche (energía 0.55); la cámara abre la vista al crecer; la velocidad solo cambia por el paso de +0.04 cada 15 s del VBA y no por el cambio de mundo (prueba L5); sin fuga de nodos (365 → 296 nodos entre el segundo 60 y el 1030); un bot que salta obstáculos y agujeros sobrevivió 5 fases de 75 s hasta velocidad máxima (mundos 2, 7, 12, 17 y 17) y otro bot sobrevivió tres vuelos completos de 45 s esquivando obstáculos aéreos.

Conteo: reglas 44 OK, L1 8 OK, L2 5 OK, L3 3 OK, L4 17 OK, L5 1 OK, 0 fallos en la última ejecución de cada una.

## 6. Pendiente y límites conocidos
- **No lo he jugado con teclado y a framerate real.** Las pruebas son automáticas y las capturas, de un renderizador por software. Conviene que pruebes el "feel" del salto, el vuelo y la velocidad.
- Escala asumida: 1 fila = 30 pt y 1 columna = 22.5 pt (el VBA la ajusta a la pantalla).
- Cada 15 s la velocidad sube +4% (regla del VBA) y eso coincide con cada cambio de mundo. Si quieres que no se note, puede suavizarse; lo dejé como en el VBA.
- Regla del VBA: con 1.01× o más el salto es de 7 filas. A velocidad máxima (nivel 2, >375 s) un salto grande dura 1.76 s (50 columnas) y los obstáculos pueden estar a 40 columnas: se resuelve frenando o saltando antes. Es la dificultad original.
- La duración de la noche (30 s por ciclo de 60 s) es una suposición mía.
- La decoración de cada mundo es mía; el VBA solo tiene montañas, sol, nubes y estrellas.
- Sin sonido ni música.
- El agujero se ve como una losa oscura (perspectiva de la cámara); es funcional pero mejorable.
- La corrida larga de 17 mundos (L1) se ejecutó antes de cambiar el texto de una de sus comprobaciones (la de velocidad, que pasó a L5); el código del juego no cambió entre medias.
