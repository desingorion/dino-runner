class_name SuspenseAudio
extends AudioStreamPlayer
## Música de suspenso procedural. Mezcla dron, latido y una batería que acelera
## con la velocidad real del dinosaurio.
## FIX: Mejor loop de batería con patrón más musical y transiciones suaves.

const MIX_RATE := 22050.0
const TAU_F := TAU

var _playback: AudioStreamGeneratorPlayback
var _sample_time := 0.0
var _intensity := 0.0
var _noise := 0.0
var _noise_seed := 0x13579BDF
var _speed_tension := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = 0.55
	stream = generator
	volume_db = -80.0
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback


func _process(delta: float) -> void:
	if _playback == null:
		_playback = get_stream_playback() as AudioStreamGeneratorPlayback
		if _playback == null:
			return
	var advancing := GameManager.state == GameManager.State.PLAYING
	if not GameConfig.SUSPENSE_ENABLED or not GameManager.audio_enabled or not advancing:
		volume_db = -80.0
		_intensity = move_toward(_intensity, 0.0, delta * 1.5)
		_fill_buffer()
		return
	var target := _target_intensity()
	_intensity = move_toward(_intensity, target, delta * 0.55)
	volume_db = lerpf(GameConfig.SUSPENSE_VOLUME_DB - 5.0, GameConfig.SUSPENSE_VOLUME_DB + 2.0, _intensity)
	_fill_buffer()


func _exit_tree() -> void:
	stop()
	_playback = null
	stream = null


func _target_intensity() -> float:
	var movement_factor := 1.0
	if Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left"):
		movement_factor = GameConfig.TURBO_FACTOR
	elif Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"):
		movement_factor = GameConfig.BRAKE_FACTOR
	var speed := GameManager.scroll_speed(movement_factor)
	_speed_tension = clampf((speed - 8.0) / 17.0, 0.0, 1.0)
	var intensity := 0.28 + _speed_tension * 0.68 + GameManager.night_amount() * 0.18
	var generator := get_tree().get_first_node_in_group("world_generator")
	var player := get_tree().get_first_node_in_group("player")
	if generator != null and player != null and generator.hole_active:
		var distance: float = float(generator.hole_x) - float(player.position.x)
		if distance > -2.0 and distance < 24.0:
			intensity = maxf(intensity, 1.0 - clampf(distance / 24.0, 0.0, 0.72))
	return clampf(intensity, 0.0, 1.0)


func _fill_buffer() -> void:
	var frames := _playback.get_frames_available()
	for _i in frames:
		var t := _sample_time
		var swell := 0.64 + 0.36 * sin(TAU_F * 0.075 * t)
		var drone := sin(TAU_F * 55.0 * t + 0.22 * sin(TAU_F * 0.11 * t)) * 0.18
		drone += sin(TAU_F * 58.2 * t) * 0.12
		drone += sin(TAU_F * 77.78 * t + 0.7) * 0.07
		drone += sin(TAU_F * 116.54 * t + sin(TAU_F * 0.19 * t)) * 0.045 \
				* smoothstep(0.48, 1.0, _intensity)
		var wind := _filtered_noise() * (0.025 + 0.035 * _intensity)
		var heartbeat := _heartbeat(t) * smoothstep(0.58, 1.0, _intensity)
		# V20.6: la batería suena desde el arranque (suave) y crece con la velocidad.
		var drums := _drum_kit(t) * lerpf(0.45, 1.0, smoothstep(0.0, 0.6, _speed_tension))
		var sample := (drone * swell + wind + heartbeat) * (0.38 + 0.62 * _intensity) + drums
		var left := clampf(sample + sin(TAU_F * 0.13 * t) * wind * 0.3, -0.72, 0.72)
		var right := clampf(sample - sin(TAU_F * 0.11 * t) * wind * 0.3, -0.72, 0.72)
		_playback.push_frame(Vector2(left, right))
		_sample_time += 1.0 / MIX_RATE


