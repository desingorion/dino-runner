class_name UIScreen
extends Control
## Base de cualquier pantalla de la UI (HUD, menú, pausa, game over):
## aparece y desaparece con un fundido; si tiene `pop_node`, ese panel además
## entra con un pequeño rebote y sale encogiéndose.

@export var fade_time := 0.25
@export var pop_node: NodePath

var _tween: Tween


func _ready() -> void:
	visible = false
	modulate.a = 0.0


func open() -> void:
	visible = true
	_fade_to(1.0)
	var pop := _pop()
	if pop:
		pop.pivot_offset = pop.size * 0.5
		pop.scale = Vector2.ONE * 0.88
		_tween.parallel().tween_property(pop, "scale", Vector2.ONE, 0.32) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not visible:
		return
	_fade_to(0.0)
	var pop := _pop()
	if pop:
		_tween.parallel().tween_property(pop, "scale", Vector2.ONE * 0.92, fade_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


func _pop() -> Control:
	return get_node_or_null(pop_node) as Control if not pop_node.is_empty() else null


func _fade_to(alpha: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", alpha, fade_time)
