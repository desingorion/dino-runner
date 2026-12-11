class_name Player
extends CharacterBody3D
## Dino jugador (vista lateral 2.5D, mira a +X).
##
## Física: CharacterBody3D. Las reglas de la partida (tamaño, vuelo, inmunidad, golpes)
## viven en GameManager; aquí solo se aplican al cuerpo y a lo visual. Lo visual vive
## en $Visual y nunca toca colisiones. La ESCALA es permanente (size_factor); las
## animaciones solo mueven partes (piernas) y el dinosaurio no usa squash/stretch,
## así que ninguna animación puede deshacer el crecimiento.

const COYOTE_TIME := 0.08
const JUMP_BUFFER := 0.10
const MODEL_HEIGHT := 1.85

signal jumped
signal landed(strength: float)

const COLOR_NORMAL := Color8(18, 128, 74)
const COLOR_NORMAL_DARK := Color8(10, 84, 47)
const COLOR_FEROZ := Color8(197, 44, 52)
const COLOR_FEROZ_DARK := Color8(126, 18, 30)
const COLOR_NIGHT := Color8(95, 255, 190)
const COLOR_NIGHT_FEROZ := Color(1.0, 0.04, 0.03)   # V20.5: rojo puro, brilla sin volverse rosa
const FEROZ_NIGHT_EMISSION := 2.4
const COLOR_IMMUNE := Color8(255, 193, 7)
const NIGHT_EMISSION := 1.4   # Conserva el brillo nocturno de V20.9.

var size_factor := 1.0
var _coyote := 0.0
var _buffer := 0.0
var _run_time := 0.0
var _anim_time := 0.0
var _dead := false
var _rescue := {}   # {steps, dir, exit_x} mientras sube la escalera topo
var _grace_until := 0.0   # tras la escalera se permite estar fuera del límite de pantalla un instante
var _grace_x := 0.0
var _on_platform := false   # V20.5: de pie sobre una plataforma aérea (viaja con ella)

@onready var _anim: Node3D = $Anim                       # deformaciones TEMPORALES (estirar, aplastar, inclinar)
@onready var _visual: Node3D = $Anim/Visual              # escala PERMANENTE (crecimiento)
@onready var _leg_left: Node3D = $Anim/Visual/LegLeft
@onready var _leg_right: Node3D = $Anim/Visual/LegRight
@onready var _knee_left: Node3D = $Anim/Visual/LegLeft/KneeLeft
@onready var _knee_right: Node3D = $Anim/Visual/LegRight/KneeRight
@onready var _arm_left: Node3D = $Anim/Visual/ArmLeft
@onready var _arm_right: Node3D = $Anim/Visual/ArmRight
@onready var _tail: Node3D = $Anim/Visual/TailPivot
@onready var _tail_tip: Node3D = $Anim/Visual/TailPivot/TailTipPivot
@onready var _head: Node3D = $Anim/Visual/HeadPivot
@onready var _wing_left: Node3D = $Anim/Visual/WingLeft
@onready var _wing_right: Node3D = $Anim/Visual/WingRight
@onready var _eyes: Array[Node3D] = [
	$Anim/Visual/HeadPivot/EyeLeft, $Anim/Visual/HeadPivot/EyeRight,
	$Anim/Visual/HeadPivot/PupilLeft, $Anim/Visual/HeadPivot/PupilRight]
@onready var _body_material := $Anim/Visual/Body.material_override as StandardMaterial3D
@onready var _accent_material := $Anim/Visual/Plate1.material_override as StandardMaterial3D
@onready var _fang_left: Node3D = $Anim/Visual/HeadPivot/FangLeft
@onready var _fang_right: Node3D = $Anim/Visual/HeadPivot/FangRight
@onready var _feet_shape: CollisionShape3D = $CollisionShape3D
@onready var _hurt_shape: CollisionShape3D = $Hurtbox/CollisionShape3D
# FIX V20.4: arrays para pintar TODO el cuerpo del dino
var _body_parts: Array[MeshInstance3D] = []
var _accent_parts: Array[MeshInstance3D] = []
var _feroz_light: OmniLight3D
var _flight_light: OmniLight3D

# Estado de la animación (solo presentación)
var _phase := 0.0
var _stretch := 0.0          # resorte: >0 estira, <0 aplasta (siempre vuelve a 0)
var _stretch_v := 0.0
var _pitch := 0.0
var _blink_left := 0.0
var _next_blink := 2.5
var _was_on_floor := true
var _last_size := 1.0
var _dust: CPUParticles3D
var _trail: CPUParticles3D
var _sparks: CPUParticles3D
var _glitter: CPUParticles3D   # V20.6: brillitos blancos del dino dorado
var _dizzy: Node3D
# FIX: Modo bailarín para la pantalla de inicio
var _dancing := false


