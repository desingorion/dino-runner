class_name Player
extends CharacterBody3D
## Control preciso y presentación del modelo profesional.
## El modelo mira hacia +Z: en carrera se gira PI para mirar al horizonte (-Z).
const RUN_YAW := PI
const MENU_YAW := 2.45  # 3/4 de frente hacia la cámara del menú
const SHIELD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform float phase = 0.0;
uniform float strength = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 rainbow = 0.55 + 0.45 * cos(6.2831 * (phase + vec3(0.0, 0.33, 0.67) + rim * 0.6));
	ALBEDO = rainbow * rim * strength * 1.6;
}
"""
@export var jump_velocity := 11.5
@export var gravity := 34.0
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.14
var _coyote := 0.0
var _jump_buffer := 0.0
var _was_on_floor := true
var _run_time := 0.0
var _anim_time := 0.0
var _lean := 0.0
var _dead := false
var _dust: CPUParticles3D
var _speed_lines: CPUParticles3D
var _shield: MeshInstance3D
var _shield_mat := ShaderMaterial.new()
var _dust_color := Color(0.65, 0.55, 0.36)
@onready var _visual: Node3D = $Visual
@onready var _leg_left: Node3D = _visual.find_child("LegLeft", true, false)
@onready var _leg_right: Node3D = _visual.find_child("LegRight", true, false)
@onready var _body: MeshInstance3D = _visual.find_child("Body", true, false)
var _body_material := StandardMaterial3D.new()

func _ready() -> void:
	_body_material.albedo_color = Color(0.07, 0.5, 0.24)
	_body_material.roughness = 0.38
	_body_material.rim_enabled = true; _body_material.rim = 0.45; _body_material.rim_tint = 0.35
	_body_material.clearcoat_enabled = true; _body_material.clearcoat = 0.35; _body_material.clearcoat_roughness = 0.4
	if _body != null: _body.material_override = _body_material
	_visual.rotation.y = RUN_YAW if GameManager.is_quick_restart_pending() else MENU_YAW
	_dust = _make_dust()
	_speed_lines = _make_speed_lines()
	_shield = _make_shield()
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.world_changed.connect(_on_world_changed)
	_on_world_changed(GameManager.world)

func _physics_process(delta: float) -> void:
	var state := GameManager.state
	var playing := state == GameManager.State.PLAYING
	if not playing and state != GameManager.State.GAME_OVER: return
	var direction := Input.get_axis("move_left", "move_right") if playing else 0.0
	velocity.x = move_toward(velocity.x, direction * GameConfig.LATERAL_SPEED, 55.0 * delta)
	velocity.z = -GameManager.speed if playing else move_toward(velocity.z, 0.0, 60.0 * delta)
	if is_on_floor(): _coyote = coyote_time
	else:
		_coyote -= delta
		velocity.y -= gravity * (1.45 if velocity.y < 0.0 else 1.0) * delta
	# Tras reanudar (Enter o botón) se ignora el salto un instante: sin saltos accidentales.
	if playing and GameManager.jump_lock <= 0.0 and Input.is_action_just_pressed("jump"): _jump_buffer = jump_buffer_time
	else: _jump_buffer -= delta
	if playing and _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = jump_velocity; _jump_buffer = 0.0; _coyote = 0.0
		GameManager.sfx_requested.emit("jump")
	if playing and Input.is_action_just_released("jump") and velocity.y > 4.0: velocity.y = 4.0
	move_and_slide()
	position.x = clampf(position.x, -GameConfig.TRACK_HALF_WIDTH, GameConfig.TRACK_HALF_WIDTH)
	GameManager.player_z = global_position.z
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor: _land()
	_was_on_floor = on_floor

func _process(delta: float) -> void:
	_anim_time += delta; _update_glow()
	var playing := GameManager.state == GameManager.State.PLAYING
	_dust.emitting = playing and is_on_floor()
	_speed_lines.emitting = playing and GameManager.is_boosting and not _dead
	if _dead: return
	if playing:
		var direction := Input.get_axis("move_left", "move_right")
		_lean = lerpf(_lean, -direction * 0.20, 10.0 * delta)
		_visual.rotation.z = _lean
		_visual.rotation.y = lerp_angle(_visual.rotation.y, RUN_YAW - direction * 0.16, 10.0 * delta)
		_visual.rotation.x = lerpf(_visual.rotation.x, -0.12 if GameManager.is_boosting else 0.0, 6.0 * delta)
		if is_on_floor():
			_run_time += delta * GameManager.speed * 0.8
			var swing := sin(_run_time)
			_leg_left.rotation.x = swing * 0.65; _leg_right.rotation.x = -swing * 0.65
			_visual.position.y = absf(swing) * 0.055
		else:
			_leg_left.rotation.x = lerpf(_leg_left.rotation.x, 0.5, 12.0 * delta)
			_leg_right.rotation.x = lerpf(_leg_right.rotation.x, -0.35, 12.0 * delta)
	elif GameManager.state == GameManager.State.MENU:
		_leg_left.rotation.x = 0.0; _leg_right.rotation.x = 0.0
		_visual.rotation.y = lerp_angle(_visual.rotation.y, MENU_YAW, 6.0 * delta)
		_visual.position.y = sin(_anim_time * 2.5) * 0.025

func _make_dust() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = 28; particles.lifetime = 0.6; particles.local_coords = false
	particles.position = Vector3(0, 0.1, 0.45); particles.direction = Vector3(0, 0.4, 1)
	particles.spread = 25.0; particles.gravity = Vector3(0, 0.8, 0)
	particles.initial_velocity_min = 1.5; particles.initial_velocity_max = 3.5
	particles.scale_amount_min = 0.06; particles.scale_amount_max = 0.16
	particles.emitting = false; particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.7)); fade.set_color(1, Color(1, 1, 1, 0))
	particles.color_ramp = fade
	var mesh := SphereMesh.new(); mesh.radius = 1.0; mesh.height = 2.0; mesh.radial_segments = 6; mesh.rings = 3
	var material := StandardMaterial3D.new(); material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.vertex_color_use_as_albedo = true
	mesh.material = material; particles.mesh = mesh
	add_child(particles)
	return particles

func _make_speed_lines() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = 40; particles.lifetime = 0.3; particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(3.2, 1.6, 1.0)
	particles.position = Vector3(0, 1.4, -5.0)
	particles.direction = Vector3(0, 0, 1); particles.spread = 0.0; particles.gravity = Vector3.ZERO
	particles.initial_velocity_min = 22.0; particles.initial_velocity_max = 30.0
	particles.emitting = false; particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.set_color(0, Color(0.6, 0.95, 1.0, 0.0)); fade.add_point(0.3, Color(0.6, 0.95, 1.0, 0.9)); fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	particles.color_ramp = fade
	var mesh := BoxMesh.new(); mesh.size = Vector3(0.025, 0.025, 1.6)
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	mesh.material = material; particles.mesh = mesh
	add_child(particles)
	return particles

func _make_shield() -> MeshInstance3D:
	var shader := Shader.new(); shader.code = SHIELD_SHADER
	_shield_mat.shader = shader
	var mesh := SphereMesh.new(); mesh.radius = 1.0; mesh.height = 2.0; mesh.radial_segments = 20; mesh.rings = 10
	var shield := MeshInstance3D.new()
	shield.mesh = mesh; shield.material_override = _shield_mat
	shield.position = Vector3(0, 0.85, -0.05); shield.scale = Vector3(0.95, 1.05, 1.35)
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.visible = false
	add_child(shield)
	return shield

func _land() -> void:
	_visual.scale = Vector3(1.08, 0.92, 1.08)
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.15)
	if GameManager.state == GameManager.State.PLAYING and FxPool.instance != null:
		FxPool.instance.burst(global_position + Vector3(0, 0.1, 0.2), _dust_color, 8)

func _update_glow() -> void:
	if _dead: return
	var invincible := GameManager.is_invincible
	var blink_on := GameManager.invincibility_left > 3.0 or int(_anim_time * 8.0) % 2 == 0
	_shield.visible = invincible and blink_on
	if invincible:
		_shield_mat.set_shader_parameter("phase", fposmod(_anim_time * 0.5, 1.0))
		_shield_mat.set_shader_parameter("strength", 0.8 + sin(_anim_time * 6.0) * 0.15)
		_body_material.emission = Color.from_hsv(fposmod(_anim_time * 0.8, 1.0), 0.8, 1.0)
		_body_material.emission_energy_multiplier = 0.5
		_body_material.emission_enabled = blink_on
	elif GameManager.is_boosting:
		_body_material.emission_enabled = true; _body_material.emission = Color(0.1, 0.8, 1.0); _body_material.emission_energy_multiplier = 0.45
	else: _body_material.emission_enabled = false

func _on_world_changed(world: int) -> void:
	_dust_color = (GameConfig.palette_for_world(world)["track_a"] as Color).darkened(0.25)
	_dust.color = _dust_color

func _on_state_changed(new_state: int) -> void:
	if new_state == GameManager.State.GAME_OVER and not _dead: _die()
func _die() -> void:
	_dead = true; _body_material.emission_enabled = false; _shield.visible = false
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_visual, "rotation_degrees:z", 90.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "position:y", 0.4, 0.4)
