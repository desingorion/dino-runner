class_name Coin
extends Area3D
## Premios: monedas (1-3), billete verde "7x" (4), botella morada de vuelo (5)
## y copa/refresco "ORO" (6). Al recogerlo llama a GameManager.collect_pickup;
## el efecto (crecer, volar, inmunidad) lo decide GameManager.

@export var coin_type: GameConfig.PickupType = GameConfig.PickupType.BRONZE

static var _pickup_wave: AudioStreamWAV

var _time := randf() * TAU
var _collected := false
var _shape_kind := "coin"

@onready var _pivot: Node3D = $Pivot
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	var data := GameConfig.pickup_data(coin_type)
	var size_pt: Vector2 = data["size"]
	var width := size_pt.x * GameConfig.PT
	var height := size_pt.y * GameConfig.PT
	_shape_kind = data["shape"]
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 0.8)
	_shape.shape = box
	_shape.position.y = height * 0.5
	_pivot.position.y = height * 0.5
	match _shape_kind:
		"coin":
			_build_coin(height, data["color"], data["border"])
		"bill":
			_build_bill(width, height, data["color"], data["border"], data["label"])
		"bottle":
			_build_bottle(width, height, data["color"], data["border"])
		"cup":
			_build_cup(width, height, data["color"], data["border"], data["label"])
	area_entered.connect(_on_area_entered)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_time += delta
	if _collected:
		return
	if _shape_kind == "coin":
		_pivot.rotate_y(3.0 * delta)
	else:
		_pivot.rotation.y = sin(_time * 2.0) * 0.25  # billetes y copa se balancean, siempre legibles


func _on_area_entered(area: Area3D) -> void:
	if _collected or not area.get_parent() is Player:
		return
	_collected = true
	set_deferred("monitoring", false)
	# Efectos puramente visuales/sonoros: nunca se toca el material del jugador.
	if GameConfig.is_coin(coin_type):
		Fx.burst(self, global_position + Vector3(0, _pivot.position.y, 0), Color8(255, 210, 55), 14, 4.2, 0.55, 0.12, -5.0)
	elif coin_type == GameConfig.PickupType.PURPLE_BILL:
		Fx.burst(self, global_position + Vector3(0, _pivot.position.y, 0), Color8(206, 96, 255), 18, 2.6, 0.8, 0.14, 1.2, Vector3.UP, 35.0)
	_play_pickup_sound()
	GameManager.collect_pickup(coin_type)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
	tween.tween_property(_pivot, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_property(_pivot, "position:y", _pivot.position.y + 0.8, 0.2)
	tween.chain().tween_callback(queue_free)


func _play_pickup_sound() -> void:
	if not GameManager.audio_enabled:
		return
	if _pickup_wave == null:
		_pickup_wave = _make_pickup_wave()
	var audio := AudioStreamPlayer.new()
	audio.stream = _pickup_wave
	get_tree().current_scene.add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()


static func _make_pickup_wave() -> AudioStreamWAV:
	# Tono arcade corto generado en memoria para no depender de archivos externos.
	var sample_rate := 22050
	var duration := 0.09
	var sample_count := int(sample_rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in sample_count:
		var t := float(i) / sample_rate
		var envelope := 1.0 - t / duration
		var hz := 720.0 + 520.0 * t / duration
		var value := int(sin(TAU * hz * t) * envelope * 11500.0)
		pcm.encode_s16(i * 2, value)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = sample_rate
	wave.stereo = false
	wave.data = pcm
	return wave


func _build_coin(height: float, color: Color, border: Color) -> void:
	var rim := _cylinder(height * 0.5 + 0.06, 0.1, border)
	rim.rotation_degrees.x = 90.0
	var face := _cylinder(height * 0.5, 0.16, color)
	face.rotation_degrees.x = 90.0
	face.material_override = _emissive(color, 0.35, 0.5)


func _build_bill(width: float, height: float, color: Color, border: Color, label: String) -> void:
	_box(Vector3(width + 0.1, height + 0.1, 0.1), border, Vector3(0, 0, -0.03))
	var face := _box(Vector3(width, height, 0.12), color, Vector3.ZERO)
	face.material_override = _emissive(color, 0.4, 0.8)
	_label(label, border, 0.085 if label.length() <= 2 else 0.055, Vector3(0, 0, 0.07))


func _build_cup(width: float, height: float, color: Color, border: Color, label: String) -> void:
	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = width * 0.5 + 0.05
	rim_mesh.bottom_radius = width * 0.34 + 0.05
	rim_mesh.height = height
	rim.mesh = rim_mesh
	rim.material_override = _emissive(border, 0.0, 0.9)
	rim.position.z = -0.05
	_pivot.add_child(rim)
	var cup := MeshInstance3D.new()
	var cup_mesh := CylinderMesh.new()
	cup_mesh.top_radius = width * 0.5
	cup_mesh.bottom_radius = width * 0.34
	cup_mesh.height = height
	cup.mesh = cup_mesh
	cup.material_override = _emissive(color, 0.45, 0.6)
	_pivot.add_child(cup)
	_box(Vector3(0.07, 0.42, 0.07), Color8(255, 235, 235), Vector3(0.18, height * 0.5 + 0.18, 0)).rotation_degrees.z = -20.0
	_label(label, Color.WHITE, 0.05, Vector3(0, 0, width * 0.5 - 0.02))


func _build_bottle(width: float, height: float, color: Color, border: Color) -> void:
	# Refresco morado sin texto: cuerpo, cuello, tapa y banda brillante.
	var body := _cylinder(width * 0.42, height * 0.58, color)
	body.position.y = -height * 0.08
	body.material_override = _emissive(color, 0.65, 0.35)
	var shoulder := _cylinder(width * 0.33, height * 0.16, color.lightened(0.12))
	shoulder.position.y = height * 0.28
	var neck := _cylinder(width * 0.18, height * 0.22, color.lightened(0.18))
	neck.position.y = height * 0.46
	var cap := _cylinder(width * 0.22, height * 0.07, border)
	cap.position.y = height * 0.60
	var band := _cylinder(width * 0.435, height * 0.12, Color8(232, 190, 255))
	band.position.y = -height * 0.08
	band.material_override = _emissive(Color8(232, 190, 255), 0.9, 0.25)


func _cylinder(radius: float, depth: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = depth
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _emissive(color, 0.0, 0.5)
	_pivot.add_child(instance)
	return instance


func _box(size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _emissive(color, 0.0, 0.7)
	instance.position = pos
	_pivot.add_child(instance)
	return instance


func _label(text: String, color: Color, pixel_size: float, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.outline_size = 0
	label.font_size = 48
	# El texto debe caber en el ancho del billete (~0.85 u): se calcula el tamaño por caracteres.
	label.pixel_size = minf(0.85 / (maxf(float(text.length()), 1.0) * 0.6 * 48.0), 0.02) if pixel_size > 0.0 else 0.01
	label.shaded = false
	label.double_sided = false
	label.position = pos
	_pivot.add_child(label)


static func _emissive(color: Color, glow: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material
