extends Node
## Estado global, misiones, turbo, desafíos y ranking local persistente.

enum State { MENU, PLAYING, PAUSED, GAME_OVER, MISSION_COMPLETE }
signal state_changed(new_state: State)
signal score_changed(value: int)
signal coins_changed(value: int)
signal highscore_changed(value: int)
signal world_changed(world: int)
signal invincibility_changed(active: bool)
signal boost_changed(active: bool)
signal challenge_changed(active: bool)
signal ranking_changed
signal sfx_requested(event: String)
signal mission_started(mission: int)
signal mission_progress_changed
signal mission_completed(result: Dictionary)

var SAVE_PATH := "user://dino_runner.cfg"
const RESUME_JUMP_GRACE := 0.2  # evita saltos al reanudar con teclado o botón
var state: State = State.MENU
var score := 0
var coins := 0
var highscore := 0
var world := 1
var speed := GameConfig.BASE_SPEED
var is_new_record := false
var invincibility_left := 0.0
var invincibility_total := 0.0
var boost_energy := GameConfig.BOOST_ENERGY_MAX
var is_boosting := false
var challenge_active := false
var challenge_distance_left := GameConfig.CHALLENGE_DISTANCE
var player_name := "DINO"
var ranking: Array = []
var total_coins := 0
var player_z := 0.0
var jump_lock := 0.0
var pause_on_focus_loss := true

# Misión en curso
var mission := 1
var start_mission := 1
var unlocked_mission := 1
var objectives: Array = []  # [{type, target, progress, done}]
var bonus: Dictionary = {}
var mission_time := 0.0
var mission_distance := 0.0
var mission_coins := 0
var mission_dodges := 0
var mission_boost_time := 0.0
var mission_hits := 0
var game_over_reason := ""
var last_result: Dictionary = {}

var _distance := 0.0
var _distance_score := 0.0
var _bonus_score := 0
var _quick_restart := false
var _carry := {}  # puntuación y monedas al reiniciar una misión
var _next_challenge := GameConfig.CHALLENGE_DISTANCE
var _challenge_end := 0.0
var _mission_start_score := 0
var _mission_start_coins := 0

var is_invincible: bool:
	get: return invincibility_left > 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Las pruebas automáticas usan su propio guardado para no tocar el récord real.
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with("-test"): SAVE_PATH = "user://dino_runner_test.cfg"
	_load_save()

func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	jump_lock = maxf(0.0, jump_lock - delta)
	_update_boost(delta)
	speed = move_toward(speed, _target_speed(), GameConfig.SPEED_ACCELERATION * delta)
	_distance += speed * delta
	_distance_score += speed * delta * GameConfig.SCORE_PER_METER
	mission_time += delta
	mission_distance += speed * delta
	if is_boosting: mission_boost_time += delta
	_refresh_score()
	_tick_invincibility(delta)
	_update_challenge()
	_update_objectives()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and pause_on_focus_loss:
		pause()

func enter_menu() -> void:
	_reset_stats()
	_set_state(State.MENU)

func start_run() -> void:
	if state != State.MENU: return
	var first := start_mission
	if not _carry.is_empty():
		first = int(_carry["mission"])
		_bonus_score = int(_carry["score"]); coins = int(_carry["coins"])
		_carry = {}
		_refresh_score(); coins_changed.emit(coins)
	_begin_mission(first)
	_set_state(State.PLAYING)
	sfx_requested.emit("start")
	mission_started.emit(mission)

func pause() -> void:
	if state == State.PLAYING:
		get_tree().paused = true
		_set_state(State.PAUSED)

func resume() -> void:
	if state == State.PAUSED:
		get_tree().paused = false
		jump_lock = RESUME_JUMP_GRACE
		_set_state(State.PLAYING)

func toggle_pause() -> void:
	if state == State.PLAYING: pause()
	elif state == State.PAUSED: resume()

func end_run(reason := "") -> void:
	if state != State.PLAYING: return
	game_over_reason = reason
	_clear_invincibility()
	_set_boost(false)
	challenge_active = false
	challenge_changed.emit(false)
	_finalize_run()
	sfx_requested.emit("failure")
	_set_state(State.GAME_OVER)

## Reinicia la carrera desde la misión actual con la puntuación que tenía al empezarla.
func restart_mission() -> void:
	_carry = {"mission": mission, "score": _mission_start_score, "coins": _mission_start_coins}
	_reload(true)

## Reinicia desde la primera misión elegida en el menú.
func restart() -> void:
	_carry = {}
	_reload(true)

func go_to_menu() -> void:
	if state in [State.PLAYING, State.PAUSED, State.MISSION_COMPLETE]:
		_finalize_run()
	_carry = {}
	_reload(false)

func continue_after_mission() -> void:
	if state != State.MISSION_COMPLETE: return
	var previous_world := world
	_begin_mission(mission + 1)
	get_tree().paused = false
	jump_lock = RESUME_JUMP_GRACE
	_set_state(State.PLAYING)
	if world != previous_world:
		world_changed.emit(world)
		sfx_requested.emit("world")
	mission_started.emit(mission)

