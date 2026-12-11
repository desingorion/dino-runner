class_name GameConfig
extends RefCounted
## Constantes de balance. Origen: Dino_Excel_V16.xlsm (módulo Dino.bas) salvo donde se
## indica "V19" (decisión del usuario) o "V18/V19" (decisión de diseño documentada).
##
## Escala: 1 unidad de mundo = 1 columna del tablero Excel (~22.5 pt) en horizontal;
## el tamaño de los objetos se conserva en puntos (pt) y se convierte con PT.
## 1 fila del tablero = 30 pt (el VBA la ajusta entre 16 y 50 pt: 30 es un valor medio asumido).

const PT := 1.0 / 22.5
const ROW := 30.0 * PT

# --- Capas de colisión (bitmask) ---
const LAYER_PLAYER := 1
const LAYER_OBSTACLES := 2
const LAYER_COINS := 4
const LAYER_GROUND := 8

# --- Tablero (columnas del Excel) ---
const COL_FIRST := 2
const COL_LAST := 42
const COL_START := 6                       # columna fija del dinosaurio
const VIEW_COLUMNS := 41.0
const SPAWN_AHEAD := 52.0
const DINO_SCREEN_COLUMN := COL_START - COL_FIRST + 0.5
const CEILING_ROWS := 17 - 6 + 0.8         # TechoJuego del VBA (filas, antes de restar la altura del dino)

# --- Tiempo, mundos y velocidad ---
const SECONDS_PER_WORLD := 60.0            # V19 (en el VBA: 15)
const WORLD_COUNT := 20
const SPEED_LEVEL_SECONDS := 15.0          # SEGUNDOS_POR_ESCENARIO del VBA: ritmo de la progresión de velocidad
const SPEED_LEVEL_STEP := 0.10             # V20.4.2: +10% cada 15 s (antes 5%), en rampa continua
const SPEED_LEVEL_MAX := 2.8
const BASE_FRAME := 0.125
const MIN_FRAME := 0.07
const FRAME_DECAY := 0.0005
const NORMAL_FACTOR := 1.45
const TURBO_FACTOR := 2.30
const BRAKE_FACTOR := 0.80
const COIN_DENSITY := 1.5
const COUNTDOWN_SECONDS := 3

# --- Audio ---
const SUSPENSE_ENABLED := true
const SUSPENSE_VOLUME_DB := -16.0

# --- Ciclo día/noche (V19: independiente de los mundos) ---
# "La noche comienza desde el segundo 15". El VBA no define su duración: se asume una
# noche de 30 s en un ciclo de 60 s (día 0-15, noche 15-45, día 45-60) con 3 s de transición.
const NIGHT_START := 15.0
const NIGHT_LENGTH := 30.0
const DAY_CYCLE := 60.0
const NIGHT_FADE := 3.0

# --- Dinosaurio ---
const DINO_HEIGHT := 30.0 * PT
const DINO_LENGTH_RATIO := 24.0 / 22.0
const GRAVITY := 18.0 * ROW
const JUMP_ROWS := 3.2
const JUMP_ROWS_BIG := 7.0
const FALL_DEATH_Y := -0.8 * ROW
const FALL_FREEZE_Y := -0.02
const FEROZ_THRESHOLD := 6.5               # V20: rojo solo durante el estado gigante de 7x
const SCREEN_SPEED := 6.0
const FLIGHT_SCREEN_SPEED := 10.0

# --- Crecimiento ---
const GROWTH_PER_COIN := 0.04
const SIZE_BALANCE := 3.0                  # TAMANO_EQUILIBRIO: tope; por encima cada moneda encoge 4%
const SIZE_MIN := 1.0
const GIANT_MULTIPLIER := 7.0              # billete verde
const SIZE_CHANGE_SECONDS := 0.45
const SMALL_THRESHOLD := 1.1               # UMBRAL_PEQUENO: con <= 1.1x un golpe es mortal

