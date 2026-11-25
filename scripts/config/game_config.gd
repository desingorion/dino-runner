class_name GameConfig
extends RefCounted
## Balance centralizado de Dino Runner Kids 3D.

const LAYER_PLAYER := 1
const LAYER_OBSTACLES := 2
const LAYER_COINS := 4
const LAYER_GROUND := 8

const WORLD_COUNT := 17
const SCORE_PER_METER := 1.0
const BASE_SPEED := 13.0
const SPEED_PER_WORLD := 0.8
const MAX_SPEED := 30.0
const SPEED_ACCELERATION := 2.5
const BOOST_MULTIPLIER := 1.55
const BOOST_ENERGY_MAX := 100.0
const BOOST_DRAIN := 25.0
const BOOST_RECHARGE := 16.0
const BOOST_MIN_TO_START := 12.0

const TRACK_HALF_WIDTH := 4.0
const LATERAL_SPEED := 11.0
const SEGMENT_LENGTH := 20.0
const SEGMENT_COUNT := 8
const ROWS_PER_SEGMENT := 4
const SAFE_SEGMENTS := 3
const MIN_ROWS_BETWEEN_OBSTACLES := 2
const CORRIDOR_HALF_WIDTH := 1.6
const COIN_ROW_CHANCE := 0.9
const CHALLENGE_DISTANCE := 260.0
const CHALLENGE_WARNING := 55.0
const MISSION_SAFE_DISTANCE := 45.0  # tramo despejado al empezar cada misión
const SCENERY_VISIBLE_RANGE := 150.0

enum CoinType { GREEN, PURPLE, GOLD }
const COIN_DATA := {
	CoinType.GREEN: {"color": Color(0.2, 0.9, 0.25), "value": 1, "points": 15, "invincibility": 0.0, "scale": 1.0, "weight": 76},
	CoinType.PURPLE: {"color": Color(0.65, 0.25, 0.9), "value": 5, "points": 60, "invincibility": 5.0, "scale": 1.2, "weight": 19},
	CoinType.GOLD: {"color": Color(1.0, 0.8, 0.0), "value": 10, "points": 150, "invincibility": 20.0, "scale": 1.4, "weight": 5},
}

# --- Misiones -----------------------------------------------------------------
# Objetivos principales (todos obligatorios) y un objetivo extra opcional.
# "time" como principal es contrarreloj: si se agota, termina la carrera.
enum Objective { DISTANCE, COINS, DODGE, BOOST, TIME, CLEAN }
const MISSIONS := [
	{"main": [[Objective.DISTANCE, 450], [Objective.COINS, 30]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 550], [Objective.DODGE, 15]], "bonus": [Objective.TIME, 55]},
	{"main": [[Objective.DISTANCE, 600], [Objective.COINS, 55], [Objective.BOOST, 4]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 650], [Objective.DODGE, 22]], "bonus": [Objective.COINS, 60]},
	{"main": [[Objective.DISTANCE, 700], [Objective.TIME, 62]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 750], [Objective.BOOST, 6], [Objective.DODGE, 25]], "bonus": [Objective.TIME, 62]},
	{"main": [[Objective.DISTANCE, 800], [Objective.COINS, 75]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 850], [Objective.DODGE, 32], [Objective.BOOST, 7]], "bonus": [Objective.COINS, 70]},
	{"main": [[Objective.DISTANCE, 900], [Objective.COINS, 85]], "bonus": [Objective.TIME, 62]},
	{"main": [[Objective.DISTANCE, 950], [Objective.TIME, 64]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 1000], [Objective.DODGE, 40], [Objective.COINS, 75]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 1050], [Objective.BOOST, 9]], "bonus": [Objective.TIME, 58]},
	{"main": [[Objective.DISTANCE, 1100], [Objective.COINS, 100], [Objective.DODGE, 40]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 1150], [Objective.BOOST, 10], [Objective.DODGE, 45]], "bonus": [Objective.COINS, 90]},
	{"main": [[Objective.DISTANCE, 1200], [Objective.TIME, 60]], "bonus": [Objective.CLEAN, 0]},
	{"main": [[Objective.DISTANCE, 1300], [Objective.COINS, 115], [Objective.BOOST, 10]], "bonus": [Objective.TIME, 64]},
	{"main": [[Objective.DISTANCE, 1500], [Objective.DODGE, 60], [Objective.COINS, 120]], "bonus": [Objective.CLEAN, 0]},
]

