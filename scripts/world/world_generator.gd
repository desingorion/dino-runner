class_name WorldGenerator
extends Node3D
## Genera el recorrido a la derecha del dino con las reglas del VBA (GenerarObjetos,
## GenerarPlataformas, AvanzarSuelo): obstáculos cada 40 columnas (+0..12), monedas cada 5..9,
## billete verde (primero a los 12 s, luego cada 20..26 s), billete morado (primero a los 90 s,
## luego cada 60..80 s), bloque "?" (30 s, luego cada 25 s), plataformas aéreas cada 40 s y un
## agujero de 6 columnas (primero a los 18 s, luego cada 28..36 s).
##
## Validaciones de accesibilidad (decisiones V18/V19, no existen en el VBA):
## - zona libre de obstáculos alrededor del agujero (>= 1.3 s de carrera);
## - una moneda baja no queda dentro de un obstáculo;
## - la escalera topo siempre termina fuera del agujero y dentro de la pantalla.

const OBSTACLE_SCENE := preload("res://scenes/world/obstacle.tscn")
const COIN_SCENE := preload("res://scenes/world/coin.tscn")
const PLATFORM_SCENE := preload("res://scenes/world/sky_platform.tscn")
const BLOCK_SCENE := preload("res://scenes/world/bonus_block.tscn")
const COLOR_TWEEN_TIME := 1.5
const DASH_COUNT := 14
const DASH_SPACING := 4.0
const GROUND_DEPTH := 36.0
const GROUND_CENTER_Z := -15.0
const GROUND_WIDTH := 400.0     # FIX: antes 260 (hardcodeado): se veía el borde con turbo
const GROUND_AHEAD := 60.0      # FIX: el suelo queda más adelante que atrás
const MAX_OBJECTS := 96

@export var player: Player
@export var floor_body: StaticBody3D

var hole_active := false
var hole_x := 0.0
var hole_width := GameConfig.HOLE_WIDTH

var _next_obstacle := 60.0
var _next_coin := 4.0 / GameConfig.COIN_DENSITY
var _next_hole_time := GameConfig.FIRST_HOLE_TIME
var _next_platform_time := GameConfig.PLATFORM_INTERVAL
var _next_green := GameConfig.FIRST_GREEN_BILL
var _next_purple := GameConfig.FIRST_PURPLE_BILL
var _purple_world_spawned := 0
var _next_block := GameConfig.BLOCK_FIRST_TIME
var _next_aerial := GameConfig.AERIAL_FIRST_WAIT
var _coin_sequence := 0
var _air_wave := 0
var _hole_pending := false
var _last_sx := 0.0
var _obstacles: Array[Obstacle] = []
var _coins: Array[Coin] = []
var _dashes: Array[MeshInstance3D] = []
var _ladder: Node3D
var _mat_ground := StandardMaterial3D.new()
var _mat_grass := StandardMaterial3D.new()
var _mat_mark := StandardMaterial3D.new()
var _ground_mesh: MeshInstance3D
var _grass_mesh: MeshInstance3D
var _pit_mesh: MeshInstance3D
var _floor_left: CollisionShape3D
var _floor_right: CollisionShape3D
var _detail_mesh: MultiMeshInstance3D
var _from_palette := {}
var _to_palette := {}
var _blend := 1.0