func _ready() -> void:
	add_to_group("player")
	GameManager.player = self
	tree_exiting.connect(func() -> void:
		if GameManager.player == self:
			GameManager.player = null)
	_visual.rotation_degrees.y = -90.0  # el modelo mira a -Z; la carrera va hacia +X
	_feet_shape.shape = _feet_shape.shape.duplicate()
	_hurt_shape.shape = _hurt_shape.shape.duplicate()
	set_size_factor(1.0)
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.flight_changed.connect(_on_flight_changed)
	GameManager.fierce_changed.connect(_on_fierce_changed)
	# FIX: Conectar señal de inmunidad para actualizar color inmediatamente
	GameManager.invincibility_changed.connect(_on_invincibility_changed)
	GameManager.flight_hold_check = _flight_end_would_drop
	DinoDetail.enhance(_visual, _body_material, _accent_material)
	_build_effects()
	_collect_body_meshes($Anim/Visual)
	_build_power_lights()
	_update_appearance()


## FIX: Activar/desactivar modo bailarín (pantalla de inicio)
func set_dancing(enabled: bool) -> void:
	_dancing = enabled


## Recolecta todos los meshes que usan los mismos materiales que Body/Plate1
func _collect_body_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child
			var mat: Material = mi.material_override
			if mat == _body_material:
				_body_parts.append(mi)
			elif mat == _accent_material:
				_accent_parts.append(mi)
		_collect_body_meshes(child)


## Crea luces de poder para 7x (roja) y vuelo (azul)
func _build_power_lights() -> void:
	_feroz_light = OmniLight3D.new()
	_feroz_light.name = "FerozLight"
	_feroz_light.light_color = Color(1.0, 0.08, 0.05)
	_feroz_light.light_energy = 3.2
	_feroz_light.omni_range = 7.0
	_feroz_light.position = Vector3(0, 1.1, 0)
	_feroz_light.visible = false
	add_child(_feroz_light)
	_flight_light = OmniLight3D.new()
	_flight_light.name = "FlightLight"
	_flight_light.light_color = Color(0.5, 0.35, 1.0)
	_flight_light.light_energy = 1.8
	_flight_light.omni_range = 5.5
	_flight_light.position = Vector3(0, 1.0, 0)
	_flight_light.visible = false
	add_child(_flight_light)


## Ajusta modelo, hitbox y apoyo al tamaño. El pie del dinosaurio no se mueve: el modelo
## escala desde el suelo y las cajas de colisión conservan su base en y = 0.
func set_size_factor(factor: float) -> void:
	size_factor = factor
	var height := GameConfig.DINO_HEIGHT * factor
	_visual.scale = Vector3.ONE * (height / MODEL_HEIGHT)
	# El apoyo es el centro del dino (el VBA usa la columna central): caja muy estrecha.
	var feet := _feet_shape.shape as BoxShape3D
	feet.size = Vector3(0.1, height, 0.5)
	_feet_shape.position.y = height * 0.5
	var hurt := _hurt_shape.shape as BoxShape3D
	hurt.size = Vector3(height * GameConfig.DINO_LENGTH_RATIO, height, 0.8)
	_hurt_shape.position.y = height * 0.5


## Un obstáculo tocó al dino. Devuelve true si el golpe se consumió (el obstáculo ya no vuelve a contar).
func hit_obstacle(obstacle: Node) -> bool:
	match GameManager.register_hit():
		GameManager.HitResult.SHRUNK:
			if obstacle.has_method("smash"):
				obstacle.smash()
			return true
		GameManager.HitResult.DEAD:
			GameManager.end_run()
			return true
	return false


