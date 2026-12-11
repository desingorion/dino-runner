extends Node
## GameManager (autoload) - Estado global y REGLAS de la partida.
##
## Fuente única de verdad de puntos, monedas, billetes, tamaño, vuelo, inmunidad,
## protección, mundo y tiempo. Todos los temporizadores viven aquí y solo corren en
## PLAYING (pausa, cuenta atrás y fin de partida los congelan), igual que
## tiempoPartida en el VBA. El resto de nodos leen este estado y reaccionan a señales.

enum State { MENU, COUNTDOWN, PLAYING, PAUSED, GAME_OVER }
enum HitResult { IGNORED, SHRUNK, DEAD }

signal state_changed(new_state: State)
signal countdown_tick(number: int)
signal score_changed(value: int)
signal coins_changed(value: int)
signal highscore_changed(value: int)
signal scores_changed
signal nickname_changed(nickname: String)
signal audio_changed(enabled: bool)
signal world_changed(world: int)
signal invincibility_changed(active: bool)
signal flight_changed(active: bool)
signal fierce_changed(active: bool)
signal pickup_collected(type: GameConfig.PickupType)
signal notice(text: String)

const SAVE_PATH := "user://dino_runner.cfg"
const MAX_SCORES := 10
const MAX_NICKNAME := 12
const DEFAULT_NICKNAME := "JUGADOR"

var state: State = State.MENU
var score := 0
var coins := 0
var green_bills := 0
var purple_bills := 0
var cups := 0
var highscore := 0
var nickname := DEFAULT_NICKNAME
var audio_enabled := true
## Tabla de mejores puntajes guardada en disco: [{name, score, coins, world}] de mayor a menor.
var scores: Array = []
var last_rank := -1   # puesto (1 = mejor) de la última partida en la tabla, -1 si no entró
var selected_world := 1
var world := 1
var play_time := 0.0
var distance := 0.0
var scroll_x := 0.0
var is_new_record := false

# Tamaño: size_multiplier es el valor visible (sube suave hacia size_target).
var size_multiplier := 1.0
var size_target := 1.0

var flight_left := 0.0
var flight_total := GameConfig.FLIGHT_SECONDS
var takeoff_left := 0.0
var invincibility_left := 0.0
var invincibility_total := GameConfig.IMMUNITY_SECONDS
var protection_left := 0.0
var rescue_active := false

## La fija el jugador: devuelve true si terminar el vuelo ahora dejaría al dino sobre un agujero.
var flight_hold_check := Callable()

var is_flying: bool:
	get:
		return _flying
var is_invincible: bool:
	get:
		return invincibility_left > 0.0
var is_protected: bool:
	get:
		return invincibility_left > 0.0 or protection_left > 0.0
var is_feroz: bool:
	get:
		# FIX V20.4.1: el rojo es un ESTADO (billete verde 7x), no un umbral de tamaño.
		# Antes bastaban 2 monedas (7x -> 6.47x) para volver a verde, también en vuelo.
		return _giant

var _flying := false
var _giant := false   # estado gigante rojo: desde el billete verde hasta el golpe o volver a 3x
var _flight_extension := 0.0
var _bonus_score := 0
var _quick_restart := false
var _resume_state: State = State.PLAYING   # PLAYING o COUNTDOWN: a dónde vuelve CONTINUAR
var _run_id := 0   # invalida la cuenta atrás de una partida anterior al reiniciar
var credits_shown := false   # los créditos de inicio solo salen una vez por sesión
## La fija la UI: Atrás en el menú primero cierra la capa abierta (créditos); devuelve true si la cerró.
var menu_back_handler := Callable()

## Índice de nodos únicos de la partida: los registran ellos mismos al entrar en escena
## y se borran al salir, así nadie recorre el árbol cada frame para encontrarlos.
var player: Player
var world_generator: Node

## Fracción inferior de la pantalla reservada a los controles táctiles (0 sin pantalla
## táctil). La cámara coloca el suelo por encima de esta franja.
var touch_band := 0.0

