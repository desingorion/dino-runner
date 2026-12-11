# V20.11 — Edición Android (móvil)

Versión móvil sobre la arquitectura de V20.10, sin quitar mecánicas ni gráficos. Controles táctiles multitáctiles que pulsan las mismas acciones del teclado (el teclado de PC sigue igual), botón de pausa redondo arriba a la derecha, panel JUEGO EN PAUSA con CONTINUAR / REINICIAR PARTIDA / VOLVER AL MENÚ PRINCIPAL / SONIDO, Game Over en dos columnas con récord personal, VOLVER A JUGAR y MENÚ PRINCIPAL. La pausa también congela la cuenta atrás. Al cambiar de app, recibir una llamada o bloquear la pantalla la partida queda en pausa; el botón Atrás de Android pausa, continúa o vuelve al menú en vez de cerrar el juego. Zonas seguras (notch) en HUD, menú y controles. Portada de arranque generada con el propio juego y créditos de CineMusicMéxico al abrir y desde el menú, como en Maratón de Trivias Mágicas y Conquista Galáctica. Preset de exportación Android (APK universal arm64-v8a + armeabi-v7a, horizontal, sin permisos). Caché e índice para móvil: los emisores de ráfaga (saltos, aterrizajes, monedas) se reciclan en un pool de 16 en lugar de crearse y destruirse; GameManager indexa al dino y al generador del mundo para que el audio, los misiles y la escalera no recorran el árbol cada frame; caché de shaders en disco activada explícitamente. Nueva prueba `tests/test_mobile.tscn` (50 verificaciones).

Auditoría móvil:
- **Error tras reiniciar (Android):** el pool de ráfagas guardaba emisores en un array estático que sobrevivía a la recarga de escena. Al reiniciar, la lambda tipada recibía objetos ya liberados y Godot registraba `Cannot convert argument 1 from Object to Object` en cada salto y aterrizaje. Ahora el pool es un nodo hijo de la escena y se libera con ella.
- **Tamaño al saltar y volar:** el resorte de estirar y aplastar escalaba el modelo de forma no uniforme (+15 % al despegar, −24 % al aterrizar, "pop" al crecer). Se elimina; el dino mantiene sus proporciones y solo cambia de tamaño por las mecánicas reales: monedas, billete verde y golpes.
- **Joystick:** las flechas se sustituyen por un joystick virtual de 8 direcciones abajo a la izquierda. El botón de acción queda abajo a la derecha.
- **Controles sin tapar el juego:** en pantallas táctiles la cámara sube la línea del suelo por encima de la franja de controles y mantiene al dino en la misma fracción de pantalla. Antes el dino corría pegado al borde izquierdo, justo debajo de las flechas. El APK incluye también x86_64 (Chromebooks y emuladores).

# V20.10 — Dino clásico y registro renovado

Se recupera el modelo clásico de V20.6, se elimina la pieza abdominal añadida en V20.7 y se conservan las animaciones, colisiones, vuelo, poderes y fuego de V20.9. La cara recibe detalles ligeros de boca, fosas nasales y reflejos de ojos. El brillo nocturno mantiene la intensidad y el color de V20.9.

La pantalla de inicio reorganiza el registro del corredor, el selector de mundo y la tabla de récords. Los campos y puntajes se alinean y el modelo queda visible en el editor de Godot sin depender de geometría creada al ejecutar.

# V20.9 — Doble de aviones y fuego enemigo

Las oleadas de aviones de los mundos 4 y 20 pasan de uno a dos, con separación horizontal y vertical. Cada avión avisa con una luz amarilla antes de lanzar una bala azul hacia la posición actual del dino. Las balas siguen una trayectoria fija y se esquivan con las flechas. Se añade sonido, colisión barrida contra la trayectoria del jugador, protección y limpieza entre mundos. Los disparos y el audio usan pools fijos. Se conservan las mejoras gráficas y el paralaje de CDMX.

# V20.8.1 — Movimiento de los monumentos

Se elimina el anclaje por fotograma a la cámara y la oscilación automática. Los monumentos aparecen escalonados, retroceden respecto al corredor según la distancia y se reciclan individualmente fuera de pantalla. Se conserva la geometría de V20.8.

# V20.8 — Arquitectura de CDMX

Nuevas estructuras de los cuatro monumentos, arcos con profundidad, cúpulas segmentadas completas y fachadas de barrio. Corrección de mallas indexadas y agrupación en 30 superficies. Ver INFORME_CDMX_V20.8.md.

# V20.7 — 20 de octubre de 2026