func _physics_process(delta: float) -> void:
	_animate(delta)
	var state := GameManager.state
	var playing := state == GameManager.State.PLAYING
	if not playing and state != GameManager.State.GAME_OVER:
		return  # menú, cuenta atrás y pausa: el dino se queda quieto

	if not is_equal_approx(GameManager.size_multiplier, size_factor):
		set_size_factor(GameManager.size_multiplier)

	if playing and not _rescue.is_empty():
		_rescue_physics(delta)
		return

	var flying := playing and GameManager.is_flying
	if playing:
		var right := Input.is_action_pressed("move_right")
		var left := Input.is_action_pressed("move_left")
		var factor := 1.0
		if not flying:
			if right and not left:
				factor = GameConfig.TURBO_FACTOR
			elif left and not right:
				factor = GameConfig.BRAKE_FACTOR
		# El mundo se detiene mientras el dino cae bajo el suelo (pasoMundo = 0 en el VBA).
		var world_speed := 0.0 if position.y < GameConfig.FALL_FREEZE_Y else GameManager.scroll_speed(factor)
		GameManager.advance_world(world_speed * delta)
		var screen_dir := 0.0
		if right and not left:
			screen_dir = 1.0
		elif left and not right:
			screen_dir = -1.0
		var rhythm := GameConfig.FLIGHT_SCREEN_SPEED if flying else GameConfig.SCREEN_SPEED
		# V20.5: sobre una plataforma el dino viaja a la velocidad de la plataforma.
		var carry := GameConfig.platform_speed(world_speed) if _on_platform and not flying else world_speed
		velocity.x = carry + screen_dir * rhythm
	else:
		velocity.x = move_toward(velocity.x, 0.0, 60.0 * delta)

	if flying:
		# Vuelo libre: sin gravedad; salto/↑ sube, ↓ baja, ←/→ mueven; el mundo sigue avanzando.
		var vy := 0.0
		if GameManager.takeoff_left > 0.0 or Input.is_action_pressed("move_up"):
			vy = GameConfig.FLIGHT_CLIMB_ROWS * GameConfig.ROW
		if Input.is_action_pressed("move_down"):
			vy = GameConfig.FLIGHT_DIVE_ROWS * GameConfig.ROW
		velocity.y = vy
	else:
		if is_on_floor():
			_coyote = COYOTE_TIME
		else:
			_coyote -= delta
			velocity.y -= GameConfig.GRAVITY * delta
		if playing and Input.is_action_just_pressed("jump"):
			_buffer = JUMP_BUFFER
		else:
			_buffer -= delta
		if playing and _buffer > 0.0 and _coyote > 0.0:
			velocity.y = GameConfig.jump_velocity(GameConfig.jump_rows_for(size_factor, GameManager.is_feroz))
			_buffer = 0.0
			_coyote = 0.0
			_stretch_v += 2.0           # estirón al despegar
			Fx.burst(self, global_position + Vector3(-0.3 * size_factor, 0.05, 0), _dust_color(), 6, 2.2, 0.35, 0.16 * size_factor, -2.0, Vector3(-1, 0.4, 0), 50.0)
			jumped.emit()

	var vy_before := velocity.y
	move_and_slide()
	position.z = 0.0
	var on_floor_now := is_on_floor()
	_on_platform = false
	if on_floor_now:
		for i in get_slide_collision_count():
			var hit := get_slide_collision(i)
			if hit.get_collider() is SkyPlatform and hit.get_normal().y > 0.7:
				_on_platform = true
	if on_floor_now and not _was_on_floor and vy_before < -1.0:
		var strength := clampf(absf(vy_before) / 14.0, 0.15, 1.2)
		_stretch_v -= clampf(absf(vy_before) * 0.14, 0.5, 3.2)   # aplastamiento elástico al aterrizar
		Fx.burst(self, global_position + Vector3(0, 0.05, 0), _dust_color(), 10, 3.0 * size_factor, 0.45, 0.2 * size_factor, -1.0, Vector3.UP, 85.0)
		landed.emit(strength)
	_was_on_floor = on_floor_now

	if playing:
		var limits := GameConfig.dino_screen_limits(size_factor)
		var max_x := GameManager.scroll_x + limits.y
		if GameManager.play_time < _grace_until:
			max_x = maxf(max_x, _grace_x)
		position.x = clampf(position.x, GameManager.scroll_x + limits.x, max_x)
		# FIX V20.4.2: al avanzar (→) el dino ya no se va solo hacia el borde derecho con el
		# mundo quieto: lo que pasa de su columna fija se convierte en avance del mundo.
		if not flying and _rescue.is_empty() and position.x > GameManager.scroll_x:
			GameManager.advance_world(position.x - GameManager.scroll_x)
		if flying and GameConfig.is_flight_world(GameManager.world):
			position.y = maxf(position.y, 1.25)
		var ceiling := GameConfig.ceiling_for(size_factor)
		if position.y > ceiling:
			position.y = ceiling
			velocity.y = minf(velocity.y, 0.0)
		if position.y < GameConfig.FALL_FREEZE_Y and not GameManager.is_flying:
			if GameConfig.RESCUE_ENABLED and _try_start_rescue():
				return
		if position.y < GameConfig.FALL_DEATH_Y:
			if GameManager.is_flying:
				# FIX V20.6: zambullida sobre un agujero: cortar el vuelo y dejarlo caer; la
				# escalera topo puede salvarlo, igual que cuando el vuelo termina sobre un hoyo.
				GameManager.interrupt_flight()
			else:
				GameManager.end_run()  # caída al vacío (V16, o sin escalera)


