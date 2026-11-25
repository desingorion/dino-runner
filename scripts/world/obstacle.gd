class_name Obstacle
extends Area3D
## Obstáculos temáticos por mundo, gigantes, barras móviles, troncos para saltar,
## pelotas saltarinas y puertas de turbo. Mallas y materiales compartidos.

enum Kind { CACTUS, ROCK, GIANT, SWEEPER, BOOST_GATE, HURDLE, BOUNCER }
const KIND_DATA := {
	Kind.CACTUS: {"hitbox": Vector3(0.9, 2.0, 0.7), "color": Color(0.18, 0.55, 0.22)},
	Kind.ROCK: {"hitbox": Vector3(1.3, 0.8, 1.0), "color": Color(0.5, 0.5, 0.56)},
	Kind.GIANT: {"hitbox": Vector3(2.0, 4.5, 1.8), "color": Color(0.36, 0.2, 0.55)},
	Kind.SWEEPER: {"hitbox": Vector3(2.4, 0.65, 0.7), "color": Color(1.0, 0.25, 0.12)},
	Kind.BOOST_GATE: {"hitbox": Vector3(2.8, 3.5, 0.5), "color": Color(0.05, 0.8, 1.0)},
	Kind.HURDLE: {"hitbox": Vector3(2.6, 0.7, 0.6), "color": Color(0.55, 0.33, 0.16)},
	Kind.BOUNCER: {"hitbox": Vector3(1.0, 1.0, 1.0), "color": Color(1.0, 0.35, 0.6)},
}
const SMASH_POINTS := 25
const BOUNCE_HEIGHT := 2.6
static var _materials := {}
static var _meshes := {}
@export var kind: Kind = Kind.CACTUS
var origin_x := 0.0
var _time := 0.0
var _resolved := false
var _passed := false
@onready var _visual: Node3D = $Visual
@onready var _shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	origin_x = position.x
	_time = randf() * TAU
	var data: Dictionary = KIND_DATA[kind]
	var hitbox: Vector3 = data["hitbox"]
	var box := BoxShape3D.new(); box.size = hitbox
	_shape.shape = box; _shape.position.y = hitbox.y * 0.5
	var palette := GameConfig.palette_for_world(GameManager.world)
	match kind:
		Kind.CACTUS: _build_themed(int(palette["obstacle_theme"]))
		Kind.ROCK:
			var rock := _mat("rock_%d" % GameManager.world, (palette["ground"] as Color).darkened(0.35).lerp(Color(0.55, 0.55, 0.6), 0.5), 0.9)
			_part(_sphere_mesh(), Vector3(0, 0.35, 0), Vector3(1.4, 0.95, 1.15), rock)
			_part(_sphere_mesh(), Vector3(0.25, 0.65, 0.1), Vector3(0.9, 0.7, 0.8), rock)
			_visual.rotation.y = randf_range(-0.4, 0.4)
		Kind.GIANT:
			var stone := _mat("giant", data["color"], 0.7)
			var trim := _mat("giant_trim", Color(1.0, 0.78, 0.25), 0.4, 0.5)
			_part(_box_mesh(), Vector3(0, 2.25, 0), Vector3(1.8, 4.5, 1.6), stone)
			_part(_box_mesh(), Vector3(0, 4.3, 0), Vector3(2.2, 0.35, 1.9), trim)
			_part(_box_mesh(), Vector3(0, 0.15, 0), Vector3(2.1, 0.3, 1.85), trim)
		Kind.SWEEPER:
			var hot := _mat("sweeper", data["color"], 0.5, 0.8)
			_part(_box_mesh(), Vector3(0, 0.325, 0), Vector3(2.4, 0.65, 0.7), hot)
			_part(_cyl_mesh(), Vector3(0, 0.75, 0), Vector3(0.35, 1.5, 0.35), _mat("post", Color(0.95, 0.95, 1.0), 0.4))
		Kind.BOOST_GATE:
			var glow := _mat("gate", data["color"], 0.3, 1.4)
			_part(_box_mesh(), Vector3(-1.4, 1.75, 0), Vector3(0.3, 3.5, 0.5), glow)
			_part(_box_mesh(), Vector3(1.4, 1.75, 0), Vector3(0.3, 3.5, 0.5), glow)
			_part(_box_mesh(), Vector3(0, 3.35, 0), Vector3(3.1, 0.35, 0.5), glow)
		Kind.HURDLE:
			var wood := _mat("hurdle", data["color"], 0.85)
			var stripe := _mat("hurdle_stripe", Color(1.0, 0.85, 0.2), 0.6, 0.35)
			var trunk := _part(_cyl_mesh(), Vector3(0, 0.42, 0), Vector3(0.55, 2.6, 0.55), wood)
			trunk.rotation.z = PI * 0.5
			_part(_box_mesh(), Vector3(-1.15, 0.2, 0), Vector3(0.22, 0.4, 0.5), stripe)
			_part(_box_mesh(), Vector3(1.15, 0.2, 0), Vector3(0.22, 0.4, 0.5), stripe)
		Kind.BOUNCER:
			_part(_sphere_mesh(), Vector3.ZERO, Vector3.ONE * 0.85, _mat("bouncer", data["color"], 0.25, 0.25))
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_time += delta
	match kind:
		Kind.SWEEPER:
			if not _resolved:
				position.x = origin_x + sin(_time * 1.8) * 1.4
				_visual.rotation.y += delta * 2.0
		Kind.GIANT: _visual.scale.y = 1.0 + sin(_time * 2.2) * 0.025
		Kind.BOOST_GATE: _visual.scale = Vector3.ONE * (1.0 + sin(_time * 8.0) * 0.035)
		Kind.BOUNCER:
			var height := absf(sin(_time * 2.4)) * BOUNCE_HEIGHT
			_visual.position.y = height + 0.5
			_shape.position.y = height + 0.5
			var squash := clampf(height * 2.0, 0.0, 1.0)
			_visual.scale = Vector3(1.0 + (1.0 - squash) * 0.25, 0.75 + squash * 0.25, 1.0 + (1.0 - squash) * 0.25)
	if not _passed and not _resolved and kind != Kind.BOOST_GATE and global_position.z > GameManager.player_z + 1.0:
		_passed = true
		GameManager.register_dodge()

