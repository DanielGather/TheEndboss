"""Erzeugt die Hintergrund-Loops und den Runenton (eigene Werke, keine fremden Aufnahmen).

Aufruf aus dem Projektordner: python tools/audio/make_music.py (braucht numpy und ffmpeg).
Alles ist ringförmig gerechnet: Töne, Hall und Rauschen laufen über das Ende in den Anfang,
deshalb sind die Loops nahtlos. Gleicher Startwert = gleiche Musik.
"""

import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
LOOP_S = 64
SIZE = RATE * LOOP_S
TIME = np.arange(SIZE) / RATE
BEAT_S = 0.8
OUT = Path("assets/audio")


def hz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def on_grid(freq):
    """Ganze Schwingungen je Loop, damit nichts knackt."""
    return round(freq * LOOP_S) / LOOP_S


def lfo(cycles, phase=0.0):
    return 0.5 + 0.5 * np.sin(2 * np.pi * (cycles * TIME / LOOP_S + phase))


def filtered_noise(rng, low, high):
    freqs = np.fft.rfftfreq(SIZE, 1 / RATE)
    spectrum = np.fft.rfft(rng.standard_normal(SIZE))
    shape = 1 / (1 + (low / np.maximum(freqs, 1e-3)) ** 4) / (1 + (freqs / high) ** 4)
    sound = np.fft.irfft(spectrum * shape, SIZE)
    return sound / np.max(np.abs(sound))


def place(target, sound, start_s, gain=1.0):
    index = (int(start_s * RATE) + np.arange(len(sound))) % SIZE
    np.add.at(target, index, sound * gain)


def drone(midi, partials, detune=0.12):
    total = np.zeros(SIZE)
    for number in range(1, partials + 1):
        for side, gain in ((-detune, 1.0), (detune, 0.45)):
            freq = on_grid(hz(midi) * number + side * number)
            total += gain * np.sin(2 * np.pi * freq * TIME + number * side * 9) / number**1.3
    return total / 2


def note_env(length, attack, release):
    env = np.ones(length)
    a = min(length, int(attack * RATE))
    r = min(length, int(release * RATE))
    env[:a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    env[length - r :] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(r) / r)
    return env


def pad(midi, seconds, vowel=((600, 120, 1.0), (1050, 160, 0.5), (2500, 300, 0.15))):
    """Chorartiger Ton: Teiltöne mit Vokalfarbe und leichtem Vibrato."""
    length = int(seconds * RATE)
    t = np.arange(length) / RATE
    base = hz(midi)
    total = np.zeros(length)
    for voice, cents in enumerate((-7, 0, 6)):
        f0 = base * 2 ** (cents / 1200)
        phase = 2 * np.pi * f0 * t + 0.25 * np.sin(2 * np.pi * (4.3 + 0.4 * voice) * t)
        for number in range(1, 26):
            freq = f0 * number
            if freq > 5000:
                break
            color = sum(g * np.exp(-(((freq - c) / (2 * w)) ** 2)) for c, w, g in vowel)
            total += (0.12 + color) / number**0.9 * np.sin(number * phase + voice)
    return total * note_env(length, 1.4, 2.2) / 6


def bell(midi, seconds=5.0, glassy=False):
    t = np.arange(int(seconds * RATE)) / RATE
    ratios = (1, 2.01, 3.9, 6.7) if glassy else (0.5, 1, 1.19, 1.5, 2.0, 2.74, 3.76)
    gains = (1, 0.35, 0.16, 0.05) if glassy else (0.5, 1, 0.5, 0.35, 0.4, 0.2, 0.1)
    total = np.zeros(len(t))
    for ratio, gain in zip(ratios, gains):
        total += gain * np.sin(2 * np.pi * hz(midi) * ratio * t) * np.exp(-t * (0.7 + ratio) * 5 / seconds * 0.6)
    return total * note_env(len(t), 0.004, 0.3) / 2


def drum(start_hz, end_hz, seconds, rng, noise=0.15):
    t = np.arange(int(seconds * RATE)) / RATE
    freq = end_hz + (start_hz - end_hz) * np.exp(-t * 18)
    body = np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t * 5 / seconds)
    hit = rng.standard_normal(len(t)) * np.exp(-t * 45)
    hit = np.convolve(hit, np.ones(24) / 24, mode="same")
    return (body + noise * hit * 5) * note_env(len(t), 0.002, 0.05)


