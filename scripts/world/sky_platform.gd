class_name SkyPlatform
extends StaticBody3D
## Plataforma aérea. V20.5: aparece a la derecha y avanza al 60% de la velocidad del mundo
## (40% más lenta), así se acerca al dino y este puede subirse y viajar en ella. Una variante
## además sube y baja. Se va por la izquierda o, si caduca antes, parpadea y cae.

@export var column := 18.0
@export var width_columns := 4.0
@export var rows := 4.0
@export var world := 1
@export var moving := false
@export var motion_phase := 0.0
var expires_at := 0.0

var _top := 0.0
var _player: Player
var _collider: CollisionShape3D
var _visual := Node3D.new()
var _falling := false
var _fall_time := 0.0
var _fall_speed := 0.0
var _motion_time := 0.0
var _world_x := 0.0
var _last_scroll := 0.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_GROUND
	collision_mask = 0
	_top = rows * GameConfig.ROW
	var thickness := GameConfig.PLATFORM_THICKNESS
	var limit := minf(GameConfig.DINO_HEIGHT * 0.35 * 0.5, 0.45)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width_columns + 2.0 * limit, thickness, 1.5)
	_collider = CollisionShape3D.new()
	_collider.shape = shape
	_collider.position.y = _top - thickness * 0.5
	add_child(_collider)
	add_child(_visual)
	_build_world_style(thickness)
	_player = get_tree().get_first_node_in_group("player") as Player
	_last_scroll = GameManager.scroll_x
	_world_x = GameManager.scroll_x + (column - GameConfig.COL_START)
	_sync_position()


func _physics_process(delta: float) -> void:
	if _falling:
		# Durante la caída conserva el avance horizontal, pero no reinicia la altura.
		_fall_time += delta
		_fall_speed += 18.0 * delta
		position.y -= _fall_speed * delta
		rotation.z += delta * 0.38
		if _fall_time >= 1.25:
			queue_free()
		return
	if GameManager.state == GameManager.State.PLAYING:
		_motion_time += delta
	_advance(delta)
	_sync_position()
	# Ya pasó por la izquierda de la pantalla: se elimina sin caer.
	if position.x + width_columns < GameManager.scroll_x + GameConfig.dino_screen_limits(1.0).x - 4.0:
		queue_free()
		return
	if _player == null:
		return
	var surface_y := global_position.y + _top
	_collider.disabled = _player.global_position.y < surface_y - 0.02
	var left := expires_at - GameManager.play_time
	_visual.visible = left > 2.0 or fmod(maxf(left, 0.0), 0.4) < 0.3   # V20.4.2: aviso de caída más suave
	if left <= 0.0 and not _is_occupied():
		_falling = true
		_collider.disabled = true
		_visual.visible = true


## Avanza al 60% del mundo, con el acercamiento al dino limitado (GameConfig.platform_speed).
func _advance(delta: float) -> void:
	var dx := GameManager.scroll_x - _last_scroll
	_last_scroll = GameManager.scroll_x
	if dx > 0.0 and delta > 0.0:
		_world_x += GameConfig.platform_speed(dx / delta) * delta


func _sync_position() -> void:
	position.x = _world_x
	position.y = sin(_motion_time * 1.35 + motion_phase) * 0.6 if moving else 0.0


func _is_occupied() -> bool:
	var surface_y := global_position.y + _top
	return _player.is_on_floor() and absf(_player.global_position.y - surface_y) < 0.06 \
		and absf(_player.position.x - position.x) <= width_columns * 0.5 + 0.45


func _build_world_style(thickness: float) -> void:
	var palette := GameConfig.world_data(world)
	var name := String(palette["name"]).to_lower()
	var decor := String(GameConfig.WORLDS[world - 1]["decor"])
	if name.contains("desierto") or name.contains("cañón") or name.contains("ruinas") or decor == "mesa":
		_build_sandstone(thickness)
	elif name.contains("nieve") or name.contains("montañas") or decor == "snowpine":
		_build_ice(thickness)
	elif name.contains("noche") or name.contains("cueva") or name.contains("luna") \
			or name.contains("aurora") or name.contains("ciudad") or name.contains("volcán"):
		_build_neon(thickness, palette["decor_b"])
	else:
		_build_log(thickness, palette)


func _build_sandstone(thickness: float) -> void:
	_box(Vector3(width_columns, thickness, 1.5), Color8(194, 133, 73), Vector3(0, _top - thickness * 0.5, 0))
	for i in 5:
		var w := width_columns / 5.0 + (0.10 if i % 2 == 0 else -0.06)
		_box(Vector3(w, 0.10 + 0.035 * (i % 3), 1.58), Color8(232, 181, 105),
				Vector3(-width_columns * 0.5 + w * 0.5 + i * width_columns / 5.0, _top - 0.04 + 0.015 * (i % 2), 0))


func _build_log(thickness: float, palette: Dictionary) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = maxf(thickness * 0.72, 0.18)
	mesh.bottom_radius = mesh.top_radius
	mesh.height = width_columns
	mesh.radial_segments = 10
	var trunk := _mesh(mesh, Color8(112, 70, 38), Vector3(0, _top - thickness * 0.45, 0))
	trunk.rotation_degrees.z = 90.0
	_box(Vector3(width_columns * 0.82, 0.08, 1.0), palette["ground"].lightened(0.15), Vector3(0, _top + 0.025, 0))


func _build_neon(thickness: float, color: Color) -> void:
	var body := _box(Vector3(width_columns, thickness, 1.5), Color8(28, 36, 65), Vector3(0, _top - thickness * 0.5, 0))
	body.material_override = _material(Color8(28, 36, 65), color, 1.2)
	var edge := _box(Vector3(width_columns, 0.08, 1.62), color, Vector3(0, _top - 0.02, 0))
	edge.material_override = _material(color, color, 3.2)
	for i in range(int(width_columns)):
		var light := _box(Vector3(0.16, 0.12, 1.66), color.lightened(0.2),
				Vector3(-width_columns * 0.5 + 0.5 + i, _top - thickness, 0))
		light.material_override = _material(color, color, 2.4)


func _build_ice(thickness: float) -> void:
	var ice := _box(Vector3(width_columns, thickness * 1.25, 1.5), Color(0.55, 0.9, 1.0, 0.68),
			Vector3(0, _top - thickness * 0.62, 0))
	var mat := _material(Color(0.55, 0.9, 1.0, 0.68), Color(0.45, 0.85, 1.0), 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	ice.material_override = mat
	_box(Vector3(width_columns, 0.07, 1.55), Color8(232, 250, 255), Vector3(0, _top, 0))


func _box(size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, color, pos)


func _mesh(mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(color)
	instance.position = pos
	_visual.add_child(instance)
	return instance


func _material(color: Color, emission := Color.TRANSPARENT, energy := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	if energy > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = energy
	return material