func _animate(delta: float) -> void:
	_anim_time += delta
	_update_appearance()
	_update_spring(delta)
	_update_blink(delta)
	if _dead:
		_dizzy.rotation.y += delta * 5.0
		return
	var state := GameManager.state
	var playing := state == GameManager.State.PLAYING
	var flying := playing and GameManager.is_flying
	var grounded := is_on_floor() or not _rescue.is_empty()
	var speed := GameManager.scroll_speed(1.0) if playing else 0.0
	if not _rescue.is_empty():
		speed = GameConfig.RESCUE_WALK_SPEED
	# FIX: Modo bailarín para el menú de inicio
	if not (_dancing and not playing):
		# FIX V20.4.1: el giro del baile (rotation.y) no se reiniciaba y el dino corría girado.
		_anim.rotation.y = 0.0
	if _dancing and not playing:
		_pose_dance(delta)
	elif flying:
		_pose_fly(delta)
	elif playing and grounded:
		_phase += delta * (9.0 + speed * 0.35)
		_pose_run(delta, speed)
	elif playing:
		_pose_air(delta)
	else:
		_pose_idle(delta)
	_update_effects(playing, grounded, flying, speed)
	# El crecimiento hace "pop": un empujón al resorte cuando sube el tamaño.
	if GameManager.size_multiplier > _last_size + 0.001:
		_stretch_v += 2.2
	_last_size = GameManager.size_multiplier


# --- Animación del cuerpo (todo es presentación; no toca colisiones ni la escala permanente) ---

func _ease(delta: float, rate := 22.0) -> float:
	return 1.0 - exp(-rate * delta)


func _swing(node: Node3D, target: float, w: float) -> void:
	node.rotation.x = lerpf(node.rotation.x, target, w)


func _pose_run(delta: float, speed: float) -> void:
	var w := _ease(delta)
	var turbo := Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left")
	var brake := Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right")
	# La zancada, el braceo y el rebote responden a la velocidad real.
	var pace := clampf((speed - 5.0) / 22.0, 0.0, 1.0)
	var stride := lerpf(0.72, 1.08, pace)
	if turbo:
		stride += 0.12
	var phase_l := _phase
	var phase_r := _phase + PI
	_swing(_leg_left, sin(phase_l) * stride, w)
	_swing(_leg_right, sin(phase_r) * stride, w)
	_swing(_knee_left, -maxf(cos(phase_l), 0.0) * (1.05 + pace * 0.42), w)
	_swing(_knee_right, -maxf(cos(phase_r), 0.0) * (1.05 + pace * 0.42), w)
	_swing(_arm_left, sin(phase_r) * (0.38 + pace * 0.24), w)
	_swing(_arm_right, sin(phase_l) * (0.38 + pace * 0.24), w)
	var target_pitch := -clampf(0.05 + speed * 0.0035, 0.05, 0.14)
	if turbo:
		target_pitch -= 0.08
	elif brake:
		target_pitch += 0.12
	_pitch = lerpf(_pitch, target_pitch, _ease(delta, 8.0))
	_anim.rotation.z = _pitch + sin(_phase * 2.0) * 0.02
	_anim.position.y = absf(cos(_phase)) * lerpf(0.05, 0.095, pace)
	_head.rotation.x = lerpf(_head.rotation.x, -_pitch * 0.9 + sin(_phase * 2.0 + 0.6) * (0.04 + pace * 0.035), w)
	_tail.rotation.y = lerpf(_tail.rotation.y, sin(_phase) * (0.28 + pace * 0.18), w)
	_tail.rotation.x = lerpf(_tail.rotation.x, -0.1 + sin(_phase * 2.0) * 0.05, w)
	_tail_tip.rotation.y = lerpf(_tail_tip.rotation.y, sin(_phase - 1.0) * 0.4, w)
	_wing_left.visible = false
	_wing_right.visible = false


