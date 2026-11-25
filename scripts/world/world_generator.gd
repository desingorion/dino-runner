class_name WorldGenerator
extends Node3D
## Pista infinita reciclada con rutas seguras, recompensas, desafíos y patrones
## que se desbloquean misión a misión.
const SEGMENT_SCENE := preload("res://scenes/world/ground_segment.tscn")
const COLOR_TWEEN_TIME := 1.5
@export var player: Node3D
var _segments: Array[GroundSegment] = []
var _mat_ground := StandardMaterial3D.new()
var _mat_track_a := StandardMaterial3D.new()
var _mat_track_b := StandardMaterial3D.new()
var _materials := {}
var _corridor_x := 0.0
var _rows_since_obstacle := 0
var _gate_spawned := false

func _ready() -> void:
	_create_materials()
	_apply_palette(GameConfig.palette_for_world(GameManager.world))
	GameManager.world_changed.connect(_on_world_changed)
	GameManager.challenge_changed.connect(_on_challenge_changed)
	GameManager.mission_started.connect(_on_mission_started)
	for i in GameConfig.SEGMENT_COUNT:
		var segment := SEGMENT_SCENE.instantiate() as GroundSegment
		add_child(segment); segment.position.z = GameConfig.SEGMENT_LENGTH * (1 - i)
		segment.setup(_mat_ground, _mat_track_a if i % 2 == 0 else _mat_track_b, _materials)
		_populate(segment, i < GameConfig.SAFE_SEGMENTS); _segments.append(segment)

func _process(_delta: float) -> void:
	if player == null: return
	var limit := player.global_position.z + GameConfig.SEGMENT_LENGTH * 1.5
	for segment in _segments:
		if segment.position.z > limit:
			segment.position.z -= GameConfig.SEGMENT_LENGTH * GameConfig.SEGMENT_COUNT
			_populate(segment, false)

func _populate(segment: GroundSegment, safe: bool) -> void:
	segment.clear_content(); segment.randomize_scenery()
	var rows := GameConfig.ROWS_PER_SEGMENT
	var row_length := GameConfig.SEGMENT_LENGTH / rows
	for i in range(rows - 1, -1, -1):
		var z := -GameConfig.SEGMENT_LENGTH * 0.5 + row_length * (i + 0.5)
		_rows_since_obstacle += 1
		if GameManager.challenge_active and not _gate_spawned and not safe:
			_gate_spawned = true
			segment.add_obstacle(Obstacle.Kind.BOOST_GATE, Vector3(_corridor_x, 0, z))
			_spawn_coin_arc(segment, z + 8.0, _corridor_x)
		elif not safe and _rows_since_obstacle >= GameConfig.MIN_ROWS_BETWEEN_OBSTACLES and randf() < _obstacle_chance():
			_spawn_obstacle_row(segment, z, row_length); _rows_since_obstacle = 0
		elif randf() < GameConfig.COIN_ROW_CHANCE:
			_spawn_coin_pair(segment, z)

func _obstacle_chance() -> float: return clampf(0.42 + 0.03 * (GameManager.world - 1), 0.42, 0.82)
func _spawn_obstacle_row(segment: GroundSegment, z: float, row_length: float) -> void:
	var world := GameManager.world
	var seconds_between_rows := row_length * _rows_since_obstacle / maxf(GameManager.speed, 1.0)
	var max_drift := clampf(GameConfig.LATERAL_SPEED * seconds_between_rows * 0.5, 0.6, 2.4)
	var limit := GameConfig.TRACK_HALF_WIDTH - GameConfig.CORRIDOR_HALF_WIDTH
	_corridor_x = clampf(_corridor_x + randf_range(-max_drift, max_drift), -limit, limit)
	var density := clampf(0.48 + 0.025 * (world - 1), 0.48, 0.85)
	var edge := GameConfig.TRACK_HALF_WIDTH - 0.6
	var buffer := GameConfig.CORRIDOR_HALF_WIDTH + 0.7
	_fill_side(segment, z, -edge, _corridor_x - buffer, density)
	_fill_side(segment, z, _corridor_x + buffer, edge, density)
	# El pasillo libre recibe a veces un reto que se esquiva saltando o con ritmo.
	var roll := randf()
	if world >= 2 and roll < 0.32:
		var kind := _corridor_challenge(world)
		segment.add_obstacle(kind, Vector3(_corridor_x, 0, z))
		if kind == Obstacle.Kind.HURDLE: _spawn_coin_arc(segment, z + 3.6, _corridor_x, 5)
	elif roll < 0.75: segment.add_coin(GameConfig.random_coin_type(), Vector3(_corridor_x, 0, z))

func _corridor_challenge(world: int) -> Obstacle.Kind:
	var options: Array[Obstacle.Kind] = [Obstacle.Kind.ROCK, Obstacle.Kind.HURDLE]
	if world >= 4: options.append(Obstacle.Kind.SWEEPER)
	if world >= 6: options.append(Obstacle.Kind.BOUNCER)
	if world >= 9: options.append(Obstacle.Kind.HURDLE)
	return options.pick_random()

func _fill_side(segment: GroundSegment, z: float, from_x: float, to_x: float, density: float) -> void:
	var x := from_x
	while x <= to_x:
		if randf() < density:
			var roll := randf()
			var kind := Obstacle.Kind.GIANT if GameManager.world >= 3 and roll < 0.14 else (Obstacle.Kind.CACTUS if roll < 0.72 else Obstacle.Kind.ROCK)
			segment.add_obstacle(kind, Vector3(x, 0, z + randf_range(-0.6, 0.6)))
		x += randf_range(1.6, 2.4)

