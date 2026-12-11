class_name EnemyFire
extends Node3D
## Plane fire in worlds 4 and 20. Fixed pools, fixed aim and swept player collision.
const CAPACITY := 48
const CHARGE_TIME := 0.40
const MIN_FIRE_DISTANCE := 12.0
const MAX_FIRE_DISTANCE := 36.0
const RADIUS := 0.18
var _shots: Array[Dictionary] = []
var _voices: Array[AudioStreamPlayer] = []
var _voice_index := 0
var _sound: AudioStreamWAV
var _player: Player
var _previous_center := Vector3.ZERO
var shots_fired := 0
var hits := 0


func _ready() -> void:
	process_physics_priority = 45 # Player, obstacle movement and player fire run first.
	_player = get_tree().get_first_node_in_group("player") as Player
	_previous_center = _player_center()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var shell := AirCombat._material(Color8(16, 55, 101))
	var core := AirCombat._material(Color8(111, 237, 255))
	for i in CAPACITY:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = shell
		node.scale = Vector3(0.70, 0.36, 0.36)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var inside := MeshInstance3D.new()
		inside.mesh = mesh
		inside.material_override = core
		inside.scale = Vector3(0.78, 0.67, 0.67)
		inside.position.z = 0.28
		inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(inside)
		node.visible = false
		_shots.append({"node": node, "life": 0.0, "velocity": Vector3.ZERO})
	_sound = _make_sound()
	for i in 4:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	GameManager.world_changed.connect(func(_world: int) -> void: clear_shots())
	GameManager.flight_changed.connect(func(active: bool) -> void:
		if not active:
			clear_shots())
	GameManager.audio_changed.connect(func(enabled: bool) -> void:
		if not enabled:
			_stop_audio())
	GameManager.state_changed.connect(func(state: int) -> void:
		if state != GameManager.State.PLAYING:
			_stop_audio()
		if state == GameManager.State.MENU or state == GameManager.State.GAME_OVER:
			clear_shots())


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var center := _player_center()
	if GameManager.state != GameManager.State.PLAYING:
		_previous_center = center
		return
	if not GameManager.is_flying or not GameConfig.is_flight_world(GameManager.world):
		_previous_center = center
		return
	_update_shots(delta, center)
	_previous_center = center
	if GameManager.state != GameManager.State.PLAYING:
		return
	var camera := get_viewport().get_camera_3d()
	for target in get_tree().get_nodes_in_group("enemy_planes"):
		var plane := target as Obstacle
		if plane == null or plane.is_queued_for_deletion():
			continue
		var muzzle := plane.gun_position()
		var gap := muzzle.x - center.x
		if plane._hit or not plane.can_process() or gap < MIN_FIRE_DISTANCE or gap > MAX_FIRE_DISTANCE or (camera != null and not camera.is_position_in_frustum(muzzle)):
			plane.gun_charge = 0.0
			plane.set_gun_warning(0.0)
			continue
		plane.gun_cooldown = maxf(0.0, plane.gun_cooldown - delta)
		if plane.gun_charge > 0.0:
			plane.gun_charge = maxf(0.0, plane.gun_charge - delta)
			plane.set_gun_warning(1.0 - plane.gun_charge / CHARGE_TIME)
			if plane.gun_charge <= 0.0:
				_launch(plane)
				plane.gun_cooldown = 1.1
				plane.set_gun_warning(0.0)
		elif plane.gun_cooldown <= 0.0:
			plane.gun_charge = CHARGE_TIME
			plane.set_gun_warning(0.05)


func _launch(plane: Obstacle) -> bool:
	for shot in _shots:
		if float(shot["life"]) > 0.0:
			continue
		var origin := plane.gun_position()
		var aim := _player_center() - origin
		aim.z = 0.0
		var direction := aim.normalized()
		var speed := 36.0 if GameManager.world == 20 else 32.0
		# Aim in the scrolling frame, then convert to world velocity once.
		# This vector never changes after launch: moving with the arrows dodges it.
		shot["velocity"] = Vector3(GameManager.scroll_speed(1.0), 0, 0) + direction * speed
		shot["life"] = 3.0
		var node: MeshInstance3D = shot["node"]
		node.position = origin
		node.rotation.z = atan2(direction.y, direction.x)
		node.visible = true
		node.reset_physics_interpolation()
		shots_fired += 1
		if GameManager.audio_enabled:
			var voice := _voices[_voice_index]
			_voice_index = (_voice_index + 1) % _voices.size()
			voice.stream = _sound
			voice.volume_db = -24.0
			voice.play()
		return true
	return false


func _update_shots(delta: float, center: Vector3) -> void:
	var half := (_player._hurt_shape.shape as BoxShape3D).size * 0.5
	for shot in _shots:
		if float(shot["life"]) <= 0.0:
			continue
		var node: MeshInstance3D = shot["node"]
		var previous := node.position
		node.position += (shot["velocity"] as Vector3) * delta
		shot["life"] = float(shot["life"]) - delta
		var a := previous - _previous_center
		var b := node.position - center
		if AirCombat._segment_hit(Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(half.x, half.y) + Vector2.ONE * RADIUS) >= 0.0:
			shot["life"] = 0.0
			node.visible = false
			var result := GameManager.register_hit()
			if result != GameManager.HitResult.IGNORED:
				hits += 1
			if result == GameManager.HitResult.DEAD:
				GameManager.end_run()
				return
		if float(shot["life"]) <= 0.0 or node.position.x < GameManager.scroll_x - 12.0 or node.position.y < -2.0 or node.position.y > 21.0:
			shot["life"] = 0.0
			node.visible = false


func _player_center() -> Vector3:
	return _player.global_position + _player._hurt_shape.position if _player != null else Vector3.ZERO


func clear_shots() -> void:
	for shot in _shots:
		shot["life"] = 0.0
		(shot["node"] as Node3D).visible = false
	for target in get_tree().get_nodes_in_group("enemy_planes"):
		var plane := target as Obstacle
		plane.gun_charge = 0.0
		plane.gun_cooldown = 0.0
		plane.set_gun_warning(0.0)
	_previous_center = _player_center()
	_stop_audio()


func _stop_audio() -> void:
	for voice in _voices:
		voice.stop()


static func _make_sound() -> AudioStreamWAV:
	var data := PackedByteArray()
	var rate := 22050
	var count := int(rate * 0.12)
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / rate
		phase += TAU * lerpf(1400.0, 320.0, float(i) / count) / rate
		var sample := sin(phase) * sin(PI * float(i) / count) * exp(-t * 25.0)
		data.encode_s16(i * 2, int(sample * 24000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
