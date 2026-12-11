# Verificación V20.7

Fecha: 20 de octubre de 2026. Motor: Godot 4.7.2 oficial. GPU: Intel UHD Graphics 630. Resolución: 1280 × 720. Compatibility / OpenGL 3.3, VSync y tope de 60 FPS. Audio activado. Una ejecución por escenario; resultados orientativos, no un ensayo estadístico de todas las máquinas.

## Funciones

- `tests/test_v20_7.tscn`: 29 verificaciones aprobadas, incluidas las cuatro flechas, fuego sostenido, trayectoria desde la boca, colisión barrida a alta velocidad, fuego gigante, sonido, pausa, silencio, transición 4 → 5, CDMX, cuatro tipos de enemigos y batalla sostenida de 60 segundos simulados con objetos acotados.
- `tests/smoke.tscn`: aprobado; interfaz, audio, poderes, plataformas y premios.
- `tests/test_v20_6.tscn`: aprobado; rescate tras zambullida, salto del gigante, brillo de inmunidad, batería y apariencia al morir.
- Arranque del paquete Windows y revisión visual del menú y de los mundos 4, 19 y 20.

## FPS renderizados

Cada recorrido mide 479 fotogramas después de 121 fotogramas iniciales. No se usa headless ni fixed-fps para medir FPS. La lectura y escritura de capturas se realizan después de medir, para no incluir su coste. Los recorridos de vuelo mantienen espacio pulsado; la protección se fuerza solo en el banco de pruebas para que la partida no termine durante la medición.

| Escenario | FPS medios | P95, ms | P99, ms | Máximo, ms | Draw calls máx. |
|---|---:|---:|---:|---:|---:|
| Original V20.6, mundo 4 | 59.5 | 20.4 | 24.2 | 28.8 | 548 |
| V20.7, mundo 4 | 59.2 | 18.4 | 19.1 | 54.5 | 264 |
| V20.7, mundo 19 | 58.9 | 18.3 | 18.8 | 164.5 | 387 |
| V20.7, mundo 20 | 57.2 | 22.6 | 33.3 | 107.4 | 278 |

P95/P99 indican el tiempo de fotograma por debajo del cual queda el 95%/99% de la muestra. 16,7 ms equivale a 60 FPS. Se observaron caídas puntuales; no se afirma que todos los fotogramas alcancen 60 FPS. La comparación con V20.6 es una referencia: el nuevo mundo 4 añade combate y cambia el ritmo de avance.

El entorno de prueba restringe la escritura en AppData: por eso el motor no pudo usar allí su caché de shaders ni el archivo de logs. Los mensajes de permisos del entorno no se contabilizan como errores de lógica, y no se validó la persistencia de récords con escritura real fuera del área de trabajo. La precarga reduce la compilación al aparecer por primera vez los premios y poderes.

## Parpadeo y límites

Se revisaron imágenes reales: se corrigieron las rayas del suelo, el movimiento incorrecto del fondo y la desaparición deliberada del personaje durante la protección. Las capturas no demuestran la ausencia de cualquier artefacto en todo hardware ni sustituyen una sesión humana completa de los 20 mundos. La prueba prolongada es de lógica sin render, no una medición de GPU de una hora.

## Repetir

```text
godot --headless --path . --fixed-fps 60 res://tests/test_v20_7.tscn
godot --headless --path . --fixed-fps 60 res://tests/smoke.tscn
godot --headless --path . --fixed-fps 60 res://tests/test_v20_6.tscn
godot --path . --resolution 1280x720 res://tests/visual_benchmark.tscn -- world=20 frames=600 output=res://medicion20
```

El banco de pruebas no graba puntajes. Los scripts de pruebas anteriores que se conservan como referencia pueden describir las reglas de las versiones antiguas; los tres comandos de validación de arriba son los verificados en esta entrega.

Referencias del motor: [interpolación](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/using_physics_interpolation.html), [optimización 3D](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html).
