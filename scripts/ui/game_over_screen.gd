extends UIScreen
const BUTTON_DELAY := 0.6
@onready var _record_label: Label = %RecordLabel
@onready var _score_label: Label = %ScoreLabel
@onready var _stats_label: Label = %StatsLabel
@onready var _best_label: Label = %BestLabel
@onready var _restart_button: Button = %RestartButton
@onready var _quit_button: Button = %QuitButton
var _ranking: Label
var _reason: Label

func _ready() -> void:
	super()
	_restart_button.pressed.connect(GameManager.restart_mission); _quit_button.pressed.connect(GameManager.go_to_menu)
	_reason = Label.new(); _reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason.add_theme_font_size_override("font_size", 24)
	$Center/Panel/Box.add_child(_reason); $Center/Panel/Box.move_child(_reason, 1)
	_ranking = Label.new(); _ranking.theme_type_variation = &"HintLabel"; _ranking.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$Center/Panel/Box.add_child(_ranking); $Center/Panel/Box.move_child(_ranking, 7)

func open() -> void:
	_record_label.visible = GameManager.is_new_record
	var reason := GameManager.game_over_reason
	_reason.text = (reason + "\n" if not reason.is_empty() else "") + str(DinoStory.for_mission(GameManager.mission).fracaso)
	_reason.custom_minimum_size.x = 620
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.text = "%s  ·  Monedas: %d  ·  Misión %d · %s" % [GameManager.player_name, GameManager.coins, GameManager.mission, GameConfig.world_name(GameManager.world)]
	_best_label.text = "Récord: %d" % GameManager.highscore
	_ranking.text = "RANKING LOCAL\n" + GameManager.ranking_text()
	_restart_button.disabled = true; _quit_button.disabled = true
	super(); _count_up(GameManager.score)
	await get_tree().create_timer(BUTTON_DELAY).timeout
	_restart_button.disabled = false; _quit_button.disabled = false; _restart_button.grab_focus()
func _count_up(target: int) -> void:
	_score_label.text = "0"
	create_tween().tween_method(func(value: float) -> void: _score_label.text = str(int(value)), 0.0, float(target), 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