func is_quick_restart_pending() -> bool: return _quick_restart
func consume_quick_restart() -> bool:
	var value := _quick_restart
	_quick_restart = false
	return value
func quit() -> void: get_tree().quit()

func set_player_name(value: String) -> void:
	player_name = value.strip_edges().to_upper().left(12)
	if player_name.is_empty(): player_name = "DINO"
	_save_save()

func set_start_mission(value: int) -> void:
	start_mission = clampi(value, 1, unlocked_mission)
	if state == State.MENU:
		_begin_mission(start_mission)  # vista previa de colores y objetivos en el menú
		world_changed.emit(world)

func add_score(amount: int) -> void:
	_bonus_score += amount
	_refresh_score()

func collect_coin(coin_type: GameConfig.CoinType) -> void:
	var data := GameConfig.coin_data(coin_type)
	coins += int(data["value"])
	mission_coins += int(data["value"])
	boost_energy = minf(GameConfig.BOOST_ENERGY_MAX, boost_energy + 12.0)
	coins_changed.emit(coins)
	add_score(int(data["points"]))
	sfx_requested.emit("coin_gold" if coin_type == GameConfig.CoinType.GOLD else ("coin_purple" if coin_type == GameConfig.CoinType.PURPLE else "coin"))
	var seconds := float(data["invincibility"])
	if seconds > 0.0: activate_invincibility(seconds)

func register_dodge() -> void:
	if state == State.PLAYING: mission_dodges += 1

func register_hit() -> void:
	if state == State.PLAYING: mission_hits += 1

func activate_invincibility(seconds: float) -> void:
	var was_active := is_invincible
	invincibility_left = maxf(invincibility_left, seconds)
	invincibility_total = invincibility_left
	if not was_active: invincibility_changed.emit(true)

func complete_boost_gate() -> void:
	if not challenge_active: return
	challenge_active = false
	_next_challenge = _distance + GameConfig.CHALLENGE_DISTANCE
	add_score(300)
	boost_energy = GameConfig.BOOST_ENERGY_MAX
	challenge_changed.emit(false)
	sfx_requested.emit("success")

## Tiempo restante de un contrarreloj, o -1 si la misión no tiene límite.
func mission_time_left() -> float:
	for o in objectives:
		if o.type == GameConfig.Objective.TIME: return maxf(0.0, o.target - mission_time)
	return -1.0

func bonus_achieved() -> bool:
	match int(bonus.get("type", -1)):
		GameConfig.Objective.CLEAN: return mission_hits == 0
		GameConfig.Objective.TIME: return mission_time <= float(bonus.target)
		GameConfig.Objective.COINS: return mission_coins >= int(bonus.target)
	return false

func _begin_mission(number: int) -> void:
	mission = number
	world = GameConfig.world_for_mission(number)
	var data := GameConfig.mission_data(number)
	objectives.clear()
	for entry in data["main"]:
		objectives.append({"type": entry[0], "target": entry[1], "progress": 0.0, "done": false})
	bonus = {"type": data["bonus"][0], "target": data["bonus"][1]}
	mission_time = 0.0; mission_distance = 0.0; mission_coins = 0
	mission_dodges = 0; mission_boost_time = 0.0; mission_hits = 0
	_mission_start_score = score; _mission_start_coins = coins
	mission_progress_changed.emit()

func _update_objectives() -> void:
	var all_done := true
	for o in objectives:
		match int(o.type):
			GameConfig.Objective.DISTANCE: o.progress = mission_distance
			GameConfig.Objective.COINS: o.progress = mission_coins
			GameConfig.Objective.DODGE: o.progress = mission_dodges
			GameConfig.Objective.BOOST: o.progress = mission_boost_time
			GameConfig.Objective.TIME: o.progress = mission_time
		if o.type != GameConfig.Objective.TIME:
			o.done = o.progress >= o.target
			all_done = all_done and o.done
	mission_progress_changed.emit()
	if all_done:
		_complete_mission()
	elif mission_time_left() == 0.0:
		end_run("¡Se acabó el tiempo!")

func _complete_mission() -> void:
	for o in objectives: o.done = true
	var reward := GameConfig.mission_reward(mission)
	var got_bonus := bonus_achieved()
	var reward_coins: int = reward["coins"] * (2 if got_bonus else 1)
	var reward_score: int = reward["score"] * (2 if got_bonus else 1)
	coins += reward_coins
	coins_changed.emit(coins)
	add_score(reward_score)
	var new_unlock := mission < GameConfig.WORLD_COUNT and mission + 1 > unlocked_mission
	unlocked_mission = maxi(unlocked_mission, mini(mission + 1, GameConfig.WORLD_COUNT))
	last_result = {
		"mission": mission, "world": world, "time": mission_time, "bonus": got_bonus, "new_unlock": new_unlock,
		"coins": reward_coins, "score": reward_score, "final": mission == GameConfig.WORLD_COUNT,
	}
	_set_boost(false)
	highscore = maxi(highscore, score)
	highscore_changed.emit(highscore)
	_save_save()
	get_tree().paused = true
	_set_state(State.MISSION_COMPLETE)
	sfx_requested.emit("mission")
	mission_completed.emit(last_result)

