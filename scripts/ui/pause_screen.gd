extends UIScreen
## Menú de pausa: continuar, reiniciar la misión o volver al menú principal.

@onready var _resume_button: Button = %ResumeButton
@onready var _restart_button: Button = %RestartButton
@onready var _quit_button: Button = %QuitButton
@onready var _mission_label: Label = %MissionLabel


func _ready() -> void:
	super()
	_resume_button.pressed.connect(GameManager.resume)
	_restart_button.pressed.connect(GameManager.restart_mission)
	_quit_button.pressed.connect(GameManager.go_to_menu)
	var audio_controls := AudioControls.new()
	audio_controls.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	$Center/Panel/Box.add_child(audio_controls)
	$Center/Panel/Box.move_child(audio_controls, 2)


func open() -> void:
	super()
	_mission_label.text = "MISIÓN %d · %s" % [GameManager.mission, GameConfig.world_name(GameManager.world)]
	_resume_button.grab_focus()