# --- Poderes ---
const FLIGHT_SECONDS := 45.0
const IMMUNITY_SECONDS := 20.0             # V20
const HIT_PROTECTION := 1.5
const PICKUP_PROTECTION := 0.6
const FLIGHT_TAKEOFF := 0.35
const FLIGHT_CLIMB_ROWS := 6.5
const FLIGHT_DIVE_ROWS := -5.0
const FLIGHT_END_PROTECTION := 1.5         # V19: gracia al terminar el vuelo
const FLIGHT_END_MAX_EXTENSION := 4.0      # V19: el vuelo no termina sobre un agujero (máx. +4 s)
const CUP_EXTRA_POINTS := 50

# --- Obstáculos (tipo 1 = cactus, tipo 2 = nopal con tunas), tamaño en pt ---
const OBSTACLE_SIZE := {
	1: Vector2(20.0, 24.0),
	2: Vector2(26.0, 30.0),
}
const OBSTACLE_SEPARATION := 34
const OBSTACLE_JITTER := 16
const AERIAL_FIRST_WAIT := 3.0
const AERIAL_FLY_INTERVAL := Vector2(1.2, 2.4)      # V20.5: más cactus y nopales en el aire al volar (antes 2.5-5 s)
const AERIAL_FLY_PAIR_CHANCE := 0.35
const AERIAL_RUN_INTERVAL := Vector2(3.5, 6.0)      # V20.5: también flotan algunos mientras corre
const AERIAL_RUN_ROWS := Vector2(2.2, 3.4)          # pasa por debajo corriendo; hay que medir el salto

# --- Billetes, copa y bloque "?" ---
const FIRST_GREEN_BILL := 12.0             # PRIMER_BILLETE_SEGUNDOS
const BILL_PAUSE := 20.0
const BILL_PAUSE_JITTER := 7
const FIRST_PURPLE_BILL := 8.0             # V20: una botella morada por mundo
const BLOCK_SIZE_PT := 26.4                # V20: recuadro ? 40% menor
const BLOCK_BOTTOM_ROWS := 1.54            # V20: 10% más arriba del suelo
const BLOCK_FIRST_TIME := 30.0
const BLOCK_INTERVAL := 25.0
const BLOCK_LIFE := 30.0

# --- Plataformas aéreas ---
const PLATFORM_INTERVAL := 40.0
const PLATFORM_LIFE := 30.0                # V20.5: tiempo máximo; normalmente sale antes por la izquierda
const PLATFORM_THICKNESS := 12.0 * PT
const PLATFORM_SPEED_RATIO := 0.6          # V20.5: avanzan 40% más lento que el mundo, así el dino las alcanza
const PLATFORM_MAX_APPROACH := 3.5         # ...pero nunca se acercan a más de 3.5 columnas/s (si no, no da tiempo a subirse)
# "column": columna de pantalla donde aparecen (fuera, a la derecha) y desde donde se acercan al dino.
const PLATFORM_ISLANDS := [
	{"column": 46.0, "width": 5.0, "rows": 2.6},
	{"column": 60.0, "width": 5.0, "rows": 3.6},
]

# --- Agujero y escalera topo ---
const HOLE_WIDTH := 6.0
const HOLE_WIDTHS := [4.5, 6.0, 7.5]       # V20.1: salto corto, medio y largo
const FIRST_HOLE_TIME := 9.0
const HOLE_INTERVAL := 14.0                # V20: aproximadamente el doble de hoyos
const HOLE_JITTER := 5
const HOLE_OBSTACLE_CLEARANCE := 14.0
const HOLE_CLEARANCE_SECONDS := 1.8        # decisión V19: o 1.8 s de carrera (el salto grande dura 1.76 s)
# V19: en el VBA la escalera existe (CrearEscaleraRescate) pero nunca se activa y caer es muerte.
# Con RESCUE_ENABLED = false se restaura el comportamiento V16 (caer = fin de partida).
const RESCUE_ENABLED := true
const RESCUE_LEVEL_ROWS := -0.8            # NIVEL_RESCATE
const RESCUE_STEPS := 5
const RESCUE_STEP_RISE_ROWS := 0.2
const RESCUE_STEP_SPACING := 0.9
const RESCUE_WALK_SPEED := 3.0
const RESCUE_PROTECTION := 1.5
const RESCUE_RESETS_SIZE := true           # V19: la caída cuesta el tamaño (sin esto el agujero no tendría penalización)