Vuelo y combate en mundos 4 y 20, CDMX en el mundo 19, selector de 20 mundos, dinosaurio renovado, sonido de fuego y correcciones visuales y de rendimiento. Consulte README.md e INFORME_V20.7.md.

# Dino Runner — registro de cambios

## V20.6 — logo 3D, dino dorado con brillitos, batería más larga

- Pantalla de inicio nueva: logo 3D dorado hecho en Blender (con el dino de bloques encima y la placa roja "3D") con un destello que lo recorre, entrada animada, botón dorado que late, brillitos flotando, viñeta, tabla de 5 récords siempre completa y aviso "PRESIONA ENTER PARA CORRER".
- Icono nuevo (`icon_v20_6.png`) y logo en la pantalla de carga.
- Dino dorado (inmunidad): brillitos blancos titilando alrededor de la silueta y patas/placas más oscuras. Antes se confundía con el mundo Desierto (amarillo).
- Batería más larga: frase de 8 compases en lugar de 1 compás repetido, con variaciones de bombo, golpes fantasma, hi-hat abierto, platillo al iniciar la frase, redoble de toms y un bajo. Suena desde el arranque (suave) y crece con la velocidad; los golpes ya no se cortan entre pasos.
- Integrados los arreglos válidos de la revisión externa (Kimi) sobre V20.5:
  - Zambullirse volando sobre un agujero ya no mata: corta el vuelo y la escalera topo lo rescata (`GameManager.interrupt_flight()`).
  - El gigante rojo 7x salta 7 filas durante todo el estado, aunque el tamaño baje de 6.5x (`jump_rows_for(size, feroz)`).
  - Escalera topo: red de seguridad para volver a los peldaños y sin límite de pantalla durante el rescate.
  - Al morir se apaga el brillo del cuerpo y del acento y se ocultan los colmillos.
  - Un solo aviso por golpe aéreo (antes salían dos en el mismo frame).
- Los récords y el nombre se traen solos de la versión anterior la primera vez.
- Proyecto renombrado a "Dino Runner 3D V20.6"; prueba nueva `tests/test_v20_6.tscn`.

## V20.5 — plataformas alcanzables, más obstáculos aéreos, nueva pantalla de inicio

- Plataformas aéreas: entran por la derecha y avanzan al 60% de la velocidad del mundo (40% más lentas), acercándose al dino a 3.5 columnas/s como máximo. El dino puede subirse y viaja con la plataforma; con → se mantiene encima.
- Más cactus y nopales en el aire: en vuelo cada 1.2-2.4 s (35% en parejas a distinta altura); corriendo, uno cada 3.5-6 s a una altura por la que se pasa corriendo pero no saltando (no salen con el gigante).
- Gigante 7x de noche: brillo rojo puro más intenso y un aura roja que crece con el tamaño.
- Pantalla de inicio rediseñada: panel compacto a la izquierda y el dino bailando a la derecha con un saludo con tu nombre que late al ritmo. Récords en tabla de 5. La versión se lee del proyecto.
- Se quitaron los emojis de la interfaz (la fuente no los tiene y salían como cuadritos).
- Archivos renombrados: proyecto y zip V20.5; informes viejos en `docs/historial/`; pruebas `tests/smoke.tscn` y `tests/preview_hud.tscn`.

## V20.4.2 — el mundo avanza contigo, más velocidad, menos parpadeo

- Con → el dino ya no se va solo hacia el borde derecho con el mundo quieto: el avance se convierte en avance del mundo y el dino se queda en su columna.
- La velocidad sube +10% cada 15 s en rampa continua (antes +5% a saltos), con tope 2.8x.
- Sombras configuradas una sola vez y más estables (antes se reconfiguraban cada frame).
- Sin sacudida de cámara al aterrizar cada salto.
- El parpadeo de protección del dino y el aviso de caída de las plataformas son más suaves.
- Antialiasing 3D 8x para reducir el titileo de bordes.

## V20.4.1 — correcciones de V20.4