func _update_boost(delta: float) -> void:
	var wants := Input.is_action_pressed("sprint")
	var allowed := wants and (boost_energy > 0.0 or is_boosting) and (is_boosting or boost_energy >= GameConfig.BOOST_MIN_TO_START)
	_set_boost(allowed)
	if is_boosting: boost_energy = maxf(0.0, boost_energy - GameConfig.BOOST_DRAIN * delta)
	else: boost_energy = minf(GameConfig.BOOST_ENERGY_MAX, boost_energy + GameConfig.BOOST_RECHARGE * delta)
	if boost_energy <= 0.0: _set_boost(false)

func _set_boost(active: bool) -> void:
	if is_boosting == active: return
	is_boosting = active
	boost_changed.emit(active)
	if active: sfx_requested.emit("boost")

func _target_speed() -> float:
	var loop_bonus := 1.5 * floori(float(mission - 1) / GameConfig.WORLD_COUNT)
	var base := minf(GameConfig.BASE_SPEED + GameConfig.SPEED_PER_WORLD * (world - 1) + loop_bonus, GameConfig.MAX_SPEED)
	return base * GameConfig.BOOST_MULTIPLIER if is_boosting else base

func _update_challenge() -> void:
	challenge_distance_left = maxf(0.0, _next_challenge - _distance)
	if not challenge_active and _distance >= _next_challenge - GameConfig.CHALLENGE_WARNING:
		challenge_active = true
		_challenge_end = _next_challenge + 35.0
		challenge_changed.emit(true)
	if challenge_active and _distance > _challenge_end:
		challenge_active = false
		_next_challenge = _distance + GameConfig.CHALLENGE_DISTANCE
		challenge_changed.emit(false)

func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)

func _reload(quick: bool) -> void:
	_quick_restart = quick
	# El mundo correcto ya está listo cuando la escena nueva se construye.
	world = GameConfig.world_for_mission(int(_carry.get("mission", start_mission)))
	get_tree().paused = false
	get_tree().reload_current_scene()

func _finalize_run() -> void:
	is_new_record = score > highscore
	highscore = maxi(highscore, score)
	_record_result()
	total_coins += coins
	_save_save()
	highscore_changed.emit(highscore)

func _reset_stats() -> void:
	score = 0; coins = 0; speed = GameConfig.BASE_SPEED
	is_new_record = false; _distance = 0.0; _distance_score = 0.0; _bonus_score = 0
	boost_energy = GameConfig.BOOST_ENERGY_MAX; _next_challenge = GameConfig.CHALLENGE_DISTANCE
	challenge_distance_left = GameConfig.CHALLENGE_DISTANCE; challenge_active = false
	game_over_reason = ""; jump_lock = 0.0; player_z = 0.0
	var first := int(_carry.get("mission", start_mission))
	_begin_mission(first)
	_set_boost(false); _clear_invincibility()
	score_changed.emit(score); coins_changed.emit(coins); highscore_changed.emit(highscore); world_changed.emit(world)

func _refresh_score() -> void:
	var new_score := int(_distance_score) + _bonus_score
	if new_score == score: return
	score = new_score
	score_changed.emit(score)

func _tick_invincibility(delta: float) -> void:
	if invincibility_left <= 0.0: return
	invincibility_left = maxf(invincibility_left - delta, 0.0)
	if invincibility_left == 0.0: invincibility_changed.emit(false)
func _clear_invincibility() -> void:
	var was_active := is_invincible
	invincibility_left = 0.0; invincibility_total = 0.0
	if was_active: invincibility_changed.emit(false)

func _record_result() -> void:
	ranking.append({"name": player_name, "score": score, "coins": coins, "world": world})
	ranking.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
	ranking = ranking.slice(0, 5)
	ranking_changed.emit()

func ranking_text() -> String:
	var lines: PackedStringArray = []
	for i in ranking.size():
		var r: Dictionary = ranking[i]
		lines.append("%d. %s  %d pts" % [i + 1, str(r.name), int(r.score)])
	return "\n".join(lines) if not lines.is_empty() else "¡Sé el primer campeón!"

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		highscore = int(cfg.get_value("stats", "highscore", 0))
		total_coins = int(cfg.get_value("stats", "total_coins", 0))
		unlocked_mission = clampi(int(cfg.get_value("stats", "unlocked_mission", 1)), 1, GameConfig.WORLD_COUNT)
		player_name = str(cfg.get_value("player", "name", "DINO"))
		ranking = cfg.get_value("stats", "ranking", [])

func _save_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "highscore", highscore)
	cfg.set_value("stats", "total_coins", total_coins)
	cfg.set_value("stats", "unlocked_mission", unlocked_mission)
	cfg.set_value("stats", "ranking", ranking)
	cfg.set_value("player", "name", player_name)
	cfg.save(SAVE_PATH)