# --- Premios (tipos 1..6 del VBA) ---
enum PickupType { BRONZE, SILVER, GOLD, GREEN_BILL, PURPLE_BILL, CUP }
const PICKUP_DATA := {
	PickupType.BRONZE: {"color": Color8(214, 149, 91), "border": Color8(113, 62, 27), "size": Vector2(14, 14), "value": 1, "shape": "coin", "label": "1"},
	PickupType.SILVER: {"color": Color8(221, 230, 238), "border": Color8(85, 105, 124), "size": Vector2(14, 14), "value": 2, "shape": "coin", "label": "2"},
	PickupType.GOLD: {"color": Color8(250, 197, 41), "border": Color8(154, 99, 15), "size": Vector2(14, 14), "value": 3, "shape": "coin", "label": "3"},
	PickupType.GREEN_BILL: {"color": Color8(133, 226, 155), "border": Color8(15, 89, 47), "size": Vector2(24, 14), "value": 5, "shape": "bill", "label": "7x"},
	PickupType.PURPLE_BILL: {"color": Color8(177, 74, 255), "border": Color8(64, 18, 105), "size": Vector2(16, 25), "value": 10, "shape": "bottle", "label": ""},
	PickupType.CUP: {"color": Color8(239, 74, 74), "border": Color8(112, 28, 28), "size": Vector2(18, 14), "value": 20, "shape": "cup", "label": "ORO"},
}

