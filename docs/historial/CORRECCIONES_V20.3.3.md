# Dino Runner 3D — V20.3.3 CORREGIDO

## Errores corregidos
1. **"Código" al registrarse**: el ranking usaba BBCode en un `Label` normal →
   `RankingLabel` ahora es `RichTextLabel` con `bbcode_enabled`.
2. **Dino rojo en 7x**: rojo puro sin mezcla, brillo rojo propio incluso de día,
   y ya NO parpadea durante la protección del billete verde. Estela de fuego rojo.
3. **Corte de pantalla (todos los mundos, no solo la noche)**: el paralaje hacía
   "pop" dentro de la zona visible porque la escala de fondo no cubría el ancho
   real de la cámara. Reescrito `_update_parallax()` con wrap justo fuera de lo
   visible según la profundidad real de cada capa.
4. **La cámara ahora avanza más rápido (global)**:
   - Velocidad de mundo +25~30% en todos los escenarios
     (NORMAL_FACTOR 1.15→1.45, TURBO 1.85→2.30, BASE_FRAME 0.14→0.125,
      MIN_FRAME 0.08→0.07, tope de nivel 2.0→2.4).
   - La cámara adelanta la mirada (look-ahead) y abre el FOV según la velocidad,
     en TODOS los mundos.
   - Suelo visual más largo (260→400) y adelantado: ya no se ve el borde a turbo.
   - Obstáculos se generan más lejos (SPAWN_AHEAD 37→52) para dar tiempo de reacción.

## Mejoras (+25%)
- Sacudida de cámara al aterrizar (proporcional a la fuerza).
- 48 elementos de decoración por mundo (antes 32).
- Luciérnagas animadas en la noche.
- Freno menos castigador (BRAKE_FACTOR 0.65→0.80) ahora que el mundo va más rápido.