func _ready() -> void:
	add_to_group("world_generator")
	GameManager.world_generator = self
	tree_exiting.connect(func() -> void:
		if GameManager.world_generator == self:
			GameManager.world_generator = null)
	process_physics_priority = 50  # después del jugador
	_to_palette = GameConfig.world_data(1)
	_from_palette = _to_palette
	GameManager.world_changed.connect(_on_world_changed)
	_build_ground()
	_floor_left = floor_body.get_node("Left")
	_floor_right = floor_body.get_node("Right")
	_floor_left.shape = BoxShape3D.new()
	_floor_right.shape = BoxShape3D.new()
	_last_sx = GameManager.scroll_x
	_spawn_initial()
	_update_floor()
	_apply_colors()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var sx := GameManager.scroll_x
	if GameManager.state == GameManager.State.PLAYING:
		var dx := sx - _last_sx
		_next_obstacle -= dx
		_next_coin -= dx
		if not GameConfig.is_flight_world(GameManager.world):
			_spawn_obstacles(sx)
		_spawn_coins(sx)
		_spawn_bills(sx)
		_spawn_aerial(sx, delta)
		if not GameConfig.is_flight_world(GameManager.world):
			_update_hole(sx)
			_update_platforms()
			_update_block()
	_last_sx = sx
	_cleanup(sx)
	_update_floor()
	_update_visuals(sx)


# --- Generación ---------------------------------------------------------------

func _spawn_initial() -> void:
	var sx := GameManager.scroll_x
	var start := float(GameConfig.COL_START)
	# Disposición inicial del VBA (columna del tablero -> distancia al dino).
	_add_obstacle(42.0 - start + sx, Obstacle.Kind.NOPAL)
	_add_obstacle(72.0 - start + sx, Obstacle.Kind.CACTUS)
	var columns := [11, 15, 19, 29, 35]
	var rows := [0, 1, 0, 1, 0]
	for i in columns.size():
		_add_pickup(columns[i] - start + sx, rows[i] * GameConfig.ROW, i % 3)
	_add_pickup(14.0 - start + sx, 1.3 * GameConfig.ROW, GameConfig.PickupType.PURPLE_BILL)
	_purple_world_spawned = 1
	_add_block(30.0 - start + sx, GameConfig.BLOCK_FIRST_TIME)


func _spawn_obstacles(sx: float) -> void:
	if _hole_pending:
		_next_obstacle = maxf(_next_obstacle, 0.0)
		return
	while _next_obstacle <= 0.0 and _obstacles.size() < MAX_OBJECTS:
		var kind := Obstacle.Kind.CACTUS if randi() % 2 == 0 else Obstacle.Kind.NOPAL
		var ox := sx + GameConfig.SPAWN_AHEAD + _next_obstacle
		_add_obstacle(ox, kind)
		# FIX V20.4: ocasionalmente un segundo obstáculo cercano
		if randf() < 0.18:
			var kind2 := Obstacle.Kind.CACTUS if kind == Obstacle.Kind.NOPAL else Obstacle.Kind.NOPAL
			_add_obstacle(ox + 2.5 + randf() * 2.0, kind2, randf() * 0.6 * GameConfig.ROW)
		_next_obstacle += GameConfig.OBSTACLE_SEPARATION + randi() % GameConfig.OBSTACLE_JITTER


func _spawn_coins(sx: float) -> void:
	while _next_coin <= 0.0 and _coins.size() < MAX_OBJECTS:
		var type := (_coin_sequence + int(GameManager.play_time / GameConfig.SPEED_LEVEL_SECONDS)) % 3
		var x := sx + GameConfig.SPAWN_AHEAD + _next_coin
		var height := _coin_height()
		# Una moneda baja no puede quedar dentro de un obstáculo: se sube a 2 filas.
		if height < GameConfig.ROW * 1.2 and _near_obstacle(x, 1.6):
			height = 2.0 * GameConfig.ROW
		_add_pickup(x, height, type)
		_coin_sequence += 1
		_next_coin += 4.0 + float(randi() % 4)


## AlturaMonedaNueva: monedas altas si el dino está gigante o vuela.
func _coin_height() -> float:
	if GameManager.is_feroz or GameManager.is_flying:
		var limit_rows := GameConfig.ceiling_for(player.size_factor) / GameConfig.ROW - 0.5
		return minf(4.0 + float(randi() % 5), limit_rows) * GameConfig.ROW
	return float(randi() % 3) * GameConfig.ROW