## Acciones de juego que se sueltan al pausar para que nada siga "pulsado" tras el panel.
const GAMEPLAY_ACTIONS: Array[StringName] = [&"jump", &"move_left", &"move_right", &"move_up", &"move_down", &"fire"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	_load_save()


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	play_time += delta
	_update_size(delta)
	_tick_timers(delta)
	_update_world()


func _notification(what: int) -> void:
	match what:
		# Cambio de app, llamada, bloqueo o minimizar: la partida queda en pausa y el
		# jugador decide cuándo continuar al volver.
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()


## Botón Atrás de Android (quit_on_go_back está desactivado en el proyecto).
func go_back() -> void:
	match state:
		State.PLAYING, State.COUNTDOWN:
			pause()
		State.PAUSED:
			resume()
		State.GAME_OVER:
			go_to_menu()
		_:
			if not (menu_back_handler.is_valid() and menu_back_handler.call()):
				quit()


# --- Flujo de la partida -----------------------------------------------------

func enter_menu() -> void:
	_reset_stats()
	_set_state(State.MENU)


func start_run() -> void:
	if state != State.MENU:
		return
	play_time = float(selected_world - 1) * GameConfig.SECONDS_PER_WORLD
	_update_world()
	_run_id += 1
	var run := _run_id
	_set_state(State.COUNTDOWN)
	for n in range(GameConfig.COUNTDOWN_SECONDS, 0, -1):
		countdown_tick.emit(n)
		# process_always = false: la cuenta atrás se congela en pausa.
		await get_tree().create_timer(1.0, false).timeout
		while state == State.PAUSED and run == _run_id:
			await state_changed
		if state != State.COUNTDOWN or run != _run_id:
			return
	countdown_tick.emit(0)
	_set_state(State.PLAYING)


func pause() -> void:
	if state != State.PLAYING and state != State.COUNTDOWN:
		return
	_resume_state = state
	for action in GAMEPLAY_ACTIONS:
		Input.action_release(action)
	get_tree().paused = true
	_set_state(State.PAUSED)


func resume() -> void:
	if state != State.PAUSED:
		return
	get_tree().paused = false
	_set_state(_resume_state)


func toggle_pause() -> void:
	if state == State.PLAYING or state == State.COUNTDOWN:
		pause()
	elif state == State.PAUSED:
		resume()


func end_run() -> void:
	if state != State.PLAYING:
		return
	_clear_effects()
	is_new_record = score > highscore
	_record_score()
	_set_state(State.GAME_OVER)


func restart() -> void:
	_quick_restart = true
	_reload()


## Vuelve al menú principal recargando la escena: no quedan nodos ni temporizadores de la partida.
func go_to_menu() -> void:
	_quick_restart = false
	_reload()


func _reload() -> void:
	_run_id += 1
	get_tree().paused = false
	get_tree().reload_current_scene()


func is_quick_restart_pending() -> bool:
	return _quick_restart


func consume_quick_restart() -> bool:
	var value := _quick_restart
	_quick_restart = false
	return value


func quit() -> void:
	get_tree().quit()


# --- Velocidad, puntos y mundo ---------------------------------------------------

func scroll_speed(factor: float) -> float:
	# Aerial combat needs readable approach time even when entering world 20 directly.
	if GameConfig.is_flight_world(world):
		return (24.0 if world == 20 else 18.0) * factor
	return GameConfig.scroll_speed(distance, coins, play_time, factor)


func advance_world(columns: float) -> void:
	if state != State.PLAYING or columns <= 0.0:
		return
	distance += columns
	scroll_x += columns
	_refresh_score()


func add_score(amount: int) -> void:
	_bonus_score += amount
	_refresh_score()


## Segundos que faltan para el siguiente mundo (0 en el último).
func world_time_left() -> float:
	if world >= GameConfig.WORLD_COUNT:
		return 0.0
	return GameConfig.SECONDS_PER_WORLD - fmod(play_time, GameConfig.SECONDS_PER_WORLD)


func night_amount() -> float:
	return GameConfig.night_amount(play_time)


# --- Premios y poderes -----------------------------------------------------------

## Recoger un premio: suma su valor x 10 puntos (valorRecogido del VBA) y aplica su efecto.
func collect_pickup(type: GameConfig.PickupType) -> void:
	add_score(int(GameConfig.pickup_data(type)["value"]) * 10)
	match type:
		GameConfig.PickupType.GREEN_BILL:
			green_bills += 1
			_activate_green_bill()
		GameConfig.PickupType.PURPLE_BILL:
			purple_bills += 1
			_activate_flight()
		GameConfig.PickupType.CUP:
			cups += 1
			_activate_immunity()
		_:
			coins += 1
			coins_changed.emit(coins)
			_grow_from_coin()
	pickup_collected.emit(type)


## Un obstáculo tocó al dinosaurio. Reglas del VBA (HayChoque):
## con inmunidad o protección no pasa nada; el vuelo se corta; con tamaño <= 1.1x es
## mortal; con más tamaño vuelve a 1x con 1.5 s de protección.
func register_hit() -> HitResult:
	if state != State.PLAYING or is_protected:
		return HitResult.IGNORED
	var was_flying := _flying
	if was_flying:
		_end_flight(true)
	if size_multiplier <= GameConfig.SMALL_THRESHOLD:
		return HitResult.DEAD
	reset_size()
	protection_left = maxf(protection_left, GameConfig.HIT_PROTECTION)
	notice.emit("GOLPE: VUELVES A 1x" if GameConfig.is_flight_world(world) else ("GOLPE AÉREO: SIN VUELO, VUELVES A 1x" if was_flying else "GOLPE: VUELVES A 1x"))
	return HitResult.SHRUNK


func reset_size() -> void:
	size_multiplier = GameConfig.SIZE_MIN
	size_target = GameConfig.SIZE_MIN
	_giant = false
	fierce_changed.emit(false)


## Caída al agujero con escalera topo (decisión V19): conserva la vida pero cuesta el tamaño.
func apply_rescue_penalty() -> void:
	if GameConfig.RESCUE_RESETS_SIZE:
		reset_size()
	notice.emit("CAÍDA: SUBE POR LA ESCALERA")


func start_protection(seconds: float) -> void:
	protection_left = maxf(protection_left, seconds)


# --- Internos ------------------------------------------------------------------

func _grow_from_coin() -> void:
	if size_target < GameConfig.SIZE_BALANCE:
		size_target = minf(size_target * (1.0 + GameConfig.GROWTH_PER_COIN), GameConfig.SIZE_BALANCE)
		notice.emit("MONEDA: CRECE 4%")
	elif size_target > GameConfig.SIZE_BALANCE:
		size_target = maxf(size_target / (1.0 + GameConfig.GROWTH_PER_COIN), GameConfig.SIZE_BALANCE)
		if _giant and size_target <= GameConfig.SIZE_BALANCE:
			_giant = false
			fierce_changed.emit(false)
		notice.emit("MONEDA: ENCOGE 4%")
	else:
		notice.emit("MONEDA: TAMAÑO EQUILIBRADO")


func _activate_green_bill() -> void:
	size_target = GameConfig.GIANT_MULTIPLIER
	_giant = true
	protection_left = maxf(protection_left, GameConfig.PICKUP_PROTECTION)
	# Evento explícito: la apariencia no depende del orden de _process entre nodos.
	fierce_changed.emit(true)
	notice.emit("VERDE: GIGANTE ROJO 7x")


func _activate_flight() -> void:
	var was := _flying
	flight_left = maxf(flight_left, GameConfig.FLIGHT_SECONDS)
	flight_total = GameConfig.FLIGHT_SECONDS
	takeoff_left = GameConfig.FLIGHT_TAKEOFF
	_flight_extension = 0.0
	_flying = true
	protection_left = maxf(protection_left, GameConfig.PICKUP_PROTECTION)
	notice.emit("MORADO: VUELO LIBRE %d s" % int(GameConfig.FLIGHT_SECONDS))
	if not was:
		flight_changed.emit(true)


func _activate_immunity() -> void:
	var was := is_invincible
	invincibility_left = maxf(invincibility_left, GameConfig.IMMUNITY_SECONDS)
	invincibility_total = GameConfig.IMMUNITY_SECONDS
	add_score(GameConfig.CUP_EXTRA_POINTS)
	notice.emit("DORADO: INMUNIDAD %d s" % int(GameConfig.IMMUNITY_SECONDS))
	if not was:
		invincibility_changed.emit(true)


func _end_flight(forced: bool) -> void:
	if GameConfig.is_flight_world(world) and state == State.PLAYING:
		return
	if not _flying:
		return
	_flying = false
	flight_left = 0.0
	takeoff_left = 0.0
	if not forced:
		protection_left = maxf(protection_left, GameConfig.FLIGHT_END_PROTECTION)
	flight_changed.emit(false)


func _update_size(delta: float) -> void:
	var step := delta * (GameConfig.GIANT_MULTIPLIER - 1.0) / GameConfig.SIZE_CHANGE_SECONDS
	size_multiplier = move_toward(size_multiplier, size_target, step)


func _tick_timers(delta: float) -> void:
	protection_left = maxf(protection_left - delta, 0.0)
	takeoff_left = maxf(takeoff_left - delta, 0.0)
	if invincibility_left > 0.0:
		invincibility_left = maxf(invincibility_left - delta, 0.0)
		if invincibility_left == 0.0:
			invincibility_changed.emit(false)
	if _flying and not GameConfig.is_flight_world(world):
		flight_left = maxf(flight_left - delta, 0.0)
		if flight_left == 0.0:
			# El vuelo no termina sobre un agujero: se alarga hasta FLIGHT_END_MAX_EXTENSION.
			if _flight_extension < GameConfig.FLIGHT_END_MAX_EXTENSION \
					and flight_hold_check.is_valid() and flight_hold_check.call():
				_flight_extension += delta
			else:
				_end_flight(false)


## Corta el vuelo sin contar como golpe (p. ej., al zambullirse volando sobre un
## agujero): el dino cae y sigue el camino normal, donde la escalera topo puede salvarlo.
func interrupt_flight() -> void:
	_end_flight(false)


func _set_state(new_state: State) -> void:
	state = new_state
	if state == State.PLAYING:
		_sync_world_flight()
	state_changed.emit(state)


func _clear_effects() -> void:
	var was_inv := is_invincible
	var was_fly := _flying
	invincibility_left = 0.0
	flight_left = 0.0
	takeoff_left = 0.0
	protection_left = 0.0
	_flying = false
	_flight_extension = 0.0
	rescue_active = false
	if was_inv:
		invincibility_changed.emit(false)
	if was_fly:
		flight_changed.emit(false)


func _reset_stats() -> void:
	score = 0
	coins = 0
	green_bills = 0
	purple_bills = 0
	cups = 0
	world = 1
	play_time = 0.0
	distance = 0.0
	scroll_x = 0.0
	is_new_record = false
	last_rank = -1
	_bonus_score = 0
	size_multiplier = GameConfig.SIZE_MIN
	size_target = GameConfig.SIZE_MIN
	_giant = false
	_clear_effects()
	score_changed.emit(score)
	coins_changed.emit(coins)
	highscore_changed.emit(highscore)
	world_changed.emit(world)


func _refresh_score() -> void:
	var new_score := int(distance) + _bonus_score
	if new_score != score:
		score = new_score
		score_changed.emit(score)


## Un mundo nuevo cada 60 s de juego activo. Tras el 17 se queda en el último.
func _update_world() -> void:
	var new_world := GameConfig.world_for_time(play_time)
	if new_world != world:
		var previous := world
		world = new_world
		if GameConfig.is_flight_world(previous) and not GameConfig.is_flight_world(world):
			_end_flight(false)
		_sync_world_flight()
		world_changed.emit(world)


func _sync_world_flight() -> void:
	if state != State.PLAYING or not GameConfig.is_flight_world(world):
		return
	flight_left = GameConfig.SECONDS_PER_WORLD
	flight_total = GameConfig.SECONDS_PER_WORLD
	if not _flying:
		_flying = true
		takeoff_left = GameConfig.FLIGHT_TAKEOFF
		protection_left = maxf(protection_left, 2.0)
		flight_changed.emit(true)


## Nombre de jugador: solo letras, números, espacio, _ y -; máximo 12 caracteres.
static func sanitize_nickname(text: String) -> String:
	var out := ""
	for ch in text.strip_edges().to_upper():
		if ch == " " or ch == "_" or ch == "-" or ch.unicode_at(0) >= 48 and ch.unicode_at(0) <= 57 \
				or ch.unicode_at(0) >= 65 and ch.unicode_at(0) <= 90 or "ÁÉÍÓÚÜÑ".contains(ch):
			out += ch
	while out.contains("  "):
		out = out.replace("  ", " ")
	out = out.strip_edges().left(MAX_NICKNAME).strip_edges()
	return out if out != "" else DEFAULT_NICKNAME


func set_nickname(text: String) -> void:
	var clean := sanitize_nickname(text)
	if clean == nickname:
		return
	nickname = clean
	_save()
	nickname_changed.emit(nickname)


func set_audio_enabled(enabled: bool) -> void:
	if audio_enabled == enabled:
		return
	audio_enabled = enabled
	_save()
	audio_changed.emit(audio_enabled)


func toggle_audio() -> void:
	set_audio_enabled(not audio_enabled)


func best_name() -> String:
	return String(scores[0]["name"]) if not scores.is_empty() else "---"


## Guarda la partida en la tabla (solo si hizo puntos) y persiste en disco.
func _record_score() -> void:
	last_rank = -1
	if score <= 0:
		return
	var entry := {"name": nickname, "score": score, "coins": coins, "world": world}
	var index := scores.size()
	for i in scores.size():
		if score > int(scores[i]["score"]):  # a igualdad, el puntaje más antiguo conserva el puesto
			index = i
			break
	scores.insert(index, entry)
	if scores.size() > MAX_SCORES:
		scores.resize(MAX_SCORES)
	if index < MAX_SCORES:
		last_rank = index + 1
	highscore = int(scores[0]["score"])
	_save()
	highscore_changed.emit(highscore)
	scores_changed.emit()


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		# V20.6: cada versión tiene su propia carpeta de datos (sale del nombre del
		# proyecto); si es la primera vez, se traen nombre y récords de la versión anterior.
		var previous := _previous_version_save()
		if previous == "" or cfg.load(previous) != OK:
			return
	nickname = sanitize_nickname(str(cfg.get_value("player", "nickname", DEFAULT_NICKNAME)))
	audio_enabled = bool(cfg.get_value("settings", "audio_enabled", true))
	var stored: Variant = cfg.get_value("scores", "list", [])
	scores = []
	if stored is Array:
		for item in stored:
			if item is Dictionary and item.has("score"):
				scores.append({
					"name": sanitize_nickname(str(item.get("name", "---"))),
					"score": int(item["score"]),
					"coins": int(item.get("coins", 0)),
					"world": int(item.get("world", 1)),
				})
	# Migración: el récord guardado por versiones anteriores era un solo número.
	var legacy := int(cfg.get_value("stats", "highscore", 0))
	if scores.is_empty() and legacy > 0:
		scores.append({"name": "---", "score": legacy, "coins": 0, "world": 1})
	scores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	if scores.size() > MAX_SCORES:
		scores.resize(MAX_SCORES)
	highscore = int(scores[0]["score"]) if not scores.is_empty() else 0


## Busca el guardado de otra versión de Dino Runner 3D V20.x (carpeta hermana en app_userdata)
## y devuelve la ruta del más reciente, o "" si no hay ninguno.
func _previous_version_save() -> String:
	var here := OS.get_user_data_dir()
	var parent := here.get_base_dir()
	var dir := DirAccess.open(parent)
	if dir == null:
		return ""
	var best := ""
	var best_time := 0
	for folder in dir.get_directories():
		var path := parent.path_join(folder).path_join(SAVE_PATH.get_file())
		# Solo versiones "Dino Runner 3D V20.x": "Dino Runner 3D" a secas y "... Edición Studio" son
		# la línea Kids, otro juego con otro formato de guardado.
		if not folder.begins_with("Dino Runner 3D V") or parent.path_join(folder) == here:
			continue
		if FileAccess.file_exists(path):
			var modified := FileAccess.get_modified_time(path)
			if modified > best_time:
				best_time = modified
				best = path
	return best


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "nickname", nickname)
	cfg.set_value("settings", "audio_enabled", audio_enabled)
	cfg.set_value("scores", "list", scores)
	cfg.set_value("stats", "highscore", highscore)
	cfg.save(SAVE_PATH)
