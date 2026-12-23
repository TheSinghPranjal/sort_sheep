#!/usr/bin/env python3
"""Synthesises every sound in the game. Usage: python3 tool/audio/generate_audio.py"""
import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[2] / 'assets/audio'
SR = 22050
rng = np.random.default_rng(1)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def save(name, x, peak=.7):
    x = np.asarray(x) / max(1e-9, np.abs(x).max()) * peak
    file = OUT / f'{name}.wav'
    file.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(file), 'wb') as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def env(x, attack=.005, release=.05):
    n = len(x)
    a, r = min(n, int(SR * attack) + 1), min(n, int(SR * release) + 1)
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r)
    return x * e


def band(x, lo, hi):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    f *= np.exp(-np.maximum(0, (lo - hz) / (lo * .3 + 1)) ** 2) * np.exp(-np.maximum(0, (hz - hi) / (hi * .3)) ** 2)
    return np.fft.irfft(f, len(x))


def noise(sec):
    return rng.standard_normal(int(SR * sec))


def sweep(f0, f1, sec, curve=1.0):
    k = t(sec) / sec
    return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * k ** curve) / SR)


def chime(freq, sec=1.2, bright=1.0):
    """Music-box tine."""
    x = t(sec)
    return sum(a * np.sin(2 * np.pi * freq * m * x) * np.exp(-x * d)
               for m, a, d in [(1, 1, 3.2), (2.0, .35 * bright, 5), (3.01, .18 * bright, 8), (5.4, .08 * bright, 16)]) \
        * np.minimum(1, x / .004)


def lay(total, parts):
    out = np.zeros(int(SR * total))
    for at, x in parts:
        i = int(SR * at)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out


def bleat():
    x = t(.62)
    tremble = 1 + .055 * np.sin(2 * np.pi * 8.5 * x)
    f0 = (455 + 50 * np.sin(np.pi * np.minimum(1, x / .5))) * tremble
    phase = 2 * np.pi * np.cumsum(f0) / SR
    src = sum(np.sin(k * phase) / k ** .8 for k in range(1, 16))
    vowel = 1.0 * band(src, 620, 980) + .75 * band(src, 1500, 2000) + .25 * band(src, 2500, 3000)
    return env(vowel * (.7 + .3 * np.sin(2 * np.pi * 8.5 * x)), .04, .18)


def knock(freq, sec=.18):
    x = t(sec)
    return (np.sin(2 * np.pi * freq * x) + .5 * np.sin(2 * np.pi * freq * 2.7 * x)) * np.exp(-x * 38) \
        + .25 * band(noise(sec), 300, 2500) * np.exp(-x * 80)


def creak(up):
    x = t(.34)
    rate = np.cumsum(38 + (26 if up else -14) * x / .34) / SR
    pulses = np.maximum(0, np.sin(2 * np.pi * rate)) ** 12
    return env(band(pulses * (1 + .4 * noise(.34)), 350, 1500), .05, .1)


def rustle(sec=.45):
    x = t(sec)
    return env(band(noise(sec), 2200, 7000) * (.35 + .65 * np.abs(np.sin(2 * np.pi * 7 * x + np.sin(x * 23)))), .05, .2)


NOTE = {n: 261.63 * 2 ** (i / 12) for i, n in enumerate('C C# D D# E F F# G G# A A# B'.split())}


def theme():
    """A slow waltz for music box and soft pad: 16 bars, loops cleanly."""
    beat = .52
    bars = [('C', 'E G', 'E5 - G5'), ('A', 'C5 E5', 'C5 - E5'), ('F', 'A C5', 'A - C5'), ('G', 'B D5', 'D5 - B'),
            ('C', 'E G', 'E5 D5 C5'), ('A', 'C5 E5', 'A - C5'), ('F', 'A C5', 'F5 E5 D5'), ('G', 'B D5', 'G5 - -'),
            ('F', 'A C5', 'A5 - F5'), ('C', 'E G', 'G5 - E5'), ('D', 'F A', 'F5 E5 D5'), ('G', 'B D5', 'B - D5'),
            ('E', 'G B', 'G5 - E5'), ('A', 'C5 E5', 'E5 D5 C5'), ('F', 'A G', 'A - B'), ('G', 'B D5', 'C5 - -')]
    total = beat * 3 * len(bars)
    n = int(SR * total)
    out = np.zeros(n + SR * 3)

    def hz(s):
        return NOTE[s[:-1]] * 2 if s.endswith('5') else NOTE[s]

    def put(at, x, g):
        i = int(SR * at)
        out[i:i + len(x)] += g * x
    for b, (root, chord, tune) in enumerate(bars):
        at = b * 3 * beat
        x = t(3 * beat + .6)
        shape = np.minimum(1, x / .5) * np.minimum(1, (x[-1] - x) / .6)
        for f in [hz(root) / 2] + [hz(c) / 2 for c in chord.split()]:
            put(at, (np.sin(2 * np.pi * f * x) + .25 * np.sin(4 * np.pi * f * x)) * shape, .07)
        put(at, chime(hz(root) / 2, 1.4, .4), .30)
        for k, c in enumerate(chord.split()):
            put(at + (k + 1) * beat, chime(hz(c), 1.0, .3), .13)
        for k, m in enumerate(tune.split()):
            if m != '-':
                put(at + k * beat + .008, chime(hz(m) * 2, 2.0, .7), .26)
    out[:SR * 3] += out[n:n + SR * 3]  # wrap the tails round, so the loop has no seam
    return out[:n]


if __name__ == '__main__':
    save('sheep/bleat', bleat(), .55)
    save('sheep/hop', env(sweep(300, 620, .16, .6), .01, .1), .35)
    save('sheep/land', lay(.22, [(0, env(sweep(190, 80, .14), .002, .1)), (0, .25 * rustle(.2))]), .5)
    save('nature/rustle', rustle(), .35)
    save('nature/gate_open', lay(.5, [(0, knock(260)), (.05, .6 * creak(True))]), .5)
    save('nature/gate_close', lay(.8, [(0, .5 * creak(False)), (.0, .12 * rustle()), (.36, knock(210)), (.47, .5 * knock(250))]), .6)
    save('nature/bloom', lay(1.5, [(i * .075, chime(f, 1.1)) for i, f in enumerate((784, 988, 1175, 1568))]), .4)
    save('ui/click', knock(520, .09), .4)
    save('ui/invalid', lay(.34, [(0, env(sweep(250, 215, .12), .01, .05)), (.15, env(sweep(215, 175, .16), .01, .08))]), .35)
    tune = [(0, 523), (.16, 659), (.32, 784), (.48, 1047), (.72, 784), (.88, 1047), (.88, 1319)]
    save('celebration/win', lay(2.6, [(a, chime(f, 1.6)) for a, f in tune] + [(1.1, .2 * bleat())]), .6)
    save('celebration/garden_theme', theme(), .4)
