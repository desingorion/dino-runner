class_name TouchControls
extends SafeArea
## Controles táctiles de la carrera: joystick virtual abajo a la izquierda y botones de
## acción abajo a la derecha. Ambos pulsan las MISMAS acciones del teclado (move_left,
## move_right, move_up, move_down, jump, fire), así que el jugador, el vuelo y el combate
## no cambian y el teclado de PC sigue funcionando igual. Multitáctil.
## Los controles viven en una franja inferior (touch_band) que la cámara deja bajo la
## línea del suelo: nunca tapan al dinosaurio ni a los obstáculos.

const COLOR_RING := Color(0.28, 0.88, 0.71, 0.75)
const COLOR_FILL := Color(0.02, 0.06, 0.07, 0.32)
const COLOR_PRESSED := Color(1.0, 0.77, 0.28, 0.95)

const STICK_RADIUS := 70.0      # base del joystick (unidades de UI)
const BUTTON_RADIUS := 70.0     # SALTAR / FUEGO
const BOTTOM_CLEARANCE := 14.0  # extra sobre min_margin: aleja los controles del gesto de inicio de Android
const BAND_PADDING := 12.0

## true en pruebas/capturas de escritorio para verlos sin pantalla táctil.
var force_visible := false:
	set(value):
		force_visible = value
		_update_band()

var joystick: _Joystick
var _ground: Array[TouchScreenButton] = []
var _flight: Array[TouchScreenButton] = []
var _all: Array[TouchScreenButton] = []


func _ready() -> void:
	min_margin = 18.0
	super()
	var bottom := -(STICK_RADIUS + BOTTOM_CLEARANCE)
	joystick = _Joystick.new()
	joystick.radius = STICK_RADIUS
	joystick.rest = Vector2(STICK_RADIUS + 8.0, bottom)
	_corner(Control.PRESET_BOTTOM_LEFT).add_child(joystick)
	var right := _corner(Control.PRESET_BOTTOM_RIGHT)
	var action_at := Vector2(-(BUTTON_RADIUS + 8.0), -(BUTTON_RADIUS + BOTTOM_CLEARANCE))
	_add(right, &"jump", "SALTAR", action_at, BUTTON_RADIUS, [_ground])
	_add(right, &"fire", "FUEGO", action_at, BUTTON_RADIUS, [_flight])
	GameManager.state_changed.connect(func(_s: int) -> void: refresh())
	GameManager.flight_changed.connect(func(_f: bool) -> void: refresh())
	tree_exiting.connect(func() -> void: GameManager.touch_band = 0.0)
	refresh()


func _apply() -> void:
	super()
	_update_band()


## Fracción inferior de la pantalla que ocupan los controles. Fija mientras haya pantalla
## táctil (no cambia al pausar ni en el game over, para que la cámara no salte).
func band_fraction() -> float:
	var height := get_viewport_rect().size.y
	if height <= 0.0:
		return 0.0
	var bottom_margin := get_viewport_rect().size.y - (global_position.y + size.y)
	return (bottom_margin + BOTTOM_CLEARANCE + STICK_RADIUS * 2.0 + BAND_PADDING) / height


func uses_touch() -> bool:
	return force_visible or DisplayServer.is_touchscreen_available()


func _update_band() -> void:
	if is_inside_tree():
		GameManager.touch_band = band_fraction() if uses_touch() else 0.0


func refresh() -> void:
	var state := GameManager.state
	var racing := state == GameManager.State.PLAYING or state == GameManager.State.COUNTDOWN
	visible = racing and uses_touch()
	if joystick != null and not visible:
		joystick.release()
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
	hit.radius = radius + 14.0   # área táctil mayor que el dibujo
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