# FIX: Baile del dino en la pantalla de inicio
func _pose_dance(delta: float) -> void:
	var w := _ease(delta, 10.0)
	var beat := _anim_time * 5.2  # Ritmo más animado ~156 BPM
	var bounce := absf(sin(beat)) * 0.22
	var spin := sin(_anim_time * 0.7) * 0.35
	_anim.position.y = bounce + absf(sin(beat * 2.0)) * 0.06
	_anim.rotation.z = sin(beat * 0.5) * 0.12 + spin * 0.3
	_anim.rotation.y = spin
	_swing(_arm_left, -2.6 + sin(beat) * 0.7, w)
	_swing(_arm_right, -2.6 - sin(beat) * 0.7, w)
	_swing(_leg_left, sin(beat * 0.5) * 0.7, w)
	_swing(_leg_right, -sin(beat * 0.5) * 0.7, w)
	_swing(_knee_left, -maxf(cos(beat * 0.5), 0.0) * 1.0, w)
	_swing(_knee_right, -maxf(cos(beat * 0.5 + PI), 0.0) * 1.0, w)
	_head.rotation.x = sin(beat * 0.5) * 0.2
	_head.rotation.y = sin(beat * 0.25) * 0.45
	_tail.rotation.y = sin(beat * 0.8) * 0.65
	_tail_tip.rotation.y = sin(beat * 0.8 - 0.8) * 0.75
	# Ojos que parpadean de vez en cuando al bailar
	if int(_anim_time * 3.0) % 7 == 0:
		for eye in _eyes:
			eye.scale.y = 0.15
	else:
		for eye in _eyes:
			eye.scale.y = 1.0
	_wing_left.visible = false
	_wing_right.visible = false


func _pose_air(delta: float) -> void:
	var w := _ease(delta, 14.0)
	_swing(_leg_left, 0.7, w)
	_swing(_knee_left, -1.0, w)
	_swing(_leg_right, -0.35, w)
	_swing(_knee_right, -0.55, w)
	_swing(_arm_left, -0.9, w)
	_swing(_arm_right, -0.9, w)
	var target := clampf(velocity.y * 0.03, -0.45, 0.4)          # morro arriba al subir, abajo al caer
	_pitch = lerpf(_pitch, target, _ease(delta, 10.0))
	_anim.rotation.z = _pitch
	_anim.position.y = lerpf(_anim.position.y, 0.0, w)
	_head.rotation.x = lerpf(_head.rotation.x, -_pitch * 0.7, w)
	_tail.rotation.x = lerpf(_tail.rotation.x, -_pitch * 0.9, w)
	_tail.rotation.y = lerpf(_tail.rotation.y, 0.0, w)
	_tail_tip.rotation.y = lerpf(_tail_tip.rotation.y, 0.0, w)


func _pose_fly(delta: float) -> void:
	var w := _ease(delta, 14.0)
	var flap := sin(_anim_time * 17.0)
	_wing_left.visible = true
	_wing_right.visible = true
	_wing_left.rotation.z = lerpf(_wing_left.rotation.z, -0.25 - flap * 0.85, w)
	_wing_right.rotation.z = lerpf(_wing_right.rotation.z, 0.25 + flap * 0.85, w)
	_swing(_leg_left, 0.35 + sin(_anim_time * 3.0) * 0.1, w)
	_swing(_leg_right, 0.1 - sin(_anim_time * 3.0) * 0.1, w)
	_swing(_knee_left, -0.6, w)
	_swing(_knee_right, -0.6, w)
	_swing(_arm_left, -0.5, w)
	_swing(_arm_right, -0.5, w)
	var target := clampf(velocity.y * 0.04, -0.4, 0.4)
	_pitch = lerpf(_pitch, target - 0.05, _ease(delta, 8.0))
	_anim.rotation.z = _pitch
	_anim.position.y = lerpf(_anim.position.y, sin(_anim_time * 3.4) * 0.06, w)   # flotación suave
	_head.rotation.x = lerpf(_head.rotation.x, -_pitch * 0.6, w)
	_tail.rotation.y = lerpf(_tail.rotation.y, sin(_anim_time * 5.0) * 0.4, w)
	_tail.rotation.x = lerpf(_tail.rotation.x, 0.1, w)
	_tail_tip.rotation.y = lerpf(_tail_tip.rotation.y, sin(_anim_time * 5.0 - 1.0) * 0.5, w)


