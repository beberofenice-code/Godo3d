"""Makes placeholder sounds for Dr. Jose in assets/characters/jose/sounds. Replace them with recordings later.

    python3 tools/build_sounds.py        (needs numpy)
"""
import os
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'jose', 'sounds')
RATE = 22050
rng = np.random.default_rng(205)
os.makedirs(OUT, exist_ok=True)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def band(x, low, high):
    """Keeps the frequencies between low and high. Wraps round, so a loop stays seamless."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) * np.exp(-(np.clip(low - f, 0, None) / (low * .3)) ** 2) * np.exp(-(np.clip(f - high, 0, None) / (high * .3)) ** 2), len(x))


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
        f.writeframes((x * 32767).astype('<i2').tobytes())


# A heavy bare foot on tile, with the brace ticking.
s = t(.32)
step = np.sin(2 * np.pi * (52 * s + 22 * (1 - np.exp(-s * 30)) / 30 * 3)) * np.exp(-s * 17) + band(rng.normal(size=len(s)), 200, 1400) * np.exp(-s * 45) * .9
step += np.sin(2 * np.pi * 2350 * s) * np.exp(-np.abs(s - .05) * 160) * .05 * (s > .05)
save('step', step * np.minimum(1, s * 500), .85)

# Chain links scraping over tile joints. Loops.
s = t(2.4)
drag = band(rng.normal(size=len(s)), 1500, 5200) * (.35 + .25 * np.sin(2 * np.pi * s / 1.2) ** 2)
for _ in range(95):
    at, f, size = rng.integers(len(s)), rng.uniform(1700, 5600), rng.uniform(.3, 1.4)
    k = np.arange(int(RATE * .09)) / RATE
    drag[(at + np.arange(len(k))) % len(s)] += size * np.exp(-k * rng.uniform(45, 120)) * (np.sin(2 * np.pi * f * k) + .6 * np.sin(2 * np.pi * f * 1.51 * k))
save('chain_loop', drag, .6)

# Neck bones: a short run of cracks.
s = t(.4)
snap = np.zeros(len(s))
for at, size in ((.01, 1), (.035, .6), (.06, .9), (.11, .4)):
    k = np.clip(s - at, 0, None)
    snap += (s >= at) * size * np.exp(-k * 160) * (rng.normal(size=len(s)) + np.sin(2 * np.pi * 850 * k) * 1.5)
save('neck_snap', band(snap, 250, 5000), .8)

# The saw through the air.
s = t(.55)
save('swing', band(rng.normal(size=len(s)), 350, 2600) * np.exp(-((s - .2) / .085) ** 2) + .12 * np.sin(2 * np.pi * 2900 * s) * np.exp(-((s - .26) / .1) ** 2), .8)