func _spawn_bills(sx: float) -> void:
	var t := GameManager.play_time
	var spawn_x := sx + GameConfig.SPAWN_AHEAD
	if t >= _next_green and _coins.size() < MAX_OBJECTS:
		if _bill_zone_free(spawn_x):
			var rows := randf_range(2.3, 6.5) if GameConfig.is_flight_world(GameManager.world) else (0.0 if GameManager.green_bills % 2 == 0 else 2.0)
			_add_pickup(spawn_x, rows * GameConfig.ROW, GameConfig.PickupType.GREEN_BILL)
			_next_green = t + GameConfig.BILL_PAUSE + randi() % GameConfig.BILL_PAUSE_JITTER
		else:
			_next_green = t + 1.0
	if GameConfig.is_flight_world(GameManager.world):
		return
	# V20: exactamente una botella de vuelo por mundo. La del mundo 1 está en el trazado inicial.
	if GameManager.world > _purple_world_spawned and t >= (GameManager.world - 1) * GameConfig.SECONDS_PER_WORLD + GameConfig.FIRST_PURPLE_BILL and _coins.size() < MAX_OBJECTS:
		_add_pickup(spawn_x, 3.0 * GameConfig.ROW, GameConfig.PickupType.PURPLE_BILL)
		_purple_world_spawned = GameManager.world
		_next_purple = INF


## ZonaLibreParaBillete: el billete verde no sale pegado a un obstáculo.
func _bill_zone_free(spawn_x: float) -> bool:
	if _next_obstacle < 8.0:
		return false
	return not _near_obstacle(spawn_x, 8.0)


## Cactus y nopales flotantes. V20.5: muchos más al volar y algunos también al correr
## (a una altura por la que se pasa corriendo, pero que hay que medir al saltar).
func _spawn_aerial(sx: float, delta: float) -> void:
	_next_aerial -= delta
	if _next_aerial > 0.0 or _obstacles.size() >= MAX_OBJECTS:
		return
	var x := sx + GameConfig.SPAWN_AHEAD
	if GameConfig.is_flight_world(GameManager.world):
		var battle := GameManager.world == 20
		var cycle := _air_wave % (4 if battle else 3)
		var air_kind: Obstacle.Kind = [Obstacle.Kind.BIRD, Obstacle.Kind.PLANE, Obstacle.Kind.CACTUS, Obstacle.Kind.MISSILE][cycle]
		var height := randf_range(1.7, 10.8)
		# Every third wave offers an aimed, readable target at mouth height.
		if _air_wave % 3 == 0:
			height = clampf(player.position.y + GameConfig.DINO_HEIGHT * player.size_factor * 0.8 - 0.4, 1.4, 11.0)
		if air_kind == Obstacle.Kind.PLANE:
			# Two planes for each previous plane wave, separated in space and height.
			if _obstacles.size() <= MAX_OBJECTS - 2:
				_add_obstacle(x, air_kind, height)
				var wing_height := height - 4.0 if height > 6.2 else height + 4.0
				_add_obstacle(x + 6.0, air_kind, wing_height)
		else:
			_add_obstacle(x, air_kind, height)
		_next_aerial = randf_range(0.7, 1.1) if battle else randf_range(1.0, 1.5)
		if battle and _air_wave % 2 == 1:
			_add_obstacle(x + 5.0, Obstacle.Kind.MISSILE, clampf(height + 3.0, 1.5, 11.0))
		_air_wave += 1
		return
	if GameManager.is_flying:
		var rows := float(3 + randi() % 6)
		_add_obstacle(x, _random_kind(), rows * GameConfig.ROW)
		if randf() < GameConfig.AERIAL_FLY_PAIR_CHANCE:
			var other := fposmod(rows + float(randi() % 2), 6.0) + 3.0   # siempre otra altura
			_add_obstacle(x + 3.0 + randf() * 3.0, _random_kind(), other * GameConfig.ROW)
		_next_aerial = randf_range(GameConfig.AERIAL_FLY_INTERVAL.x, GameConfig.AERIAL_FLY_INTERVAL.y)
	else:
		# El gigante no cabe debajo: mientras sea gigante no salen al correr.
		if not GameManager.is_feroz and not _near_obstacle(x, 6.0):
			var rows := randf_range(GameConfig.AERIAL_RUN_ROWS.x, GameConfig.AERIAL_RUN_ROWS.y)
			_add_obstacle(x, _random_kind(), rows * GameConfig.ROW)
		_next_aerial = randf_range(GameConfig.AERIAL_RUN_INTERVAL.x, GameConfig.AERIAL_RUN_INTERVAL.y)


