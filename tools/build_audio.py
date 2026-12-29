"""Compone la musica y los efectos de sonido del juego (chiptune de 8 bits).

Uso:
    python tools/build_audio.py assets/audio
Todo se sintetiza aqui con ondas cuadradas, triangulares y ruido, sin muestras
externas: el audio es 100% original. Cada tema es un bucle sin cortes de 16
compases (una parte A y una parte B) armado sobre una progresion de acordes,
con melodia, bajo, arpegio y bateria. Escribe .ogg (con ffmpeg).
Requiere numpy y ffmpeg.
"""
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 32000
NOTE_INDEX = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
CHORD_SHAPES = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "maj7": [0, 4, 7, 11], "m7": [0, 3, 7, 10], "sus": [0, 5, 7]}


# --- Sintesis -----------------------------------------------------------------

def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def envelope(n, attack=0.005, decay=0.08, sustain=0.6, release=0.05):
    env = np.ones(n) * sustain
    a, d, r = int(attack * RATE), int(decay * RATE), int(release * RATE)
    a, d, r = min(a, n), min(d, max(n - a, 0)), min(r, n)
    if a:
        env[:a] = np.linspace(0, 1, a)
    if d:
        env[a:a + d] = np.linspace(1, sustain, d)
    if r:
        env[n - r:] *= np.linspace(1, 0, r)
    return env


def square(f, n, duty=0.5, vibrato=0.0):
    t = np.arange(n) / RATE
    phase = np.cumsum(np.full(n, f) * (1 + vibrato * np.sin(2 * np.pi * 5.5 * t))) / RATE
    return np.where((phase % 1.0) < duty, 1.0, -1.0)


def triangle(f, n):
    phase = (np.arange(n) * f / RATE) % 1.0
    return 4 * np.abs(phase - 0.5) - 1


