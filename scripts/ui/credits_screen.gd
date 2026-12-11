extends UIScreen
## Créditos de CineMusicMéxico, con el mismo formato que Maratón de Trivias Mágicas
## y Conquista Galáctica. Al arrancar se muestran solos unos segundos (un toque los
## salta); desde el menú se cierran con VOLVER o el botón Atrás.

signal finished

const STARTUP_SECONDS := 2.45

@onready var _back_button: Button = %BackButton

var _showing := false


func _ready() -> void:
	super()
	_back_button.pressed.connect(dismiss)


func show_startup() -> void:
	_back_button.visible = false
	_show()
	get_tree().create_timer(STARTUP_SECONDS).timeout.connect(dismiss)


func show_from_menu() -> void:
	_back_button.visible = true
	_show()
	_back_button.grab_focus()


## Botón Atrás de Android estando en el menú: cierra los créditos si están abiertos.
func handle_back() -> bool:
	if not _showing:
		return false
	dismiss()
	return true


func dismiss() -> void:
	if not _showing:
		return
	_showing = false
	close()
	finished.emit()


func _show() -> void:
	_showing = true
	open()


func _gui_input(event: InputEvent) -> void:
	# Durante el arranque, tocar la pantalla salta los créditos.
	if _showing and not _back_button.visible and event.is_pressed() \
			and (event is InputEventScreenTouch or event is InputEventMouseButton):
		dismiss()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _showing and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")):
		dismiss()
		get_viewport().set_input_as_handled()