func smash() -> void:
	_resolved = true; set_deferred("monitoring", false)
	GameManager.add_score(SMASH_POINTS)
	if FxPool.instance != null:
		FxPool.instance.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.5), 18)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.25)
	tween.tween_property(self, "position:y", position.y + 1.5, 0.25)
	tween.chain().tween_callback(queue_free)

func _on_body_entered(body: Node3D) -> void:
	if _resolved or not body is Player: return
	if kind == Kind.BOOST_GATE:
		_resolved = true
		if GameManager.is_boosting:
			GameManager.complete_boost_gate(); smash()
		else: GameManager.end_run("¡Usa el turbo en la puerta!")
	elif GameManager.is_invincible:
		GameManager.register_hit(); smash()
	else: GameManager.end_run()

# --- Variantes visuales por mundo (misma caja de colisión) ---------------------
func _build_themed(theme: int) -> void:
	match theme:
		GameConfig.ObstacleTheme.STUMP:
			_part(_cyl_mesh(), Vector3(0, 0.45, 0), Vector3(0.75, 0.9, 0.75), _mat("bark", Color(0.42, 0.26, 0.14), 0.9))
			_part(_sphere_mesh(), Vector3(0, 1.35, 0), Vector3(1.25, 1.2, 1.1), _mat("bush", Color(0.2, 0.62, 0.25), 0.8))
			_part(_sphere_mesh(), Vector3(0.18, 1.85, 0.05), Vector3(0.75, 0.65, 0.7), _mat("bush_light", Color(0.36, 0.78, 0.3), 0.8))
		GameConfig.ObstacleTheme.CACTUS:
			var green := _mat("cactus", Color(0.18, 0.6, 0.25), 0.75)
			_part(_cyl_mesh(), Vector3(0, 1, 0), Vector3(0.6, 2.0, 0.6), green)
			_part(_cyl_mesh(), Vector3(-0.42, 1.25, 0), Vector3(0.3, 0.75, 0.3), green)
			_part(_cyl_mesh(), Vector3(0.42, 0.95, 0), Vector3(0.3, 0.65, 0.3), green)
			_part(_box_mesh(), Vector3(0, 0.82, 0), Vector3(1.0, 0.22, 0.24), green)
		GameConfig.ObstacleTheme.ICE_SPIKE:
			var ice := _mat("ice", Color(0.62, 0.88, 1.0), 0.15, 0.15)
			_part(_cone_mesh(), Vector3(0, 1.0, 0), Vector3(0.75, 2.0, 0.75), ice)
			_part(_cone_mesh(), Vector3(0.38, 0.55, 0.1), Vector3(0.4, 1.1, 0.4), ice)
			_part(_cone_mesh(), Vector3(-0.35, 0.45, -0.1), Vector3(0.35, 0.9, 0.35), ice)
		GameConfig.ObstacleTheme.MUSHROOM:
			var night: bool = GameConfig.palette_for_world(GameManager.world)["night"]
			_part(_cyl_mesh(), Vector3(0, 0.6, 0), Vector3(0.45, 1.2, 0.45), _mat("stem", Color(0.96, 0.93, 0.85), 0.8))
			var cap_color := Color(0.62, 0.35, 1.0) if night else Color(0.95, 0.22, 0.25)
			_part(_sphere_mesh(), Vector3(0, 1.45, 0), Vector3(1.35, 0.8, 1.35), _mat("cap_%s" % night, cap_color, 0.55, 0.9 if night else 0.0))
			_part(_sphere_mesh(), Vector3(0.3, 1.75, 0.25), Vector3(0.28, 0.2, 0.28), _mat("dots", Color(1, 1, 0.92), 0.6, 0.4 if night else 0.0))
		GameConfig.ObstacleTheme.LAVA:
			_part(_cyl_mesh(), Vector3(0, 0.85, 0), Vector3(0.85, 1.7, 0.85), _mat("basalt", Color(0.2, 0.15, 0.2), 0.95))
			_part(_cone_mesh(), Vector3(0, 1.85, 0), Vector3(0.7, 0.45, 0.7), _mat("lava", Color(1.0, 0.45, 0.1), 0.4, 2.0))
		GameConfig.ObstacleTheme.CRYSTAL:
			var gem := _mat("crystal", Color(1.0, 0.45, 0.85), 0.1, 0.8)
			_part(_prism_mesh(), Vector3(0, 1.0, 0), Vector3(0.55, 2.0, 0.55), gem)
			var side := _part(_prism_mesh(), Vector3(0.35, 0.6, 0), Vector3(0.32, 1.2, 0.32), gem)
			side.rotation.z = -0.35
		GameConfig.ObstacleTheme.CORAL:
			var coral := _mat("coral", Color(1.0, 0.45, 0.5), 0.6, 0.2)
			_part(_cyl_mesh(), Vector3(0, 0.8, 0), Vector3(0.35, 1.6, 0.35), coral)
			var a := _part(_cyl_mesh(), Vector3(-0.3, 1.25, 0), Vector3(0.25, 1.0, 0.25), coral); a.rotation.z = 0.6
			var b := _part(_cyl_mesh(), Vector3(0.3, 1.45, 0), Vector3(0.25, 0.9, 0.25), coral); b.rotation.z = -0.6
			_part(_sphere_mesh(), Vector3(0, 1.75, 0), Vector3(0.45, 0.45, 0.45), _mat("coral_tip", Color(1.0, 0.85, 0.35), 0.5, 0.4))
		GameConfig.ObstacleTheme.BONE:
			var bone := _mat("bone", Color(0.97, 0.93, 0.84), 0.7)
			var l := _part(_cyl_mesh(), Vector3(-0.25, 1.0, 0), Vector3(0.28, 2.0, 0.28), bone); l.rotation.z = 0.25
			var r := _part(_cyl_mesh(), Vector3(0.25, 1.0, 0), Vector3(0.28, 2.0, 0.28), bone); r.rotation.z = -0.25
			_part(_sphere_mesh(), Vector3(0, 1.9, 0), Vector3(0.75, 0.6, 0.65), bone)
		_:
			var stone := _mat("column", Color(0.93, 0.88, 0.78), 0.85)
			_part(_cyl_mesh(), Vector3(0, 1.0, 0), Vector3(0.65, 1.7, 0.65), stone)
			_part(_box_mesh(), Vector3(0, 0.1, 0), Vector3(0.9, 0.2, 0.9), stone)
			_part(_box_mesh(), Vector3(0, 1.9, 0), Vector3(0.95, 0.22, 0.95), _mat("column_gold", Color(1.0, 0.8, 0.3), 0.4, 0.3))

