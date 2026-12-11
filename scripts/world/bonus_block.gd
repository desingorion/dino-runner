class_name BonusBlock
extends StaticBody3D
## Bloque "?" del VBA (AgregarBloqueRefresco): 44 pt, base a 1.4 filas del suelo. Si el dino lo
## golpea por debajo suelta la copa ORO (refresco) a su costado; también se puede pisar
## desde arriba. Aparece a los 30 s y luego cada 25 s (solo sin agujero ni rescate), dura 30 s.

signal cup_released(world_position: Vector3)

var expires_at := 0.0
var used := false

var _top := 0.0
var _bottom := 0.0
var _width := GameConfig.BLOCK_SIZE_PT * GameConfig.PT
var _player: Player
var _collider: CollisionShape3D
var _label: Label3D
var _face: MeshInstance3D
var _prev_y := 0.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_GROUND
	collision_mask = 0
	_bottom = GameConfig.BLOCK_BOTTOM_ROWS * GameConfig.ROW
	_top = _bottom + _width
	var limit := minf(GameConfig.DINO_HEIGHT * 0.35 * 0.5, 0.45)
	var shape := BoxShape3D.new()
	shape.size = Vector3(_width + 2.0 * limit, _width, 1.5)
	_collider = CollisionShape3D.new()
	_collider.shape = shape
	_collider.position.y = _bottom + _width * 0.5
	add_child(_collider)

	var frame := _box(Vector3(_width + 0.14, _width + 0.14, 1.5), Color8(100, 58, 22))
	frame.position.y = _bottom + _width * 0.5
	_face = _box(Vector3(_width, _width, 1.6), Color8(246, 190, 54))
	_face.position.y = _bottom + _width * 0.5
	_face.material_override.emission_enabled = true
	_face.material_override.emission = Color8(246, 190, 54)
	_face.material_override.emission_energy_multiplier = 0.35
	_label = Label3D.new()
	_label.text = "?"
	_label.font_size = 96
	_label.pixel_size = 0.016
	_label.modulate = Color8(74, 42, 16)
	_label.outline_size = 0
	_label.shaded = false
	# El bloque completo ya mide 60%; el signo conserva proporción y centro óptico.
	_label.font_size = 58
	_label.pixel_size = 0.016
	_label.position = Vector3(0, _bottom + _width * 0.5, 0.82)
	add_child(_label)
	_player = get_tree().get_first_node_in_group("player") as Player
	_prev_y = _player.position.y if _player else 0.0


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	# Una sola cara al pisar: el collider solo existe con el dino por encima de la superficie.
	_collider.disabled = _player.position.y < _top - 0.02
	_check_head_hit()
	_prev_y = _player.position.y
	var behind := position.x + _width * 0.5 < GameManager.scroll_x + (GameConfig.COL_FIRST - 0.5 - GameConfig.COL_START)
	var timed_out := GameManager.play_time >= expires_at and not _is_occupied()
	if behind or timed_out:
		queue_free()


## GolpearBloqueRefresco del VBA: cabeza contra la base con el dino subiendo.
func _check_head_hit() -> void:
	if used:
		return
	var height := GameConfig.DINO_HEIGHT * _player.size_factor
	var head_now := _player.position.y + height
	var head_before := _prev_y + height
	var margin := height * GameConfig.DINO_LENGTH_RATIO * 0.5 + 0.9
	if absf(position.x - _player.position.x) > _width * 0.5 + margin:
		return
	if head_now >= _bottom - 0.15 * GameConfig.ROW and _player.position.y < _top:
		if _player.velocity.y > 0.0 or head_before >= _bottom:
			used = true
			_face.material_override.albedo_color = Color8(150, 110, 60)
			_face.material_override.emission_energy_multiplier = 0.0
			_label.text = " "
			cup_released.emit(Vector3(position.x + 2.0, 0.5 * GameConfig.ROW, 0.0))
			if _player.velocity.y > 0.0 and head_before < _bottom:
				_player.position.y = _bottom - height  # se frena bajo el bloque
				_player.velocity.y = 0.0
			GameManager.notice.emit("RECOGE EL PODER DORADO: INMUNIDAD %d s" % int(GameConfig.IMMUNITY_SECONDS))


func _is_occupied() -> bool:
	return _player.is_on_floor() and absf(_player.position.y - _top) < 0.03 \
		and absf(_player.position.x - position.x) <= _width * 0.5 + 0.45


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance
