"""Makes the app's 8-bit sound effects (WAV) and background music (Ogg Vorbis) in assets/sounds/.

The music needs soundfile and numpy, in backend/requirements-dev.txt.

Run from anywhere:  python mobile-app/tools/make_sounds.py
"""

import math
import random
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def tone(seconds, start, end=None, duty=0.5, volume=0.5, fade=1.0, shape="square", vibrato=0.0):
    """A square, triangle or noise voice sliding from `start` to `end` Hz.

    `fade` is how much of the volume is gone by the end (0: none, 1: all).
    `vibrato` wobbles the pitch six times a second, by that part of it.
    """
    end = start if end is None else end
    count = int(RATE * seconds)
    noise = random.Random(14)  # the same file every time
    samples, phase, held = [], 0.0, 0.0
    for i in range(count):
        part = i / count
        frequency = start * (end / start) ** part
        frequency *= 1.0 + vibrato * math.sin(2.0 * math.pi * 6.0 * i / RATE)
        before = phase
        phase = (phase + frequency / RATE) % 1.0
        if shape == "noise":
            if phase < before:  # a new random step once a cycle, as old sound chips did
                held = noise.uniform(-1.0, 1.0)
            value = held
        elif shape == "triangle":
            value = 4.0 * abs(phase - 0.5) - 1.0
        else:
            value = 1.0 if phase < duty else -1.0
        # A very short rise and fall, so that nothing pops.
        edge = min(1.0, i / (RATE * 0.003), (count - i) / (RATE * 0.006))
        samples.append(value * volume * (1.0 - fade * part) * edge)
    return samples


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def mix(first, second):
    length = max(len(first), len(second))
    first = first + [0.0] * (length - len(first))
    second = second + [0.0] * (length - len(second))
    return [a + b for a, b in zip(first, second)]


def notes(frequencies, seconds, last, **voice):
    """A run of notes; the last one rings for `last` seconds and dies away."""
    samples = []
    for frequency in frequencies[:-1]:
        samples += tone(seconds, frequency, fade=0.2, **voice)
    return samples + tone(last, frequencies[-1], fade=1.0, **voice)


def bark():
    """Two small "arf"s: a quick rise and fall in pitch, with a little grit."""
    def arf(volume):
        voice = tone(0.035, 330, 620, duty=0.25, volume=volume, fade=0.0) \
            + tone(0.085, 620, 250, duty=0.25, volume=volume, fade=0.7)
        return mix(voice, tone(0.05, 2400, 900, shape="noise", volume=volume * 0.35))
    return arf(0.4) + silence(0.05) + arf(0.34)


SOUNDS = {
    "click": lambda: tone(0.035, 660, 520, shape="triangle", volume=0.45),
    "bark": bark,
    "jump": lambda: tone(0.16, 260, 780, duty=0.25, volume=0.3, fade=0.6),
    "pickup": lambda: notes([988, 1319], 0.06, 0.2, volume=0.28),
    "shoot": lambda: tone(0.13, 1500, 220, duty=0.125, volume=0.3, fade=0.8),
    "match": lambda: notes([523, 659, 784, 1047], 0.07, 0.24, duty=0.25, volume=0.3),
    "hit": lambda: mix(tone(0.22, 1800, 200, shape="noise", volume=0.4),
                       tone(0.18, 180, 60, volume=0.3)),
    # The pause lets a crash be heard first.
    "gameover": lambda: silence(0.25) + notes([392, 330, 262, 196], 0.14, 0.45, duty=0.5, volume=0.26),
}


# ---------- Background music ----------
# Original tunes. Each is eight bars of four beats: a note is (name, beats), "-" is a rest.

def pitch(name):
    """The frequency of a note such as "C4", "F#5" or "Bb3"."""
    step = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}[name[0]]
    step += {"#": 1, "b": -1}.get(name[1:-1], 0)
    return 440.0 * 2.0 ** ((step + 12 * (int(name[-1]) - 4)) / 12.0)


def line(text):
    """"C5 E5:2 -:0.5" as a list of notes; a note lasts one beat unless it says otherwise."""
    return [(name, float(beats or 1)) for name, _, beats in (word.partition(":") for word in text.split())]


def song(bpm, voices, drums=(), echo=0.0):
    """Mixes the voices into one seamless loop.

    Whatever rings past the end (the echo) carries over to the start, so the join is not heard.
    """
    beat = 60.0 / bpm
    length = round(32 * beat * RATE)
    length += length % 2
    loop = [0.0] * length

    def put(samples, at, gain=1.0):
        start = round(at * beat * RATE)
        for i, value in enumerate(samples):
            loop[(start + i) % length] += value * gain

    for notes_of, voice in voices:
        voice = dict(voice)
        detune = voice.pop("detune", 1.0)  # a little off pitch, to thicken another voice
        assert sum(beats for _, beats in notes_of) == 32, "a voice is not eight bars long"
        at = 0.0
        for name, beats in notes_of:
            if name != "-":
                samples = tone(beats * beat * 0.92, pitch(name) * detune, **voice)
                put(samples, at)
                if echo:
                    put(samples, at + 0.75, echo)
            at += beats
    for every, offset, voice in drums:
        hit = tone(**voice)
        at = offset
        while at < 32:
            put(hit, at)
            at += every
    return loop


def menu_parts():
    """The tune of the menu: its melody and bass, shared by both versions."""
    melody = line("E5 G5 C6 G5  A5:1.5 G5:0.5 E5:2  F5 A5 C6 A5  G5:3 -  "
                  "E5 G5 C6 G5  A5:1.5 B5:0.5 C6:2  A5 F5 D5 F5  E5:1.5 D5:0.5 C5:2")
    bass = line("C3 G3 C3 G3  A2 E3 A2 E3  F2 C3 F2 C3  G2 D3 G2 D3  "
                "C3 G3 C3 G3  A2 E3 A2 E3  F2 C3 G2 D3  C3 G3 C3:2")
    return melody, bass


def bgm_menu():
    """Soft and cheerful: C, Am, F, G."""
    melody, bass = menu_parts()
    return song(112, [(melody, dict(duty=0.25, volume=0.2, fade=0.6)),
                      (bass, dict(shape="triangle", volume=0.24, fade=0.5))])


def bgm_menu_space():
    """The same notes and pace as bgm_menu, in a synth voice: a thin wobbling lead doubled
    slightly off pitch, a soft square bass and an echo."""
    melody, bass = menu_parts()
    lead = dict(duty=0.125, fade=0.6, vibrato=0.012)
    return song(112, [(melody, dict(lead, volume=0.13)),
                      (melody, dict(lead, volume=0.08, detune=1.008)),
                      (bass, dict(duty=0.25, volume=0.09, fade=0.7))], echo=0.35)


def arcade_parts():
    """The tune of the action games: its melody and bass, shared by both versions."""
    melody = line("A4:0.5 C5:0.5 E5:0.5 A5:0.5 G5 E5  F5:0.5 A5:0.5 C6:0.5 A5:0.5 F5 A5  "
                  "G5:0.5 E5:0.5 C5:0.5 E5:0.5 G5 C6  B5:0.5 G5:0.5 D5:0.5 G5:0.5 B5:2  "
                  "A5 E5:0.5 A5:0.5 C6 B5:0.5 A5:0.5  F5 C5:0.5 F5:0.5 A5 G5:0.5 F5:0.5  "
                  "E5:0.5 G5:0.5 C6 G5:0.5 E5:0.5 G5  D5:0.5 G5:0.5 B5:0.5 D6:0.5 B5 G#5")
    bass = []
    for root, octave in [chord.split() for chord in ["A2 A3", "F2 F3", "C3 C4", "G2 G3"] * 2]:
        bass += [(root, 0.5), (octave, 0.5)] * 4
    return melody, bass