func _part(mesh: Mesh, pos: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh; instance.position = pos; instance.scale = scale_value; instance.material_override = material
	instance.visibility_range_end = GameConfig.SCENERY_VISIBLE_RANGE
	_visual.add_child(instance)
	return instance

# Mallas unitarias compartidas por todos los obstáculos; el tamaño va en la escala.
static func _box_mesh() -> Mesh:
	if not _meshes.has("box"): _meshes["box"] = BoxMesh.new()
	return _meshes["box"]
static func _cyl_mesh() -> Mesh:
	if not _meshes.has("cyl"):
		var m := CylinderMesh.new(); m.top_radius = 0.5; m.bottom_radius = 0.5; m.height = 1.0; m.radial_segments = 10; m.rings = 1
		_meshes["cyl"] = m
	return _meshes["cyl"]
static func _cone_mesh() -> Mesh:
	if not _meshes.has("cone"):
		var m := CylinderMesh.new(); m.top_radius = 0.0; m.bottom_radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 1
		_meshes["cone"] = m
	return _meshes["cone"]
static func _prism_mesh() -> Mesh:
	if not _meshes.has("prism"):
		var m := CylinderMesh.new(); m.top_radius = 0.2; m.bottom_radius = 0.5; m.height = 1.0; m.radial_segments = 6; m.rings = 1
		_meshes["prism"] = m
	return _meshes["prism"]
static func _sphere_mesh() -> Mesh:
	if not _meshes.has("sphere"):
		var m := SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 12; m.rings = 6
		_meshes["sphere"] = m
	return _meshes["sphere"]

static func _mat(key: String, color: Color, roughness: float, emission := 0.0) -> StandardMaterial3D:
	if not _materials.has(key):
		var material := StandardMaterial3D.new(); material.albedo_color = color; material.roughness = roughness
		material.rim_enabled = true; material.rim = 0.25; material.rim_tint = 0.6
		if emission > 0.0:
			material.emission_enabled = true; material.emission = color; material.emission_energy_multiplier = emission
		_materials[key] = material
	return _materials[key]
