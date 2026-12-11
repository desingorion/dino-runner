# Dino Runner 3D V20.11 — Edición Android

V20.11 lleva Dino Runner a teléfonos Android sin cambiar el juego: mismos 20 mundos, dino, poderes, vuelo y combate. Se añaden controles táctiles, botón y menú de pausa, Game Over rediseñado, portada de arranque, créditos de CineMusicMéxico y exportación a APK. En PC todo sigue funcionando con teclado.

## Android

**Instalar:** copia `build/android/DinoRunner-20.11-debug.apk` al teléfono y ábrelo (activa "instalar apps de origen desconocido"), o con el teléfono conectado:

```text
adb install -r build/android/DinoRunner-20.11-debug.apk
```

**Compilar el APK** (Godot 4.7.2 con las plantillas de exportación instaladas y, en Editor > Configuración del editor > Exportar > Android, las rutas del Android SDK y del JDK 17):

```text
godot --headless --path . --export-debug "Android" build/android/DinoRunner-20.11-debug.apk
```

El preset "Android" genera un APK universal (arm64-v8a + armeabi-v7a + x86_64), paquete `com.desingorion.dinorunner`, nombre "Dino Runner", versión 20.11 (código 2011), orientación horizontal con giro por sensor, pantalla completa inmersiva y sin permisos.

**Versión de tienda (APK release y AAB):** hace falta lo que no está en el repositorio:

1. Un keystore de publicación propio (`.jks`/`.keystore`), su alias y contraseñas. Se configuran en el preset Android (Firma de publicación) o con las variables `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` y `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Después: `godot --headless --path . --export-release "Android" build/android/DinoRunner-20.11.apk`.
2. Para el AAB de Google Play: en el editor, Proyecto > Instalar plantilla de compilación de Android (crea la carpeta `android/`, ignorada por git), activar *Gradle Build* y *Export Format = AAB* en el preset, y exportar en release con el keystore anterior.

**Controles táctiles:** joystick virtual abajo a la izquierda (izquierda frena, derecha acelera; arriba/abajo suben y bajan en vuelo; diagonales incluidas). La base se recoloca bajo el pulgar en cualquier punto de la mitad izquierda de la franja inferior. Abajo a la derecha está el botón de acción: SALTAR en tierra y FUEGO en vuelo. Son multitáctiles: se puede mover y saltar o disparar a la vez. Los controles viven en una franja inferior que la cámara deja bajo la línea del suelo, así que nunca tapan al dino ni a los obstáculos; la vista se abre lo justo para que el techo de vuelo siga cabiendo bajo el HUD. Solo aparecen en pantallas táctiles.

**Pausa y ciclo de vida:** el botón II de arriba a la derecha (o Escape / P / el botón Atrás) congela la partida, incluida la cuenta atrás, y abre JUEGO EN PAUSA. Al cambiar de app, recibir una llamada, bloquear o minimizar, la partida queda en pausa y espera a que pulses CONTINUAR. Continuar conserva exactamente puntos, velocidad, posición y mundo; reiniciar y volver al menú recargan la escena, así que no quedan nodos ni temporizadores duplicados.

## V20.10 — Dino clásico y registro renovado

V20.10 recupera la silueta clásica del dinosaurio de V20.6 y conserva todas las funciones de V20.9. Se eliminó la pieza clara que parecía una panza, se restauraron las formas rectas editables y se añadieron retoques discretos de boca, nariz y brillo de ojos. El brillo nocturno conserva los valores de V20.9.

La pantalla inicial usa una tarjeta de corredor renovada: inicial del jugador, nombre, selector de 20 mundos, botón principal, controles de audio y tabla de cinco récords con columnas alineadas.

En los mundos de vuelo automático, 4 y 20, cada oleada de aviones trae dos en lugar de uno. La pareja aparece con seis unidades de separación horizontal y cuatro de altura para dejar rutas de escape.

## Jugar

Para editar, extrae todo el ZIP de proyecto, abre Godot 4.4 o posterior, pulsa **Importar** y selecciona `project.godot`. La escena principal es `scenes/main.tscn`; el dinosaurio se edita en `scenes/player/player.tscn` y el registro en `scenes/ui/start_screen.tscn`.

Selecciona el mundo 4 o 20 en el menú para probar directamente el combate aéreo. El mundo 19 permite revisar CDMX. El proyecto fue verificado con Godot 4.7.2 y el renderizador Compatibility.

## Aviones y controles

- Los aviones avisan con una luz amarilla en la nariz durante 0.4 segundos antes de disparar.
- Sus balas azul claro apuntan a la posición del dino al salir. Conservan esa trayectoria: cambia de altura con las flechas para esquivarlas. Las flechas izquierda y derecha también desplazan al dino en pantalla.
- Mantener espacio lanza las bolas de fuego del dino. Puedes destruir los aviones antes de que disparen: tres impactos normales o uno de fuego gigante.
- Los impactos enemigos respetan los poderes y la protección: sin protección y con tamaño normal se pierde; con tamaño aumentado se vuelve a 1x y se conserva el vuelo en 4 y 20.
- El billete verde agranda al dino y potencia su fuego.
- Escape / P pausa. AUDIO silencia música y todos los disparos.
- En tierra, espacio / arriba / W salta; izquierda / A frena y derecha / D acelera.

## CDMX conservada

Se conservan los monumentos detallados de V20.8 y el recorrido con paralaje de V20.8.1: aparecen escalonados y retroceden respecto al dino al avanzar. Cada uno se recicla cuando ha salido completamente de la pantalla.

## Estructuras renovadas

- **Ángel de la Independencia:** escalinata, pedestal, grupos escultóricos simplificados, columna estriada, capitel, galería circular con barandilla y figura alada con corona y cadena.
- **Monumento a la Revolución:** cuatro pilares que sostienen las cornisas, cuatro arcos abiertos con bóvedas y grosor, tambor, cúpula completa con paneles y nervaduras, linternilla y grupos escultóricos de esquina.
- **Torre Latinoamericana:** basamento, retícula de fachada en las cuatro caras, cambios de volumen en los pisos superiores, mirador, remate técnico y antena.
- **Palacio de Bellas Artes:** cuerpos central y laterales diferenciados, tres accesos de arco, columnas con bases y capiteles, ventanas retranqueadas, cornisas, relieves, cubierta central segmentada de tonos ámbar, cuatro cúpulas menores y pegasos simplificados.
- **Edificios de barrio:** cuatro variantes con ventanas en varias caras, balcones, molduras, parapetos, azoteas y tinacos. Se alinean con una trama de calle, en lugar de rotar al azar.

Son maquetas estilizadas para el juego, no reproducciones a escala ni modelos de levantamiento arquitectónico. Toda la arquitectura está hecha con geometría 3D; no se añadieron fotografías ni texturas descargadas.

## Pruebas y rendimiento

Edición Android: `godot --headless --path . --fixed-fps 60 res://tests/test_mobile.tscn` (50 verificaciones, incluidos el joystick con diagonales y multitáctil, el encuadre que deja los controles bajo el suelo, las proporciones constantes del dino al saltar, el pool de partículas tras reiniciar y el índice de nodos: créditos, pausa real y en cuenta atrás, continuar sin perder estado, ciclo de vida, botón Atrás, táctil y multitáctil, reinicio sin duplicados, Game Over, menú y botones dentro de pantalla). Capturas de la UI a cualquier resolución: `godot --path . --resolution 2400x1080 res://tests/capture_mobile.tscn -- out=work/cap world=4`. La portada de arranque se regenera con `res://tests/render_portada.tscn`.

90 comprobaciones aprobadas: 15 del dino y el registro, 23 del fuego enemigo, 29 del juego y 23 de arquitectura y movimiento de CDMX. Incluyen el modelo editable, la ausencia de la panza añadida, campos sin superposición, disparos esquivables, pausa, silencio, protección y limpieza entre mundos.

Hay un máximo fijo de 48 balas enemigas y cuatro voces para sus sonidos. Se reutilizan nodos y mallas; no se crean luces por disparo. El límite general de obstáculos es 96.

Los informes de versiones anteriores se conservan como antecedentes. `IMPORTAR_EN_GODOT.txt` contiene los pasos rápidos para abrir este proyecto.

## Motor

Motor oficial Godot 4.7.2 sin modificar, licencia MIT: https://godotengine.org/license/ . La misma página enlaza los avisos de componentes de terceros. Esto no cambia la titularidad del juego original.