# --- Mundos: paletas del VBA (PaletaTema) + decoración propia ---
const WORLDS := [
	{
		"name": "Pradera",
		"sky": Color8(164, 235, 190), "ground": Color8(100, 180, 75), "soil": Color8(45, 95, 55), "mountain": Color8(90, 175, 140),
		"sun": Color8(255, 230, 90), "cloud": Color8(245, 255, 240), "star": Color8(200, 255, 220), "mark": Color8(35, 85, 55),
		"decor": "round", "decor_a": Color8(60, 190, 60), "decor_b": Color8(255, 100, 180), "decor_base": Color8(120, 75, 35),
	},
	{
		"name": "Desierto",
		"sky": Color8(255, 210, 130), "ground": Color8(210, 160, 80), "soil": Color8(140, 90, 50), "mountain": Color8(225, 145, 80),
		"sun": Color8(255, 180, 50), "cloud": Color8(255, 245, 210), "star": Color8(255, 220, 150), "mark": Color8(130, 80, 45),
		"decor": "saguaro", "decor_a": Color8(70, 170, 60), "decor_b": Color8(255, 140, 160), "decor_base": Color8(210, 160, 100),
	},
	{
		"name": "Atardecer",
		"sky": Color8(247, 164, 140), "ground": Color8(165, 105, 84), "soil": Color8(104, 65, 71), "mountain": Color8(187, 105, 128),
		"sun": Color8(255, 205, 91), "cloud": Color8(255, 221, 205), "star": Color8(247, 164, 140), "mark": Color8(100, 54, 75),
		"decor": "palm", "decor_a": Color8(60, 40, 100), "decor_b": Color8(255, 120, 90), "decor_base": Color8(70, 40, 70),
	},
	{
		"name": "Cielos de fuego",
		"sky": Color8(24, 34, 68), "ground": Color8(69, 88, 84), "soil": Color8(38, 62, 65), "mountain": Color8(49, 61, 101),
		"sun": Color8(255, 239, 151), "cloud": Color8(24, 34, 68), "star": Color8(255, 239, 151), "mark": Color8(126, 163, 153),
		"decor": "pine", "decor_a": Color8(40, 110, 120), "decor_b": Color8(255, 239, 151), "decor_base": Color8(60, 50, 70),
	},
	{
		"name": "Nieve",
		"sky": Color8(207, 235, 247), "ground": Color8(235, 246, 249), "soil": Color8(145, 184, 204), "mountain": Color8(151, 199, 220),
		"sun": Color8(255, 242, 173), "cloud": Color8(255, 255, 255), "star": Color8(207, 235, 247), "mark": Color8(91, 141, 166),
		"decor": "snowpine", "decor_a": Color8(230, 245, 255), "decor_b": Color8(120, 170, 210), "decor_base": Color8(100, 80, 70),
	},
	{
		"name": "Selva",
		"sky": Color8(86, 170, 116), "ground": Color8(55, 119, 65), "soil": Color8(29, 76, 50), "mountain": Color8(47, 139, 82),
		"sun": Color8(255, 213, 79), "cloud": Color8(184, 236, 174), "star": Color8(86, 170, 116), "mark": Color8(26, 73, 45),
		"decor": "palm", "decor_a": Color8(30, 160, 70), "decor_b": Color8(255, 200, 60), "decor_base": Color8(100, 70, 40),
	},
	{
		"name": "Playa",
		"sky": Color8(105, 211, 232), "ground": Color8(241, 211, 128), "soil": Color8(59, 170, 177), "mountain": Color8(73, 181, 197),
		"sun": Color8(255, 238, 135), "cloud": Color8(250, 250, 232), "star": Color8(105, 211, 232), "mark": Color8(34, 119, 148),
		"decor": "palm", "decor_a": Color8(90, 200, 120), "decor_b": Color8(250, 110, 90), "decor_base": Color8(160, 120, 70),
	},
	{
		"name": "Cañón",
		"sky": Color8(239, 177, 116), "ground": Color8(166, 93, 55), "soil": Color8(112, 62, 48), "mountain": Color8(195, 104, 70),
		"sun": Color8(255, 215, 102), "cloud": Color8(255, 226, 190), "star": Color8(239, 177, 116), "mark": Color8(117, 57, 43),
		"decor": "mesa", "decor_a": Color8(200, 110, 60), "decor_b": Color8(240, 170, 90), "decor_base": Color8(150, 70, 45),
	},
	{
		"name": "Volcán",
		"sky": Color8(91, 52, 67), "ground": Color8(79, 50, 47), "soil": Color8(223, 70, 38), "mountain": Color8(130, 52, 55),
		"sun": Color8(255, 104, 42), "cloud": Color8(180, 116, 105), "star": Color8(255, 118, 54), "mark": Color8(73, 35, 42),
		"decor": "volcano", "decor_a": Color8(90, 50, 45), "decor_b": Color8(255, 100, 40), "decor_base": Color8(60, 35, 35),
	},
	{
		"name": "Cueva",
		"sky": Color8(48, 58, 75), "ground": Color8(67, 66, 65), "soil": Color8(34, 38, 48), "mountain": Color8(82, 86, 98),
		"sun": Color8(120, 230, 210), "cloud": Color8(48, 58, 75), "star": Color8(124, 224, 204), "mark": Color8(110, 123, 137),
		"decor": "stalagmite", "decor_a": Color8(130, 140, 170), "decor_b": Color8(120, 230, 210), "decor_base": Color8(90, 95, 120),
	},
	{
		"name": "Pantano",
		"sky": Color8(108, 147, 116), "ground": Color8(84, 102, 63), "soil": Color8(48, 72, 52), "mountain": Color8(85, 119, 75),
		"sun": Color8(217, 215, 104), "cloud": Color8(151, 181, 132), "star": Color8(108, 147, 116), "mark": Color8(49, 79, 58),
		"decor": "reed", "decor_a": Color8(120, 150, 60), "decor_b": Color8(200, 170, 80), "decor_base": Color8(80, 100, 50),
	},
	{
		"name": "Tormenta",
		"sky": Color8(67, 83, 105), "ground": Color8(83, 91, 87), "soil": Color8(48, 58, 73), "mountain": Color8(82, 94, 116),
		"sun": Color8(246, 229, 126), "cloud": Color8(196, 212, 220), "star": Color8(246, 229, 126), "mark": Color8(49, 68, 88),
		"decor": "pine", "decor_a": Color8(70, 90, 95), "decor_b": Color8(180, 200, 240), "decor_base": Color8(55, 60, 70),
	},
	{
		"name": "Montañas",
		"sky": Color8(147, 199, 224), "ground": Color8(132, 148, 127), "soil": Color8(82, 105, 99), "mountain": Color8(111, 151, 169),
		"sun": Color8(255, 231, 144), "cloud": Color8(241, 248, 249), "star": Color8(147, 199, 224), "mark": Color8(72, 104, 119),
		"decor": "pine", "decor_a": Color8(60, 140, 90), "decor_b": Color8(240, 250, 255), "decor_base": Color8(90, 70, 55),
	},
	{
		"name": "Ciudad",
		"sky": Color8(99, 105, 142), "ground": Color8(78, 82, 91), "soil": Color8(38, 42, 61), "mountain": Color8(111, 91, 137),
		"sun": Color8(255, 209, 82), "cloud": Color8(184, 196, 218), "star": Color8(255, 209, 82), "mark": Color8(61, 61, 91),
		"decor": "building", "decor_a": Color8(90, 100, 150), "decor_b": Color8(255, 215, 90), "decor_base": Color8(60, 65, 100),
	},
	{
		"name": "Ruinas",
		"sky": Color8(211, 183, 130), "ground": Color8(147, 119, 76), "soil": Color8(91, 76, 57), "mountain": Color8(169, 142, 94),
		"sun": Color8(255, 220, 129), "cloud": Color8(239, 223, 180), "star": Color8(211, 183, 130), "mark": Color8(97, 79, 55),
		"decor": "ruin", "decor_a": Color8(190, 170, 125), "decor_b": Color8(110, 150, 90), "decor_base": Color8(150, 130, 95),
	},
	{
		"name": "Aurora",
		"sky": Color8(54, 70, 111), "ground": Color8(85, 112, 105), "soil": Color8(48, 78, 75), "mountain": Color8(85, 92, 151),
		"sun": Color8(125, 255, 202), "cloud": Color8(100, 210, 230), "star": Color8(231, 129, 255), "mark": Color8(93, 231, 180),
		"decor": "crystal", "decor_a": Color8(120, 255, 200), "decor_b": Color8(231, 129, 255), "decor_base": Color8(70, 100, 130),
	},
	{
		"name": "Luna",
		"sky": Color8(22, 25, 48), "ground": Color8(91, 91, 105), "soil": Color8(56, 57, 72), "mountain": Color8(62, 66, 91),
		"sun": Color8(224, 229, 203), "cloud": Color8(22, 25, 48), "star": Color8(224, 229, 203), "mark": Color8(136, 144, 166),
		"decor": "moonrock", "decor_a": Color8(190, 195, 215), "decor_b": Color8(224, 229, 203), "decor_base": Color8(120, 125, 150),
	},
	{
		"name": "Islas del cielo",
		"sky": Color8(113, 193, 238), "ground": Color8(101, 181, 141), "soil": Color8(72, 100, 135), "mountain": Color8(119, 164, 213),
		"sun": Color8(255, 225, 158), "cloud": Color8(238, 248, 255), "star": Color8(185, 231, 255), "mark": Color8(61, 123, 145),
		"decor": "crystal", "decor_a": Color8(95, 215, 219), "decor_b": Color8(171, 143, 246), "decor_base": Color8(84, 109, 151),
	},
	{
		"name": "Ciudad de México",
		"sky": Color8(237, 184, 157), "ground": Color8(107, 124, 118), "soil": Color8(59, 71, 86), "mountain": Color8(139, 144, 171),
		"sun": Color8(255, 211, 132), "cloud": Color8(255, 225, 207), "star": Color8(255, 226, 161), "mark": Color8(199, 182, 135),
		"decor": "building", "decor_a": Color8(104, 128, 155), "decor_b": Color8(255, 211, 129), "decor_base": Color8(76, 92, 111),
	},
	{
		"name": "Batalla en el cielo",
		"sky": Color8(101, 124, 157), "ground": Color8(90, 102, 100), "soil": Color8(53, 63, 76), "mountain": Color8(96, 111, 139),
		"sun": Color8(255, 164, 92), "cloud": Color8(173, 185, 204), "star": Color8(255, 201, 118), "mark": Color8(193, 158, 101),
		"decor": "ruin", "decor_a": Color8(125, 139, 148), "decor_b": Color8(255, 151, 77), "decor_base": Color8(72, 83, 98),
	},
]


