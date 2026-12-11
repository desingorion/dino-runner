class_name Obstacle
extends Area3D
## Obstáculo del VBA: tipo 1 = cactus (20x24 pt), tipo 2 = nopal con tunas (26x30 pt).
## Las formas replican las figuras del Excel. Al tocar al dino pregunta al jugador
## qué hacer (las reglas de golpe viven en GameManager.register_hit).

enum Kind { CACTUS = 1, NOPAL = 2, BIRD = 3, PLANE = 4, MISSILE = 5 }

@export var kind: Kind = Kind.CACTUS
@export_range(0, 3) var size_variant := 1  # 0 chico, 1 normal, 2 alto, 3 doble

@onready var _visual: Node3D = $Visual
@onready var _shape: CollisionShape3D = $CollisionShape3D

var _hit := false
var approach_speed := 0.0
var health := 1
var _age := 0.0
var _wing_meshes: Array[Node3D] = []
var _base_y := 0.0
var previous_position := Vector3.ZERO
var _world_color := Color.WHITE
var gun_cooldown := 0.0
var gun_charge := 0.0
var muzzle_warning: MeshInstance3D


# Materiales compartidos (uno por color) y contorno oscuro: así el obstáculo se ve en
# cualquier mundo y también de noche.
static var _materials := {}
static var _outline: StandardMaterial3D


func _ready() -> void:
	add_to_group("air_targets")
	_base_y = position.y
	previous_position = position
	_world_color = _contrast_color(GameConfig.world_data(GameManager.world)["sky"])
	var size := GameConfig.obstacle_size(kind)
	var variant_scale := Vector2(1.0, 1.0)
	match size_variant:
		0:
			variant_scale = Vector2(0.72, 0.72)
		2:
			variant_scale = Vector2(0.88, 1.35)
		3:
			variant_scale = Vector2(1.75, 0.92)
	size.x *= variant_scale.x
	size.y *= variant_scale.y
	_visual.scale = Vector3(variant_scale.x, variant_scale.y, 1.0)
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	_shape.position.y = size.y * 0.5
	if kind == Kind.CACTUS:
		_build_cactus(size)
	elif kind == Kind.NOPAL:
		_build_nopal(size)
	else:
		health = 3 if kind == Kind.PLANE else 1
		_build_aircraft()
	reset_physics_interpolation()
	area_entered.connect(_on_area_entered)


func smash() -> void:
	if _hit:
		return
	_hit = true
	set_gun_warning(0.0)
	set_deferred("monitoring", false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.25)
	tween.tween_property(self, "position:y", position.y + 1.5, 0.25)
	tween.chain().tween_callback(queue_free)


func _on_area_entered(area: Area3D) -> void:
	var player := area.get_parent() as Player
	if player == null or _hit:
		return
	if player.hit_obstacle(self):
		_hit = true  # una sola penalización por obstáculo


# Figuras del VBA (x, y desde arriba, ancho, alto, en pt) -> cajas.
func _build_cactus(size: Vector3) -> void:
	var color := _world_color
	var parts := [
		[7, 0, 6, 24], [0, 6, 5, 10], [0, 13, 10, 4], [15, 3, 5, 10], [11, 10, 9, 4],
	]
	var total_w := GameConfig.OBSTACLE_SIZE[1].x as float
	var total_h := GameConfig.OBSTACLE_SIZE[1].y as float
	for p in parts:
		_add_part(BoxMesh.new(), p, total_w, total_h, color)


func _build_nopal(size: Vector3) -> void:
	var xs := [9, 0, 16, 8, 3, 18, 10, 4, 20]
	var ys := [12, 9, 5, 0, 1, 0, 18, 16, 12]
	var ws := [9, 11, 10, 11, 5, 5, 1, 1, 1]
	var hs := [18, 14, 14, 15, 5, 5, 3, 3, 3]
	var total_w := GameConfig.OBSTACLE_SIZE[2].x as float
	var total_h := GameConfig.OBSTACLE_SIZE[2].y as float
	for j in xs.size():
		var color := _world_color
		if j == 4 or j == 5:
			color = Color8(207, 77, 112)
		elif j >= 6:
			color = Color8(225, 238, 163)
		_add_part(SphereMesh.new(), [xs[j], ys[j], ws[j], hs[j]], total_w, total_h, color)


func _add_part(mesh: Mesh, p: Array, total_w: float, total_h: float, color: Color) -> void:
	var w := float(p[2]) * GameConfig.PT
	var h := float(p[3]) * GameConfig.PT
	var depth := minf(w, h) * 0.8 + 0.1
	var instance := MeshInstance3D.new()
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = Vector3(w, h, depth)
	else:
		var sphere := mesh as SphereMesh
		sphere.radial_segments = 12
		sphere.rings = 6
		sphere.radius = 0.5
		sphere.height = 1.0
		instance.scale = Vector3(w, h, depth)
	instance.mesh = mesh
	instance.position = Vector3(
		(float(p[0]) + float(p[2]) * 0.5 - total_w * 0.5) * GameConfig.PT,
		(total_h - float(p[1]) - float(p[3]) * 0.5) * GameConfig.PT,
		0.0)
	instance.material_override = _material_for(color)
	_visual.add_child(instance)
	# Contorno: la misma malla un poco mayor, con las caras invertidas y color oscuro.
	var hull := MeshInstance3D.new()
	hull.mesh = mesh
	hull.scale = Vector3.ONE * 1.16
	hull.material_override = _outline_material()
	instance.add_child(hull)