- El juego vuelve a arrancar sin errores: `start_screen.gd` declaraba `RankingLabel` como `Label` cuando en la escena es `RichTextLabel` (error al abrir la pantalla de inicio).
- Dino "atrasado": la cámara se adelantaba hasta 9 columnas con la velocidad y dejaba al dino pegado al borde izquierdo o fuera de pantalla. Se quitó el adelanto; el dino queda siempre en su columna.
- Dino girado: el giro del baile del menú (`Anim.rotation.y`) no se reiniciaba al jugar y el dino corría torcido. Ahora se pone a 0 fuera del menú.
- Rayas horizontales en todos los mundos: la tapa de la tierra estaba a 1 mm del césped (z-fighting a 60 m de cámara). La tierra baja 10 cm y la cámara usa `near = 0.5`. También se eliminaron las "líneas de viento" del cielo.
- Gigante rojo 7x: el rojo ahora es un estado (`_giant`) que dura desde el billete verde hasta un golpe, la escalera topo o volver a 3x. Antes bastaban 2 monedas (7x → 6.47x) para volver a verde, también en vuelo.
- El brillo nocturno baja de 3.5 a 1.4 para que no sature a blanco: el dino normal brilla verde y el gigante sigue rojo de noche, volando o no.

## V20.3.2 — gigante rojo y batería de alta velocidad

- El estado gigante 7x tiene prioridad visual absoluta: permanece rojo incluso si coincide con inmunidad.
- Señal explícita `fierce_changed` para aplicar el rojo en el mismo frame del billete verde.
- Batería procedural con bombo, tarola y hi-hat que acelera de 142 a 218 BPM según la velocidad real.
- Botón de audio del HUD reducido de 128×40 a 64×20; el de inicio de 320×44 a 160×22.
- Pantalla inicial rediseñada en azul, violeta y magenta, con mejor jerarquía visual.
- Carrera mejorada con zancada, rodillas, brazos, cabeza, cola y rebote dependientes de la velocidad.

## V20.3.1 — corrección de sonido en carrera

- Botón `SONIDO ON/OFF` añadido al HUD, visible y utilizable durante toda la partida.
- Los controles de sonido de inicio, pausa y HUD comparten la misma preferencia guardada.
- Loop procedural de suspenso continuo mientras el dinosaurio avanza.
- El loop queda silenciado en menú, cuenta regresiva, pausa y fin de partida.
- El generador continúa sincronizado mientras está silenciado para reactivarse sin cortes.

## V20.3 — HUD compacto, audio y estados visuales

- HUD reconstruido con medidas reales: paneles superiores más pequeños, alineados y sin espacios de fondo sobrantes.
- El multiplicador ahora dice `TAMAÑO ↑/↓ 1.22×`, para explicar qué representa.
- Vuelo movido a la esquina inferior derecha y reducido aproximadamente 20%.
- Recuadro de monedas ajustado al icono y al número.
- Botón `SONIDO: ACTIVADO/SILENCIADO` en inicio y pausa; la preferencia se conserva.
- La música procedural aumenta su tensión con la velocidad del dinosaurio.
- Se eliminaron de pantalla los avisos descriptivos de moneda, crecimiento, 4%, vuelo y demás acciones.
- El 7x vuelve rojo al dinosaurio de inmediato.
- La fosforescencia solo se habilita durante la noche.
- La inmunidad tiene prioridad dorada y no usa fosforescencia, ni siquiera de noche.
- Exactamente una plataforma aérea avanza mientras oscila de arriba abajo.
- Inicio y pausa compactados para integrar el control de sonido sin saturar la interfaz.
- Prueba de humo ampliada para verificar HUD, audio, colores, ausencia de avisos, plataforma móvil y Top 3.

## V20.1 — revisión visual, HUD y casos especiales

- Ambiente de suspenso procedural con dron grave, disonancia, viento y latido dinámico cerca de los hoyos.
- La pantalla de fin de partida muestra el Top 3 de récords y marca la posición recién obtenida.
- El rojo queda reservado al estado gigante 7x y ahora cubre cuerpo, patas, cola y cabeza.
- De noche, el dino normal brilla verde y el gigante rojo, ambos con emisión 3.5×.
- Inmunidad ajustada a 20 s.
- La inmunidad incorpora cuenta regresiva, parpadeo final, fade y aura protectora.
- Cactus y nopales procedurales con tamaños chico, normal, alto y doble, alto contraste y contorno.
- HUD compacto: puntos 50%; monedas, inmunidad y tamaño 40%; tamaño e inmunidad se ocultan cuando no aplican.
- Los avisos se muestran arriba por dos segundos; el centro se reserva para 3, 2, 1 y ¡YA!.
- Plataformas de 15 s con estilos de arenisca, tronco, neón o hielo; parpadean y caen al caducar.
- Botella de refresco morada sin texto, una por mundo, sustituye el billete de vuelo.
- Monedas con sonido arcade y partículas doradas; botella con burbujas moradas, sin alterar el color del dino.
- Frecuencia de hoyos duplicada, anchos variables y bloque ? reducido 40%, colocado 10% más alto.
- Camino, fondo y paralaje usan el mismo desplazamiento acumulado, por lo que responden proporcionalmente a turbo y progresión de velocidad.