func _spawn_coin_pair(segment: GroundSegment, z: float) -> void:
	var x := clampf(_corridor_x + randf_range(-0.6, 0.6), -3.4, 3.4)
	var type := GameConfig.random_coin_type()
	# Algunas filas forman zigzag para variar el recorrido.
	var zigzag := GameManager.world >= 3 and randf() < 0.3
	var offsets := [-2.4, -1.2, 0.0, 1.2, 2.4]
	for i in offsets.size():
		var dx := sin(i * 1.2) * 0.9 if zigzag else 0.0
		segment.add_coin(type, Vector3(clampf(x + dx, -3.4, 3.4), 0, z + offsets[i]))

func _spawn_coin_arc(segment: GroundSegment, z: float, x: float, count := 7) -> void:
	for i in count:
		var height := sin(float(i) / (count - 1) * PI) * 1.4
		segment.add_coin(GameConfig.CoinType.GOLD if count == 7 and i == 3 else GameConfig.CoinType.GREEN, Vector3(x, height, z - i * 1.2))

func _on_challenge_changed(active: bool) -> void:
	if not active or player == null:
		return
	_gate_spawned = true
	# Inserta la puerta en un tramo ya visible, 55 m por delante del jugador.
	var target_z := player.global_position.z - GameConfig.CHALLENGE_WARNING
	var best: GroundSegment = null
	var best_distance := INF
	for segment in _segments:
		var local_z := target_z - segment.position.z
		if absf(local_z) <= GameConfig.SEGMENT_LENGTH * 0.45:
			var distance := absf(local_z)
			if distance < best_distance:
				best = segment
				best_distance = distance
	if best != null:
		var gate_x := clampf(player.position.x, -2.2, 2.2)
		best.add_obstacle(Obstacle.Kind.BOOST_GATE, Vector3(gate_x, 0, target_z - best.position.z))
		_spawn_coin_arc(best, target_z - best.position.z + 12.0, gate_x)

func _on_mission_started(_mission: int) -> void:
	# Tramo despejado para leer el objetivo sin sobresaltos.
	if player == null: return
	var z := player.global_position.z
	for segment in _segments:
		segment.clear_obstacles_between(z - GameConfig.MISSION_SAFE_DISTANCE, z + 2.0)

func _create_materials() -> void:
	# Ruido procedural generado en memoria: da textura sin añadir peso al proyecto.
	var noise := FastNoiseLite.new(); noise.frequency = 0.08; noise.fractal_octaves = 3
	var detail := NoiseTexture2D.new(); detail.width = 128; detail.height = 128; detail.seamless = true; detail.noise = noise
	detail.color_ramp = Gradient.new()
	detail.color_ramp.set_color(0, Color(0.82, 0.82, 0.82)); detail.color_ramp.set_color(1, Color(1, 1, 1))
	for m in [_mat_track_a, _mat_track_b]:
		m.albedo_texture = detail; m.uv1_scale = Vector3(3, 6, 1); m.roughness = 0.85
	_mat_ground.albedo_texture = detail; _mat_ground.uv1_triplanar = true; _mat_ground.uv1_world_triplanar = true
	_mat_ground.uv1_scale = Vector3(0.12, 0.12, 0.12); _mat_ground.roughness = 0.95
	for key in ["foliage", "accent", "rock", "trunk", "stone", "snow", "glow", "line"]:
		var m := StandardMaterial3D.new(); m.roughness = 0.8
		m.rim_enabled = true; m.rim = 0.2; m.rim_tint = 0.5
		_materials[key] = m
	(_materials["trunk"] as StandardMaterial3D).albedo_color = Color(0.36, 0.22, 0.12)
	(_materials["stone"] as StandardMaterial3D).albedo_color = Color(0.93, 0.89, 0.8)
	(_materials["snow"] as StandardMaterial3D).albedo_color = Color(0.97, 0.99, 1.0)
	var line: StandardMaterial3D = _materials["line"]
	line.albedo_color = Color(1, 1, 1); line.emission_enabled = true; line.emission = Color(1, 1, 1); line.emission_energy_multiplier = 0.15
	for key in ["accent", "glow"]:
		var m: StandardMaterial3D = _materials[key]
		m.emission_enabled = true; m.roughness = 0.4

func _palette_targets(palette: Dictionary) -> Dictionary:
	var accent: Color = palette["accent"]
	var night: bool = palette["night"]
	return {
		_mat_ground: {"albedo_color": palette["ground"]},
		_mat_track_a: {"albedo_color": palette["track_a"]},
		_mat_track_b: {"albedo_color": palette["track_b"]},
		_materials["foliage"]: {"albedo_color": palette["foliage"]},
		_materials["rock"]: {"albedo_color": (palette["ground"] as Color).darkened(0.3).lerp(Color(0.5, 0.5, 0.55), 0.35)},
		_materials["accent"]: {"albedo_color": accent, "emission": accent, "emission_energy_multiplier": 0.9 if night else 0.25},
		_materials["glow"]: {"albedo_color": (palette["foliage"] as Color), "emission": palette["foliage"], "emission_energy_multiplier": 1.1 if night else 0.3},
	}

func _apply_palette(palette: Dictionary) -> void:
	var targets := _palette_targets(palette)
	for material in targets:
		for property in targets[material]:
			material.set(property, targets[material][property])

func _on_world_changed(world: int) -> void:
	var targets := _palette_targets(GameConfig.palette_for_world(world))
	var tween := create_tween().set_parallel(true)
	for material in targets:
		for property in targets[material]:
			tween.tween_property(material, property, targets[material][property], COLOR_TWEEN_TIME)
