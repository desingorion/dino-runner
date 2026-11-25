class_name GroundSegment
extends Node3D
## Tramo reciclable con pista acabada y decoración por biomas.
## El decorado se dibuja con MultiMesh: una llamada de dibujo por malla y material
## en lugar de un nodo por pieza.
const OBSTACLE_SCENE := preload("res://scenes/world/obstacle.tscn")
const COIN_SCENE := preload("res://scenes/world/coin.tscn")
const PROPS_PER_SIDE := 4
const TUFTS := 10
const NO_SHADOW := ["tuft", "pebble"]
static var _meshes := {}
var _materials := {}
var _batches := {}
var _nodes := {}
var _external: ExternalScenery
@onready var _ground: MeshInstance3D = $Ground
@onready var _track: MeshInstance3D = $Track
@onready var _content: Node3D = $Content
@onready var _scenery: Node3D = $Scenery

func setup(ground_material: Material, track_material: Material, materials: Dictionary) -> void:
	_ground.material_override = ground_material
	_track.material_override = track_material
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_materials = materials
	_ensure_meshes()
	if _external == null:
		_external = ExternalScenery.new()
		_external.name = "ExternalScenery"
		_scenery.add_child(_external)
	_build_track_details()

func clear_content() -> void:
	for child in _content.get_children():
		_content.remove_child(child); child.queue_free()
func add_obstacle(kind: Obstacle.Kind, local_position: Vector3) -> void:
	var obstacle := OBSTACLE_SCENE.instantiate() as Obstacle
	obstacle.kind = kind; obstacle.position = local_position; _content.add_child(obstacle)
func add_coin(type: GameConfig.CoinType, local_position: Vector3) -> void:
	var coin := COIN_SCENE.instantiate() as Coin
	coin.coin_type = type; coin.position = local_position; _content.add_child(coin)

## Quita los obstáculos de este tramo que queden entre dos coordenadas Z globales.
func clear_obstacles_between(from_z: float, to_z: float) -> void:
	for child in _content.get_children():
		if child is Obstacle and child.global_position.z >= from_z and child.global_position.z <= to_z:
			_content.remove_child(child); child.queue_free()

func randomize_scenery() -> void:
	var style := int(GameConfig.palette_for_world(GameManager.world)["props"])
	var half_length := GameConfig.SEGMENT_LENGTH * 0.5
	for i in PROPS_PER_SIDE * 2:
		var side := -1.0 if i < PROPS_PER_SIDE else 1.0
		var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.75, 1.55))
		var origin := Vector3(side * (6.5 + randf() * 10.0), 0, randf_range(-half_length, half_length))
		_build_prop(style, Transform3D(b, origin))
		if randf() < 0.35: _small_rocks(Transform3D(b, origin + Vector3(side * 1.2, 0, 0.8)))
	for i in TUFTS:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * randf_range(4.9, 9.0), 0.12, randf_range(-half_length, half_length))
		_add("tuft", "foliage", Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(0.35, 0.3, 0.35) * randf_range(0.7, 1.3)), pos))
	_external.populate(GameManager.world, half_length)
	_flush(_batches, _nodes, _scenery)

func _build_track_details() -> void:
	# Bordillos de dos colores y marcas de carril aportan lectura de velocidad.
	var static_batches := {}
	var static_nodes := {}
	for x in [-4.45, 4.45]:
		for i in 10:
			var z := -9.0 + i * 2.0
			var mat := "accent" if i % 2 == 0 else "line"
			_add("box", mat, Transform3D(Basis().scaled(Vector3(0.3, 0.12, 2.0)), Vector3(x, 0.04, z)), static_batches)
	for z in [-7.5, -2.5, 2.5, 7.5]:
		for x in [-1.45, 1.45]:
			_add("box", "line", Transform3D(Basis().scaled(Vector3(0.08, 0.025, 1.6)), Vector3(x, 0.035, z)), static_batches)
	_flush(static_batches, static_nodes, self)

