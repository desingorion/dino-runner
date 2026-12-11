class_name SafeArea
extends Control
## Contenedor a pantalla completa que se encoge para respetar el notch y las
## zonas seguras del teléfono. En escritorio no cambia nada.

## Margen extra mínimo (en unidades de la UI) para que nada toque el borde físico.
@export var min_margin := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var m := margins()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = maxf(m.position.x, min_margin)
	offset_top = maxf(m.position.y, min_margin)
	offset_right = -maxf(m.size.x, min_margin)
	offset_bottom = -maxf(m.size.y, min_margin)


## Márgenes inseguros en unidades de la UI: position = izquierda/arriba, size = derecha/abajo.
static func margins() -> Rect2:
	if not OS.has_feature("mobile"):
		return Rect2()
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or window.y <= 0.0 or safe.size.x <= 0.0:
		return Rect2()
	var tree := Engine.get_main_loop() as SceneTree
	var scale := tree.root.get_visible_rect().size / window
	return Rect2(safe.position * scale, (window - safe.end).max(Vector2.ZERO) * scale)