def tick(rng, freq):
    t = np.arange(int(0.12 * RATE)) / RATE
    ring = np.sin(2 * np.pi * freq * t) * np.exp(-t * 70)
    return ring + 0.3 * rng.standard_normal(len(t)) * np.exp(-t * 260)


def drip(rng):
    t = np.arange(int(0.22 * RATE)) / RATE
    freq = rng.uniform(700, 1500) * (1 + 1.2 * t / 0.22)
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t * 26) * note_env(len(t), 0.004, 0.03)


def reverb(sound, seconds, rng, dark_hz=3500):
    """Ringförmiger Hall aus abklingendem Rauschen."""
    length = int(seconds * 2 * RATE)
    impulse = np.zeros(SIZE)
    tail = rng.standard_normal(length) * np.exp(-np.arange(length) / RATE * 3.45 / seconds)
    impulse[:length] = tail * note_env(length, 0.02, 0.2)
    freqs = np.fft.rfftfreq(SIZE, 1 / RATE)
    spectrum = np.fft.rfft(impulse) / np.sqrt(np.sum(impulse**2)) / (1 + (freqs / dark_hz) ** 2)
    return np.fft.irfft(np.fft.rfft(sound) * spectrum, SIZE)


def mix(dry, wet_source, seconds, wet, seed):
    channels = []
    for side in range(2):
        room = reverb(wet_source, seconds, np.random.default_rng(seed + side))
        channels.append(dry[side] + wet * room)
    return np.stack(channels)


def save_ogg(name, stereo, lufs):
    # Tiefbass unter 45 Hz verschluckt nur Platz.
    freqs = np.fft.rfftfreq(SIZE, 1 / RATE)
    stereo = np.fft.irfft(np.fft.rfft(stereo) / (1 + (45 / np.maximum(freqs, 1e-3)) ** 4), SIZE)
    stereo = 0.7 * stereo / np.max(np.abs(stereo))
    gain = 10 ** ((lufs - measure(stereo)) / 20)
    stereo = np.tanh(stereo * gain)
    target = OUT / name
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        raw = Path(folder) / "loop.wav"
        write_wav(raw, stereo)
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-c:a", "libvorbis", "-q:a", "4",
             "-map_metadata", "-1", "-bitexact", target],
            check=True,
        )


def measure(stereo):
    with tempfile.TemporaryDirectory() as folder:
        raw = Path(folder) / "m.wav"
        write_wav(raw, stereo)
        log = subprocess.run(
            ["ffmpeg", "-hide_banner", "-nostats", "-i", raw, "-af", "ebur128", "-f", "null", "-"],
            capture_output=True, text=True, check=True,
        ).stderr
    return float(log.split("Integrated loudness:")[1].split("I:")[1].split("LUFS")[0])


def write_wav(path, channels):
    channels = np.atleast_2d(channels)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(len(channels))
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((np.clip(channels.T, -1, 1) * 32767).astype("<i2").tobytes())


def dungeon():
    """Gruft: Drone auf D, Wind, Tropfen, ferne Schläge, selten eine Glocke."""
    rng = np.random.default_rng(11)
    bed = 0.5 * drone(38, 6) * (0.55 + 0.45 * lfo(5)) + 0.35 * drone(45, 4) * lfo(3, 0.3)
    bed += 0.25 * drone(26, 5)
    wind = filtered_noise(rng, 180, 700) * (0.15 + 0.85 * lfo(4, 0.1) * lfo(7, 0.6))
    air = filtered_noise(rng, 900, 2600) * lfo(6, 0.4) ** 3
    events = np.zeros(SIZE)
    for start, chord in ((0, (50, 57, 65)), (16, (46, 53, 62)), (32, (43, 50, 58)), (48, (45, 52, 61))):
        for midi in chord:
            place(events, pad(midi, 19.0), start - 1, 0.2)
    for moment in np.sort(rng.uniform(0, LOOP_S, 26)):
        place(events, drip(rng), moment, rng.uniform(0.12, 0.35))
    for moment in (7.3, 21.9, 38.4, 55.2):
        place(events, drum(95, 42, 1.8, rng), moment, 0.45)
    for moment, midi in ((12.0, 62), (28.5, 65), (44.0, 57), (59.0, 61)):
        place(events, bell(midi + 12, 6.0), moment, 0.4)
    dry = [
        0.16 * bed + 0.55 * wind + 0.16 * air + 0.9 * events,
        0.16 * bed + 0.55 * np.roll(wind, 9000) + 0.16 * np.roll(air, RATE) + 0.9 * events,
    ]
    save_ogg("ambience/dungeon_crypt.ogg", mix(dry, events + 0.1 * wind, 4.0, 0.7, 21), -27)


