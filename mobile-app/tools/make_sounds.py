"""Makes the app's 8-bit sound effects in assets/sounds/. Standard library only.

Run from anywhere:  python mobile-app/tools/make_sounds.py
"""

import math
import random
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def tone(seconds, start, end=None, duty=0.5, volume=0.5, fade=1.0, shape="square"):
    """A square, triangle or noise voice sliding from `start` to `end` Hz.

    `fade` is how much of the volume is gone by the end (0: none, 1: all).
    """
    end = start if end is None else end
    count = int(RATE * seconds)
    noise = random.Random(14)  # the same file every time
    samples, phase, held = [], 0.0, 0.0
    for i in range(count):
        part = i / count
        frequency = start * (end / start) ** part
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
        write(name, samples)
        print(f"{name}.wav  {len(samples) / RATE:.2f} s  peak {max(map(abs, samples)):.2f}")
