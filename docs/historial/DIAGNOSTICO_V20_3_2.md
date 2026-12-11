# Diagnóstico y corrección V20.3.2

## Gigante rojo

La versión anterior consultaba el estado 7x en cada cuadro, pero la inmunidad tenía prioridad sobre el rojo. Si ambos efectos coincidían, el dinosaurio se pintaba dorado aunque siguiera siendo gigante. Además, el cambio dependía del orden de procesamiento de los nodos.

La corrección da prioridad absoluta al gigante rojo y emite una señal en el mismo instante en que se activa o termina el 7x. Se comprueban por separado el rojo diurno, el rojo nocturno y la combinación 7x + inmunidad.

## Música de alta velocidad

La pista anterior era un ambiente de dron, viento y latido; la intensidad subía, pero no existía una batería claramente reconocible.

La nueva mezcla añade bombo, tarola y hi-hat. El tempo responde a la velocidad real y pasa de 142 a 218 BPM; la percusión entra progresivamente al acelerar y respeta el interruptor de audio.

## Interfaz y movimiento

La pantalla inicial abandona el predominio verde y usa una paleta nocturna azul/violeta con acentos dorados y magenta. El botón de audio se reduce exactamente a la mitad en inicio y HUD. La animación de carrera ahora adapta zancada, flexión de rodillas, braceo, rebote, cabeza y cola a la velocidad.
