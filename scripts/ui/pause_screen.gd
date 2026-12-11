extends UIScreen
## Menú de pausa: continuar recupera la partida tal cual (el árbol solo estaba
## pausado); reiniciar y menú recargan la escena para no duplicar nodos.

@onready var _resume_button: Button = %ResumeButton
@onready var _restart_button: Button = %RestartButton
@onready var _menu_button: Button = %MenuButton
@onready var _sound_button: Button = %SoundButton


func _ready() -> void:
	super()
	_resume_button.pressed.connect(GameManager.resume)
	_restart_button.pressed.connect(GameManager.restart)
	_menu_button.pressed.connect(GameManager.go_to_menu)
	_sound_button.pressed.connect(GameManager.toggle_audio)
	GameManager.audio_changed.connect(_refresh_sound_button)
	_refresh_sound_button(GameManager.audio_enabled)


func open() -> void:
	super()
	_refresh_sound_button(GameManager.audio_enabled)
	_resume_button.grab_focus()


func _refresh_sound_button(enabled: bool) -> void:
	_sound_button.text = "SONIDO: ACTIVADO" if enabled else "SONIDO: SILENCIADO"