func _random_kind() -> Obstacle.Kind:
	return Obstacle.Kind.CACTUS if randi() % 2 == 0 else Obstacle.Kind.NOPAL


func _update_hole(sx: float) -> void:
	if hole_active:
		if hole_x < sx - 7.0 and not GameManager.rescue_active:
			hole_active = false
		return
	if not _hole_pending and GameManager.play_time >= _next_hole_time:
		_hole_pending = true
		hole_width = GameConfig.HOLE_WIDTHS[randi() % GameConfig.HOLE_WIDTHS.size()]
	if not _hole_pending:
		return
	var x := sx + GameConfig.COL_LAST + hole_width * 0.5 + 1.0 - GameConfig.COL_START
	# Zona libre alrededor del agujero: al menos HOLE_CLEARANCE_SECONDS de carrera a la
	# velocidad actual (nunca menos de HOLE_OBSTACLE_CLEARANCE columnas). Mientras el
	# agujero está pendiente no salen obstáculos nuevos.
	var clearance := maxf(GameConfig.HOLE_OBSTACLE_CLEARANCE,
			GameManager.scroll_speed(1.0) * GameConfig.HOLE_CLEARANCE_SECONDS)
	var half := hole_width * 0.5
	if _near_obstacle(x, half + clearance):
		return
	hole_active = true
	_hole_pending = false
	hole_x = x
	(_pit_mesh.mesh as BoxMesh).size = Vector3(hole_width, 1.5, GROUND_DEPTH + 0.2)
	GameManager.notice.emit("ALERTA: AGUJERO ADELANTE")
	_next_hole_time = GameManager.play_time + GameConfig.HOLE_INTERVAL + randi() % GameConfig.HOLE_JITTER
	var spawn_x := sx + GameConfig.SPAWN_AHEAD
	_next_obstacle = maxf(_next_obstacle, x + half + clearance - spawn_x)


## Plataformas aéreas: cada 40 s entran dos islas por la derecha, más lentas que el mundo;
## la segunda además oscila verticalmente.
func _update_platforms() -> void:
	if GameManager.play_time < _next_platform_time:
		return
	for i in GameConfig.PLATFORM_ISLANDS.size():
		var island: Dictionary = GameConfig.PLATFORM_ISLANDS[i]
		var platform := PLATFORM_SCENE.instantiate() as SkyPlatform
		platform.column = island["column"]
		platform.width_columns = island["width"]
		platform.rows = island["rows"]
		platform.world = GameManager.world
		platform.moving = i == 1
		platform.motion_phase = PI * 0.35
		platform.expires_at = GameManager.play_time + GameConfig.PLATFORM_LIFE
		add_child(platform)
	_next_platform_time = (floorf(GameManager.play_time / GameConfig.PLATFORM_INTERVAL) + 1.0) * GameConfig.PLATFORM_INTERVAL


## Bloque "?": nuevo cada 25 s si no hay agujero ni rescate en curso.
func _update_block() -> void:
	if GameManager.play_time < _next_block or hole_active or GameManager.rescue_active:
		return
	var sx := GameManager.scroll_x
	_add_block(sx + GameConfig.COL_LAST + 3.0 - GameConfig.COL_START, GameManager.play_time + GameConfig.BLOCK_LIFE)
	_next_block = GameManager.play_time + GameConfig.BLOCK_INTERVAL


