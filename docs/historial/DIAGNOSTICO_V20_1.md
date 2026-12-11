# Diagnóstico V20.1

Validación realizada con Godot 4.7.2 en modo headless.

## Correcciones verificadas

- El umbral rojo se mantiene en 6.5x: las monedas no cambian el color; el estado gigante 7x sí, incluidas patas y placas.
- La noche usa emisión 3.5×: verde fosforescente en estado normal y rojo fosforescente en estado gigante.
- La inmunidad usa un único temporizador de 20 segundos; su panel aparece/desaparece con fade, parpadea en los últimos 5 s y el dino muestra un aura.
- La botella morada no contiene texto y el generador limita su aparición a una por mundo.
- Los hoyos aparecen desde 9 s y luego cada 14-18 s, con anchos de 4.5, 6 o 7.5 columnas.
- Las plataformas duran 15 s, reciben un aspecto por bioma, parpadean los últimos 3 s y caen al desaparecer.
- Los obstáculos conservan silueta de cactus/nopal, contorno oscuro y un color sólido elegido por contraste de luminancia.
- Los avisos temporales están arriba; en el centro solo permanece la cuenta 3, 2, 1, ¡YA!.
- Camino, objetos y paralaje dependen de `GameManager.scroll_x`; al cambiar la velocidad, todos avanzan proporcionalmente.

## Ejecución

El proyecto abre y ejecuta la escena principal sin errores de carga ni de scripts en Godot 4.7.2 (`--headless --quit-after 30`).

La escena `tests/smoke_v20_1.tscn` termina con `SMOKE V20.1: OK` y cubre inicio de partida, color rojo nocturno completo, emisión, paneles condicionales, plataformas, variantes de obstáculo y audio de premio.

El ambiente de suspenso procedural carga y mantiene activo su `AudioStreamGenerator`; su intensidad responde al estado de juego, la noche y la cercanía de los hoyos.

La pantalla de fin de partida presenta los tres mejores récords y marca con `▶` el puesto obtenido en la partida actual cuando pertenece al Top 3.

La suite heredada invocada como `--script` no es compatible con el orden de carga de autoloads de Godot 4.7.2; la ejecución normal del proyecto sí carga correctamente `GameManager` y termina con código 0.