static func _material_for(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.85
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.0
		_materials[key] = material
	return _materials[key]


static func _outline_material() -> StandardMaterial3D:
	if _outline == null:
		_outline = StandardMaterial3D.new()
		_outline.albedo_color = Color8(18, 24, 30)
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	return _outline


static func _contrast_color(background: Color) -> Color:
	# Color sólido y saturado; alterna entre verde lima y turquesa según luminancia del cielo.
	var luminance := background.r * 0.2126 + background.g * 0.7152 + background.b * 0.0722
	return Color8(15, 92, 48) if luminance > 0.62 else Color8(76, 255, 154)


## De noche los obstáculos brillan un poco para distinguirse (0 = día, 1 = noche).
static func apply_night(night: float) -> void:
	for key in _materials:
		(_materials[key] as StandardMaterial3D).emission_energy_multiplier = 0.45 * night
func _physics_process(delta: float) -> void:
	previous_position = global_position
	if GameManager.state != GameManager.State.PLAYING or _hit:
		return
	_age += delta
	if approach_speed > 0.0:
		position.x -= approach_speed * delta
		if kind == Kind.BIRD:
			position.y = _base_y + sin(_age * 2.4) * 0.42
		elif kind == Kind.MISSILE and _age < 1.0:
			var player := get_tree().get_first_node_in_group("player") as Player
			if player != null:
				position.y = move_toward(position.y, player.position.y + 0.5, delta * 0.7)
	for wing in _wing_meshes:
		wing.rotation.z = sin(_age * 14.0) * 0.5


func take_fire(damage: int) -> bool:
	if _hit:
		return false
	health -= damage
	if health <= 0:
		smash()
		GameManager.add_score(30 if kind == Kind.PLANE else 10)
		return true
	return false


func _build_aircraft() -> void:
	process_physics_priority = 20
	var body := _material_for(Color8(96, 133, 158))
	var light := _material_for(Color8(221, 230, 220))
	var red := _material_for(Color8(235, 83, 48))
	var cockpit := _material_for(Color8(41, 204, 221))
	if kind == Kind.BIRD:
		body = _material_for(Color8(97, 70, 136))
		DinoDetail.ball(_visual, Vector3(1.0, 0.48, 0.45), Vector3(0, 0.4, 0), body)
		DinoDetail.ball(_visual, Vector3(0.46, 0.42, 0.44), Vector3(-0.50, 0.56, 0), body)
		_air_box(Vector3(0.30, 0.10, 0.25), Vector3(-0.77, 0.50, 0), red)
		DinoDetail.ball(_visual, Vector3(0.10, 0.10, 0.07), Vector3(-0.6, 0.65, 0.22), light)
		for side in [-1.0, 1.0]:
			var wing := _air_box(Vector3(0.6, 0.10, 1.0), Vector3(0.03, 0.52, side * 0.5), body)
			_wing_meshes.append(wing)
	elif kind == Kind.PLANE:
		add_to_group("enemy_planes")
		DinoDetail.ball(_visual, Vector3(2.8, 0.60, 0.65), Vector3(0, 0.58, 0), body)
		DinoDetail.ball(_visual, Vector3(0.88, 0.36, 0.55), Vector3(-0.50, 0.86, 0.10), cockpit)
		var wing := _air_box(Vector3(1.0, 0.12, 2.7), Vector3(0.15, 0.52, 0), light)
		wing.rotation.y = -0.14
		_air_box(Vector3(0.75, 0.11, 1.3), Vector3(1.02, 0.70, 0), body)
		_air_box(Vector3(0.6, 0.62, 0.10), Vector3(1.08, 0.90, 0), red)
		_air_box(Vector3(0.15, 0.04, 0.30), Vector3(0.1, 0.62, 1.3), red)
		DinoDetail.ball(_visual, Vector3(0.42, 0.30, 0.35), Vector3(1.44, 0.55, 0), red)
		_air_box(Vector3(0.36, 0.16, 0.20), Vector3(-1.38, 0.58, 0.40), body)
		muzzle_warning = MeshInstance3D.new()
		var warning_mesh := SphereMesh.new()
		warning_mesh.radius = 0.5
		warning_mesh.height = 1.0
		warning_mesh.radial_segments = 8
		warning_mesh.rings = 4
		muzzle_warning.mesh = warning_mesh
		muzzle_warning.material_override = AirCombat._material(Color8(255, 216, 65))
		muzzle_warning.position = Vector3(-1.60, 0.58, 0.44)
		muzzle_warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		muzzle_warning.visible = false
		_visual.add_child(muzzle_warning)
	else:
		DinoDetail.ball(_visual, Vector3(1.6, 0.36, 0.38), Vector3(0, 0.35, 0), light)
		DinoDetail.ball(_visual, Vector3(0.40, 0.38, 0.39), Vector3(-0.61, 0.35, 0), red)
		_air_box(Vector3(0.45, 0.60, 0.10), Vector3(0.48, 0.35, 0), body)
		_air_box(Vector3(0.45, 0.10, 0.70), Vector3(0.48, 0.35, 0), body)
		DinoDetail.ball(_visual, Vector3(0.6, 0.23, 0.23), Vector3(0.96, 0.35, 0), red)


func _air_box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = at
	mi.material_override = material
	_visual.add_child(mi)
	return mi


func set_gun_warning(amount: float) -> void:
	if muzzle_warning == null:
		return
	muzzle_warning.visible = amount > 0.0 and not _hit
	muzzle_warning.scale = Vector3.ONE * lerpf(0.14, 0.42, clampf(amount, 0.0, 1.0))


func gun_position() -> Vector3:
	return _visual.to_global(Vector3(-1.60, 0.58, 0.44))