func _add_block(x: float, expires_at: float) -> void:
	var block := BLOCK_SCENE.instantiate() as BonusBlock
	block.position = Vector3(x, 0.0, 0.0)
	block.expires_at = expires_at
	block.cup_released.connect(_on_cup_released)
	add_child(block)


func _on_cup_released(at: Vector3) -> void:
	_add_pickup(at.x, at.y, GameConfig.PickupType.CUP)


func _add_obstacle(x: float, kind: Obstacle.Kind, height := 0.0) -> void:
	if _obstacles.size() >= MAX_OBJECTS:
		return
	# Regla del VBA: no se crean obstáculos cerca de un agujero activo.
	if hole_active and absf(x - hole_x) < hole_width * 0.5 + 6.0:
		return
	var obstacle := OBSTACLE_SCENE.instantiate() as Obstacle
	obstacle.kind = kind
	if GameConfig.is_flight_world(GameManager.world):
		obstacle.approach_speed = (10.0 if GameManager.world == 20 else 6.0) + (5.0 if kind == Obstacle.Kind.MISSILE else 0.0)
	obstacle.size_variant = 1 if height > 0.0 else randi() % 4
	obstacle.position = Vector3(x, height, 0.0)
	add_child(obstacle)
	_obstacles.append(obstacle)


func _add_pickup(x: float, height: float, type: int) -> void:
	var coin := COIN_SCENE.instantiate() as Coin
	coin.coin_type = type as GameConfig.PickupType
	coin.position = Vector3(x, height, 0.0)
	add_child(coin)
	_coins.append(coin)


func _near_obstacle(x: float, margin: float) -> bool:
	for obstacle in _obstacles:
		if is_instance_valid(obstacle) and absf(obstacle.position.x - x) < margin:
			return true
	return false


func _cleanup(sx: float) -> void:
	var limit := sx - 8.0
	for i in range(_obstacles.size() - 1, -1, -1):
		var obstacle := _obstacles[i]
		if not is_instance_valid(obstacle) or obstacle.is_queued_for_deletion():
			_obstacles.remove_at(i)
		elif obstacle.position.x < limit:
			obstacle.queue_free()
			_obstacles.remove_at(i)
	for i in range(_coins.size() - 1, -1, -1):
		var coin := _coins[i]
		if not is_instance_valid(coin) or coin.is_queued_for_deletion():
			_coins.remove_at(i)
		elif coin.position.x < limit:
			coin.queue_free()
			_coins.remove_at(i)


# --- Escalera topo -----------------------------------------------------------------

## El dino cayó al agujero en `x`: construye la escalera hacia el borde más cercano que
## quede dentro de la pantalla. Devuelve {steps, dir}.
func begin_rescue(x: float) -> Dictionary:
	# La escalera sale SIEMPRE hacia delante (+X): el dino corre hacia la derecha, así que al
	# terminar de subir ya está fuera del agujero y no vuelve a caer en él. Si el borde queda
	# más allá del límite de pantalla, el dino puede pasar un poco de ese límite mientras
	# sube (el mundo está detenido).
	var half := hole_width * 0.5
	var target := hole_x + half + 0.5
	var steps := []
	var pit := GameConfig.RESCUE_LEVEL_ROWS * GameConfig.ROW
	for k in GameConfig.RESCUE_STEPS:
		var step_x := target - (GameConfig.RESCUE_STEPS - 1 - k) * GameConfig.RESCUE_STEP_SPACING
		var top := (GameConfig.RESCUE_LEVEL_ROWS + k * GameConfig.RESCUE_STEP_RISE_ROWS) * GameConfig.ROW
		steps.append({"x": step_x, "top": top})
	_build_ladder(steps, pit)
	return {"steps": steps, "dir": 1, "exit_x": target}


