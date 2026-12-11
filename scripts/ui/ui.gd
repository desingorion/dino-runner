extends CanvasLayer
## Raíz de la interfaz: decide qué pantalla se muestra según el estado del juego.

const GAME_OVER_DELAY := 0.9  # deja ver la caída del dino antes de mostrar el panel

@onready var _hud: UIScreen = $Hud
@onready var _start: UIScreen = $StartScreen
@onready var _pause: UIScreen = $PauseScreen
@onready var _game_over: UIScreen = $GameOverScreen


func _ready() -> void:
	GameManager.state_changed.connect(_on_state_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		GameManager.toggle_pause()
		get_viewport().set_input_as_handled()


func _on_state_changed(new_state: int) -> void:
	if new_state == GameManager.State.MENU:
		_hud.close()
		_pause.close()
		_game_over.close()
		_start.open()
	elif new_state == GameManager.State.COUNTDOWN or new_state == GameManager.State.PLAYING:
		_start.close()
		_pause.close()
		_game_over.close()
		_hud.open()
	elif new_state == GameManager.State.PAUSED:
		_pause.open()
	elif new_state == GameManager.State.GAME_OVER:
		_pause.close()
		await get_tree().create_timer(GAME_OVER_DELAY).timeout
		if GameManager.state == GameManager.State.GAME_OVER:
			_game_over.open()