func _build_prop(style: int, t: Transform3D) -> void:
	match style:
		GameConfig.Props.PINE:
			_add("trunk", "trunk", t * _xf(Vector3(0, 0.85, 0), Vector3(1, 1.7, 1)))
			for y in [1.65, 2.25, 2.8]:
				var w: float = 1.35 - y * 0.2
				_add("cone", "foliage", t * _xf(Vector3(0, y, 0), Vector3(w, 0.85, w), y))
			if GameManager.world == 14:
				_add("cone", "snow", t * _xf(Vector3(0, 3.15, 0), Vector3(0.45, 0.35, 0.45)))
		GameConfig.Props.MESA:
			_add("cyl", "rock", t * _xf(Vector3(0, 1.6, 0), Vector3(2.0, 3.2, 1.7)))
			_add("cyl", "accent", t * _xf(Vector3(0, 2.2, 0), Vector3(2.05, 0.25, 1.75)))
			_add("cyl", "foliage", t * _xf(Vector3(0, 3.28, 0), Vector3(2.15, 0.18, 1.85)))
		GameConfig.Props.PALM:
			for i in 3:
				_add("trunk", "trunk", t * _xf(Vector3(i * 0.18, 0.55 + i * 0.95, 0), Vector3(0.9 - i * 0.1, 1.0, 0.9 - i * 0.1), 0.0, Vector3(0, 0, -0.18 * i)))
			for i in 5:
				var a := i * TAU / 5.0
				_add("sphere", "foliage", t * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, 0.35).scaled_local(Vector3(1.9, 0.14, 0.55)), Vector3(0.45 + cos(a) * 0.8, 3.15, sin(a) * 0.8)))
			_add("sphere", "accent", t * _xf(Vector3(0.5, 2.95, 0.1), Vector3(0.28, 0.28, 0.28)))
		GameConfig.Props.ICE:
			for i in 5:
				var a := i * TAU / 5.0
				_add("cone", "accent", t * _xf(Vector3(cos(a) * 0.45, 0.65 + (i % 2) * 0.3, sin(a) * 0.45), Vector3(0.5, 1.3 + (i % 3) * 0.5, 0.5), 0.0, Vector3(0, 0, cos(a) * 0.2)))
			_add("rock", "rock", t * _xf(Vector3(0, 0.18, 0), Vector3(1.25, 0.38, 1.05)))
		GameConfig.Props.JUNGLE:
			_add("trunk", "trunk", t * _xf(Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 1.2)))
			for d in [Vector4(0, 2.4, 0, 1.6), Vector4(-0.75, 2.0, 0.2, 1.05), Vector4(0.7, 2.1, -0.25, 1.15), Vector4(0, 3.1, 0, 1.0)]:
				_add("sphere", "foliage", t * _xf(Vector3(d.x, d.y, d.z), Vector3.ONE * d.w))
			_add("sphere", "accent", t * _xf(Vector3(0.55, 1.75, 0.55), Vector3.ONE * 0.22))
		GameConfig.Props.RUIN:
			_add("box", "rock", t * _xf(Vector3(0, 0.12, 0), Vector3(1.8, 0.24, 1.4)))
			for x in [-0.55, 0.55]:
				_add("cyl", "stone", t * _xf(Vector3(x, 1.1, 0), Vector3(0.38, 2.0, 0.38)))
				_add("box", "accent", t * _xf(Vector3(x, 2.12, 0), Vector3(0.5, 0.16, 0.5)))
			_add("box", "stone", t * _xf(Vector3(0, 2.3, 0), Vector3(1.7, 0.22, 0.45)))
		GameConfig.Props.MUSHROOM:
			_add("cyl", "stone", t * _xf(Vector3(0, 1.1, 0), Vector3(0.5, 2.2, 0.5)))
			_add("sphere", "glow", t * _xf(Vector3(0, 2.3, 0), Vector3(2.3, 1.1, 2.3)))
			_add("cyl", "stone", t * _xf(Vector3(0.9, 0.35, 0.4), Vector3(0.22, 0.7, 0.22)))
			_add("sphere", "accent", t * _xf(Vector3(0.9, 0.75, 0.4), Vector3(0.75, 0.4, 0.75)))
		GameConfig.Props.CORAL:
			_add("cyl", "foliage", t * _xf(Vector3(0, 0.9, 0), Vector3(0.35, 1.8, 0.35)))
			for i in 4:
				var a := i * TAU / 4.0 + 0.4
				_add("cyl", "foliage", t * _xf(Vector3(cos(a) * 0.35, 1.3, sin(a) * 0.35), Vector3(0.25, 1.1, 0.25), a, Vector3(0, 0, 0.55)))
				_add("sphere", "accent", t * _xf(Vector3(cos(a) * 0.7, 1.85, sin(a) * 0.7), Vector3.ONE * 0.3))
			_add("rock", "rock", t * _xf(Vector3(0, 0.15, 0), Vector3(1.3, 0.35, 1.1)))
		GameConfig.Props.CONE:
			_add("cone", "rock", t * _xf(Vector3(0, 1.9, 0), Vector3(3.4, 3.8, 3.4)))
			_add("cone", "accent", t * _xf(Vector3(0, 3.35, 0), Vector3(1.15, 0.9, 1.15)))
			_add("sphere", "foliage", t * _xf(Vector3(1.6, 0.3, 0.9), Vector3(1.0, 0.6, 0.9)))
		GameConfig.Props.BONES:
			for i in 4:
				var z := -0.9 + i * 0.6
				for s in [-1.0, 1.0]:
					_add("cyl", "foliage", t * _xf(Vector3(s * 0.55, 0.9, z), Vector3(0.16, 1.9, 0.16), 0.0, Vector3(0, 0, -s * 0.35)))
			_add("cyl", "foliage", t * _xf(Vector3(0, 1.55, 0), Vector3(0.22, 2.4, 0.22), 0.0, Vector3(PI * 0.5, 0, 0)))
			_add("sphere", "foliage", t * _xf(Vector3(0, 1.4, 1.5), Vector3(0.9, 0.75, 1.1)))
		GameConfig.Props.CACTUS:
			_add("trunk", "foliage", t * _xf(Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 1.4)))
			for side in [-1.0, 1.0]:
				_add("trunk", "foliage", t * _xf(Vector3(side * 0.48, 1.25, 0), Vector3(0.75, 0.8, 0.75)))
				_add("sphere", "foliage", t * _xf(Vector3(side * 0.3, 0.92, 0), Vector3(0.65, 0.22, 0.22)))
			_add("sphere", "accent", t * _xf(Vector3(0, 2.05, 0), Vector3.ONE * 0.25))