func end_rescue() -> void:
	if _ladder == null:
		return
	var ladder := _ladder
	_ladder = null
	var tween := create_tween()
	tween.tween_property(ladder, "scale", Vector3(1, 0.01, 1), 0.25)
	tween.tween_callback(ladder.queue_free)


func _build_ladder(steps: Array, pit: float) -> void:
	if _ladder != null:
		_ladder.queue_free()  # nunca se duplica
	_ladder = Node3D.new()
	add_child(_ladder)
	for step in steps:
		var height: float = float(step["top"]) - pit + 0.05
		var body := _make_box(Vector3(0.9, height, 1.5), Color8(86, 62, 45), _ladder)
		body.position = Vector3(step["x"], pit + height * 0.5 - 0.05, 0.8)
		var top := _make_box(Vector3(0.9, 0.08, 1.5), Color8(232, 181, 85), _ladder)
		top.position = Vector3(step["x"], float(step["top"]) - 0.04, 0.8)


# --- Suelo ----------------------------------------------------------------------

func _build_ground() -> void:
	_mat_ground.disable_receive_shadows = true
	_mat_grass.disable_receive_shadows = true
	_mat_mark.disable_receive_shadows = true
	_build_ground_detail()
	_ground_mesh = _make_box(Vector3(GROUND_WIDTH, 12.0, GROUND_DEPTH), _mat_ground)  # alto: en móvil se ve más tierra bajo el suelo (franja de controles)
	# FIX V20.4.1: la tapa de la tierra quedaba a 1 mm de la del césped (z-fighting): a 60 m de
	# cámara se veían rayas horizontales en todos los mundos. Ahora queda 10 cm por debajo.
	_ground_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_mesh.position = Vector3(GROUND_AHEAD, -6.1, GROUND_CENTER_Z)
	_grass_mesh = _make_box(Vector3(GROUND_WIDTH, 0.14, GROUND_DEPTH + 0.04), _mat_grass)
	_grass_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grass_mesh.position = Vector3(GROUND_AHEAD, -0.07 + 0.001, GROUND_CENTER_Z)
	var pit_material := StandardMaterial3D.new()
	pit_material.albedo_color = Color8(38, 32, 36)
	pit_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pit_mesh = _make_box(Vector3(hole_width, 1.5, GROUND_DEPTH + 0.2), pit_material)
	_pit_mesh.position.z = GROUND_CENTER_Z
	_pit_mesh.visible = false
	for i in DASH_COUNT:
		var dash := _make_box(Vector3(0.9, 0.02, 0.14), _mat_mark)
		dash.position = Vector3(i * DASH_SPACING, 0.012, 2.4)
		_dashes.append(dash)