ROOTS = ((37, (49, 56, 64)), (33, (45, 52, 61)), (42, (49, 54, 57)), (38, (50, 57, 66)), (32, (44, 51, 60)))
MOTIF = (73, 76, 80, 78, 76, 74, 73, 68)


def archive(is_dark):
    """Archiv in Cis (phrygisch): 20 Takte, Chor, Glasmotiv, Uhrwerk. Dunkel: Trommeln und Bass."""
    rng = np.random.default_rng(31)
    beds = np.zeros(SIZE)
    events = np.zeros(SIZE)
    dry_only = np.zeros(SIZE)
    part_s = 16 * BEAT_S
    for part, (root, chord) in enumerate(ROOTS):
        start = part * part_s
        for midi in (root, root + 7):
            place(beds, pad(midi, part_s + 2, ((200, 120, 1.0), (500, 200, 0.4))), start - 1, 0.5)
        for midi in chord + ((chord[0] + 13,) if is_dark else ()):
            place(events, pad(midi, part_s + 2), start - 1, 0.24)
        for step, midi in enumerate(MOTIF):
            if is_dark and step % 2:
                continue
            octave = -12 if is_dark else 0
            offset = (root - 37) if part in (1, 4) else 0
            place(events, bell(midi + offset + octave, 4.0, True), start + (step * 2 + 1) * BEAT_S, 0.5)
    for beat in range(80):
        if beat % 2 == 0 or is_dark:
            place(dry_only, tick(rng, 2100 if beat % 4 else 1500), beat * BEAT_S, 0.3 if is_dark else 0.16)
    if is_dark:
        for bar in range(20):
            for beat, gain in ((0, 1.0), (0.5, 0.35), (2, 0.8), (2.75, 0.4), (3, 0.6)):
                place(events, drum(120, 46, 1.1, rng, 0.3), (bar * 4 + beat) * BEAT_S, 0.75 * gain)
            if bar % 4 == 3:
                for step in range(8):
                    place(events, drum(170, 80, 0.5, rng, 0.4), (bar * 4 + 2 + step / 4) * BEAT_S, 0.08 + 0.05 * step)
        for eighth in range(160):
            root = ROOTS[min(4, eighth // 32)][0]
            midi = root + (0, 0, 12, 0, 1, 0, 7, 0)[eighth % 8]
            length = int(0.36 * RATE)
            t = np.arange(length) / RATE
            tone = sum(np.sin(2 * np.pi * hz(midi) * n * t) / n for n in range(1, 8))
            place(dry_only, tone * np.exp(-t * 6) * note_env(length, 0.006, 0.05), eighth * BEAT_S / 2, 0.2)
    else:
        for moment, midi in ((0.0, 49), (2 * part_s, 45), (4 * part_s, 44)):
            place(events, bell(midi, 8.0), moment, 0.2)
        for moment in np.sort(rng.uniform(0, LOOP_S, 12)):
            rustle = rng.standard_normal(int(0.5 * RATE))
            rustle = np.diff(rustle, prepend=0) * note_env(len(rustle), 0.18, 0.25)
            place(events, rustle, moment, 0.05)
    bed = 0.3 * beds * (0.8 + 0.2 * lfo(5)) + 0.04 * drone(25, 5)
    dry = [bed + 0.55 * events + dry_only, bed + 0.55 * events + np.roll(dry_only, 300)]
    name = "ambience/archivist_dark.ogg" if is_dark else "ambience/archivist.ogg"
    save_ogg(name, mix(dry, events, 3.2, 0.6, 41), -22 if is_dark else -25)


def rune_tone():
    tone = bell(69, 1.4, True)
    write_wav(OUT / "archivist/rune_lit.wav", 0.7 * tone / np.max(np.abs(tone)))


if __name__ == "__main__":
    dungeon()
    archive(False)
    archive(True)
    rune_tone()
