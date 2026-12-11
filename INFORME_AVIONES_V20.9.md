# Aviones y fuego enemigo — V20.9

## Cambio

Cada oleada de aviones de los mundos 4 y 20 trae dos aviones donde antes había uno. Se mantienen las demás oleadas y sus intervalos. Los dos aparecen separados por 6 unidades horizontales y 4 verticales. Se conserva el límite total de 96 obstáculos.

Solo disparan aviones vivos que están delante del dino y visibles en la cámara. Una luz amarilla crece durante 0.4 s antes del disparo. Apuntan al centro del dino al disparar, usando una velocidad calculada respecto al avance del escenario. Después no corrigen su trayectoria; el jugador puede esquivar con las flechas. Destruir un avión durante el aviso cancela su disparo.

Las balas son azul claro con borde oscuro, distinguibles de las bolas naranjas del dino. Tienen sonido propio y colisión barrida relativa al jugador, incluso cuando este cambia de altura. Respetan las reglas de daño y protección existentes. Pausar congela balas y avisos; AUDIO silencia sus efectos. Al salir del mundo, terminar la partida o volver al menú se limpian los proyectiles.

## Verificación

- 23 comprobaciones nuevas aprobadas: cantidad exacta de aviones por ciclo en ambos mundos, separación de parejas, aviso previo y duración, disparo, trayectoria fija, esquiva, daño, protección, pausa, silencio, límite de 48 proyectiles, reutilización, limpieza entre mundos, ausencia de disparos fuera de pantalla o por detrás, cancelación al destruir el avión y fin de partida.
- 29 comprobaciones anteriores del juego aprobadas, incluida batalla sostenida durante 60 segundos simulados.
- 8 comprobaciones de movimiento de CDMX aprobadas.
- 15 comprobaciones de geometría de CDMX aprobadas.
- Vista real del mundo 20: dos aviones disparando y movimiento vertical mediante la acción de flecha arriba. Capturas antes y después del disparo.

Total: **75 comprobaciones automáticas aprobadas**. Los tests deterministas de trayectoria desactivan la interpolación de la cámara únicamente en el escenario de prueba para consultar su posición sin esperar un fotograma de render.

## Medición con render real

Godot 4.7.2 oficial, Intel UHD Graphics 630, Compatibility / OpenGL 3.3, 1280 × 720, MSAA 2×, VSync y límite de 60 FPS, audio y fuego del dino activados. Por mundo se midieron 719 fotogramas después de 121 iniciales. Se observaron disparos enemigos reales durante ambas mediciones. Las pruebas no usan headless ni fixed-fps para medir el render.

| Mundo | FPS medios | P95 ms | P99 ms | Máximo ms | Disparos enemigos | Draw calls máx. |
|---|---:|---:|---:|---:|---:|---:|
| 4 | 59.4 | 18.43 | 19.67 | 57.32 | 3 | 302 |
| 20 | 58.6 | 19.72 | 25.46 | 64.85 | 7 | 329 |

Se observaron caídas puntuales; estas muestras no garantizan 60 FPS constantes en todos los equipos. Los proyectiles y avisos no alternan su visibilidad para parpadear: las balas permanecen visibles durante su trayecto y los avisos crecen suavemente. Se mantiene la interpolación de física del juego y se reinicia al reutilizar cada proyectil.

El entorno de verificación restringe los logs y la caché de shaders en AppData, por lo que Godot imprime avisos de permisos. Se conserva un aviso previo de una instancia de audio al cerrar algunas pruebas; no se detectaron errores de scripts durante las partidas.

## Repetir

```text
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 res://tests/test_enemy_fire.tscn
godot --headless --path . --fixed-fps 60 res://tests/test_v20_7.tscn
godot --headless --path . --fixed-fps 60 res://tests/test_cdmx_motion.tscn
godot --headless --path . res://tests/test_cdmx.tscn
godot --path . --resolution 1280x720 res://tests/visual_benchmark.tscn -- world=4 frames=840 output=res://work/flight4
godot --path . --resolution 1280x720 res://tests/visual_benchmark.tscn -- world=20 frames=840 output=res://work/flight20
```

La carpeta `work/` debe existir para guardar las mediciones. No se incluye en las entregas.