## Joystick virtual: el primer dedo que toca la mitad izquierda de la franja inferior lo
## controla; la base se recentra bajo el pulgar y la palanca da 8 direcciones (diagonales
## incluidas) como acciones move_*. Al soltar vuelve a su sitio y suelta todo.
class _Joystick:
	extends Node2D

	const DEAD_ZONE := 0.32
	const ZONE_WIDTH := 0.45     # fracción del ancho de pantalla que acepta el pulgar
	const ACTIONS := [&"move_left", &"move_right", &"move_up", &"move_down"]

	var radius := 70.0
	var rest := Vector2.ZERO     # posición de reposo (local a la esquina)
	var finger := -1
	var vector := Vector2.ZERO   # -1..1
	var _base := Vector2.ZERO    # centro actual de la base (global)

	func _ready() -> void:
		position = rest

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree() and finger < 0:
			return
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed and finger < 0 and _in_zone(touch.position):
				finger = touch.index
				_base = _clamp_base(touch.position)
				_drag(touch.position)
				get_viewport().set_input_as_handled()
			elif not touch.pressed and touch.index == finger:
				release()
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == finger:
			_drag((event as InputEventScreenDrag).position)
			get_viewport().set_input_as_handled()

	func release() -> void:
		finger = -1
		vector = Vector2.ZERO
		position = rest
		for action in ACTIONS:
			if Input.is_action_pressed(action):
				Input.action_release(action)
		queue_redraw()

	func _in_zone(at: Vector2) -> bool:
		var view := get_viewport_rect().size
		var band_top := view.y * (1.0 - maxf(GameManager.touch_band, 0.2)) - radius * 0.5
		return at.x <= view.x * ZONE_WIDTH and at.y >= band_top

	## Origen de la esquina inferior izquierda (zona segura) en coordenadas globales.
	func _corner_origin() -> Vector2:
		return global_position - position

	## La base nunca sale de la franja: así la palanca no se dibuja sobre el dino.
	func _clamp_base(at: Vector2) -> Vector2:
		var origin := _corner_origin()
		var view := get_viewport_rect().size
		var home := origin + rest
		return Vector2(clampf(at.x, home.x, maxf(home.x, view.x * ZONE_WIDTH - radius)),
				clampf(at.y, home.y - radius * 0.35, home.y))

	func _drag(at: Vector2) -> void:
		vector = ((at - _base) / radius).limit_length(1.0)
		position = _base - _corner_origin()
		_set_action(&"move_left", vector.x < -DEAD_ZONE)
		_set_action(&"move_right", vector.x > DEAD_ZONE)
		_set_action(&"move_up", vector.y < -DEAD_ZONE)
		_set_action(&"move_down", vector.y > DEAD_ZONE)
		queue_redraw()

	func _set_action(action: StringName, on: bool) -> void:
		if on and not Input.is_action_pressed(action):
			Input.action_press(action)
		elif not on and Input.is_action_pressed(action):
			Input.action_release(action)

	func _draw() -> void:
		var active := finger >= 0
		var ring := TouchControls.COLOR_PRESSED if active else TouchControls.COLOR_RING
		draw_circle(Vector2.ZERO, radius, TouchControls.COLOR_FILL, true, -1.0, true)
		draw_arc(Vector2.ZERO, radius - 2.0, 0.0, TAU, 64, ring, 4.0, true)
		# Marcas de las 4 direcciones en el borde de la base.
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector2.RIGHT.rotated(a)
			var tip := dir * (radius - 10.0)
			var side := dir.orthogonal() * 9.0
			var back := dir * (radius - 22.0)
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(ring, 0.6))
		var knob := vector * radius * 0.55
		draw_circle(knob, radius * 0.42, Color(0.12, 0.24, 0.2, 0.8) if active else Color(0.05, 0.12, 0.11, 0.6), true, -1.0, true)
		draw_arc(knob, radius * 0.42 - 2.0, 0.0, TAU, 48, ring, 3.0, true)


## Dibujo del botón: disco translúcido, anillo y texto. Se ilumina al pulsar.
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
		var font := ThemeDB.fallback_font
		var size := int(radius * 0.3)
		var width := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, Vector2(-width * 0.5, size * 0.35), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ring)