## Misión n (1..∞). Tras la 17 se repiten con metas mayores en el Reino Infinito.
static func mission_data(mission: int) -> Dictionary:
	var base: Dictionary = MISSIONS[posmod(mission - 1, MISSIONS.size())]
	var loop := floori(float(mission - 1) / MISSIONS.size())
	var scale := 1.0 + 0.25 * loop
	var main: Array = []
	for entry in base["main"]:
		var amount: float = entry[1]
		# El tiempo límite no crece: la velocidad del bucle ya lo endurece.
		main.append([entry[0], int(amount if entry[0] == Objective.TIME else amount * scale)])
	var bonus: Array = base["bonus"]
	return {"main": main, "bonus": [bonus[0], int(bonus[1] * (1.0 if bonus[0] == Objective.TIME else scale))]}

static func mission_reward(mission: int) -> Dictionary:
	return {"coins": 10 + 4 * mission, "score": 200 + 100 * mission}

static func objective_text(type: int, amount: int, bonus := false) -> String:
	match type:
		Objective.DISTANCE: return "Recorre %d m" % amount
		Objective.COINS: return "Reúne %d monedas" % amount
		Objective.DODGE: return "Esquiva %d obstáculos" % amount
		Objective.BOOST: return "Usa el turbo %d s" % amount
		Objective.TIME: return ("Termina en menos de %d s" if bonus else "Contrarreloj: %d s") % amount
		Objective.CLEAN: return "Sin chocar con nada"
	return ""

static func world_for_mission(mission: int) -> int:
	return clampi(mission, 1, WORLD_COUNT)

# --- Monedas -------------------------------------------------------------------
static func coin_data(type: CoinType) -> Dictionary:
	return COIN_DATA[type]

static func random_coin_type() -> CoinType:
	var total := 0
	for type in COIN_DATA:
		total += int(COIN_DATA[type]["weight"])
	var roll := randi_range(1, total)
	for type in COIN_DATA:
		roll -= int(COIN_DATA[type]["weight"])
		if roll <= 0:
			return type
	return CoinType.GREEN

# --- Identidad visual de cada mundo -------------------------------------------
enum Props { PINE, MESA, PALM, ICE, JUNGLE, RUIN, MUSHROOM, CORAL, CONE, BONES, CACTUS }
enum ObstacleTheme { STUMP, CACTUS, ICE_SPIKE, MUSHROOM, LAVA, CRYSTAL, CORAL, BONE, COLUMN }
enum Ambient { POLLEN, SAND, SPARKLE, SNOW, LEAVES, EMBER, BUBBLE, FIREFLY, SPORE, STAR }

const WORLD_NAMES := ["Pradera Turbo", "Cañón Carmesí", "Oasis Neón", "Glaciar Cristal", "Jungla Jurásica", "Volcán Violeta", "Costa Coral", "Desierto Solar", "Bosque Lunar", "Ciudad Fósil", "Pantano Plasma", "Montañas Mágicas", "Ruinas Reales", "Tundra Turbo", "Cielo Estelar", "Dimensión Dino", "Reino Infinito"]

