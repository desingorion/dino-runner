# Verificación de arquitectura — V20.8

## Qué cambió

Se reconstruyeron los cuatro monumentos y las fachadas de barrio del mundo 19. Los cambios se concentran en profundidad, proporciones y detalles arquitectónicos. Se conservan los controles y las reglas de V20.7.

Se corrigió también la pérdida de superficies al combinar formas curvas no indexadas con primitivas indexadas: los nuevos arcos y paneles se indexan antes de agruparse. Esto evita que desaparezcan partes de bóvedas y cúpulas.

## Comprobaciones

- **15 comprobaciones geométricas aprobadas:** los dos cruces del Monumento a la Revolución quedan abiertos; la clave del arco sí contiene geometría; los pilares llegan hasta la cornisa; la cúpula se intersecta en 48 direcciones sin paneles ausentes; los cuatro monumentos y las cuatro variantes de edificios conservan límites de superficies.
- **29 comprobaciones funcionales de V20.7 aprobadas**, con el nuevo escenario cargado: vuelo, fuego, colisiones, billete, pausa, silencio, mundos y batalla sostenida.
- Revisión renderizada de la galería de monumentos y del escenario durante el juego. La galería muestra las estructuras con luz neutra para que se aprecien sus formas.
- Arranque del nuevo paquete Windows comprobado.

Los cuatro monumentos tienen 30 superficies y 56.548 triángulos. Se agrupan una vez al cargar; no se reconstruyen por fotograma. La arquitectura es decorativa y no añade colisiones al recorrido.

## FPS reales del mundo 19

Godot 4.7.2, OpenGL Compatibility, Intel UHD Graphics 630, ventana 1280 × 720, MSAA 2×, VSync y límite de 60 FPS, audio activado.

| Medida | Resultado |
|---|---:|
| FPS medios | 58.8 |
| Tiempo medio | 17.02 ms |
| P95 | 18.34 ms |
| P99 | 21.23 ms |
| Fotograma más lento | 148.96 ms |
| Draw calls máximas de toda la escena | 460 |

Se midieron 479 fotogramas tras 121 fotogramas iniciales, sin `headless` ni `fixed-fps`. La captura se escribió después de medir. Se forzó protección en el banco de pruebas para evitar el fin de partida. Es una muestra corta en un equipo, no una garantía de 60 FPS constantes: hubo una caída puntual al aparecer un poder.

El entorno de ejecución no permite escribir la caché de shaders ni los logs en AppData. Los avisos de permisos del motor proceden de esa restricción. No se volvió a medir el rendimiento de los demás mundos porque la modificación se centra en CDMX.

## Repetir

```text
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/test_cdmx.tscn
godot --headless --path . --fixed-fps 60 res://tests/test_v20_7.tscn
godot --path . --resolution 1280x720 res://tests/visual_benchmark.tscn -- world=19 frames=600 output=res://cdmx_medicion
godot --path . --resolution 1920x1080 res://tests/cdmx_preview.tscn
```

Referencias visuales y arquitectónicas utilizadas: [INBAL — Bellas Artes](https://inba.gob.mx/recinto/1/palacio), [INAH — Columna de la Independencia](https://catalogonacionalmhi.inah.gob.mx/consulta_publica/detalle/12713), [INAH — Gaceta de Museos](https://revistas.inah.gob.mx/index.php/gacetamuseos/article/download/1145/1097/1995). No se redistribuyen imágenes de esos sitios.
