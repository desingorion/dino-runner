# Movimiento de CDMX — V20.8.1

## Causa y corrección

En V20.8, la posición horizontal de cada monumento se calculaba como `camera.position.x + offset - sin(tiempo)`. Eso mantenía los cuatro en casi las mismas posiciones de pantalla aunque el dino avanzara, y daba la impresión de que lo acompañaban.

V20.8.1 utiliza un origen de recorrido capturado una vez al entrar al mundo 19 y la distancia realmente recorrida. El paralaje da a cada monumento una velocidad de retroceso relativa al corredor. La cámara solo se consulta para comprobar que un objeto ha salido por completo de la vista y que su nueva posición está fuera de la pantalla.

Las posiciones iniciales están separadas a lo largo del recorrido; no se presentan los cuatro como una fila fija. Se conserva el modelo 3D de cada monumento. Al detenerse el recorrido, se detienen también los monumentos: ya no hay balanceo automático.

## Verificación

- **8 pruebas de movimiento aprobadas**: separación inicial, retroceso relativo al corredor, independencia ante cambios de cámara/zoom, ausencia de oscilación por tiempo, reciclaje individual completamente fuera de la pantalla, reinicio y entrada/salida de CDMX.
- La prueba de movimiento detectó y validó 6 reciclajes durante su simulación.
- **15 pruebas de geometría aprobadas**: arcos, cúpula completa, pilares y límites de superficies.
- **29 verificaciones del juego aprobadas**, incluidos vuelo, fuego, billete, pausa y cambios de mundo.
- Revisión de cuatro fotogramas reales a lo largo de unos nueve segundos de juego: el Ángel pasa por la izquierda y luego entra Revolución. Las capturas son de momentos distintos del mismo recorrido, no de monumentos recolocados para una imagen.
- Arranque del paquete Windows y comprobación del paralaje incluido en el paquete.

Total: **52 verificaciones aprobadas**. Los cuatro monumentos siguen usando 30 superficies y 56.548 triángulos; esta corrección no añade modelos.

## Medición de render

Godot 4.7.2 oficial, Intel UHD Graphics 630, Compatibility / OpenGL 3.3, 1280 × 720, MSAA 2×, audio activado, VSync y límite de 60 FPS. Muestra de 479 fotogramas después de 121 iniciales. No se usa headless ni fixed-fps para esta medición; las capturas se guardan después de medir.

| Medida | Valor |
|---|---:|
| FPS medios | 58.5 |
| P95 | 18.69 ms |
| P99 | 22.43 ms |
| Fotograma máximo | 162.64 ms |
| Draw calls máximas | 416 |

Es una muestra corta de un equipo; se observaron caídas puntuales y no se garantizan 60 FPS constantes. El entorno de prueba restringe la caché de shaders y los logs de Godot en AppData, por lo que se imprimen avisos de permisos ajenos a la lógica del juego.

## Repetir las pruebas

```text
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 res://tests/test_cdmx_motion.tscn
godot --headless --path . res://tests/test_cdmx.tscn
godot --headless --path . --fixed-fps 60 res://tests/test_v20_7.tscn
godot --path . --resolution 1280x720 res://tests/visual_benchmark.tscn -- world=19 frames=600 output=res://medicion_movimiento
```