def bgm_arcade():
    """Quick and playful: Am, F, C, G, with a bouncing bass and drums."""
    melody, bass = arcade_parts()
    drums = [(1.0, 0.5, dict(seconds=0.03, start=7000, shape="noise", volume=0.09)),
             (2.0, 1.0, dict(seconds=0.08, start=1800, end=500, shape="noise", volume=0.14))]
    return song(150, [(melody, dict(duty=0.5, volume=0.16, fade=0.5)),
                      (bass, dict(shape="triangle", volume=0.24, fade=0.6))], drums)


def bgm_arcade_space():
    """The same notes and pace as bgm_arcade, in a synth voice: a thin wobbling lead doubled
    slightly off pitch, a square bass, an echo and laser zaps for drums."""
    melody, bass = arcade_parts()
    drums = [(1.0, 0.5, dict(seconds=0.04, start=5200, end=1400, duty=0.125, volume=0.035)),
             (2.0, 1.0, dict(seconds=0.11, start=900, end=90, duty=0.25, volume=0.09))]
    lead = dict(duty=0.125, fade=0.5, vibrato=0.012)
    return song(150, [(melody, dict(lead, volume=0.12)),
                      (melody, dict(lead, volume=0.07, detune=1.008)),
                      (bass, dict(duty=0.25, volume=0.11, fade=0.8))], drums, echo=0.3)


def bgm_space():
    """Slow and floating: Dm, Bb, Gm, A, with arpeggios and an echo."""
    melody = line("A5:3 F5  D5:2 F5:2  G5:3 Bb5  A5:4  D6:3 A5  Bb5:2 F5:2  G5 A5 Bb5 D6  C#6:2 A5:2")
    arpeggio = []
    for chord in ["D4 F4 A4 D5", "Bb3 D4 F4 Bb4", "G3 Bb3 D4 G4", "A3 C#4 E4 A4"] * 2:
        arpeggio += [(name, 0.5) for name in chord.split()] * 2
    bass = line("D2:4 Bb1:4 G1:4 A1:4 D2:4 Bb1:4 G1:4 A1:4")
    return song(80, [(melody, dict(duty=0.125, volume=0.13, fade=0.7)),
                     (arpeggio, dict(shape="triangle", volume=0.13, fade=0.8)),
                     (bass, dict(shape="triangle", volume=0.2, fade=0.3))], echo=0.35)


SOUNDS.update({"bgm_menu": bgm_menu, "bgm_menu_space": bgm_menu_space, "bgm_arcade": bgm_arcade,
               "bgm_arcade_space": bgm_arcade_space, "bgm_space": bgm_space})


def write_ogg(name, samples):
    """Music: Ogg Vorbis, which Godot loops safely on Android."""
    import numpy
    import soundfile

    data = numpy.clip(numpy.array(samples, dtype="float32"), -1.0, 1.0)
    with soundfile.SoundFile(OUT / f"{name}.ogg", "w", RATE, 1, format="OGG", subtype="VORBIS") as file:
        for start in range(0, len(data), 4096):  # libsndfile can crash on one big Vorbis write
            file.write(data[start:start + 4096])


def write(name, samples):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(1)  # 8 bits, unsigned
        file.setframerate(RATE)
        data = bytes(128 + round(max(-1.0, min(1.0, s)) * 127) for s in samples)
        # One byte a sample: an odd count would leave the file without the pad byte Godot expects.
        file.writeframes(data + bytes([128]) * (len(data) % 2))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in SOUNDS.items():
        samples = make()
        kind = "ogg" if name.startswith("bgm_") else "wav"
        (write_ogg if kind == "ogg" else write)(name, samples)
        print(f"{name}.{kind}  {len(samples) / RATE:.2f} s  peak {max(map(abs, samples)):.2f}")