func _pose_idle(delta: float) -> void:
	var w := _ease(delta, 8.0)
	for node in [_leg_left, _leg_right, _knee_left, _knee_right]:
		_swing(node, 0.0, w)
	_swing(_arm_left, -0.25 + sin(_anim_time * 1.6) * 0.05, w)
	_swing(_arm_right, -0.25 + sin(_anim_time * 1.6 + 0.4) * 0.05, w)
	_wing_left.visible = false
	_wing_right.visible = false
	_pitch = lerpf(_pitch, 0.0, w)
	_anim.rotation.z = _pitch
	_anim.position.y = lerpf(_anim.position.y, 0.0, w)
	# Respiración, mirada que se mueve y cola que se menea.
	_visual.position.y = 0.0
	_head.rotation.x = lerpf(_head.rotation.x, sin(_anim_time * 1.3) * 0.06, w)
	_head.rotation.y = lerpf(_head.rotation.y, sin(_anim_time * 0.7) * 0.25, w)
	_tail.rotation.y = lerpf(_tail.rotation.y, sin(_anim_time * 2.4) * 0.28, w)
	_tail.rotation.x = lerpf(_tail.rotation.x, -0.05, w)
	_tail_tip.rotation.y = lerpf(_tail_tip.rotation.y, sin(_anim_time * 2.4 - 0.9) * 0.4, w)
	_stretch_v += sin(_anim_time * 2.6) * 0.04 * delta * 60.0 * 0.05


## Resorte amortiguado: estira/aplasta el dinosaurio y siempre vuelve a 1 sin tocar el crecimiento.
func _update_spring(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_stretch_v += (-180.0 * _stretch - 14.0 * _stretch_v) * dt
	_stretch += _stretch_v * dt
	_anim.scale = Vector3(1.0 - _stretch * 0.5, 1.0 + _stretch, 1.0 - _stretch * 0.5)
	if GameManager.state == GameManager.State.PLAYING:
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, 0.2)


