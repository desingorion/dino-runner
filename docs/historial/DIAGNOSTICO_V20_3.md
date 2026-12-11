# Diagnóstico V20.3

## Problemas confirmados

El HUD anterior aplicaba `scale` a controles dentro de contenedores. Godot reducía lo dibujado, pero el contenedor seguía reservando el tamaño original; por eso los fondos de puntos, monedas, tamaño e inmunidad se veían desproporcionados y empujaban el resto de la interfaz.

Los mensajes `MONEDA: CRECE 4%`, `VUELO` y otros se originaban en la señal global `notice`. El HUD seguía suscrito a esa señal y podía mostrar cualquier descripción emitida por el juego.

La apariencia mezclaba el color nocturno con el estado de inmunidad. Como la inmunidad aumentaba la emisión del material, el dinosaurio podía verse cian/fosforescente de día en lugar de dorado.

## Correcciones aplicadas

- HUD rehecho sin escalas de controles; cada panel tiene tamaño, márgenes y tipografía compactos.
- Indicador de tamaño rotulado de forma explícita.
- Vuelo anclado abajo a la derecha y reducido.
- Avisos descriptivos deshabilitados en el HUD; solo permanece la cuenta inicial 3, 2, 1, ¡YA!.
- Prioridades de apariencia: inmunidad dorada sin emisión; fuera de inmunidad, rojo para 7x; emisión únicamente durante la noche.
- El estado rojo se calcula también desde el objetivo 7x, por lo que aparece al recoger el objeto y no al final del crecimiento animado.
- Audio con interruptor persistente y tensión proporcional a la velocidad real.
- Una de las dos plataformas aéreas tiene trayectoria horizontal y vertical.

## Verificación

La escena de humo `tests/smoke_v20_1.tscn` comprueba carga completa, botón de sonido dentro del HUD, loop durante el avance, silenciamiento, HUD compacto, vuelo abajo a la derecha, ausencia de avisos, rojo 7x, dorado inmune, emisión nocturna, una sola plataforma móvil y Top 3. Debe terminar con `SMOKE V20.3.1: OK`.