static func is_flight_world(world: int) -> bool:
	return world == 4 or world == 20


static func pickup_data(type: PickupType) -> Dictionary:
	return PICKUP_DATA[type]


static func is_coin(type: PickupType) -> bool:
	return type <= PickupType.GOLD


static func obstacle_size(kind: int) -> Vector3:
	if kind == 3:
		return Vector3(1.45, 0.8, 1.0)
	if kind == 4:
		return Vector3(2.8, 1.25, 1.2)
	if kind == 5:
		return Vector3(1.65, 0.65, 0.8)
	var pt: Vector2 = OBSTACLE_SIZE[kind]
	return Vector3(pt.x * PT, pt.y * PT, 1.0)


## Columnas por segundo que avanza el mundo (pasoMundo / deltaReal del VBA).
static func scroll_speed(distance: float, coins: int, play_time: float, factor: float) -> float:
	var frame := maxf(BASE_FRAME - (distance + coins * (10.0 / COIN_DENSITY)) * FRAME_DECAY, MIN_FRAME)
	# V20.4.2: rampa continua (sin saltos cada 15 s) para que el mundo acelere de forma visible.
	var level := minf(1.0 + play_time / SPEED_LEVEL_SECONDS * SPEED_LEVEL_STEP, SPEED_LEVEL_MAX)
	return NORMAL_FACTOR * factor * level / frame


