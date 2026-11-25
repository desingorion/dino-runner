class_name UIScreen
extends Control
## Base de cualquier pantalla de la UI (HUD, menú, pausa, game over):
## aparece y desaparece con un fundido.

@export var fade_time := 0.25

var _tween: Tween


func _ready() -> void:
	visible = false
	modulate.a = 0.0


func open() -> void:
	visible = true
	_fade_to(1.0)


func close() -> void:
	if not visible:
		return
	_fade_to(0.0)
	_tween.tween_callback(func() -> void: visible = false)


func _fade_to(alpha: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", alpha, fade_time)