## V19.2 — animación del dino
Mejor movimiento sin cambiar el aspecto arcade (el estilo de cubitos sigue igual).
- Modelo con articulaciones nuevas: brazos (bracitos de T-Rex), rodillas que se doblan, cola con dos tramos que se menea, cabeza con pivote y colmillos cuando es feroz.
- Carrera: piernas y rodillas en ciclo, brazos opuestos, inclinación hacia adelante al acelerar y hacia atrás al frenar, rebote del cuerpo al correr.
- Salto: resorte amortiguado — estirón al despegar, aplastamiento al aterrizar.
- Vuelo: alas que aletean a 17 Hz, flotación suave y morro orientado al rumbo.
- Reposo (pantalla de inicio y pausa): respiración, mirada que vaga, cola que se menea.
- Parpadeo: cada 2-4 segundos, cerrado durante 0.12 s.
- Partículas:
  - Polvo al correr (más seguido cuanto más rápido vas).
  - Estela violeta cuando vuelas.
  - Chispas doradas cuando estás inmune.
- Muerte: salto con rebote, explosión de partículas y tres estrellitas girando sobre la cabeza.
- Separación interna: la escala del crecimiento (permanente) y la deformación de la animación (temporal) viven en nodos distintos, así ninguna rompe a la otra.
- Nuevo archivo `scripts/fx/fx.gd` con emisores y textos reutilizables, sin tocar reglas ni temporizadores.

## V19.1 — nickname y puntajes guardados
- Campo **NICKNAME** en la pantalla de inicio (máx. 12 caracteres; letras, números, espacio, _ y -; vacío = JUGADOR). Se guarda y se recuerda al reabrir.
- Tabla de los **10 mejores puntajes** (nombre, puntos, monedas, mundo) guardada en disco; se actualiza al terminar cada partida. Ranking top 5 en el inicio, puesto obtenido en el fin de partida y récord con nombre en el HUD.
- Migración: el récord de versiones anteriores se conserva.
- Archivo de guardado: `user://dino_runner.cfg` (en Windows: `%APPDATA%\\Godot\\app_userdata\\Dino Runner 3D\\`).
- Pruebas: `tests/test_save.gd` (19 comprobaciones).

## V19 (corrección integral de V18 / etapa C)
- Mundos de 60 s de juego activo (antes 15 s); tras el mundo 17 se queda en el 17. La progresión de velocidad (+4% cada 15 s) sigue como en el VBA y es independiente de los mundos.
- 17 mundos con la paleta original del VBA (cielo, suelo, tierra, montañas, sol, nubes, estrellas), corregida para que ninguno quede demasiado oscuro, y decoración propia de cada mundo (14 estilos), fondo con paralaje, aurora en el mundo 16 y transición suave de color.
- Crecimiento real: +4% por moneda sobre el tamaño actual (tope 3×), escala visual, hitbox y apoyo en el suelo coherentes, cámara que abre la vista con el tamaño. Colores del VBA: verde, rojo feroz con colmillos, dorado inmune.
- Billetes recuperados del VBA: verde "7x" (valor 5), morado "VUELO" (valor 10) y copa "ORO" (valor 20), con su calendario de aparición.
- Vuelo libre de 45 s (subir, bajar, moverse a 9 col/s, obstáculos aéreos), que no termina sobre un agujero.
- Inmunidad de 60 s por la copa ORO (decisión del usuario; el VBA tiene 40 s), con indicador y tiempo restante.
- Bloque "?" (grande, golpeable desde abajo, pisable desde arriba) que suelta la copa.
- Golpes con las reglas del VBA (1× con 1.5 s de protección, mortal con ≤1.1×, el vuelo se corta).
- Escalera topo (decisión del usuario): aparece solo al caer en el agujero, 5 peldaños hacia delante, desaparece al terminar.
- Ciclo día/noche independiente (noche desde el segundo 15); el dino brilla de noche y los obstáculos tienen contorno oscuro y brillo nocturno.
- HUD: puntos, récord, monedas, billetes, tamaño, mundo con cuenta atrás, vuelo e inmunidad con su tiempo, avisos de juego; fuente monoespaciada y paleta turquesa del Excel.
- Pruebas automáticas en `tests/`.

## V18 etapa C
- Movimiento horizontal del dino en pantalla (5 col/s) y plataformas aéreas cada 40 s.

## V18 etapa B
- Núcleo jugable 2.5D con las reglas de movimiento, salto, velocidad y agujero del VBA.

