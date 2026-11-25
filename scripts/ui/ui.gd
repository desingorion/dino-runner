extends CanvasLayer
## Raíz de la interfaz: decide qué pantalla se muestra según el estado del juego.

const GAME_OVER_DELAY := 0.9  # deja ver la caída del dino antes de mostrar el panel

@onready var _hud: UIScreen = $Hud
@onready var _start: UIScreen = $StartScreen
@onready var _pause: UIScreen = $PauseScreen
@onready var _game_over: UIScreen = $GameOverScreen
@onready var _mission_complete: UIScreen = $MissionCompleteScreen


func _ready() -> void:
	GameManager.state_changed.connect(_on_state_changed)


# Se usa _input (antes que la GUI) para que Enter alterne la pausa y nunca llegue
# a confirmar el botón enfocado del menú de pausa.
func _input(event: InputEvent) -> void:
	# El botón vive en un HUD con contenedores que ignoran el ratón. Capturarlo
	# aquí evita zonas muertas cuando el ancho del HUD cambia con la resolución.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pause_button := _hud.find_child("PauseButton", true, false) as Button
		if pause_button and pause_button.is_visible_in_tree() and pause_button.get_global_rect().has_point(event.position):
			if event.pressed and GameManager.state in [GameManager.State.PLAYING, GameManager.State.PAUSED]:
				GameManager.toggle_pause()
			get_viewport().set_input_as_handled()
			return
	if not event.is_action("pause"):
		return
	var state := GameManager.state
	if state == GameManager.State.PLAYING or state == GameManager.State.PAUSED:
		if event.is_pressed() and not event.is_echo():
			GameManager.toggle_pause()
		get_viewport().set_input_as_handled()
	elif state == GameManager.State.MISSION_COMPLETE:
		if event.is_pressed() and not event.is_echo():
			_mission_complete.call("request_continue")
		get_viewport().set_input_as_handled()


func _on_state_changed(new_state: int) -> void:
	if new_state == GameManager.State.MENU:
		_hud.close()
		_pause.close()
		_game_over.close()
		_mission_complete.close()
		_start.open()
	elif new_state == GameManager.State.PLAYING:
		_start.close()
		_pause.close()
		_game_over.close()
		_mission_complete.close()
		_hud.open()
	elif new_state == GameManager.State.PAUSED:
		_pause.open()
	elif new_state == GameManager.State.MISSION_COMPLETE:
		_mission_complete.open()
	elif new_state == GameManager.State.GAME_OVER:
		_pause.close()
		await get_tree().create_timer(GAME_OVER_DELAY).timeout
		if GameManager.state == GameManager.State.GAME_OVER:
			_game_over.open()