func _make_box(size: Vector3, material_or_color: Variant, parent: Node = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if material_or_color is Material:
		instance.material_override = material_or_color
	else:
		var material := StandardMaterial3D.new()
		material.albedo_color = material_or_color
		instance.material_override = material
	(parent if parent != null else self).add_child(instance)
	return instance


func _update_visuals(sx: float) -> void:
	_detail_mesh.position.x = floorf(sx / 80.0) * 80.0
	_ground_mesh.position.x = sx + GROUND_AHEAD
	_grass_mesh.position.x = sx + GROUND_AHEAD
	_pit_mesh.visible = hole_active
	if hole_active:
		_pit_mesh.position.x = hole_x
		_pit_mesh.position.y = -0.7
	var span := DASH_COUNT * DASH_SPACING
	for dash in _dashes:
		while dash.position.x < sx - span * 0.4:
			dash.position.x += span
		while dash.position.x > sx + span * 0.6:
			dash.position.x -= span
	_apply_colors()


## El suelo físico sigue al mundo y se parte en dos cuando hay agujero.
func _update_floor() -> void:
	var px := GameManager.scroll_x
	var left := _floor_left.shape as BoxShape3D
	var right := _floor_right.shape as BoxShape3D
	var from_x := px - 60.0
	var to_x := px + 160.0
	if hole_active:
		var hole_left := hole_x - hole_width * 0.5
		var hole_right := hole_x + hole_width * 0.5
		_set_floor_piece(_floor_left, left, from_x, minf(hole_left, to_x))
		_set_floor_piece(_floor_right, right, maxf(hole_right, from_x), to_x)
	else:
		_set_floor_piece(_floor_left, left, from_x, to_x)
		_floor_right.disabled = true


func _set_floor_piece(node: CollisionShape3D, box: BoxShape3D, from_x: float, to_x: float) -> void:
	var length := to_x - from_x
	node.disabled = length <= 0.01
	if node.disabled:
		return
	box.size = Vector3(length, 2.0, 6.0)
	node.global_position = Vector3((from_x + to_x) * 0.5, -1.0, 0.0)


# --- Paleta (transición suave entre mundos, oscurecimiento nocturno) ---------------------

func _apply_colors() -> void:
	var night := GameManager.night_amount() if GameManager.state != GameManager.State.MENU else 0.0
	var dim := 1.0 - 0.38 * night
	var soil := _mix("soil")
	var grass := _mix("ground")
	var mark := _mix("mark")
	_mat_ground.albedo_color = soil * Color(dim, dim, dim, 1.0)
	_mat_grass.albedo_color = grass * Color(dim, dim, dim, 1.0)
	_mat_mark.albedo_color = mark * Color(dim, dim, dim, 1.0)
	Obstacle.apply_night(night)


func _mix(key: String) -> Color:
	return (_from_palette[key] as Color).lerp(_to_palette[key] as Color, _blend)


func _on_world_changed(world: int) -> void:
	_next_aerial = 1.0
	_air_wave = 0
	if GameConfig.is_flight_world(world):
		hole_active = false
		_hole_pending = false
		for obstacle in _obstacles:
			if is_instance_valid(obstacle):
				obstacle.queue_free()
		_obstacles.clear()
		for coin in _coins:
			if is_instance_valid(coin):
				coin.queue_free()
		_coins.clear()
		for child in get_children():
			if child is SkyPlatform or child is BonusBlock:
				child.queue_free()
		_next_coin = 0.0
		_next_green = GameManager.play_time + 4.0
	else:
		_next_obstacle = 35.0
		_next_hole_time = GameManager.play_time + GameConfig.FIRST_HOLE_TIME
	var snapshot := {}
	for key in _to_palette:
		snapshot[key] = _mix(key) if key in ["soil", "ground", "mark"] else _to_palette[key]
	_from_palette = snapshot
	_to_palette = GameConfig.world_data(world)
	_blend = 0.0
	create_tween().tween_property(self, "_blend", 1.0, COLOR_TWEEN_TIME)


func _build_ground_detail() -> void:
	_detail_mesh = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var stone := SphereMesh.new()
	stone.radius = 0.5
	stone.height = 1.0
	stone.radial_segments = 6
	stone.rings = 3
	mm.mesh = stone
	mm.instance_count = 240
	var rng := RandomNumberGenerator.new()
	rng.seed = 207
	for i in mm.instance_count:
		if i % 80 == 0:
			rng.seed = 207
		var scale := Vector3(rng.randf_range(0.10, 0.5), rng.randf_range(0.04, 0.15), rng.randf_range(0.10, 0.4))
		var at := Vector3(rng.randf_range(0.0, 80.0) + (floori(i / 80.0) - 1) * 80.0, 0.025, rng.randf_range(-12.0, -1.1))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(scale), at))
		mm.set_instance_color(i, Color(1, 1, 1).darkened(rng.randf_range(0.0, 0.25)))
	_detail_mesh.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(198, 194, 147)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	_detail_mesh.material_override = mat
	_detail_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_detail_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_detail_mesh)