func _filtered_noise() -> float:
	_noise_seed = int((_noise_seed * 1103515245 + 12345) & 0x7fffffff)
	var raw := float(_noise_seed) / 1073741824.0 - 1.0
	_noise = lerpf(_noise, raw, 0.012)
	return _noise


func _heartbeat(t: float) -> float:
	var period := lerpf(1.38, 0.72, _intensity)
	var phase := fmod(t, period)
	var first := exp(-phase * 18.0) * sin(TAU_F * 47.0 * phase)
	var second_phase := maxf(phase - 0.19, 0.0)
	var second := 0.62 * exp(-second_phase * 21.0) * sin(TAU_F * 43.0 * second_phase) if phase >= 0.19 else 0.0
	return (first + second) * 0.22


# V20.6: batería más larga. Una frase de 8 compases (antes se repetía 1 compás) con
# variaciones de bombo, golpes fantasma, hi-hat abierto, platillo al iniciar la frase,
# redoble de toms en el último compás y un bajo que sigue la progresión La-Fa-Sol-Mi.
# Cada golpe se dispara en su paso de semicorchea y decae con su propio reloj, así no
# se corta al cambiar de paso (sin clics) aunque el tempo suba con la velocidad.
const PHRASE_BARS := 8
const KICK_A := "x.......x.x....."
const KICK_B := "x..x....x.....x."
const KICK_C := "x.....x.x..x...."
const SNARE := "....x.......x..."
const GHOST := ".......g.g....g."
const HAT_8 := "x.x.x.x.x.x.x.x."
const FILL := "....x...TTttMMss"          # T/t/M = toms agudo/medio/grave, s = redoble de caja
const BASS_ROOTS := [55.0, 43.65, 49.0, 41.2]   # La1, Fa1, Sol1, Mi1 (2 compases cada uno)
const BASS_GATE := "x..x..x.x..x..x."

var _step_pos := 0.0
var _step := -1
var _kick_age := 9.0
var _kick_gain := 0.0
var _snare_age := 9.0
var _snare_gain := 0.0
var _hat_age := 9.0
var _hat_gain := 0.0
var _hat_open := false
var _tom_age := 9.0
var _tom_freq := 140.0
var _crash_age := 9.0
var _bass_age := 9.0
var _bass_freq := 55.0
var _bass_phase := 0.0


func _hit(pattern: String, index: int) -> String:
	return pattern[index]


func _trigger_step(step: int) -> void:
	var in_bar := step % 16
	var bar := floori(step / 16.0) % PHRASE_BARS
	var fill_bar := bar == PHRASE_BARS - 1
	var tension := _speed_tension
	# Bombo: tres variaciones que se alternan a lo largo de la frase.
	var kick_pattern: String = KICK_A
	if bar % 4 == 1:
		kick_pattern = KICK_B
	elif bar % 4 == 3:
		kick_pattern = KICK_C
	if not fill_bar or in_bar < 8:
		if _hit(kick_pattern, in_bar) == "x":
			_kick_age = 0.0
			_kick_gain = 0.42 if in_bar == 0 else 0.34
	# Caja en 2 y 4, golpes fantasma suaves desde la mitad de la frase.
	if _hit(SNARE, in_bar) == "x":
		_snare_age = 0.0
		_snare_gain = 0.26
	elif bar >= 2 and _hit(GHOST, in_bar) == "g" and tension > 0.15:
		_snare_age = 0.0
		_snare_gain = 0.07
	# Redoble del último compás: toms descendentes y caja en semicorcheas.
	if fill_bar:
		var f := _hit(FILL, in_bar)
		if f == "T" or f == "t" or f == "M":
			_tom_age = 0.0
			_tom_freq = {"T": 196.0, "t": 147.0, "M": 110.0}[f]
		elif f == "s":
			_snare_age = 0.0
			_snare_gain = 0.2 + 0.04 * (in_bar - 13)
	# Hi-hat: corcheas; semicorcheas cuando hay tensión; abierto al final de compases impares.
	var hat_on := _hit(HAT_8, in_bar) == "x" or tension > 0.55
	if hat_on and not (fill_bar and in_bar >= 8):
		_hat_age = 0.0
		_hat_open = in_bar == 14 and bar % 2 == 1
		var accent := 1.0 if in_bar % 4 == 0 else (0.75 if in_bar % 2 == 0 else 0.5)
		_hat_gain = lerpf(0.06, 0.1, tension) * accent
	# Platillo al comenzar cada frase (y a mitad de frase con mucha velocidad).
	if in_bar == 0 and (bar == 0 or (bar == 4 and tension > 0.6)):
		_crash_age = 0.0
	# Bajo: raíz de la progresión, una nota por golpe de la plantilla.
	if _hit(BASS_GATE, in_bar) == "x" and not (fill_bar and in_bar >= 12):
		_bass_age = 0.0
		var root: float = BASS_ROOTS[floori(bar / 2.0) % BASS_ROOTS.size()]
		_bass_freq = root * (2.0 if in_bar == 11 else 1.0)


