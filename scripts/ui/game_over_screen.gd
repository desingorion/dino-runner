extends UIScreen
## Panel de fin de partida. Los botones se activan con un pequeño retraso para
## que nadie reinicie sin querer pulsando espacio justo al morir.

const BUTTON_DELAY := 0.6

@onready var _record_label: Label = %RecordLabel
@onready var _score_label: Label = %ScoreLabel
@onready var _stats_label: Label = %StatsLabel
@onready var _best_label: Label = %BestLabel
@onready var _nick_label: Label = %NickLabel
@onready var _rank_label: Label = %RankLabel
@onready var _ranking_label: Label = %RankingLabel
@onready var _restart_button: Button = %RestartButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	super()
	_restart_button.pressed.connect(GameManager.restart)
	_quit_button.pressed.connect(GameManager.go_to_menu)


func open() -> void:
	_record_label.visible = GameManager.is_new_record
	_stats_label.text = "Fichas: %d     Mundo: %d / %d" % [
		GameManager.coins, GameManager.world, GameConfig.WORLD_COUNT]
	_best_label.text = "Récord personal: %d   ·   Mejor: %s" % [_personal_best(), GameManager.best_name()]
	_nick_label.text = GameManager.nickname
	if GameManager.last_rank > 0:
		_rank_label.text = "PUESTO #%d DE %d  (guardado)" % [GameManager.last_rank, GameManager.MAX_SCORES]
	else:
		_rank_label.text = "No entra en el top %d" % GameManager.MAX_SCORES if GameManager.score > 0 else ""
	_ranking_label.text = _ranking_text()
	_restart_button.disabled = true
	_quit_button.disabled = true
	super()
	_count_up(GameManager.score)
	await get_tree().create_timer(BUTTON_DELAY).timeout
	_restart_button.disabled = false
	_quit_button.disabled = false
	_restart_button.grab_focus()


## Mejor puntaje guardado con el nombre actual (incluye la partida recién terminada).
func _personal_best() -> int:
	var best := 0
	for entry in GameManager.scores:
		if String(entry["name"]) == GameManager.nickname:
			best = maxi(best, int(entry["score"]))
	return maxi(best, GameManager.score)


func _count_up(target: int) -> void:
	_score_label.text = "0"
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void: _score_label.text = str(int(value)),
			0.0, float(target), 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _ranking_text() -> String:
	if GameManager.scores.is_empty():
		return "AÚN NO HAY RÉCORDS"
	var lines := PackedStringArray()
	for i in mini(3, GameManager.scores.size()):
		lines.append(_format_record(i))
	return "\n".join(lines).strip_edges()


func _format_record(index: int) -> String:
	var entry: Dictionary = GameManager.scores[index]
	var mine := "   ← TÚ" if GameManager.last_rank == index + 1 else ""
	return "%d.  %s   %d%s" % [index + 1, String(entry["name"]).left(12), int(entry["score"]), mine]
