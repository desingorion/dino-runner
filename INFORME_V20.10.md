# Dino Runner 3D V20.10

## Dino

- Recupera el modelo clásico de V20.6 con cuerpo, cabeza y extremidades de bloques.
- Elimina la pieza clara del abdomen que parecía una panza.
- Reduce ligeramente el volumen del torso.
- Añade una boca fina, fosas nasales y reflejos discretos en los ojos.
- El modelo completo está guardado en `scenes/player/player.tscn` y se puede ver y editar directamente en Godot.
- Conserva animaciones, colisiones, alas, fuego, tamaño gigante y colores de poderes.
- Conserva el brillo nocturno de V20.9: color `Color8(95, 255, 190)`, emisión normal `1.4` y emisión feroz `2.4`.

## Registro inicial

- Nueva tarjeta de corredor con inicial, nombre y saludo sincronizados.
- Selector integrado para los 20 mundos.
- Botón principal y controles secundarios reorganizados.
- Tabla de cinco récords con columnas separadas para nombre y puntos.
- Los campos, el botón y la tabla permanecen dentro del panel a 1280 × 720.

## Verificación

Se aprobaron 90 comprobaciones automáticas:

- 15 del dino clásico y el registro.
- 23 de los aviones y sus disparos.
- 29 de la jugabilidad completa.
- 8 del movimiento de los monumentos de CDMX.
- 15 de la geometría de CDMX.

El aviso de una instancia de audio al cerrar algunas pruebas ya existía en versiones anteriores y no produjo fallos durante la partida.