# horizonte, cénit, suelo, pista A, pista B, follaje, acento, sol, energía sol, niebla,
# decorado, tema de obstáculo, partículas ambientales, color de partícula, noche
const WORLDS := [
	["8fd3f5", "2f86d6", "6cc24a", "f1e2b4", "e6d5a2", "2f9e55", "ff8a3d", "fff0d0", 1.3, 0.006, Props.PINE, ObstacleTheme.STUMP, Ambient.POLLEN, "fff6b0", false],
	["f6b98a", "c4572f", "b85a32", "f0bf86", "e3ae74", "6b9440", "ffd166", "ffd0a0", 1.4, 0.007, Props.MESA, ObstacleTheme.CACTUS, Ambient.SAND, "f3c48c", false],
	["7fe7e3", "1f97d1", "e9d38c", "f6e8b8", "ebdba2", "1cba8c", "ff4fa3", "fff4d6", 1.35, 0.007, Props.PALM, ObstacleTheme.CACTUS, Ambient.SPARKLE, "7ffcff", false],
	["cdeeff", "4f9fe3", "eaf6fb", "cfe8f3", "bddcea", "86c9e6", "7fe3ff", "f0f8ff", 1.15, 0.008, Props.ICE, ObstacleTheme.ICE_SPIKE, Ambient.SNOW, "ffffff", false],
	["9ed9b0", "2e8f66", "2f7d3c", "c9ab72", "ba9c64", "1f7a3a", "ffcf3f", "fff2c0", 1.2, 0.011, Props.JUNGLE, ObstacleTheme.STUMP, Ambient.LEAVES, "8fe36a", false],
	["c08ae0", "41206e", "4a3550", "93738a", "84657c", "ff7a3d", "ff5a1f", "ffb48a", 1.1, 0.012, Props.CONE, ObstacleTheme.LAVA, Ambient.EMBER, "ff9a3c", false],
	["9be6ff", "2a95e8", "f4e2ae", "fff0cc", "f6e2b6", "ff7f95", "33d6c8", "fff4e0", 1.35, 0.007, Props.CORAL, ObstacleTheme.CORAL, Ambient.BUBBLE, "d8f8ff", false],
	["ffd98a", "f08a2e", "e8b85a", "f9e2a6", "eed394", "4f9a3c", "e8553a", "ffe2a0", 1.5, 0.006, Props.CACTUS, ObstacleTheme.CACTUS, Ambient.SAND, "ffd38a", false],
	["4a58a8", "121845", "2c3a62", "8a93c8", "7b84b8", "9b8cff", "ffd84a", "a8b8ff", 0.65, 0.010, Props.MUSHROOM, ObstacleTheme.MUSHROOM, Ambient.FIREFLY, "fff27a", true],
	["ecd8b8", "b0885a", "c9a878", "e2caa4", "d4bb94", "f3ecdc", "c86a3a", "ffe8c8", 1.3, 0.008, Props.BONES, ObstacleTheme.BONE, Ambient.SAND, "e8d4b0", false],
	["a8e6a8", "3a8a6a", "3f5f3a", "93a463", "849556", "b4ff4a", "c86aff", "e8ffd0", 1.0, 0.013, Props.JUNGLE, ObstacleTheme.MUSHROOM, Ambient.SPORE, "c8ff6a", false],
	["c4d0ff", "6474e0", "7fb87a", "ece2ce", "ded2ba", "4fa86a", "ff7ad8", "fff0ff", 1.25, 0.009, Props.CONE, ObstacleTheme.CRYSTAL, Ambient.SPARKLE, "ffb0f0", false],
	["ffdcae", "d6855a", "8fae5a", "dfd0a8", "d0c098", "5a8a3a", "e8b83a", "ffe0b0", 1.35, 0.010, Props.RUIN, ObstacleTheme.COLUMN, Ambient.LEAVES, "f0c050", false],
	["dcf0f8", "78aed2", "f2f8fa", "c0d6de", "b0c8d2", "3f7f6a", "ff6a5a", "eef6ff", 1.15, 0.010, Props.PINE, ObstacleTheme.ICE_SPIKE, Ambient.SNOW, "ffffff", false],
	["30387a", "0a0b2c", "3a3f8a", "a2a8ee", "9298de", "ffd85a", "7af0ff", "c0c8ff", 0.7, 0.008, Props.ICE, ObstacleTheme.CRYSTAL, Ambient.STAR, "fff4b0", true],
	["ffa6dc", "8a34c8", "5a2a8a", "d0a4f4", "c094e6", "3ae0d0", "ffe14a", "ffe0ff", 1.2, 0.010, Props.CORAL, ObstacleTheme.CRYSTAL, Ambient.SPARKLE, "ffffff", false],
	["ffe48f", "ff7f5f", "6ad0a0", "fff2cc", "f6e4b6", "ff5ab0", "ffd23a", "fff0c8", 1.4, 0.008, Props.RUIN, ObstacleTheme.COLUMN, Ambient.SPARKLE, "ffe36a", false],
]

static func world_name(world: int) -> String:
	return WORLD_NAMES[clampi(world - 1, 0, WORLD_COUNT - 1)]

static func palette_for_world(world: int) -> Dictionary:
	var w: Array = WORLDS[clampi(world - 1, 0, WORLD_COUNT - 1)]
	return {
		"sky": Color(w[0]), "sky_top": Color(w[1]), "ground": Color(w[2]),
		"track_a": Color(w[3]), "track_b": Color(w[4]), "foliage": Color(w[5]),
		"accent": Color(w[6]), "sun": Color(w[7]), "sun_energy": float(w[8]),
		"fog": float(w[9]), "props": int(w[10]), "obstacle_theme": int(w[11]),
		"ambient": int(w[12]), "particle": Color(w[13]), "night": bool(w[14]),
	}