## V20.5: velocidad de una plataforma aérea para una velocidad del mundo dada (columnas/s).
static func platform_speed(world_speed: float) -> float:
	return world_speed - minf(world_speed * (1.0 - PLATFORM_SPEED_RATIO), PLATFORM_MAX_APPROACH)


## Mundo (1..17) para un tiempo de juego activo. Tras el 17 se queda en el 17.
static func world_for_time(play_time: float) -> int:
	return clampi(1 + int(play_time / SECONDS_PER_WORLD), 1, WORLD_COUNT)


## 0 = día, 1 = noche (con transición suave). Independiente de los mundos.
static func night_amount(play_time: float) -> float:
	var c := fposmod(play_time, DAY_CYCLE)
	var enter := clampf((c - NIGHT_START) / NIGHT_FADE, 0.0, 1.0)
	var leave := clampf((c - (NIGHT_START + NIGHT_LENGTH)) / NIGHT_FADE, 0.0, 1.0)
	return enter * (1.0 - leave)


## Filas de salto: el gigante rojo salta alto durante TODO el estado 7x (no solo
## mientras el tamaño visible supera el umbral; con el umbral bastaban 2 monedas
## para volver a saltar bajito siendo aún gigante rojo).
static func jump_rows_for(size_factor: float, feroz: bool = false) -> float:
	return JUMP_ROWS_BIG if feroz or size_factor >= FEROZ_THRESHOLD else JUMP_ROWS


static func jump_velocity(rows: float) -> float:
	return sqrt(2.0 * GRAVITY * rows * ROW)


## Altura máxima (unidades) del pie del dinosaurio: TechoJuego del VBA.
static func ceiling_for(size_factor: float) -> float:
	return maxf(CEILING_ROWS * ROW - DINO_HEIGHT * size_factor, 0.2 * ROW)


## Límites del dino en pantalla, en columnas respecto a la columna inicial (AjustarPosicionDino).
static func dino_screen_limits(size_factor: float) -> Vector2:
	var margin := DINO_HEIGHT * size_factor * DINO_LENGTH_RATIO * 0.5
	return Vector2(COL_FIRST - 0.5 + margin - COL_START, COL_LAST + 0.5 - margin - COL_START)


## Datos del mundo con los colores corregidos para que ningún escenario quede demasiado oscuro.
static func world_data(world: int) -> Dictionary:
	var src: Dictionary = WORLDS[clampi(world, 1, WORLD_COUNT) - 1]
	var data := src.duplicate()
	data["sky"] = _lift(src["sky"], 0.66)
	data["ground"] = _lift(src["ground"], 0.50)
	data["soil"] = _lift(src["soil"], 0.34)
	data["mountain"] = _lift(src["mountain"], 0.55)
	data["sun"] = _lift(src["sun"], 0.8)
	return data


static func _lift(color: Color, min_value: float) -> Color:
	if color.v >= min_value:
		return color
	# FIX V20.4: más saturación y brillo para mundos vivos
	return Color.from_hsv(color.h, color.s * 0.85, min_value * 1.08)
