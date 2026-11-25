extends UIScreen
## Inicio con registro de jugador, selector de misión y ranking local.
@onready var _play_button: Button = %PlayButton
@onready var _quit_button: Button = %QuitButton
@onready var _best_label: Label = %BestLabel
var _name_edit: LineEdit
var _ranking: Label
var _mission_label: Label
var _goals_label: Label
var _prev: Button
var _next: Button

func _ready() -> void:
	super()
	var box := $Margin/Box
	var caption := Label.new()
	caption.text = "NOMBRE DEL JUGADOR"
	caption.theme_type_variation = &"CaptionLabel"
	box.add_child(caption); box.move_child(caption, 3)
	_name_edit = LineEdit.new()
	_name_edit.custom_minimum_size = Vector2(360, 46)
	_name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_edit.max_length = 12
	_name_edit.text = GameManager.player_name
	_name_edit.placeholder_text = "DINO"
	box.add_child(_name_edit); box.move_child(_name_edit, 4)
	_build_mission_selector(box)
	var audio_controls := AudioControls.new()
	audio_controls.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(audio_controls)
	box.move_child(audio_controls, 8)
	_ranking = Label.new()
	_ranking.theme_type_variation = &"HintLabel"
	_ranking.add_theme_font_size_override("font_size", 18)
	_ranking.text = GameManager.ranking_text()
	$RankPanel/RankBox.add_child(_ranking)
	_play_button.pressed.connect(_start)
	_quit_button.pressed.connect(GameManager.quit)
	_name_edit.text_submitted.connect(func(_text: String) -> void: _start())
	GameManager.highscore_changed.connect(_on_highscore_changed)
	GameManager.ranking_changed.connect(func() -> void: _ranking.text = GameManager.ranking_text())
	_on_highscore_changed(GameManager.highscore)
	_refresh_mission()

func open() -> void:
	super(); _play_button.grab_focus(); _refresh_mission()

func _build_mission_selector(box: Control) -> void:
	var caption := Label.new()
	caption.text = "MISIÓN"
	caption.theme_type_variation = &"CaptionLabel"
	box.add_child(caption); box.move_child(caption, 5)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row); box.move_child(row, 6)
	_prev = _arrow("<", -1); row.add_child(_prev)
	_mission_label = Label.new()
	_mission_label.custom_minimum_size = Vector2(300, 0)
	_mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mission_label.add_theme_font_size_override("font_size", 24)
	row.add_child(_mission_label)
	_next = _arrow(">", 1); row.add_child(_next)
	_goals_label = Label.new()
	_goals_label.theme_type_variation = &"HintLabel"
	_goals_label.add_theme_font_size_override("font_size", 17)
	box.add_child(_goals_label); box.move_child(_goals_label, 7)

func _arrow(text: String, step: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(52, 46)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(func() -> void:
		GameManager.set_start_mission(GameManager.start_mission + step)
		_refresh_mission())
	return button

func _refresh_mission() -> void:
	if _mission_label == null: return
	var m := GameManager.start_mission
	_mission_label.text = "%d · %s" % [m, GameConfig.world_name(GameConfig.world_for_mission(m))]
	_prev.disabled = m <= 1
	_next.disabled = m >= GameManager.unlocked_mission
	var data := GameConfig.mission_data(m)
	var goals: PackedStringArray = []
	for entry in data["main"]: goals.append(GameConfig.objective_text(int(entry[0]), int(entry[1])))
	_goals_label.text = "Objetivos: " + "  ·  ".join(goals) + "\nDesbloqueadas: %d / %d" % [GameManager.unlocked_mission, GameConfig.WORLD_COUNT]

func _start() -> void:
	GameManager.set_player_name(_name_edit.text)
	GameManager.start_run()
func _on_highscore_changed(value: int) -> void:
	_best_label.text = "RÉCORD: %d" % value
	_best_label.visible = value > 0
