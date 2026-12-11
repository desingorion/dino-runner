extends UIScreen
## Menú de pausa.

@onready var _resume_button: Button = %ResumeButton
@onready var _restart_button: Button = %RestartButton
@onready var _sound_button: Button = %SoundButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	super()
	_resume_button.pressed.connect(GameManager.resume)
	_restart_button.pressed.connect(GameManager.restart)
	_sound_button.pressed.connect(GameManager.toggle_audio)
	_quit_button.pressed.connect(GameManager.quit)
	GameManager.audio_changed.connect(_refresh_sound_button)
	_refresh_sound_button(GameManager.audio_enabled)


func open() -> void:
	super()
	_refresh_sound_button(GameManager.audio_enabled)
	_resume_button.grab_focus()


func _refresh_sound_button(enabled: bool) -> void:
	_sound_button.text = "SONIDO: ACTIVADO" if enabled else "SONIDO: SILENCIADO"
