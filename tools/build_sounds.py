"""Makes placeholder sounds in assets/characters/{jose,pedro}/sounds, assets/menu/sounds and assets/sounds. Replace them with recordings later.

    python3 tools/build_sounds.py        (needs numpy)
"""
import os
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets')
RATE = 22050
rng = np.random.default_rng(205)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def band(x, low, high):
    """Keeps the frequencies between low and high. Wraps round, so a loop stays seamless."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) * np.exp(-(np.clip(low - f, 0, None) / (low * .3)) ** 2) * np.exp(-(np.clip(f - high, 0, None) / (high * .3)) ** 2), len(x))


def save(name, x, peak, owner='characters/jose'):
    folder = os.path.join(OUT, owner, 'sounds')
    os.makedirs(folder, exist_ok=True)
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(folder, name + '.wav'), 'wb') as f:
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

# Pedro's key ring.
s = t(.9)
keys = np.zeros(len(s))
for _ in range(16):
    at, f, size = rng.uniform(0, .45), rng.uniform(2600, 7200), rng.uniform(.3, 1)
    k = np.clip(s - at, 0, None)
    keys += (s >= at) * size * np.exp(-k * rng.uniform(18, 45)) * (np.sin(2 * np.pi * f * k) + .5 * np.sin(2 * np.pi * f * 1.37 * k))
save('keys', keys, .5, 'characters/pedro')

def mumble(syllables):
    """Speech without words, five syllables a second."""
    s = t(.35 + syllables * .19)
    level, pitch, a, b = (np.zeros(len(s)) for _ in range(4))
    for i in range(syllables):
        at, size = .2 + i * .19, 0 if i % 8 == 7 else rng.uniform(.55, 1)
        level += size * np.exp(-((s - at - .07) / .055) ** 2)
        here = (s >= at - .03) & (s < at + .16)
        pitch[here], a[here], b[here] = 104 + 16 * np.cos(i * 1.7) - 14 * i / syllables, rng.uniform(320, 720), rng.uniform(950, 1900)
    pitch[pitch == 0], a[a == 0], b[b == 0] = 95, 450, 1200
    smooth = np.ones(900) / 900
    pitch, a, b = (np.convolve(np.pad(v, 450, 'edge'), smooth, 'same')[450:-450] for v in (pitch, a, b))
    phase, voice = 2 * np.pi * np.cumsum(pitch) / RATE, np.zeros(len(s))
    for h in range(1, 28):
        f = h * pitch
        voice += np.sin(h * phase) / h * (.15 + 1.6 * np.exp(-((f - a) / 130) ** 2) + 1.1 * np.exp(-((f - b) / 190) ** 2))
    voice = voice * level + band(rng.normal(size=len(s)), 900, 2600) * level * .05
    for at in (.02, len(s) / RATE - .06):
        voice += (s >= at) * np.exp(-np.clip(s - at, 0, None) * 120) * rng.normal(size=len(s)) * .5
    return voice


# Pedro's lines, with the click of his radio at both ends.
for n, syllables in enumerate((19, 23, 22, 12)):
    save(f'line_{n + 1}', band(mumble(syllables), 220, 3000), .8, 'characters/pedro')

# His call on the loading screen, docs/sketches/ui/02: static, four lines, then keys, steps and static.
s = t(14)
hiss = band(rng.normal(size=len(s)), 500, 4200)
call = hiss / np.abs(hiss).max() * (.1 + .4 * np.exp(-((s - .3) / .35) ** 2) + .4 * np.exp(-((s - 13.6) / .3) ** 2))


def put(at, x, peak):
    first = int(at * RATE)
    x = x[:len(call) - first]
    call[first:first + len(x)] += x / np.abs(x).max() * peak


for at, syllables in ((1, 7), (3.5, 9), (6.5, 7), (9, 10)):
    put(at, mumble(syllables), .75)
put(12, keys, .3)
for n in range(4):
    put(12.5 + n * .42, step, .4 - n * .08)
save('pedro_call', call, .8, 'menu')

# The third floor: a release lever, a barred gate on its rail, a chair dragged over vinyl, steel doors thrown open.
def clank(length, at, tones, decay, noise=.6):
    s = t(length)
    k = np.clip(s - at, 0, None)
    return (s >= at) * np.exp(-k * decay) * (sum(np.sin(2 * np.pi * f * k) for f in tones) / len(tones) + noise * band(rng.normal(size=len(s)), 400, 4000) * np.exp(-k * 60))


save('lever', clank(.7, .02, (310, 742, 1190), 22) * .5 + clank(.7, .3, (180, 415, 1310), 14), .8, '')

s = t(1.4)
roll = band(rng.normal(size=len(s)), 300, 2600) * (.5 + .5 * np.sin(2 * np.pi * 17 * s) ** 2) * np.minimum(1, s * 12) * np.clip((1.12 - s) * 12, 0, 1)
save('gate_slide', roll * .5 + clank(1.4, 1.1, (140, 366, 905, 1720), 9) * 1.4, .8, '')

s = t(.62)
pitch = 240 + 70 * np.sin(np.pi * s / .62) + band(rng.normal(size=len(s)), 5, 60) * 160
buzz = np.sign(np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) * .5 + rng.normal(size=len(s)) * .5
save('chair_scrape', band(buzz, 300, 3200) * np.minimum(1, s * 30) * np.clip((.62 - s) * 9, 0, 1), .75, '')

save('door_slam', clank(1.8, .01, (62, 97, 151), 5, 1.4) + .5 * clank(1.8, .16, (118, 287, 733), 6) + .3 * clank(1.8, .55, (410, 960, 2210), 12), .95, '')

# Cloth and knees over a floor, for the crawl gap: four pulls.
s = t(2)
pulls = sum(np.exp(-((s - at) / .13) ** 2) for at in (.3, .72, 1.14, 1.56))
save('crawl', band(rng.normal(size=len(s)), 180, 1600) * pulls + .5 * band(rng.normal(size=len(s)), 60, 180) * pulls, .55, '')

# The padded cell: a bolt drawn, a leather strap and its buckle, vinyl tearing behind a shut door.
s = t(.9)
save('bolt', band(rng.normal(size=len(s)), 500, 3000) * np.exp(-((s - .28) / .16) ** 2) * .5 + clank(.9, .5, (230, 590, 1480), 16), .8, '')
s = t(1.1)
strain = np.zeros(len(s))
for at in np.cumsum(rng.uniform(.02, .06, 18)):
    k = np.clip(s - at, 0, None)
    strain += (s >= at) * np.exp(-k * 140) * np.sin(2 * np.pi * rng.uniform(280, 520) * k)
save('buckle', strain * .7 + .5 * clank(1.1, .86, (2100, 3350, 4700), 26, .3), .6, '')
s = t(1.7)
rip = band(rng.normal(size=len(s)), 250, 1500) * np.minimum(1, s * 9) * np.clip((1.6 - s) * 4, 0, 1) * (.35 + .65 * (np.sin(2 * np.pi * (26 * s + 9 * s * s)) > 0))
save('rip', rip, .85, '')

# Out of breath: six breaths, in and out, slowing down.
s = t(5)
breath = np.zeros(len(s))
high, low, voice = band(rng.normal(size=len(s)), 900, 3200), band(rng.normal(size=len(s)), 350, 1500), np.sin(2 * np.pi * 118 * s)
at = .02
for i in range(6):
    long, loud = .62 + .07 * i, 1 - .13 * i
    breath += loud * (.55 * high * np.exp(-((s - at - long * .22) / (long * .11)) ** 2) + (low + .12 * voice) * np.exp(-((s - at - long * .62) / (long * .16)) ** 2))
    at += long
save('breath', breath * np.clip((5 - s) * 4, 0, 1), .6, '')

# A battery pushed into the lamp, and its lid.
save('battery', clank(.6, .05, (520, 1330, 2750), 34, .5) * .6 + clank(.6, .3, (390, 1010, 2100), 30, .5), .6, '')

# One heartbeat, lub and dub. With some higher thud in it, or a phone's speaker would play nothing.
s = t(.42)
beat = np.zeros(len(s))
for at, loud, tone in ((.01, 1, 58), (.19, .7, 72)):
    k = np.clip(s - at, 0, None)
    beat += (s >= at) * loud * np.minimum(1, k * 160) * np.exp(-k * 26) * (np.sin(2 * np.pi * tone * k) + .5 * np.sin(2 * np.pi * tone * 2.6 * k) + .25 * np.sin(2 * np.pi * tone * 4.3 * k))
save('heartbeat', beat * np.clip((.42 - s) * 20, 0, 1), .8, '')

# The isolation suite: its fan (loops), the air being changed for 4 s, a door sealing, nails on glass.
s = t(3)
fan = band(rng.normal(size=len(s)), 90, 700) * (.8 + .2 * np.sin(2 * np.pi * 7 * s)) + .09 * np.sin(2 * np.pi * 98 * s) + .05 * np.sin(2 * np.pi * 196 * s)
save('fan_loop', fan, .5, '')
s = t(4.1)
save('air', band(rng.normal(size=len(s)), 900, 5200) * np.minimum(1, s * 3) * (.35 + .65 * np.exp(-s * .7)) * np.clip((4 - s) * 5, 0, 1) + .7 * clank(4.1, 3.95, (640, 1510), 40, .3), .5, '')
save('seal', clank(1, .02, (74, 121, 236), 9, 1) + .5 * band(rng.normal(size=len(t(1))), 1500, 6000) * np.exp(-((t(1) - .22) / .1) ** 2), .8, '')
s = t(1.3)
nails = np.zeros(len(s))
for at, tone in ((.05, 2150), (.09, 2620), (.13, 1890), (.17, 2380)):
    k = np.clip(s - at, 0, None)
    drag = np.minimum(1, k * 14) * np.clip((1 - k) * 3, 0, 1)
    wobble = np.cumsum(tone + 260 * k + band(rng.normal(size=len(s)), 8, 40) * 900) / RATE
    nails += drag * (.5 + .5 * (np.sin(2 * np.pi * 61 * k + tone) > -.3)) * np.sin(2 * np.pi * wobble)
save('nails', nails + .35 * band(rng.normal(size=len(s)), 2500, 7000) * np.clip((1 - s) * 3, 0, 1) * np.minimum(1, s * 10), .45, '')
