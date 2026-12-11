# V20.11 (Android)

```text
godot --headless --path . --fixed-fps 60 res://tests/test_mobile.tscn
godot --path . --resolution 2400x1080 res://tests/capture_mobile.tscn -- out=work/cap world=1
godot --path . --resolution 1920x1080 res://tests/render_portada.tscn -- world=1 t=6
```

# V20.8

Geometría: `godot --headless --path . res://tests/test_cdmx.tscn`

Vista de monumentos: `godot --path . res://tests/cdmx_preview.tscn`

# Pruebas de V20.7

Desde la raíz del proyecto, con Godot 4.7.2:

```text
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 res://tests/test_v20_7.tscn
godot --headless --path . --fixed-fps 60 res://tests/smoke.tscn
godot --headless --path . --fixed-fps 60 res://tests/test_v20_6.tscn
```

Para FPS reales, ejecutar sin headless ni fixed-fps:

```text
godot --path . --resolution 1280x720 res://tests/visual_benchmark.tscn -- world=4 frames=600 output=res://medicion4
```

La captura se toma después de la ventana de medida. Consulte INFORME_V20.7.md. Los otros scripts son pruebas históricas de la base original y no integran la validación actual de 20 mundos.
