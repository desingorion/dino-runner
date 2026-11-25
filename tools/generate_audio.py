"""La Ruta Arcoiris. Ejecutar desde la raiz del proyecto: python tools/generate_audio.py.
Solo biblioteca estandar. 16 compases de 2/4 por tema; WAV PCM16 mono 22050 Hz.
Musica original sintetizada: motivo por grados 1-3-5-6-5-3-2-1.
"""
import wave
import struct
import math
import random

random.seed(7)
SR = 22050
PEAK = 10 ** (-3 / 20)
TAU = math.tau
TOTAL = 0
# archivo, bpm, raiz MIDI, timbre
THEMES = [
    ("01_pradera", 128, 60, 0),
    ("02_desierto", 136, 62, 1),
    ("03_agua", 144, 65, 2),
    ("04_hielo", 132, 67, 3),
    ("05_volcan", 152, 69, 4),
    ("06_fantasia", 160, 71, 5),
]

def tone(buf, start, duration, midi, gain, kind=0, wrap=False, bend=0):
    n = len(buf)
    begin = round(start * SR)
    length = max(2, round(duration * SR))
    freq = 440 * 2 ** ((midi - 69) / 12)
    phase = 0.0
    attack = min(0.012, duration * 0.12)
    release = min(0.09, duration * 0.35)
    for j in range(length):
        t = j / SR
        # ADSR: ataque suave, caida a sustain y liberacion sin bordes duros.
        env = min(1.0, t / attack) * min(1.0, (duration - t) / release)
        env *= 0.68 + 0.32 * math.exp(-t * 18)
        phase += TAU * freq * (2 ** (bend * t / duration / 12)) * (1 + 0.0018 * math.sin(TAU * 5 * t)) / SR
        s = math.sin(phase)
        if kind == 0: s = (s + 0.28 * math.sin(phase * 2)) / 1.28
        elif kind == 1: s = (s + 0.20 * math.sin(phase * 3)) / 1.2
        elif kind == 2: s = s * (0.8 + 0.2 * math.exp(-t * 22)) + 0.12 * math.sin(phase * 4) * math.exp(-t * 24)
        elif kind == 3: s = s * 0.8 + 0.2 * math.sin(phase * 3) * math.exp(-t * 12)
        elif kind == 4: s = (s + 0.15 * math.sin(phase * 2) + 0.08 * math.sin(phase * 3)) / 1.23
        elif kind == 5: s = s * 0.85 + 0.15 * math.sin(phase * 2)
        idx = begin + j
        if wrap: idx %= n
        elif idx >= n: break
        buf[idx] += gain * env * s

def drum(buf, start, kick, gain, wrap=True):
    begin = round(start * SR)
    length = int(SR * (0.15 if kick else 0.075))
    phase = 0.0
    low = 0.0
    for j in range(length):
        t = j / SR
        low = 0.82 * low + 0.18 * random.uniform(-1, 1)
        phase += TAU * (55 + 90 * math.exp(-t * 35)) / SR
        value = math.sin(phase) * math.exp(-t * 28) if kick else low * math.exp(-t * 48)
        value *= min(1, j / 70) * min(1, (length - j) / 100)
        idx = begin + j
        if wrap: idx %= len(buf)
        elif idx >= len(buf): break
        buf[idx] += gain * value

def echo(buf, delay, wrap):
    dry = buf[:]
    for mul, gain in [(1, 0.12), (2, 0.045)]:
        offset = round(delay * SR * mul)
        for i in range(len(buf)):
            src = i - offset
            if wrap or src >= 0:
                buf[i] += gain * dry[src % len(buf)]

