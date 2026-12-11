class_name AirCombat
extends Node3D
## Fixed projectile/voice pools; swept relative collisions prevent high-speed tunneling.
const CAPACITY := 40
const FIRE_INTERVAL := 0.14
var _shots: Array[Dictionary] = []
var _voices: Array[AudioStreamPlayer] = []
var _voice_index := 0
var _normal_sound: AudioStreamWAV
var _giant_sound: AudioStreamWAV
var _impact_sound: AudioStreamWAV
var _cooldown := 0.0
var _player: Player
var shots_fired := 0
var targets_destroyed := 0

func _ready() -> void:
	process_physics_priority = 40
	_player = get_tree().get_first_node_in_group("player") as Player
	var fire := _material(Color8(255, 101, 24))
	var core := _material(Color8(255, 236, 140))
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	for i in CAPACITY:
		var node := MeshInstance3D.new()
		node.mesh = sphere
		node.material_override = fire
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var inside := MeshInstance3D.new()
		inside.mesh = sphere
		inside.material_override = core
		inside.scale = Vector3(0.58, 0.58, 0.58)
		inside.position = Vector3(0.18, 0, 0.20)
		inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(inside)
		node.visible = false
		_shots.append({"node": node, "life": 0.0, "radius": 0.14, "damage": 1, "speed": 60.0})
	_normal_sound = _sound(0)
	_giant_sound = _sound(1)
	_impact_sound = _sound(2)
	for i in 6:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	GameManager.audio_changed.connect(func(enabled: bool) -> void:
		if not enabled:
			for voice in _voices:
				voice.stop())
	GameManager.state_changed.connect(func(state: int) -> void:
		if state != GameManager.State.PLAYING:
			for voice in _voices:
				voice.stop()
		if state == GameManager.State.GAME_OVER or state == GameManager.State.MENU:
			clear_shots())


func _physics_process(delta: float) -> void:
	if GameManager.state != GameManager.State.PLAYING or _player == null:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if GameManager.is_flying and Input.is_action_pressed("fire") and _cooldown <= 0.0:
		shoot()
	var targets := get_tree().get_nodes_in_group("air_targets")
	for shot in _shots:
		if float(shot["life"]) <= 0.0:
			continue
		var node: MeshInstance3D = shot["node"]
		var previous := node.position
		node.position.x += float(shot["speed"]) * delta
		shot["life"] = float(shot["life"]) - delta
		var closest: Obstacle
		var nearest := 2.0
		for target in targets:
			var obstacle := target as Obstacle
			if obstacle == null or obstacle._hit or obstacle.is_queued_for_deletion():
				continue
			var half := (obstacle._shape.shape as BoxShape3D).size * 0.5
			var center := obstacle.global_position + obstacle._shape.position
			var old_center := obstacle.previous_position + obstacle._shape.position
			var from := previous - old_center
			var to := node.position - center
			var fraction := _segment_hit(Vector2(from.x, from.y), Vector2(to.x, to.y), Vector2(half.x, half.y) + Vector2.ONE * float(shot["radius"]))
			if fraction >= 0.0 and fraction < nearest:
				nearest = fraction
				closest = obstacle
		if closest != null:
			var destroyed := closest.take_fire(int(shot["damage"]))
			if destroyed:
				targets_destroyed += 1
			_play(_impact_sound, -19.0)
			shot["life"] = 0.0
		if float(shot["life"]) <= 0.0 or node.position.x > GameManager.scroll_x + 85.0:
			shot["life"] = 0.0
			node.visible = false


func shoot() -> void:
	for shot in _shots:
		if float(shot["life"]) > 0.0:
			continue
		var giant := GameManager.is_feroz
		var power := clampf(GameManager.size_multiplier, 1.0, 7.0)
		var radius := 0.15 + (power - 1.0) * 0.065
		var node: MeshInstance3D = shot["node"]
		# Actual animated mouth transform, not an approximate body offset.
		var head := _player.get_node("Anim/Visual/HeadPivot") as Node3D
		node.global_position = head.to_global(Vector3(0, 0.35, -0.88))
		node.scale = Vector3(radius * 2.8, radius * 2.0, radius * 2.0)
		node.visible = true
		node.reset_physics_interpolation()
		shot["life"] = 2.4
		shot["radius"] = radius
		shot["damage"] = 5 if giant else maxi(1, floori(power))
		shot["speed"] = GameManager.scroll_speed(1.0) + 48.0
		_cooldown = FIRE_INTERVAL
		shots_fired += 1
		_play(_giant_sound if giant else _normal_sound, -17.0 if giant else -21.0)
		return


func clear_shots() -> void:
	for shot in _shots:
		shot["life"] = 0.0
		(shot["node"] as Node3D).visible = false
	_cooldown = 0.0


static func _segment_hit(a: Vector2, b: Vector2, half: Vector2) -> float:
	var low := 0.0
	var high := 1.0
	var d := b - a
	for axis in 2:
		if absf(d[axis]) < 0.00001:
			if absf(a[axis]) > half[axis]:
				return -1.0
		else:
			var t1 := (-half[axis] - a[axis]) / d[axis]
			var t2 := (half[axis] - a[axis]) / d[axis]
			low = maxf(low, minf(t1, t2))
			high = minf(high, maxf(t1, t2))
			if low > high:
				return -1.0
	return low


func _play(sound: AudioStreamWAV, gain: float) -> void:
	if not GameManager.audio_enabled:
		return
	var voice := _voices[_voice_index]
	_voice_index = (_voice_index + 1) % _voices.size()
	voice.stream = sound
	voice.volume_db = gain
	voice.play()


static func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


static func _sound(kind: int) -> AudioStreamWAV:
	var rate := 22050
	var seconds := 0.24 if kind == 1 else 0.14
	var count := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 442 + kind
	var phase := 0.0
	var filtered := 0.0
	for i in count:
		var t := float(i) / rate
		var envelope := sin(PI * clampf(t / seconds, 0, 1)) * exp(-t * 10.0)
		var freq := lerpf(320.0 if kind == 0 else 150.0, 55.0, t / seconds)
		phase += TAU * freq / rate
		filtered = lerpf(filtered, rng.randf_range(-1, 1), 0.35)
		var sample := (sin(phase) * 0.6 + filtered * (0.9 if kind == 2 else 0.4)) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -1, 1) * 24000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
