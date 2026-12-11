class_name TouchControls
extends SafeArea
## Controles táctiles de la carrera. Cada botón es un TouchScreenButton que pulsa
## las MISMAS acciones del teclado (jump, move_left...), así que el jugador, el vuelo
## y el combate no cambian y el teclado de PC sigue funcionando igual.
## Multitáctil: se puede mantener una flecha y saltar o disparar a la vez.
## Solo se ven en pantallas táctiles durante la cuenta atrás y la carrera.

const COLOR_RING := Color(0.28, 0.88, 0.71, 0.75)
const COLOR_FILL := Color(0.02, 0.06, 0.07, 0.32)
const COLOR_PRESSED := Color(1.0, 0.77, 0.28, 0.95)

## true en pruebas/capturas de escritorio para verlos sin pantalla táctil.
var force_visible := false

var _ground: Array[TouchScreenButton] = []
var _flight: Array[TouchScreenButton] = []
var _all: Array[TouchScreenButton] = []


func _ready() -> void:
	min_margin = 18.0
	super()
	var left := _corner(Control.PRESET_BOTTOM_LEFT)
	var right := _corner(Control.PRESET_BOTTOM_RIGHT)
	# Izquierda: frenar / acelerar (también mueven al dino en vuelo y en la escalera).
	_add(left, &"move_left", "arrow_left", Vector2(62, -62), 54.0, [_ground, _flight])
	_add(left, &"move_right", "arrow_right", Vector2(192, -62), 54.0, [_ground, _flight])
	# Derecha en tierra: un botón grande de salto.
	_add(right, &"jump", "SALTAR", Vector2(-96, -96), 82.0, [_ground])
	# Derecha en vuelo: subir, bajar y fuego.
	_add(right, &"fire", "FUEGO", Vector2(-92, -92), 74.0, [_flight])
	_add(right, &"move_up", "arrow_up", Vector2(-250, -196), 56.0, [_flight])
	_add(right, &"move_down", "arrow_down", Vector2(-250, -62), 56.0, [_flight])
	GameManager.state_changed.connect(func(_s: int) -> void: refresh())
	GameManager.flight_changed.connect(func(_f: bool) -> void: refresh())
	refresh()


func refresh() -> void:
	var state := GameManager.state
	var racing := state == GameManager.State.PLAYING or state == GameManager.State.COUNTDOWN
	visible = racing and (force_visible or DisplayServer.is_touchscreen_available())
	var flying := GameManager.is_flying
	for button in _all:
		var show := visible and ((flying and button in _flight) or (not flying and button in _ground))
		if button.visible and not show and button.is_pressed():
			Input.action_release(button.action)
		button.visible = show


func _corner(preset: int) -> Control:
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.set_anchors_and_offsets_preset(preset)
	return corner


func _add(parent: Control, action: StringName, glyph: String, at: Vector2, radius: float, groups: Array) -> void:
	var button := TouchScreenButton.new()
	button.name = String(action).capitalize().replace(" ", "")
	button.action = action
	button.position = at
	button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	button.passby_press = false   # deslizar el dedo no pulsa botones por accidente
	var hit := CircleShape2D.new()
	hit.radius = radius + 6.0   # área táctil algo mayor que el dibujo
	button.shape = hit
	button.shape_centered = true
	button.shape_visible = false
	var face := _Face.new()
	face.radius = radius
	face.glyph = glyph
	button.add_child(face)
	button.pressed.connect(face.set_pressed.bind(true))
	button.released.connect(face.set_pressed.bind(false))
	parent.add_child(button)
	_all.append(button)
	for group in groups:
		group.append(button)


## Dibujo del botón: disco translúcido, anillo y flecha o texto. Se ilumina al pulsar.
class _Face:
	extends Node2D

	var radius := 60.0
	var glyph := ""
	var _pressed := false

	func set_pressed(value: bool) -> void:
		_pressed = value
		scale = Vector2.ONE * (0.92 if value else 1.0)
		queue_redraw()

	func _draw() -> void:
		var ring := TouchControls.COLOR_PRESSED if _pressed else TouchControls.COLOR_RING
		var fill := TouchControls.COLOR_FILL
		if _pressed:
			fill = Color(0.12, 0.24, 0.2, 0.75)
		draw_circle(Vector2.ZERO, radius, fill, true, -1.0, true)
		draw_arc(Vector2.ZERO, radius - 2.0, 0.0, TAU, 64, ring, 4.0, true)
		var arrows := {"arrow_left": PI, "arrow_right": 0.0, "arrow_up": -PI * 0.5, "arrow_down": PI * 0.5}
		if arrows.has(glyph):
			var a: float = arrows[glyph]
			var s := radius * 0.42
			var tip := Vector2.RIGHT.rotated(a) * s
			var back := Vector2.LEFT.rotated(a) * s * 0.55
			var side := Vector2.UP.rotated(a) * s * 0.85
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), ring)
		else:
			var font := ThemeDB.fallback_font
			var size := int(radius * 0.3)
			var width := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			draw_string(font, Vector2(-width * 0.5, size * 0.35), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ring)
