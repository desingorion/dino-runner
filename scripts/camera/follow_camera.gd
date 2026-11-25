extends Camera3D
## Cámara del juego. En el menú muestra al dino de frente (toma "héroe");
## al empezar la carrera pasa suavemente a seguirlo desde atrás. Acompaña con
## inercia, se inclina un poco en los giros, se aleja con el turbo y tiembla al morir.

const TRANSITION_TIME := 0.9

@export var target: Node3D
@export_group("Carrera")
@export var offset := Vector3(0.0, 4.3, 7.4)
@export var look_ahead := Vector3(0.0, 1.0, -6.0)
@export_range(0.0, 1.0) var follow_x := 0.4  # cuánto acompaña a la X del jugador
@export_range(0.0, 1.0) var follow_y := 0.35  # cuánto acompaña los saltos
@export var base_fov := 64.0
@export var max_fov := 80.0
@export var boost_pullback := 1.3
@export var max_roll_degrees := 2.5
@export_group("Menú")
@export var menu_offset := Vector3(3.2, 1.9, -4.6)      # delante y a un lado del dino
@export var menu_look_offset := Vector3(1.3, 1.0, 0.9)  # desplaza al dino hacia la derecha de la pantalla

var _blend := 0.0  # 0 = toma de menú, 1 = cámara de carrera
var _menu_time := 0.0
var _smooth_x := 0.0
var _smooth_y := 0.0
var _pullback := 0.0
var _roll := 0.0
var _shake := 0.0
var _last_target_y := 0.0


func _ready() -> void:
	GameManager.state_changed.connect(_on_state_changed)
	fov = base_fov
	far = 600.0
	# Si venimos de "Reintentar" no hay toma de menú: directo a la cámara de carrera.
	_blend = 1.0 if GameManager.is_quick_restart_pending() else 0.0
	if target != null:
		_smooth_x = target.global_position.x * follow_x
	_update(0.0)


# Se mueve en _physics_process igual que el jugador para evitar temblores relativos.
func _physics_process(delta: float) -> void:
	_update(delta)

	var speed_t := clampf(inverse_lerp(GameConfig.BASE_SPEED, GameConfig.MAX_SPEED, GameManager.speed), 0.0, 1.0)
	var target_fov := lerpf(base_fov, max_fov, speed_t) + (4.0 if GameManager.is_boosting else 0.0)
	fov = lerpf(fov, target_fov, 1.0 - exp(-3.0 * delta))

	if _shake > 0.0:
		h_offset = randf_range(-1.0, 1.0) * _shake
		v_offset = randf_range(-1.0, 1.0) * _shake
		_shake = maxf(_shake - 1.6 * delta, 0.0)
	else:
		h_offset = 0.0
		v_offset = 0.0


func _update(delta: float) -> void:
	if target == null:
		return
	var in_menu := GameManager.state == GameManager.State.MENU
	_blend = move_toward(_blend, 0.0 if in_menu else 1.0, delta / TRANSITION_TIME)
	_menu_time += delta

	var t := target.global_position
	var k_fast := 1.0 - exp(-7.0 * delta)
	var k_slow := 1.0 - exp(-4.0 * delta)
	var previous_x := _smooth_x
	_smooth_x = lerpf(_smooth_x, t.x * follow_x, k_fast)
	_smooth_y = lerpf(_smooth_y, maxf(t.y, 0.0) * follow_y, k_slow)
	_pullback = lerpf(_pullback, boost_pullback if GameManager.is_boosting else 0.0, k_slow)
	# Una inclinación mínima en los giros da sensación de velocidad.
	var lateral := (_smooth_x - previous_x) / maxf(delta, 0.001)
	_roll = lerpf(_roll, clampf(-lateral * 0.6, -max_roll_degrees, max_roll_degrees), k_slow)
	if t.y < 0.05 and _last_target_y > 0.6:
		_shake = maxf(_shake, 0.06)  # aterrizaje
	_last_target_y = t.y

	var menu_position := t + menu_offset + Vector3(sin(_menu_time * 0.4) * 0.4, 0.0, 0.0)
	var run_position := Vector3(_smooth_x, offset.y + _smooth_y - _pullback * 0.3, t.z + offset.z + _pullback)
	var menu_look := t + menu_look_offset
	var run_look := Vector3(t.x * 0.6, look_ahead.y + _smooth_y * 0.6, t.z + look_ahead.z)

	var k := smoothstep(0.0, 1.0, _blend)
	# Arco lateral y hacia arriba para no atravesar al dino durante la transición.
	var arc := Vector3(3.0, 1.6, 0.0) * sin(k * PI)
	global_position = menu_position.lerp(run_position, k) + arc
	look_at(menu_look.lerp(run_look, k), Vector3.UP)
	rotate_object_local(Vector3.FORWARD, deg_to_rad(_roll * k))


func _on_state_changed(new_state: int) -> void:
	if new_state == GameManager.State.GAME_OVER:
		_shake = 0.5