func _update_blink(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink_left = 0.12
		_next_blink = randf_range(2.0, 4.5)
	_blink_left = maxf(_blink_left - delta, 0.0)
	var closed := _blink_left > 0.0 or _dead
	for eye in _eyes:
		eye.scale.y = 0.12 if closed else 1.0


# FIX: Aspecto corregido - ROJO solo para 7x, DORADO para inmunidad (sin aura)
func _update_appearance() -> void:
	if _dead:
		return
	var feroz := GameManager.is_feroz
	var flying := GameManager.is_flying
	var night := GameManager.night_amount() if GameManager.state != GameManager.State.MENU else 0.0
	var color: Color
	var accent_color: Color
	var emission := 0.0
	var emission_color := Color.BLACK
	if feroz:
		# ROJO ABSOLUTO para 7x: sin mezclas que lo apaguen
		color = COLOR_FEROZ
		accent_color = COLOR_FEROZ_DARK
		# FIX V20.4.1: con emisión 2-5 el rojo se lavaba a rosa/blanco (sobre todo volando de noche).
		emission = FEROZ_NIGHT_EMISSION * night
		emission_color = COLOR_NIGHT_FEROZ
	elif GameManager.is_invincible:
		color = COLOR_IMMUNE
		accent_color = Color8(130, 74, 0)   # V20.6: patas y placas más oscuras para que la silueta resalte
		emission = NIGHT_EMISSION * night * 0.5
		emission_color = COLOR_IMMUNE
	else:
		var base := COLOR_NORMAL
		var base_dark := COLOR_NORMAL_DARK
		var glow := COLOR_NIGHT
		color = base.lerp(glow, night * 0.35)
		accent_color = base_dark.lerp(glow.darkened(0.18), night * 0.45)
		emission = NIGHT_EMISSION * night
		emission_color = glow
	# All parts share these two materials: update each only once per frame.
	_body_material.albedo_color = color
	_body_material.emission_enabled = true
	_body_material.emission = emission_color
	_body_material.emission_energy_multiplier = emission
	_accent_material.albedo_color = accent_color
	_accent_material.emission_enabled = true
	_accent_material.emission = emission_color
	_accent_material.emission_energy_multiplier = emission
	_fang_left.visible = feroz
	_fang_right.visible = feroz
	if _feroz_light != null:
		_feroz_light.visible = feroz
		_feroz_light.light_energy = lerpf(1.5, 5.0, night) * clampf(size_factor / 3.0, 1.0, 2.3)   # V20.5: aura roja de noche
		_feroz_light.omni_range = 7.0 * clampf(size_factor / 3.0, 1.0, 2.3)
		_feroz_light.position.y = GameConfig.DINO_HEIGHT * size_factor * 0.55
	if _flight_light != null:
		_flight_light.visible = flying and not feroz
	# Protection is a steady rim tint; the dinosaur never disappears after a hit.
	_anim.visible = true
	_body_material.rim_enabled = true
	_body_material.rim = 0.7 if GameManager.protection_left > 0.0 else 0.0


func _on_fierce_changed(_active: bool) -> void:
	# Se ejecuta en el mismo frame en que se recoge el billete 7x.
	_update_appearance()


# FIX: Actualizar apariencia inmediatamente cuando cambia la inmunidad
func _on_invincibility_changed(_active: bool) -> void:
	_update_appearance()


# --- Partículas de la animación ----------------------------------------------------------

func _build_effects() -> void:
	_dust = Fx.make_emitter(_dust_color(), 16, 0.45, 0.2, 1.8, Vector3(-1, 0.6, 0), 28.0, Vector3(0, 1.4, 0))
	add_child(_dust)
	_dust.position = Vector3(-0.35, 0.05, 0)
	_trail = Fx.make_emitter(Color(0.86, 0.75, 1.0), 18, 0.6, 0.18, 1.2, Vector3(-1, 0, 0), 25.0, Vector3(0, 0.4, 0))
	add_child(_trail)
	_trail.position = Vector3(-0.8, 0.5, 0)
	_sparks = Fx.make_emitter(Color(1, 0.9, 0.4), 14, 0.7, 0.16, 1.4, Vector3.UP, 180.0, Vector3(0, 1.0, 0))
	add_child(_sparks)
	_sparks.position = Vector3(0, 0.45, 0)
	# V20.6: el dino dorado se confundía con el mundo amarillo: ahora lo rodean destellos blancos.
	_glitter = Fx.make_sparkle_emitter(18, 0.9)
	add_child(_glitter)
	# FIX: Eliminado el aura/círculo dorado de inmunidad
	# Estrellitas que giran sobre la cabeza al perder.
	_dizzy = Node3D.new()
	add_child(_dizzy)
	_dizzy.visible = false
	for i in 3:
		var star := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.09
		mesh.height = 0.18
		star.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(1, 0.9, 0.3)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star.material_override = material
		star.position = Vector3(cos(i * TAU / 3.0) * 0.5, 0, sin(i * TAU / 3.0) * 0.5)
		_dizzy.add_child(star)


func _dust_color() -> Color:
	return Color(0.93, 0.88, 0.76, 1.0)


func _update_effects(playing: bool, grounded: bool, flying: bool, speed: float) -> void:
	var s := size_factor
	_dust.position = Vector3(-0.35 * s, 0.05, 0)
	_dust.emitting = playing and grounded and not flying and speed > 4.0 and _rescue.is_empty()
	_dust.lifetime = lerpf(0.75, 0.35, clampf(speed / 28.0, 0.0, 1.0))
	_dust.scale_amount_max = 0.2 * s
	_dust.scale_amount_min = 0.12 * s
	_trail.position = Vector3(-0.8 * s, 0.5 * s, 0)
	# FIX: estela de fuego rojo en modo 7x
	if GameManager.is_feroz and playing:
		_trail.emitting = true
		_trail.color = Color(1.0, 0.3, 0.2)
	else:
		_trail.emitting = flying
		_trail.color = Color(0.86, 0.75, 1.0)
	_sparks.position = Vector3(0, 0.5 * s, 0)
	_sparks.emitting = (GameManager.is_invincible or GameManager.is_feroz) and playing
	_sparks.color = Color(1.0, 0.25, 0.15) if GameManager.is_feroz else Color(1, 0.97, 0.85)
	# V20.6: brillitos blancos solo con el dino dorado (el rojo 7x tiene prioridad visual).
	var golden := GameManager.is_invincible and not GameManager.is_feroz and playing
	_glitter.emitting = golden
	_glitter.position = Vector3(0.1 * s, 0.55 * s, 0.3)
	_glitter.emission_sphere_radius = 0.85 * s
	_glitter.scale_amount_min = 0.3 * sqrt(s)
	_glitter.scale_amount_max = 0.65 * sqrt(s)
	_dizzy.visible = _dead
	_dizzy.position = Vector3(0.45 * s, 1.5 * s, 0)
	_dizzy.scale = Vector3.ONE * s


# --- Vuelo ----------------------------------------------------------------------

func _on_flight_changed(active: bool) -> void:
	if active:
		if GameConfig.is_flight_world(GameManager.world) and not _rescue.is_empty():
			_rescue.clear()
			GameManager.rescue_active = false
			var generator := GameManager.world_generator
			if generator != null:
				generator.end_rescue()
		# Despegue (ActivarBillete tipo 5): el dino sale del suelo.
		position.y = maxf(position.y, 0.25 * GameConfig.ROW)
		velocity.y = GameConfig.FLIGHT_CLIMB_ROWS * GameConfig.ROW
	else:
		velocity.y = minf(velocity.y, 0.0)


## ¿Terminar el vuelo ahora lo dejaría caer dentro de un agujero?
func _flight_end_would_drop() -> bool:
	var generator := GameManager.world_generator
	if generator == null or not generator.hole_active:
		return false
	var fall_time := sqrt(2.0 * maxf(position.y, 0.0) / GameConfig.GRAVITY)
	var landing := position.x + GameManager.scroll_speed(1.0) * fall_time
	var half: float = float(generator.hole_width) * 0.5 + 0.5
	return landing > generator.hole_x - half and landing < generator.hole_x + half


# --- Escalera topo (decisión V19) ---------------------------------------------------

func _try_start_rescue() -> bool:
	var generator := GameManager.world_generator
	if generator == null or not generator.hole_active or not _rescue.is_empty():
		return false
	var half: float = float(generator.hole_width) * 0.5
	if absf(position.x - generator.hole_x) > half:
		return false
	_rescue = generator.begin_rescue(position.x)
	GameManager.rescue_active = true
	GameManager.apply_rescue_penalty()
	velocity = Vector3.ZERO
	return true


func _rescue_physics(delta: float) -> void:
	var generator := GameManager.world_generator
	var dir := float(_rescue["dir"])
	var right := Input.is_action_pressed("move_right")
	var left := Input.is_action_pressed("move_left")
	if right and not left:
		dir = 1.0
	elif left and not right:
		dir = -1.0
	# FIX V20.6: red de seguridad del rescate. Si el dino está bajo tierra fuera de los
	# peldaños (p. ej. cayó en picado desde el vuelo), vuelve hacia la escalera en vez de
	# caminar en bucle. La dirección persiste en _rescue para que no oscile en la frontera.
	if position.y < -0.001:
		var base_x: float = float(_rescue["steps"][0]["x"])
		var top_x: float = float(_rescue["steps"][_rescue["steps"].size() - 1]["x"])
		if position.x > top_x + 0.5:
			dir = -1.0
			_rescue["dir"] = -1.0
		elif position.x < base_x - 0.5:
			dir = 1.0
			_rescue["dir"] = 1.0
	# Sin límite de pantalla durante el rescate: el mundo está detenido y el clamp podía
	# dejarlo encajado lejos de los peldaños. La red de seguridad acota el rango.
	position.x += dir * GameConfig.RESCUE_WALK_SPEED * delta

	var support := GameConfig.RESCUE_LEVEL_ROWS * GameConfig.ROW
	for step in _rescue["steps"]:
		if absf(position.x - float(step["x"])) <= 0.5:
			var top := float(step["top"])
			if top > support and top - position.y <= 0.22 * GameConfig.ROW + 0.001:
				support = top
	if support >= position.y:
		position.y = support
	else:
		position.y = maxf(support, position.y - 10.0 * delta)
	velocity = Vector3.ZERO
	var outside: bool = absf(position.x - generator.hole_x) >= generator.hole_width * 0.5 + 0.05
	if support >= -0.001 and position.y >= -0.001 and outside:
		_end_rescue(generator)


func _end_rescue(generator: Node) -> void:
	_grace_x = float(_rescue["exit_x"]) + 0.2
	_grace_until = GameManager.play_time + 2.5
	position.y = 0.0
	velocity = Vector3.ZERO
	_rescue = {}
	GameManager.rescue_active = false
	GameManager.start_protection(GameConfig.RESCUE_PROTECTION)
	generator.end_rescue()


func _on_state_changed(new_state: int) -> void:
	if new_state == GameManager.State.GAME_OVER and not _dead:
		_dead = true
		_anim.visible = true
		# FIX V20.6: apagar también el acento (seguía fosforescente de noche) y los colmillos.
		for mesh in _body_parts + _accent_parts:
			var smat := mesh.material_override as StandardMaterial3D
			if smat != null:
				smat.emission_enabled = false
		_fang_left.visible = false
		_fang_right.visible = false
		_glitter.emitting = false
		_wing_left.visible = false
		_wing_right.visible = false
		Fx.burst(self, global_position + Vector3(0, 0.6 * size_factor, 0), Color(1, 0.9, 0.3), 14, 5.0, 0.7, 0.2, -6.0)
		_dust.emitting = false
		_trail.emitting = false
		_sparks.emitting = false
		var tween := create_tween().set_parallel(true)
		tween.tween_property(_anim, "rotation_degrees:z", 90.0, 0.45) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var hop := create_tween()
		hop.tween_property(_anim, "position:y", 0.9 * size_factor, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(_anim, "position:y", 0.35 * size_factor, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