func _small_rocks(t: Transform3D) -> void:
	for i in 3:
		_add("pebble", "rock", t * _xf(Vector3(i * 0.3, 0.1, -0.4 + i * 0.3), Vector3(0.45, 0.28, 0.38) * (1.0 - i * 0.15), i * 1.3))

func _xf(pos: Vector3, scale_value: Vector3, yaw := 0.0, euler := Vector3.ZERO) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis.from_euler(euler)
	return Transform3D(b.scaled_local(scale_value), pos)

func _add(mesh_key: String, mat_key: String, xf: Transform3D, batches: Variant = null) -> void:
	var target: Dictionary = _batches if batches == null else batches
	var key := mesh_key + "|" + mat_key
	if not target.has(key): target[key] = []
	target[key].append(xf)

func _flush(batches: Dictionary, nodes: Dictionary, parent: Node3D) -> void:
	for key in nodes:
		if not batches.has(key): (nodes[key] as MultiMeshInstance3D).multimesh.visible_instance_count = 0
	for key in batches:
		var list: Array = batches[key]
		var node: MultiMeshInstance3D = nodes.get(key)
		if node == null:
			var parts: PackedStringArray = (key as String).split("|")
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _meshes[parts[0]]
			node = MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = _materials[parts[1]]
			node.visibility_range_end = GameConfig.SCENERY_VISIBLE_RANGE + GameConfig.SEGMENT_LENGTH
			if parts[0] in NO_SHADOW or parent == self:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
			nodes[key] = node
		var multimesh := node.multimesh
		if multimesh.instance_count < list.size():
			multimesh.instance_count = nearest_po2(list.size())
		for i in list.size():
			multimesh.set_instance_transform(i, list[i])
		multimesh.visible_instance_count = list.size()
	batches.clear()

static func _ensure_meshes() -> void:
	if not _meshes.is_empty(): return
	var sphere := SphereMesh.new(); sphere.radius = 0.7; sphere.height = 1.4; sphere.radial_segments = 10; sphere.rings = 5
	var rock := SphereMesh.new(); rock.radius = 0.6; rock.height = 0.8; rock.radial_segments = 7; rock.rings = 3
	var pebble := SphereMesh.new(); pebble.radius = 0.5; pebble.height = 0.7; pebble.radial_segments = 5; pebble.rings = 2
	var trunk := CylinderMesh.new(); trunk.top_radius = 0.16; trunk.bottom_radius = 0.22; trunk.height = 1.0; trunk.radial_segments = 8; trunk.rings = 1
	var cyl := CylinderMesh.new(); cyl.top_radius = 0.5; cyl.bottom_radius = 0.5; cyl.height = 1.0; cyl.radial_segments = 10; cyl.rings = 1
	var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 0.7; cone.height = 1.4; cone.radial_segments = 7; cone.rings = 1
	_meshes = {"sphere": sphere, "rock": rock, "pebble": pebble, "trunk": trunk, "cyl": cyl, "cone": cone, "tuft": cone, "box": BoxMesh.new()}