func _drum_kit(_t: float) -> float:
	var dt := 1.0 / MIX_RATE
	var bpm := lerpf(132.0, 210.0, _speed_tension)
	_step_pos += dt * bpm / 15.0          # 4 semicorcheas por negra
	if _step_pos >= 1.0 or _step < 0:
		_step_pos = fmod(_step_pos, 1.0)
		_step = (_step + 1) % (16 * PHRASE_BARS)
		_trigger_step(_step)
	_kick_age += dt
	_snare_age += dt
	_hat_age += dt
	_tom_age += dt
	_crash_age += dt
	_bass_age += dt

	var out := 0.0
	if _kick_age < 0.4:
		var kick_freq := lerpf(95.0, 46.0, clampf(_kick_age * 22.0, 0.0, 1.0))
		out += sin(TAU_F * kick_freq * _kick_age) * exp(-_kick_age * 15.0) * _kick_gain
	if _snare_age < 0.3:
		out += (_raw_noise() * 0.75 + sin(TAU_F * 190.0 * _snare_age) * 0.5) \
				* exp(-_snare_age * 24.0) * _snare_gain
	if _hat_age < 0.35:
		var decay := 9.0 if _hat_open else lerpf(70.0, 48.0, _speed_tension)
		out += _hp_noise() * exp(-_hat_age * decay) * _hat_gain
	if _tom_age < 0.35:
		var tom_freq := _tom_freq * lerpf(1.25, 1.0, clampf(_tom_age * 14.0, 0.0, 1.0))
		out += sin(TAU_F * tom_freq * _tom_age) * exp(-_tom_age * 11.0) * 0.3
	if _crash_age < 1.6:
		out += _hp_noise() * exp(-_crash_age * 2.6) * 0.07
	if _bass_age < 0.3:
		_bass_phase = fmod(_bass_phase + _bass_freq * dt, 1.0)
		var tone := sin(TAU_F * _bass_phase) + 0.35 * sin(TAU_F * 2.0 * _bass_phase) \
				+ 0.12 * sin(TAU_F * 3.0 * _bass_phase)
		out += tone * exp(-_bass_age * 9.0) * 0.16 * smoothstep(0.05, 0.4, _speed_tension + 0.2)
	return out * (0.62 + _speed_tension * 0.38)


var _hp_last := 0.0


## Ruido "brillante" (paso alto simple) para platillos y hi-hat.
func _hp_noise() -> float:
	var raw := _raw_noise()
	var hp := raw - _hp_last
	_hp_last = raw
	return hp * 0.6


func _raw_noise() -> float:
	_noise_seed = int((_noise_seed * 1103515245 + 12345) & 0x7fffffff)
	return float(_noise_seed) / 1073741824.0 - 1.0