def noise(n, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def sweep(f0, f1, n, wave_fn="square", duty=0.5):
    f = np.geomspace(max(f0, 1), max(f1, 1), n)
    phase = np.cumsum(f) / RATE
    if wave_fn == "triangle":
        return 4 * np.abs((phase % 1.0) - 0.5) - 1
    if wave_fn == "sine":
        return np.sin(2 * np.pi * phase)
    return np.where((phase % 1.0) < duty, 1.0, -1.0)


def lowpass(x, amount=0.2):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += amount * (v - acc)
        y[i] = acc
    return y


# --- Bateria --------------------------------------------------------------------

def kick(n):
    m = min(n, int(0.16 * RATE))
    out = np.zeros(n)
    out[:m] = sweep(150, 45, m, "sine") * np.exp(-np.linspace(0, 6, m))
    return out


def snare(n, seed=1):
    m = min(n, int(0.14 * RATE))
    out = np.zeros(n)
    out[:m] = (0.7 * noise(m, seed) + 0.3 * sweep(240, 160, m, "triangle")) * np.exp(-np.linspace(0, 7, m))
    return out


def hat(n, seed=2):
    m = min(n, int(0.04 * RATE))
    out = np.zeros(n)
    hp = noise(m, seed)
    hp = hp - lowpass(hp, 0.5)
    out[:m] = hp * np.exp(-np.linspace(0, 8, m))
    return out


# --- Composicion ------------------------------------------------------------------

def parse_chord(name):
    root = name[:2] if len(name) > 1 and name[1] == "#" else name[:1]
    shape = name[len(root):]
    return NOTE_INDEX[root], CHORD_SHAPES[shape]


def melody_for(chords, scale, rng, octave, density):
    """Melodia de 2 frases parecidas: notas del acorde en tiempos fuertes y de la
    escala en los debiles, con un motivo ritmico que se repite."""
    rhythms = [
        [1, 0, 1, 1, 0, 1, 1, 0],
        [1, 1, 0, 1, 1, 0, 1, 0],
        [1, 0, 0, 1, 1, 1, 0, 1],
        [1, 0, 1, 0, 1, 1, 1, 0],
    ]
    motif = rhythms[rng.integers(len(rhythms))]
    alt = rhythms[rng.integers(len(rhythms))]
    notes = []
    prev = 0
    for bar, chord in enumerate(chords):
        root, shape = parse_chord(chord)
        pattern = motif if bar % 4 != 3 else alt
        bar_notes = []
        for step in range(8):
            if pattern[step] == 0 or rng.random() > density + 0.25:
                bar_notes.append(None)
                continue
            if step % 2 == 0:
                pool = [root + s for s in shape]
            else:
                pool = [s for s in scale]
            candidates = [p % 12 + 12 * k for p in pool for k in range(0, 2)]
            candidates.sort(key=lambda c: abs(c - prev) + rng.random() * 3)
            pick = candidates[0] if rng.random() < 0.7 else candidates[min(1, len(candidates) - 1)]
            prev = pick
            bar_notes.append(octave * 12 + pick)
        # Final de frase: la tonica del acorde, larga.
        if bar % 4 == 3:
            bar_notes[6] = octave * 12 + root
            bar_notes[7] = "hold"
        notes.append(bar_notes)
    return notes


def render_song(spec, seed):
    bpm = spec["bpm"]
    step = 60.0 / bpm / 2          # corcheas
    step_n = int(step * RATE)
    bars = spec["chords"] * 2       # parte A y parte B
    total = step_n * 8 * len(bars)
    tail = int(1.0 * RATE)
    mix = np.zeros(total + tail)
    rng = np.random.default_rng(seed)
    scale = [(spec["key"] + s) % 12 for s in spec["scale"]]
    melody_a = melody_for(spec["chords"], scale, rng, spec["lead_octave"], spec["density"])
    melody_b = melody_for(spec["chords"], scale, rng, spec["lead_octave"] + (1 if spec.get("lift") else 0), spec["density"])
    melody = melody_a + melody_b

    def add(buf, at, gain):
        end = min(at + len(buf), len(mix))
        mix[at:end] += buf[:end - at] * gain

    for bar, chord in enumerate(bars):
        root, shape = parse_chord(chord)
        bar_start = bar * step_n * 8
        # Bajo (triangulo): tonica y quinta.
        for s in range(8):
            if spec["bass"] == "walk" or s % 2 == 0:
                note = (spec["bass_octave"] * 12 + root + ([0, 7, 12, 7][(s // 2) % 4] if spec["bass"] == "walk" else (0 if s % 4 == 0 else 7)))
                n = int(step_n * (0.9 if spec["bass"] == "walk" else 1.8))
                add(triangle(freq(note), n) * envelope(n, 0.003, 0.05, 0.8, 0.03), bar_start + s * step_n, spec["mix"]["bass"])
        # Arpegio (cuadrada fina).
        if spec["mix"]["arp"] > 0:
            chord_notes = [root + i for i in shape]
            for s in range(16):
                note = spec["arp_octave"] * 12 + chord_notes[s % len(chord_notes)]
                n = int(step_n / 2)
                add(square(freq(note), n, 0.125) * envelope(n, 0.002, 0.04, 0.3, 0.02), bar_start + s * (step_n // 2), spec["mix"]["arp"])
        # Pad suave con el acorde (para los temas lentos).
        if spec["mix"].get("pad", 0) > 0:
            n = step_n * 8
            pad = sum(triangle(freq(spec["arp_octave"] * 12 + root + i), n) for i in shape) / len(shape)
            add(pad * envelope(n, 0.3, 0.5, 0.7, 0.4), bar_start, spec["mix"]["pad"])
        # Melodia.
        bar_notes = melody[bar]
        for s, note in enumerate(bar_notes):
            if note is None or note == "hold":
                continue
            length = 1
            k = s + 1
            while k < 8 and (bar_notes[k] is None or bar_notes[k] == "hold") and length < 3:
                length += 1
                k += 1
            n = int(step_n * length * 0.92)
            wave_fn = triangle(freq(note), n) if spec["lead"] == "triangle" else square(freq(note), n, spec["lead_duty"], 0.004)
            add(wave_fn * envelope(n, 0.004, 0.1, 0.55, 0.06), bar_start + s * step_n, spec["mix"]["lead"])
        # Bateria.
        if spec["drums"]:
            pattern = spec["drums"]
            for s in range(8):
                at = bar_start + s * step_n
                if pattern[0][s] == "x":
                    add(kick(step_n * 2), at, spec["mix"]["drums"])
                if pattern[1][s] == "x":
                    add(snare(step_n * 2, seed + s), at, spec["mix"]["drums"] * 0.8)
                if pattern[2][s] == "x":
                    add(hat(step_n, seed + s + 9), at, spec["mix"]["drums"] * 0.5)
    # Bucle sin corte: la cola final se suma al principio.
    mix[:tail] += mix[total:total + tail]
    return mix[:total]


def normalize(x, peak=0.85):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def write_ogg(samples, path):
    data = (np.clip(samples, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "4", str(path)], check=True)
    Path(wav_path).unlink()


MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]
DORIAN = [0, 2, 3, 5, 7, 9, 10]
DRIVE = ["x...x...", "..x...x.", "xxxxxxxx"]
BOUNCE = ["x..x.x..", "..x...x.", "x.x.x.x."]
HALF = ["x.......", "....x...", "x.x.x.x."]
SOFT = ["x.......", "........", "..x...x."]

SONGS = {
    "menu": {"bpm": 112, "key": 0, "scale": MAJOR, "chords": ["C", "G", "Am", "F", "C", "G", "F", "G"], "lead": "square", "lead_duty": 0.25,
             "lead_octave": 5, "arp_octave": 5, "bass_octave": 3, "bass": "root", "density": 0.55, "drums": BOUNCE,
             "mix": {"lead": 0.32, "bass": 0.45, "arp": 0.1, "drums": 0.35}},
    "pradera": {"bpm": 136, "key": 7, "scale": MAJOR, "chords": ["G", "D", "Em", "C", "G", "D", "C", "D"], "lead": "square", "lead_duty": 0.5,
                "lead_octave": 5, "arp_octave": 5, "bass_octave": 3, "bass": "walk", "density": 0.6, "drums": BOUNCE, "lift": True,
                "mix": {"lead": 0.28, "bass": 0.45, "arp": 0.09, "drums": 0.38}},
    "lava": {"bpm": 124, "key": 2, "scale": MINOR, "chords": ["Dm", "A#", "C", "Dm", "Dm", "A#", "G", "A"], "lead": "square", "lead_duty": 0.25,
             "lead_octave": 5, "arp_octave": 4, "bass_octave": 2, "bass": "walk", "density": 0.55, "drums": DRIVE,
             "mix": {"lead": 0.3, "bass": 0.55, "arp": 0.08, "drums": 0.42}},
    "cielo": {"bpm": 100, "key": 5, "scale": MAJOR, "chords": ["Fmaj7", "Am7", "A#maj7", "C", "Fmaj7", "Dm7", "A#maj7", "C"], "lead": "triangle",
              "lead_duty": 0.5, "lead_octave": 5, "arp_octave": 5, "bass_octave": 3, "bass": "root", "density": 0.5, "drums": HALF,
              "mix": {"lead": 0.5, "bass": 0.4, "arp": 0.12, "drums": 0.25, "pad": 0.12}},
    "lago": {"bpm": 92, "key": 9, "scale": DORIAN, "chords": ["Am7", "Fmaj7", "C", "G", "Am7", "Fmaj7", "Dm7", "Em"], "lead": "triangle",
             "lead_duty": 0.5, "lead_octave": 5, "arp_octave": 5, "bass_octave": 3, "bass": "root", "density": 0.45, "drums": SOFT,
             "mix": {"lead": 0.5, "bass": 0.4, "arp": 0.14, "drums": 0.22, "pad": 0.14}},
    "cumbre": {"bpm": 144, "key": 4, "scale": MINOR, "chords": ["Em", "C", "G", "D", "Em", "C", "Am", "B"], "lead": "square", "lead_duty": 0.25,
               "lead_octave": 5, "arp_octave": 5, "bass_octave": 2, "bass": "walk", "density": 0.65, "drums": DRIVE, "lift": True,
               "mix": {"lead": 0.28, "bass": 0.5, "arp": 0.1, "drums": 0.42}},
    "intro": {"bpm": 78, "key": 9, "scale": MINOR, "chords": ["Am", "F", "C", "G", "Am", "F", "Dm", "E"], "lead": "triangle", "lead_duty": 0.5,
              "lead_octave": 5, "arp_octave": 4, "bass_octave": 3, "bass": "root", "density": 0.4, "drums": None,
              "mix": {"lead": 0.5, "bass": 0.4, "arp": 0.1, "drums": 0.0, "pad": 0.18}},
    "ending": {"bpm": 96, "key": 0, "scale": MAJOR, "chords": ["F", "G", "Em", "Am", "F", "G", "C", "C"], "lead": "square", "lead_duty": 0.5,
               "lead_octave": 5, "arp_octave": 5, "bass_octave": 3, "bass": "root", "density": 0.5, "drums": HALF, "lift": True,
               "mix": {"lead": 0.3, "bass": 0.42, "arp": 0.1, "drums": 0.28, "pad": 0.12}},
}


# --- Jingles y efectos --------------------------------------------------------------

def notes_line(sequence, duty=0.5, gain=1.0, wave_fn="square"):
    """sequence: lista de (midi o None, segundos)."""
    parts = []
    for note, seconds in sequence:
        n = int(seconds * RATE)
        if note is None:
            parts.append(np.zeros(n))
            continue
        w = triangle(freq(note), n) if wave_fn == "triangle" else square(freq(note), n, duty)
        parts.append(w * envelope(n, 0.003, 0.06, 0.6, 0.04) * gain)
    return np.concatenate(parts)


def jingle_clear():
    lead = notes_line([(67, .1), (72, .1), (76, .1), (79, .2), (76, .1), (79, .5)], 0.25)
    bass = notes_line([(48, .3), (52, .3), (55, .5)], wave_fn="triangle")
    out = np.zeros(max(len(lead), len(bass)) + RATE // 2)
    out[:len(lead)] += lead * 0.5
    out[:len(bass)] += bass * 0.6
    return out


def jingle_gameover():
    lead = notes_line([(67, .25), (66, .25), (65, .25), (64, .6), (None, .1), (60, .8)], 0.5)
    bass = notes_line([(43, .5), (41, .5), (36, 1.2)], wave_fn="triangle")
    out = np.zeros(max(len(lead), len(bass)) + RATE // 2)
    out[:len(lead)] += lead * 0.45
    out[:len(bass)] += bass * 0.6
    return out


def sfx():
    s = {}
    n = int(0.16 * RATE)
    s["jump"] = sweep(260, 720, n, "square", 0.5) * envelope(n, 0.002, 0.05, 0.5, 0.05) * 0.5
    a, b = int(0.06 * RATE), int(0.16 * RATE)
    s["coin"] = np.concatenate([square(freq(83), a, 0.25), square(freq(88), b, 0.25) * np.exp(-np.linspace(0, 4, b))]) * 0.45
    n = int(0.14 * RATE)
    s["stomp"] = (sweep(420, 90, n, "square", 0.5) * 0.6 + noise(n, 3) * 0.3) * np.exp(-np.linspace(0, 5, n)) * 0.6
    n = int(0.35 * RATE)
    s["hurt"] = sweep(600, 150, n, "square", 0.5) * (0.6 + 0.4 * square(18, n)) * envelope(n, 0.002, 0.1, 0.6, 0.1) * 0.45
    n = int(0.7 * RATE)
    s["fall"] = sweep(700, 80, n, "square", 0.25) * envelope(n, 0.002, 0.2, 0.6, 0.2) * 0.45
    n = int(0.4 * RATE)
    s["splash"] = lowpass(noise(n, 4), 0.35) * np.exp(-np.linspace(0, 4, n)) * 0.9
    n = int(0.12 * RATE)
    s["stroke"] = sweep(300, 520, n, "sine") * np.exp(-np.linspace(0, 5, n)) * 0.45
    n = int(0.35 * RATE)
    s["fireball"] = (lowpass(noise(n, 5), 0.25) * 0.7 + sweep(120, 300, n, "triangle") * 0.3) * envelope(n, 0.05, 0.1, 0.6, 0.15) * 0.7
    s["flag"] = notes_line([(72, .07), (74, .07), (76, .07), (77, .07), (79, .07), (81, .07), (83, .07), (84, .25)], 0.25, 0.45)
    n = int(1.4 * RATE)
    shimmer = sum(triangle(freq(m), n) for m in (72, 76, 79, 84)) / 4
    s["beacon"] = (shimmer * (0.7 + 0.3 * np.sin(np.linspace(0, 40, n))) + lowpass(noise(n, 6), 0.1) * 0.3) * envelope(n, 0.1, 0.4, 0.6, 0.6) * 0.7
    n = int(0.035 * RATE)
    s["ui_move"] = square(freq(84), n, 0.25) * np.exp(-np.linspace(0, 4, n)) * 0.3
    s["ui_select"] = notes_line([(79, .05), (86, .1)], 0.25, 0.35)
    s["pause"] = notes_line([(76, .05), (72, .05), (79, .1)], 0.5, 0.3)
    n = int(0.45 * RATE)
    s["crumble"] = lowpass(noise(n, 7), 0.15) * (0.6 + 0.4 * square(25, n)) * envelope(n, 0.01, 0.2, 0.5, 0.15) * 0.8
    n = int(0.2 * RATE)
    s["hop"] = sweep(180, 360, n, "triangle") * np.exp(-np.linspace(0, 6, n)) * 0.35
    return s


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
    (out / "music").mkdir(parents=True, exist_ok=True)
    (out / "sfx").mkdir(parents=True, exist_ok=True)
    for i, (name, spec) in enumerate(SONGS.items()):
        write_ogg(normalize(render_song(spec, seed=11 + i * 7), 0.8), out / "music" / f"{name}.ogg")
    write_ogg(normalize(jingle_clear(), 0.8), out / "music" / "clear.ogg")
    write_ogg(normalize(jingle_gameover(), 0.8), out / "music" / "gameover.ogg")
    for name, samples in sfx().items():
        # Desvanecido de 5 ms al final para que ningun efecto corte en seco.
        fade = min(len(samples), int(0.005 * RATE))
        samples = samples.copy()
        samples[-fade:] *= np.linspace(1, 0, fade)
        write_ogg(np.clip(samples, -1, 1), out / "sfx" / f"{name}.ogg")
    print("audio generado en", out)


if __name__ == "__main__":
    main()
