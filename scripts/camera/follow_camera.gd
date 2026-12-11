extends Camera3D
## Cámara lateral 2.5D. Muestra GameConfig.VIEW_COLUMNS columnas (como el tablero
## de Excel) con el dino fijo cerca del borde izquierdo y la línea del suelo en la
## parte baja. Va fija en altura (sin sacudidas al saltar). En el menú hace una
## toma "héroe" del dino y pasa suavemente a la vista de juego.

const TRANSITION_TIME := 0.9
const TOUCH_PLAY_HEIGHT := 16.0   # alto (m) que debe verse sobre el suelo: techo de vuelo + margen
const TOUCH_HUD_RATIO := 0.10     # franja superior del HUD
const MAX_VIEW_COLUMNS := GameConfig.SPAWN_AHEAD + GameConfig.DINO_SCREEN_COLUMN - 0.5

@export var target: Node3D
@export var distance := 60.0
@export_range(0.0, 0.4) var ground_screen_ratio := 0.13  # fracción de pantalla bajo el suelo
@export_group("Menú")
# V20.5: el dino que baila queda a la derecha, libre del panel de inicio (izquierda).
@export var menu_offset := Vector3(1.6, 1.3, 5.6)
@export var menu_look_offset := Vector3(-1.9, 0.75, 0.0)
@export var menu_fov := 55.0

var _blend := 0.0  # 0 = toma de menú, 1 = cámara de juego
var _menu_time := 0.0
var _shake := 0.0
var _smooth_x := 0.0
var _boost := 1.0  # la vista se abre un poco cuando el dinosaurio crece
var _look_ahead := 0.0  # FIX: adelanto de cámara proporcional a la velocidad


func _ready() -> void:
	keep_aspect = Camera3D.KEEP_WIDTH
	near = 0.5   # FIX V20.4.1: más precisión de profundidad (evita rayas por z-fighting)
	process_physics_priority = 100  # después del jugador y del generador
	GameManager.state_changed.connect(_on_state_changed)
	_blend = 1.0 if GameManager.is_quick_restart_pending() else 0.0
	_update(0.0)


func _physics_process(delta: float) -> void:
	_update(delta)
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
	# FIX: la cámara sigue al mundo pero con "mirada adelante" que crece con la
	# velocidad: a alta velocidad se ve más mundo por delante del dino y la sensación
	# de rapidez aumenta en TODOS los escenarios (no solo la noche).
	var speed_now := 0.0
	if GameManager.state == GameManager.State.PLAYING:
		speed_now = GameManager.scroll_speed(1.0)
	# FIX V20.4.1: sin adelanto de cámara. El adelanto (hasta 9 columnas) dejaba al dino
	# atrasado, pegado al borde izquierdo o fuera de pantalla, en todos los mundos.
	_look_ahead = 0.0
	_smooth_x = GameManager.scroll_x

	# Vista de juego: ancho fijo de VIEW_COLUMNS columnas a `distance`.
	var target_boost := clampf(1.0 + 0.06 * (GameManager.size_multiplier - 1.0), 1.0, 1.36)
	_boost = lerpf(_boost, target_boost, 1.0 - exp(-3.0 * delta)) if delta > 0.0 else target_boost
	var aspect := maxf(get_viewport().get_visible_rect().size.aspect(), 0.1)
	var view_columns := GameConfig.VIEW_COLUMNS
	var ground_ratio := ground_screen_ratio
	if GameManager.touch_band > 0.0:
		# Móvil: el suelo sube por encima de la franja de los controles táctiles y la vista
		# se abre lo justo para conservar el alto jugable (techo de vuelo bajo el HUD).
		ground_ratio = maxf(ground_screen_ratio, GameManager.touch_band)
		var min_height := TOUCH_PLAY_HEIGHT / maxf(1.0 - ground_ratio - TOUCH_HUD_RATIO, 0.3)
		view_columns = maxf(view_columns, min_height * aspect)
	# El dino conserva su sitio en pantalla (fracción del diseño) aunque la vista se abra.
	var dino_column := GameConfig.DINO_SCREEN_COLUMN * view_columns / GameConfig.VIEW_COLUMNS
	# Tope: lo que aparece por la derecha se genera fuera de cámara (SPAWN_AHEAD).
	view_columns = minf(view_columns * _boost, MAX_VIEW_COLUMNS + dino_column - GameConfig.DINO_SCREEN_COLUMN)
	var view_height := view_columns / aspect
	var run_fov := rad_to_deg(2.0 * atan(view_columns / (2.0 * distance)))
	var run_position := Vector3(
		_smooth_x + view_columns * 0.5 - dino_column,
		view_height * (0.5 - ground_ratio),
		distance)
	var menu_position := t + menu_offset + Vector3(sin(_menu_time * 0.4) * 0.3, 0.0, 0.0)
	var menu_look := t + menu_look_offset

	var k := smoothstep(0.0, 1.0, _blend)
	global_position = menu_position.lerp(run_position, k)
	var run_look := run_position + Vector3(0.0, 0.0, -1.0)
	look_at(menu_look.lerp(run_look, k), Vector3.UP)
	# FIX: el FOV se abre unos grados con la velocidad (sensación de aceleración)
	var speed_fov := clampf((speed_now - 8.0) * 0.28, 0.0, 8.0)
	fov = lerpf(menu_fov, run_fov + speed_fov, k)


func _on_state_changed(new_state: int) -> void:
	if new_state == GameManager.State.GAME_OVER:
		_shake = 0.25