def save(name, buf, loop=False):
    global TOTAL
    peak = max(abs(x) for x in buf) or 1
    samples = [max(-32767, min(32767, round(x / peak * PEAK * 32767))) for x in buf]
    if not loop:
        fade = min(220, len(samples) // 8)
        for i in range(fade):
            samples[i] = round(samples[i] * i / fade)
            samples[-1-i] = round(samples[-1-i] * i / fade)
    raw = struct.pack("<" + "h" * len(samples), *samples)
    with wave.open("assets/audio/" + name + ".wav", "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(raw)
    size = len(raw) + 44
    TOTAL += size
    jump = abs(samples[-1] - samples[0]) / 32768
    db = 20 * math.log10(max(abs(x) for x in samples) / 32767)
    print("%s.wav | %d bytes | %.3f s | %.3f dBFS | borde %.6f" % (name, size, len(buf)/SR, db, jump))
    if loop:
        assert size < 700000, "Loop excede 700 KB"
        if jump > 0.05: print("AVISO: salto de loop superior a 0.05")
        assert jump <= 0.05
    return size

def music(name, bpm, root, kind):
    beat = 60 / bpm
    buf = [0.0] * round(32 * beat * SR)
    # I - V - vi - IV, un acorde cada cuatro compases de 2/4.
    chords = [(0, 4, 7), (7, 11, 14), (9, 12, 16), (5, 9, 12)]
    motif = [0, 4, 7, 9, 7, 4, 2, 0]
    for bar in range(16):
        chord = chords[bar // 4]
        at = bar * 2 * beat
        energy = [0.80, 0.92, 1.0, 0.88][bar // 4]
        for note in chord:
            tone(buf, at, beat * 1.85, root - 12 + note, 0.045, 5, True)
        for b in range(2):
            tone(buf, at + b * beat, beat * 0.64, root - 24 + chord[0], 0.19, 5, True)
            drum(buf, at + b * beat, b == 0, 0.19 if b == 0 else 0.22)
        for step in range(4):
            tone(buf, at + step * beat / 2, beat * 0.43, root + 12 + motif[(bar * 4 + step) % 8], 0.16 * energy, kind, True)
            if bar >= 4: drum(buf, at + (step + 0.5) * beat / 2, False, 0.045)
    echo(buf, beat * 0.75, True)
    save("music_" + name, buf, True)

def effect(name, duration, notes, kind=3):
    buf = [0.0] * round(duration * SR)
    for start, length, note, gain, bend in notes:
        tone(buf, start, length, note, gain, kind, False, bend)
    echo(buf, 0.065, False)
    save(name, buf)

def main():
    for settings in THEMES: music(*settings)
    for name, pitch in [("coin", 84), ("coin_purple", 88), ("coin_gold", 91)]:
        effect(name, 0.34, [(0, 0.12, pitch, 0.5, 0), (0.085, 0.19, pitch + 7, 0.44, 0)])
    effect("jump", 0.30, [(0, 0.24, 60, 0.6, 17)], 0)
    effect("boost", 0.6, [(0, 0.48, 48, 0.55, 24), (0.12, 0.4, 55, 0.18, 24)], 2)
    effect("crash", 0.35, [(0, 0.16, 55, 0.4, -5), (0.12, 0.16, 60, 0.3, 0)], 0)
    effect("world", 0.9, [(i * 0.11, 0.28, n, 0.4, 0) for i, n in enumerate([72, 76, 79, 84, 88])])
    effect("start", 0.75, [(i * 0.14, 0.24, n, 0.4, 0) for i, n in enumerate([67, 72, 76, 79])])
    effect("success", 0.8, [(i * 0.12, 0.25, n, 0.4, 0) for i, n in enumerate([72, 76, 79, 84])])
    effect("jingle_mision", 3.6, [(i * 0.3, 0.45 if i < 7 else 1.1, n, 0.4, 0) for i, n in enumerate([72, 76, 79, 81, 79, 76, 79, 84])])
    effect("jingle_desbloqueo", 1.5, [(i * 0.18, 0.55, n, 0.4, 0) for i, n in enumerate([72, 79, 84, 88])])
    effect("jingle_fracaso", 1.25, [(i * 0.2, 0.36, n, 0.4, 0) for i, n in enumerate([67, 69, 72, 76])], 0)
    assert TOTAL < 5000000, "Audio excede 5 MB"
    print("TOTAL GENERADO: %d bytes; todos los limites cumplidos." % TOTAL)

if __name__ == "__main__":
    main()
