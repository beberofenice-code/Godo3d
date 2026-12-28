"""Makes placeholder sounds in assets/characters/{jose,nurse,pedro,stalker}/sounds, assets/menu/sounds and assets/sounds. Replace them with recordings later.
Pedro's voice comes from the recordings in tools/voices/pedro. A line without a recording there is mumbled.
The two tapes and most of the stalker come from tools/voices/tapes and tools/voices/stalker.

    python3 tools/build_sounds.py        (needs numpy and ffmpeg)
"""
import os
import subprocess
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets')
VOICES = os.path.join(os.path.dirname(__file__), 'voices')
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


def recording(name, start=0, end=None):
    """A recorded line from tools/voices, evened out, from start to end in seconds. None if there is none."""
    path = os.path.join(VOICES, name + '.mp3')
    if not os.path.exists(path):
        return None
    even = 'highpass=f=70,acompressor=threshold=0.05:ratio=3:attack=5:release=120'
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-af', even, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], check=True, capture_output=True).stdout
    x = np.frombuffer(raw, '<f4').astype(float)[int(start * RATE):int(end * RATE) if end else None]
    # Without the silence around it.
    loud = np.flatnonzero(np.abs(x) > .01)
    x = x[max(0, loud[0] - int(.04 * RATE)):loud[-1] + int(.12 * RATE)]
    x = x * np.clip(np.arange(len(x)) / (.02 * RATE), 0, 1) * np.clip(np.arange(len(x))[::-1] / (.08 * RATE), 0, 1)
    # All lines equally loud: the loudest quarter at -15 dB, with the peaks rounded off.
    parts = x[:len(x) // 1100 * 1100].reshape(-1, 1100)
    level = np.sort(np.sqrt((parts ** 2).mean(1)))
    return .9 * np.tanh(x * 10 ** (-15 / 20) / level[-len(level) // 4:].mean() / .9)


def with_clicks(x):
    """His radio clicks when he presses the button, and when he lets go of it."""
    x = np.concatenate([np.zeros(int(.14 * RATE)), x, np.zeros(int(.16 * RATE))])
    s = np.arange(len(x)) / RATE
    noise = np.random.default_rng(4).normal(size=len(x))
    for at in (.02, s[-1] - .07):
        x = x + (s >= at) * np.exp(-np.clip(s - at, 0, None) * 120) * noise * .12
    return x


# Pedro's lines, with the click of his radio at both ends.
takes = (19, 'pedro/line_1'), (23, 'pedro/line_2'), (22, 'pedro/lines_4_and_3', 2.5), (12, 'pedro/lines_4_and_3', 0, 2.5)
for n, (syllables, *take) in enumerate(takes):
    # Always mumble, so that the sounds after it stay as they are.
    mumbled, recorded = band(mumble(syllables), 220, 3000), recording(*take)
    if recorded is None:
        save(f'line_{n + 1}', mumbled, .8, 'characters/pedro')
    else:
        x = with_clicks(recorded)
        save(f'line_{n + 1}', x, np.abs(x).max(), 'characters/pedro')

# His call on the loading screen, docs/sketches/ui/02: static, four lines, then keys, steps and static.
s = t(14)
hiss = band(rng.normal(size=len(s)), 500, 4200)
call = hiss / np.abs(hiss).max() * (.1 + .4 * np.exp(-((s - .3) / .35) ** 2) + .4 * np.exp(-((s - 13.6) / .3) ** 2))


def put(at, x, peak):
    first = int(at * RATE)
    x = x[:len(call) - first]
    call[first:first + len(x)] += x / np.abs(x).max() * peak


# When he says each line, and where it is in the recording. `line_times` on scenes/ui/loading_screen.tscn follows these.
for at, syllables, start, end in ((1, 7, 0, 2.75), (4.2, 9, 2.75, 4.85), (7, 7, 4.85, 6.85), (9.4, 10, 6.85, 9.2)):
    mumbled, recorded = mumble(syllables), recording('pedro/call', start, end)
    if recorded is None:
        put(at, mumbled, .75)
    else:
        put(at, recorded, .75)
        print(f'pedro_call, line at {at} to {at + len(recorded) / RATE:.2f}')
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

# The children's room: a door closer, a steel tray on bad wheels, a wooden creak, shoes in the corridor, a tape.
s = t(1.1)
save('latch', .5 * band(rng.normal(size=len(s)), 200, 1400) * np.exp(-((s - .3) / .2) ** 2) + clank(1.1, .7, (170, 420, 980), 22, .8), .6, '')
s = t(1.5)
rattle = np.zeros(len(s))
for at in np.sort(rng.uniform(.02, 1.32, 34)):
    k = np.clip(s - at, 0, None)
    rattle += (s >= at) * np.exp(-k * rng.uniform(30, 70)) * rng.uniform(.3, 1) * (np.sin(2 * np.pi * rng.uniform(900, 1500) * k) + .7 * np.sin(2 * np.pi * rng.uniform(2200, 3900) * k))
squeal = np.sin(2 * np.pi * np.cumsum(1750 + 240 * np.sin(2 * np.pi * 3.1 * s)) / RATE) * np.clip(np.sin(2 * np.pi * 2.6 * s), 0, 1) ** 2
save('tray', rattle + .5 * squeal * np.clip((1.35 - s) * 8, 0, 1) + band(rng.normal(size=len(s)), 120, 900) * .5 * np.clip((1.35 - s) * 8, 0, 1), .95, '')
s = t(.8)
creak = sum(np.exp(-np.clip(s - at, 0, None) * 160) * (s >= at) * np.sin(2 * np.pi * (300 + 260 * at) * np.clip(s - at, 0, None)) for at in np.cumsum(rng.uniform(.012, .034, 26)))
save('creak', band(creak, 200, 2200), .5, '')
s = t(3)
shoes = np.zeros(len(s))
for i, at in enumerate((.1, .72, 1.36, 2.02, 2.3)):
    k = np.clip(s - at, 0, None)
    shoes += (s >= at) * (.45 + .13 * i) * (np.exp(-k * 38) * np.sin(2 * np.pi * 135 * k) + .5 * np.exp(-k * 90) * band(rng.normal(size=len(s)), 700, 3200))
save('shoes', shoes, .7, '')
# Brahms' lullaby (1868) on a music box, from a tape that drags more and more.
C = {'F': 65, 'G': 67, 'Ab': 68, 'Bb': 70, 'c': 72, 'd': 74, 'eb': 75}
TUNE = [('G', .5), ('G', .5), ('Bb', 1.5), ('G', .5), ('G', 1), ('Bb', 2), ('G', .5), ('Bb', .5), ('eb', 1), ('d', 1.5), ('c', .5), ('c', 1), ('Bb', 1), ('F', .5), ('G', .5), ('Ab', 1), ('F', 1), ('F', .5), ('G', .5), ('Ab', 2), ('F', .5), ('Ab', .5), ('d', .5), ('c', .5), ('Bb', 1), ('d', 1), ('eb', 3)]
s = t(26)
speed = 1 + .012 * np.sin(2 * np.pi * .9 * s) + .007 * np.sin(2 * np.pi * 5.3 * s) - .3 * np.clip((s - 15) / 11, 0, 1) ** 1.5
tape = np.cumsum(speed) / RATE
box, beat = np.zeros(len(s)), .6
for name, length in TUNE:
    k = np.clip(tape - beat, 0, None)
    pitch = 440 * 2 ** ((C[name] + 12 - 69) / 12)
    box += (tape >= beat) * (np.exp(-k * 3.2) * np.sin(2 * np.pi * pitch * k) + .35 * np.exp(-k * 7) * np.sin(2 * np.pi * pitch * 3.01 * k) + .3 * np.exp(-k * 2.4) * np.sin(2 * np.pi * pitch / 2 * k))
    beat += length * .74
save('lullaby', (band(box, 300, 3400) + .05 * band(rng.normal(size=len(s)), 1500, 5000)) * np.clip(s * 4, 0, 1) * np.clip((25.8 - s) * 3, 0, 1), .6, '')

# The operating theatre: the growth waking, instruments on tiles, swinging doors, a voice on an old tape.
s = t(5)
groan = np.zeros(len(s))
for f, a in ((38, 1), (57, .7), (83, .45), (121, .25)):
    groan += a * np.sin(2 * np.pi * np.cumsum(f * (1 + .18 * np.sin(2 * np.pi * .31 * s + f)) * np.ones(len(s))) / RATE)
wet = np.zeros(len(s))
for at in np.sort(rng.uniform(.1, 4.4, 70)):
    k = np.clip(s - at, 0, None)
    wet += (s >= at) * np.exp(-k * 45) * rng.uniform(.2, 1) * np.sin(2 * np.pi * (rng.uniform(180, 520) + 900 * k) * k)
save('growth', (np.tanh(groan * 1.6) + .8 * wet + .35 * band(rng.normal(size=len(s)), 90, 600)) * np.clip(s * 3, 0, 1) * np.clip((4.9 - s) / 1.5, 0, 1), .95, '')
s = t(1.3)
fall = np.zeros(len(s))
for at in np.sort(rng.uniform(0, .5, 13)):
    k = np.clip(s - at, 0, None)
    for f in rng.uniform(1900, 6800, 3):
        fall += (s >= at) * rng.uniform(.2, 1) * np.exp(-k * rng.uniform(9, 26)) * np.sin(2 * np.pi * f * k)
save('clatter', fall, .9, '')
s = t(1.2)
save('swish', band(rng.normal(size=len(s)), 150, 1100) * np.exp(-((s - .28) / .17) ** 2) + .35 * band(rng.normal(size=len(s)), 150, 900) * np.exp(-((s - .8) / .14) ** 2), .5, '')
s = t(21)
syllable = np.repeat(rng.uniform(.25, 1, 150) * (rng.uniform(size=150) > .16), int(len(s) / 150) + 1)[:len(s)]
syllable = np.convolve(syllable, np.hanning(1500) / np.hanning(1500).sum(), 'same')
pause = 1 - np.clip(np.sin(2 * np.pi * (s + .9) / 5.2) * 6 - 5, 0, 1)
pitch = 104 + 12 * np.sin(2 * np.pi * .43 * s) + 8 * np.sin(2 * np.pi * 1.7 * s)
throat = np.sign(np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) * .5 + .5 * (np.cumsum(pitch) / RATE % 1)
mumble = band(throat, 380, 760) + .6 * band(throat, 1050, 1500)
mumble *= syllable * pause
save('tape_voice', np.tanh(mumble / np.abs(mumble).max() * 2) + .1 * band(rng.normal(size=len(s)), 900, 4500), .5, '')


def tape(name, times, each):
    """A recorded message as an old cassette plays it. Line n begins at n * each seconds, like the subtitles in the game."""
    noise = np.random.default_rng(11)
    x = np.zeros(int(RATE * each * len(times)))
    for n, (start, end) in enumerate(times):
        # A little room at both ends, but nothing of the lines next to it.
        line = recording('tapes/' + name, max(0, start - .06), end + .06)
        x[int(RATE * each * n):][:len(line)] += line
    s = np.arange(len(x)) / RATE
    # The motor is not steady, the tape has lost its lows and highs, and it hisses.
    x = np.interp(s + .0011 * np.sin(2 * np.pi * .9 * s) + .00016 * np.sin(2 * np.pi * 7.3 * s), s, x)
    x = np.tanh(1.5 * band(x, 260, 4200))
    x += .035 * band(noise.normal(size=len(x)), 900, 5500) + .02 * np.sin(2 * np.pi * 120 * s)
    return x * np.clip(np.minimum(s, s[-1] - s) * 20, 0, 1)


# The message of the pharmacist on the television, and the surgeon's on the reel recorder: when each line is spoken.
# `each` is EACH in scripts/television.gd and scripts/reel_recorder.gd.
save('tape_pharmacist', tape('pharmacist', ((.16, 4.36), (4.64, 10.08), (10.16, 15.20), (15.28, 19.36)), 5.8), .8, '')
save('tape_surgeon', tape('surgeon', ((.24, 5.04), (5.36, 10.24), (10.32, 15.04), (15.12, 18.64)), 5.2), .8, '')

# The laundry chute: rushing down a metal tube, landing in sheets, a puddle.
s = t(4)
rush = band(rng.normal(size=len(s)), 180, 1500) * (.35 + .65 * np.clip(s / 1.5, 0, 1)) * (1 + .4 * np.sin(2 * np.pi * 7.3 * s))
for at in np.arange(.25, 3.9, .19):
    k = np.clip(s - at, 0, None)
    rush += (s >= at) * rng.uniform(.3, 1) * np.exp(-k * 24) * (np.sin(2 * np.pi * 212 * k) + .6 * np.sin(2 * np.pi * 517 * k)) * 1.4
save('chute', rush * np.clip(s * 6, 0, 1), .85, '')
s = t(.9)
save('landing', np.exp(-s * 9) * np.sin(2 * np.pi * (62 - 20 * s) * s) + .6 * band(rng.normal(size=len(s)), 90, 900) * np.exp(-s * 8), .95, '')
s = t(.6)
save('splash', band(rng.normal(size=len(s)), 500, 3200) * np.exp(-s * 11) + .5 * np.sin(2 * np.pi * (420 + 700 * s) * s) * np.exp(-((s - .16) / .05) ** 2), .55, '')

# The boiler room: a diesel that coughs, catches and runs (loops), a chain, a steam whistle. The elevator: its motor
# (loops), its bell, and a breaker tripping.
def diesel(s, rate):
    """One knock for each stroke. `rate` is strokes per second, a number or one for each sample."""
    phase = np.cumsum(rate * np.ones(len(s))) / RATE
    k = (phase % 1) / np.maximum(rate, .1)
    hard = .8 + .2 * np.cos(2 * np.pi * phase / 4)
    return hard * np.exp(-k * 42) * (np.sin(2 * np.pi * 71 * k) + .6 * np.sin(2 * np.pi * 163 * k) + .3 * np.sin(2 * np.pi * 640 * k))


s = t(.45)
save('engine_cough', diesel(s, 7) * np.exp(-s * 5) + .4 * band(rng.normal(size=len(s)), 150, 1200) * np.exp(-s * 9), .7, '')
s = t(2.6)
save('engine_start', (diesel(s, 5 + 11 * np.clip(s / 1.8, 0, 1)) + .2 * band(rng.normal(size=len(s)), 120, 900)) * np.clip(s * 8, 0, 1) * np.clip((2.6 - s) * 1.6, 0, 1), .9, '')
s = t(2)
save('engine_loop', diesel(s, 16) + .16 * band(rng.normal(size=len(s)), 90, 800) + .1 * np.sin(2 * np.pi * 50 * s), .6, '')
s = t(.6)
links = np.zeros(len(s))
for at in np.arange(.02, .42, .032):
    k = np.clip(s - at, 0, None)
    links += (s >= at) * rng.uniform(.5, 1) * np.exp(-k * 60) * (np.sin(2 * np.pi * rng.uniform(1500, 2400) * k) + .5 * np.sin(2 * np.pi * rng.uniform(3000, 4600) * k))
save('chain_pull', links + .5 * clank(.6, .44, (240, 655), 18), .6, '')
s = t(2.4)
blast = np.clip(s * 14, 0, 1) * np.clip((2.4 - s) * 1.4, 0, 1)
tone = 1380 + 60 * np.clip(s * 5, 0, 1) + 14 * np.sin(2 * np.pi * 21 * s)
save('whistle', blast * (np.sin(2 * np.pi * np.cumsum(tone) / RATE) + .5 * np.sin(2 * np.pi * np.cumsum(tone * 1.26) / RATE) + .8 * band(rng.normal(size=len(s)), 1200, 6500)), .9, '')
s = t(2)
save('elevator_hum', np.sin(2 * np.pi * 50 * s) + .5 * np.sin(2 * np.pi * 100 * s) + .3 * np.sin(2 * np.pi * 150 * s) + .5 * band(rng.normal(size=len(s)), 120, 700) * (.7 + .3 * np.sin(2 * np.pi * 3 * s)), .5, '')
s = t(1.6)
save('elevator_bell', np.exp(-s * 3.2) * (np.sin(2 * np.pi * 1046 * s) + .4 * np.sin(2 * np.pi * 2110 * s) * np.exp(-s * 4)), .45, '')
save('breaker_trip', clank(1.2, .02, (96, 240, 610), 11, 1.2) + .4 * clank(1.2, .3, (70, 133), 7), .9, '')

# The MRI: the cold pump of the magnet, two chirps a round (loops), and all the steel on its rim slamming back at once.
s = t(2)
chirp = np.zeros(len(s))
for at, f in ((.1, 410), (.6, 330), (1.1, 410), (1.6, 330)):
    chirp += band(rng.normal(size=len(s)), f, f * 2.6) * np.exp(-((s - at - .12) / .075) ** 2)
save('magnet_loop', chirp + .35 * np.sin(2 * np.pi * 60 * s) + .2 * np.sin(2 * np.pi * 120 * s), .5, '')
bell = clank(3.2, .0, (143, 318, 507, 811), 2.2, 1.5)
for at in (.018, .03, .055, .07, .11):
    bell = bell + .45 * clank(3.2, at, tuple(rng.uniform(600, 2900, 4)), 9)
save('clang', bell, .98, '')

# The waiting room: a television without a signal and the vending machine (both loop), a drip. The pharmacy: pill bottles
# rolling underfoot.
s = t(3)
hiss = band(rng.normal(size=len(s)), 900, 7000) * (.8 + .2 * band(rng.normal(size=len(s)), .5, 9) / .02 * .02)
save('tv_static', hiss + .12 * np.sin(2 * np.pi * 50 * s) + .06 * np.sin(2 * np.pi * 7800 * s), .35, '')
s = t(2)
save('vending_hum', np.sin(2 * np.pi * 50 * s) + .6 * np.sin(2 * np.pi * 100 * s) + .25 * np.sin(2 * np.pi * 250 * s) + .2 * band(rng.normal(size=len(s)), 150, 900), .4, '')
s = t(.35)
save('drip', np.sin(2 * np.pi * (900 + 1500 * s) * s) * np.exp(-s * 26) + .4 * np.sin(2 * np.pi * (520 + 900 * s) * s) * np.exp(-((s - .09) / .03) ** 2), .5, '')
s = t(.7)
roll = np.zeros(len(s))
for at in np.sort(rng.uniform(0, .45, 16)):
    k = np.clip(s - at, 0, None)
    roll += (s >= at) * rng.uniform(.3, 1) * np.exp(-k * rng.uniform(35, 80)) * (np.sin(2 * np.pi * rng.uniform(700, 1500) * k) + .5 * band(rng.normal(size=len(s)), 1500, 6000))
save('bottles', roll, .8, '')

# The television puzzle: a wrong tape howls, a tape goes in, the dial clicks from one step to the next.
s = t(2.2)
howl = np.sin(2 * np.pi * (1350 * s + 60 * np.sin(2 * np.pi * 6 * s))) + .7 * np.sin(2 * np.pi * 2790 * s) + .5 * np.sin(2 * np.pi * 95 * s)
save('tv_howl', np.tanh(2.5 * howl + band(rng.normal(size=len(s)), 600, 6000) * .6) * np.clip(s / .03, 0, 1) * np.clip((2.2 - s) / .25, 0, 1), .9, '')
s = t(.6)
clunk = np.zeros(len(s))
for at, f in ((0, 160), (.18, 240), (.42, 120)):
    k = np.clip(s - at, 0, None)
    clunk += (s >= at) * np.exp(-k * 45) * (np.sin(2 * np.pi * f * k) + .5 * band(rng.normal(size=len(s)), 800, 5000))
save('tape_in', clunk, .7, '')
s = t(.04)
save('dial_tick', np.exp(-s * 220) * (np.sin(2 * np.pi * 2100 * s) + .4 * rng.normal(size=len(s))), .5, '')

# The scale puzzle: a brass weight on the pan, a pinch of powder, the drawer, and the bell of the drawer.
s = t(.3)
save('weight', np.exp(-s * 26) * (np.sin(2 * np.pi * 2350 * s) + .6 * np.sin(2 * np.pi * 3720 * s)) + np.exp(-s * 90) * band(rng.normal(size=len(s)), 700, 4000), .55, '')
s = t(.09)
save('powder', band(rng.normal(size=len(s)), 2500, 7000) * np.sin(np.pi * s / .09) ** 2, .35, '')
s = t(.75)
save('drawer', band(rng.normal(size=len(s)), 180, 1500) * np.clip(s * 9, 0, 1) * np.clip((.62 - s) * 14, 0, 1) + .9 * (s > .62) * np.exp(-np.clip(s - .62, 0, None) * 45) * np.sin(2 * np.pi * 140 * s), .7, '')
s = t(2.2)
strike = np.mod(s, .085)
save('drawer_bell', np.exp(-strike * 14) * (np.sin(2 * np.pi * 1870 * s) + .7 * np.sin(2 * np.pi * 2960 * s) + .4 * np.sin(2 * np.pi * 4410 * s)) * np.clip((2.2 - s) * 5, 0, 1), .9, '')

# The film puzzle: a film slides, clips on, the buzzer of the number panel, and the lock of the lead door.
s = t(.35)
save('film_slide', band(rng.normal(size=len(s)), 1200, 5200) * np.sin(np.pi * s / .35) ** 2 * (1 + .5 * np.sin(2 * np.pi * 31 * s)), .3, '')
save('film_clip', clank(.3, .02, (1240, 2380, 3900), 48, .8), .55, '')
s = t(2.2)
save('buzzer', np.tanh(3 * np.sin(2 * np.pi * 118 * s) + 1.6 * np.sin(2 * np.pi * 236 * s) + .8 * np.sin(2 * np.pi * 355 * s)) * (np.mod(s, .74) < .56) * np.clip((2.2 - s) * 20, 0, 1), .85, '')
save('lead_lock', clank(1.6, .05, (88, 176, 410), 7, .9) + .7 * clank(1.6, .55, (64, 130, 298), 6, 1), .9, '')

# The time lock: an old alarm bell, with a hammer.
s = t(2.2)
strike = np.mod(s, .052)
save('clock_bell', np.exp(-strike * 22) * (np.sin(2 * np.pi * 2240 * s) + .8 * np.sin(2 * np.pi * 3390 * s) + .5 * np.sin(2 * np.pi * 5230 * s)) * (1 + .3 * np.sin(2 * np.pi * 9 * s)) * np.clip((2.2 - s) * 6, 0, 1), .9, '')

# The heart monitor: one beep for each beat, its alarm, and the long tone at the end.
s = t(.14)
save('heart_beep', np.sin(2 * np.pi * 988 * s) * np.clip(s * 300, 0, 1) * np.clip((.12 - s) * 60, 0, 1), .4, '')
s = t(2.2)
save('heart_alarm', np.tanh(2.2 * np.sin(2 * np.pi * np.where(np.mod(s, .36) < .18, 1480, 1110) * s)) * np.clip((2.2 - s) * 20, 0, 1), .8, '')
s = t(3)
save('heart_flat', np.sin(2 * np.pi * 988 * s) * np.clip(s * 300, 0, 1) * np.clip((3 - s) / 1.6, 0, 1), .4, '')

# The night nurse: a hard heel on lino, a hummed tune on the round, a long breath in when it notices, and the hands.
s = t(.16)
save('step', np.exp(-s * 55) * (np.sin(2 * np.pi * 310 * s) + .5 * np.sin(2 * np.pi * 690 * s)) + band(rng.normal(size=len(s)), 900, 4500) * np.exp(-s * 120) * .7, .6, 'characters/nurse')
hum = np.zeros(int(RATE * 9.6))
for at, note, long in ((0, 0, 1.4), (1.6, 3, .7), (2.4, 2, 1.4), (4.0, -2, .7), (4.8, 0, 1.4), (6.4, -5, 2.4)):
    s = t(long)
    f = 233 * 2 ** (note / 12) * (1 + .006 * np.sin(2 * np.pi * 5.1 * s))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    voice = (np.sin(phase) + .35 * np.sin(2 * phase) + .12 * np.sin(3 * phase) + .10 * band(rng.normal(size=len(s)), 300, 1200)) * np.clip(s * 6, 0, 1) * np.clip((long - s) * 4, 0, 1)
    hum[int(at * RATE):][:len(s)] += voice
save('hum', hum, .45, 'characters/nurse')
s = t(1.1)
save('gasp', band(rng.normal(size=len(s)), 900, 3800) * (s / 1.1) ** 1.6 * np.clip((1.1 - s) * 18, 0, 1) * (1 + .4 * np.sin(2 * np.pi * 27 * s)), .7, 'characters/nurse')
s = t(.6)
save('grab', band(rng.normal(size=len(s)), 250, 2600) * np.exp(-((s - .26) / .10) ** 2) + 1.2 * (s > .36) * np.exp(-np.clip(s - .36, 0, None) * 26) * np.sin(2 * np.pi * 96 * s), .8, 'characters/nurse')

# The gate to the third floor: dry hinges, and the bolt of its lock.
s = t(1.5)
wail = 620 + 260 * np.sin(2 * np.pi * .9 * s) + 90 * np.sin(2 * np.pi * 3.1 * s)
phase = 2 * np.pi * np.cumsum(wail) / RATE
save('gate_squeal', np.tanh(2 * (np.sin(phase) + .6 * np.sin(2.02 * phase) + .4 * np.sin(3.01 * phase))) * (.55 + .45 * np.sin(2 * np.pi * 23 * s)) * np.clip(s * 12, 0, 1) * np.clip((1.5 - s) * 5, 0, 1), .8, '')
save('gate_lock', clank(.9, .02, (210, 430, 980), 16, .9) + .7 * clank(.9, .24, (320, 760, 1530), 26, .6), .8, '')

# Mission 07: one note of the music box, the tape screaming, and the pane in the mural.
s = t(1.1)
save('box_note', (np.exp(-s * 4.5) * np.sin(2 * np.pi * 523.25 * s) + .35 * np.exp(-s * 9) * np.sin(2 * np.pi * 523.25 * 3.01 * s) + .25 * np.exp(-s * 3.4) * np.sin(2 * np.pi * 261.6 * s)) * np.clip(s * 400, 0, 1) * np.clip((1.1 - s) * 8, 0, 1), .7, '')
s = t(2.1)
rise = 2 * np.pi * np.cumsum(500 + 1500 * np.clip(s / .5, 0, 1) ** 2 + 260 * np.sin(2 * np.pi * 11 * s) - 1300 * np.clip((s - 1.2) / .9, 0, 1)) / RATE
save('tape_scream', np.tanh(2.5 * (np.sin(rise) + .6 * np.sin(1.5 * rise) + .3 * rng.normal(size=len(s)))) * np.clip(s * 20, 0, 1) * np.clip((2.1 - s) * 3, 0, 1), .9, '')
s = t(1.5)
save('glass_slide', (band(rng.normal(size=len(s)), 500, 2600) * (.6 + .4 * np.sin(2 * np.pi * 17 * s)) + .3 * np.sin(2 * np.pi * np.cumsum(1300 + 120 * np.sin(2 * np.pi * 4 * s)) / RATE)) * np.clip(s * 6, 0, 1) * np.clip((1.4 - s) * 8, 0, 1), .5, '')

# Mission 08: a glass ring turning in its lead, the window shrieking, and a chord from pipes that are not there.
s = t(.5)
save('glass_turn', (band(rng.normal(size=len(s)), 700, 3200) * (.5 + .5 * np.sin(2 * np.pi * 26 * s)) + .5 * np.exp(-np.clip(s - .34, 0, None) * 60) * (s >= .34) * np.sin(2 * np.pi * 1900 * s)) * np.clip(s * 30, 0, 1) * np.clip((.48 - s) * 14, 0, 1), .45, '')
s = t(2.2)
shriek = sum(a * np.sin(2 * np.pi * f * s + 5 * np.sin(2 * np.pi * (6 + k) * s)) for k, (f, a) in enumerate(((1480, 1), (1571, .9), (2237, .7), (3110, .5), (4190, .3))))
save('glass_shriek', np.tanh(shriek * 1.2) * np.clip(s * 25, 0, 1) * np.exp(-s * 1.1) * np.clip((2.2 - s) * 4, 0, 1), .85, '')
s = t(5)
chord = sum(a / h * np.sin(2 * np.pi * f * h * s + .3 * np.sin(2 * np.pi * 4.7 * s)) for f, a in ((65.4, 1), (98, .8), (130.8, .8), (155.6, .7), (196, .5)) for h in (1, 2, 3, 4))
save('chapel_chord', chord * np.clip(s * 1.6, 0, 1) * np.clip((5 - s) / 2.2, 0, 1), .8, '')

# The morgue: a drawer on rollers, a bare wet foot, ice breaking, the tubes going out, somebody breathing.
s = t(.8)
save('cold_drawer', (band(rng.normal(size=len(s)), 90, 900) * (.6 + .4 * np.sin(2 * np.pi * 19 * s)) * np.clip(s * 12, 0, 1) * np.clip((.68 - s) * 9, 0, 1) + 1.4 * (s >= .66) * np.exp(-np.clip(s - .66, 0, None) * 38) * np.sin(2 * np.pi * 105 * s)), .75, '')
s = t(.3)
save('bare_step', band(rng.normal(size=len(s)), 250, 2600) * np.exp(-s * 42) + .9 * np.sin(2 * np.pi * 74 * s) * np.exp(-s * 26) + .35 * band(rng.normal(size=len(s)), 1500, 5000) * np.exp(-((s - .12) / .03) ** 2), .8, '')
s = t(1.1)
ice = sum(a * (s >= at) * np.exp(-np.clip(s - at, 0, None) * 70) * rng.normal(size=len(s)) for at, a in ((0, 1), (.09, .5), (.15, .7), (.31, .4), (.36, .9), (.52, .3), (.71, .35)))
save('ice_crack', band(ice, 900, 7000) + .5 * band(ice, 100, 400), .85, '')
s = t(1.4)
save('tubes_die', (np.sign(np.sin(2 * np.pi * 100 * s)) * .35 + band(rng.normal(size=len(s)), 2000, 6000)) * np.exp(-s * 5) + 1.2 * np.sin(2 * np.pi * (150 - 55 * s) * s) * np.exp(-s * 3.2), .8, '')
s = t(4)
save('cold_breath', band(rng.normal(size=len(s)), 280, 1300) * (np.exp(-((s - .9) / .4) ** 2) + .7 * np.exp(-((s - 2.5) / .55) ** 2)), .5, '')

# Mission 10: the bone saw in wet growth, and its battery giving out.
s = t(1)
save('saw_loop', np.tanh(1.5 * sum(np.sin(2 * np.pi * 112 * h * s + h) / h for h in range(1, 14)) * (1 + .25 * np.sin(2 * np.pi * 9 * s))) + .9 * band(rng.normal(size=len(s)), 600, 4200) * (.6 + .4 * np.sin(2 * np.pi * 14 * s)), .7, '')
s = t(1.8)
turn = 2 * np.pi * np.cumsum(112 * np.clip(1 - s / 1.5, 0, 1) ** .7 * (1 - .45 * (np.sin(2 * np.pi * 4.2 * s) > .55))) / RATE
save('saw_dies', np.tanh(1.5 * sum(np.sin(turn * h + h) / h for h in range(1, 12))) * np.clip((1.45 - s) * 3, 0, 1), .7, '')

# The charger beside the breaker board: a transformer hum, and three beeps when the saw is full.
s = t(1)
save('charger_hum', sum(np.sin(2 * np.pi * 120 * h * s + h) / h for h in (1, 2, 3, 5)) * (1 + .1 * np.sin(2 * np.pi * 4 * s)) + .12 * np.sin(2 * np.pi * 3100 * s), .4, '')
s = t(1)
save('charger_full', np.sin(2 * np.pi * 1760 * s) * sum(((s > k) & (s < k + .12)) for k in (0, .22, .44)) * .8, .5, '')

# Mission 10, the run: the central boiler answers, the veins slither over the gratings, and the bulkhead door slams.
s = t(4.5)
save('boiler_answers', np.tanh(2.2 * (sum(np.sin(2 * np.pi * f * s * (1 - .02 * s) + 1.5 * np.sin(2 * np.pi * 5.3 * s)) for f in (41, 62, 83, 131)) * .4 + band(rng.normal(size=len(s)), 60, 700)) * np.clip(s * 3, 0, 1) * np.exp(-np.clip(s - 1.6, 0, 9) * 1.1)), .9, '')
s = t(2)
wet = band(rng.normal(size=len(s)), 250, 2600) * (.35 + .65 * np.abs(np.sin(2 * np.pi * 3 * s) * np.sin(2 * np.pi * 5.5 * s + 1)))
save('veins_slither', wet + .4 * np.sin(2 * np.pi * 55 * s) * (.5 + .5 * np.sin(2 * np.pi * 2.5 * s)), .7, '')
s = t(2.2)
save('bulkhead_slam', np.tanh(2 * (sum(np.sin(2 * np.pi * f * s) * np.exp(-s * d) for f, d in ((58, 6), (97, 5), (213, 3.4), (391, 2.6), (742, 3.2))) * .5 + band(rng.normal(size=len(s)), 80, 3000) * np.exp(-s * 22))), .95, '')

# The ceiling tubes of the lobby, when circuit 1F is on.
s = t(2)
save('tube_hum', sum(np.sin(2 * np.pi * 100 * h * s + h) / h ** .7 for h in (1, 2, 3, 4, 7)) + .5 * band(rng.normal(size=len(s)), 3000, 7000) * (np.sin(2 * np.pi * 3.5 * s) > .8), .4, '')

# Mission 10, the MRI: the tone that puts everything to sleep, and the howl of a wrong one. The tone beats 20 times a second.
s = t(2)
save('mri_tone', (sum(np.sin(2 * np.pi * f * s) * a for f, a in ((40, .9), (60, .7), (120, .5), (180, .28), (240, .16)))) * (.72 + .28 * np.sin(2 * np.pi * 20 * s)) * (1 + .15 * np.sin(2 * np.pi * .5 * s)), .8, '')
s = t(2.2)
rise = 2 * np.pi * np.cumsum(170 + 520 * np.clip(s / .7, 0, 1) ** 2 + 24 * np.sin(2 * np.pi * 7 * s)) / RATE
save('mri_howl', np.tanh(2.4 * (np.sin(rise) + .5 * np.sin(1.507 * rise) + .3 * band(rng.normal(size=len(s)), 300, 3000))) * np.clip(s * 9, 0, 1) * np.clip((2.15 - s) * 3, 0, 1), .85, '')

# The ending: a board comes down, the front doors open, the car falls, the shutter comes down, the monitors light up, the
# wind outside, a window lights, a pen writes, and the cut to black.
s = t(1.1)
wood = lambda at, f: (s > at) * np.exp(-np.clip(s - at, 0, 9) * 24) * (np.sin(2 * np.pi * f * s) + .8 * band(rng.normal(size=len(s)), 200, 3500))
save('board_snap', 1.2 * wood(0, 310) + .5 * wood(.06, 480) + wood(.47, 130) + .6 * wood(.58, 170) + .3 * wood(.7, 150), .85, '')
s = t(2.6)
turn = 2 * np.pi * np.cumsum(92 + 40 * np.sin(2 * np.pi * .7 * s) + 16 * np.sin(2 * np.pi * 2.9 * s)) / RATE
save('door_groan', np.tanh(1.6 * sum(np.sin(turn * h + h) / h for h in range(1, 9))) * (.4 + .6 * np.abs(np.sin(2 * np.pi * 1.7 * s))) * np.clip(s * 6, 0, 1) * np.clip((2.5 - s) * 2, 0, 1), .7, '')
s = t(3)
hit = np.clip(s - .95, 0, 9)
save('car_falls', np.tanh(2 * (band(rng.normal(size=len(s)), 700, 5000) * (s < .95) * (.2 + s) + (s > .95) * (sum(np.sin(2 * np.pi * f * s) * np.exp(-hit * d) for f, d in ((44, 3), (71, 3.5), (163, 3), (322, 2.4))) + .8 * band(rng.normal(size=len(s)), 60, 4000) * np.exp(-hit * 7)))), .95, '')
s = t(1.5)
hit = np.clip(s - .34, 0, 9)
save('shutter_falls', band(rng.normal(size=len(s)), 900, 6000) * (s < .34) * (.4 + .6 * (np.sin(2 * np.pi * 34 * s) > 0)) + (s > .34) * (sum(np.sin(2 * np.pi * f * s) * np.exp(-hit * d) for f, d in ((187, 6), (411, 5), (893, 7), (1530, 9))) + .7 * band(rng.normal(size=len(s)), 150, 5000) * np.exp(-hit * 18)), .9, '')
s = t(1.6)
save('monitors_on', sum((s > k) * np.exp(-np.clip(s - k, 0, 9) * 9) * (np.sin(2 * np.pi * 90 * s) + .5 * band(rng.normal(size=len(s)), 1500, 7000)) for k in (0, .21, .5)) + .12 * np.sin(2 * np.pi * 7800 * s) * np.clip(1.5 - s, 0, 1), .6, '')
s = t(6)
save('night_wind', band(rng.normal(size=len(s)), 90, 620) * (1 + .5 * np.sin(2 * np.pi * s / 6) + .3 * np.sin(2 * np.pi * s / 2 + 1)), .5, '')
s = t(.5)
save('window_on', np.exp(-s * 40) * band(rng.normal(size=len(s)), 800, 5000) + .3 * np.sin(2 * np.pi * 120 * s) * np.exp(-s * 7), .5, '')
s = t(.3)
save('pen', band(rng.normal(size=len(s)), 1800, 7000) * np.abs(np.sin(2 * np.pi * 7 * s)) * np.exp(-s * 5), .4, '')
s = t(1.6)
save('cut_to_black', np.tanh(3 * np.sin(2 * np.pi * (52 - 10 * s) * s)) * np.exp(-s * 3.4) + .5 * band(rng.normal(size=len(s)), 60, 1200) * np.exp(-s * 20), .9, '')

# The stalker of the third floor: a wet slap with a claw in it, a rattling breath (loops), and the hiss when it stands up.
s = t(.2)
save('step', band(rng.normal(size=len(s)), 150, 1500) * np.exp(-s * 38) + .9 * np.sin(2 * np.pi * (120 - 200 * s) * s) * np.exp(-s * 30) + .35 * (s > .035) * np.exp(-np.clip(s - .035, 0, 1) * 190) * np.sin(2 * np.pi * 2300 * s), .7, 'characters/stalker')
s = t(4)
air = np.sin(np.pi * np.clip(s / 1.7, 0, 1)) ** 2 + .8 * np.sin(np.pi * np.clip((s - 2.05) / 1.6, 0, 1)) ** 2
gurgle = .35 + .65 * np.abs(np.sin(2 * np.pi * 13 * s + 5 * np.sin(2 * np.pi * .75 * s))) ** 3
save('breath', air * gurgle * (band(rng.normal(size=len(s)), 180, 900) + .5 * band(rng.normal(size=len(s)), 900, 2600)), .55, 'characters/stalker')
s = t(1.6)
save('hiss', band(rng.normal(size=len(s)), 1500, 7000) * np.clip(s * 7, 0, 1) * np.exp(-s * 2.1) * (.7 + .3 * np.sin(2 * np.pi * 31 * s)) + .5 * band(rng.normal(size=len(s)), 90, 420) * np.exp(-((s - .3) / .25) ** 2), .75, 'characters/stalker')

# The hunt of the stalker: a thick black drop, the radio when it is near (loops), its weight on the floor, something in the
# pipes, and the blade.
s = t(.34)
save('drip', np.sin(2 * np.pi * (190 + 420 * s) * s) * np.exp(-s * 24) + .5 * np.sin(2 * np.pi * (330 + 700 * s) * s) * np.exp(-((s - .07) / .025) ** 2) + .25 * band(rng.normal(size=len(s)), 200, 1600) * np.exp(-s * 45), .7, 'characters/stalker')
s = t(3)
hiss = band(rng.normal(size=len(s)), 600, 3400)
chop = np.repeat(rng.random(60) ** 2, len(s) // 60 + 1)[:len(s)]
seam = np.clip(np.minimum(s, 3 - s) * 60, 0, 1)
save('static', (hiss * (.45 + .55 * chop) + .25 * np.sign(np.sin(2 * np.pi * 61 * s)) * (chop > .55) + .18 * np.sin(2 * np.pi * np.cumsum(1500 + 500 * np.sin(2 * np.pi * s / 1.5)) / RATE) * (chop > .3)) * seam, .5, 'characters/stalker')
s = t(.7)
save('thud', np.tanh(2.2 * (np.sin(2 * np.pi * (74 - 30 * s) * s) * np.exp(-s * 9) + .7 * band(rng.normal(size=len(s)), 90, 900) * np.exp(-s * 22) + .35 * band(rng.normal(size=len(s)), 600, 3000) * np.exp(-((s - .09) / .04) ** 2))), .9, 'characters/stalker')
s = t(2.8)
wet = band(rng.normal(size=len(s)), 160, 1100) * (.3 + .7 * np.abs(np.sin(2 * np.pi * 3.7 * s + 2 * np.sin(2 * np.pi * .6 * s)))) + .3 * np.sin(2 * np.pi * 143 * s) * np.abs(np.sin(2 * np.pi * 1.9 * s)) ** 6
save('slither', wet * np.clip(s * 2.5, 0, 1) * np.clip((2.8 - s) * 1.6, 0, 1), .6, 'characters/stalker')
s = t(.75)
save('strike', band(rng.normal(size=len(s)), 500, 3800) * np.exp(-((s - .40) / .09) ** 2) + .8 * (s > .46) * np.exp(-np.clip(s - .46, 0, 9) * 20) * (np.sin(2 * np.pi * 105 * s) + .6 * band(rng.normal(size=len(s)), 250, 2500)) + .4 * band(rng.normal(size=len(s)), 120, 500) * np.exp(-((s - .15) / .12) ** 2), .85, 'characters/stalker')

# The stalker throws its snares: a wet creak that winds up, and after 0.45 s the crack. Its blade in the pews of the chapel,
# and the pews when they burst.
s = t(1.1)
wind = 2 * np.pi * np.cumsum(70 + 260 * np.clip(s / .45, 0, 1) ** 2) / RATE
crack = np.clip(s - .45, 0, 9)
save('lash', (s < .45) * np.clip(s * 6, 0, 1) * (.5 * np.sign(np.sin(wind)) * np.abs(np.sin(2 * np.pi * 19 * s)) + .5 * band(rng.normal(size=len(s)), 300, 1500)) * .5 + (s > .45) * (1.3 * band(rng.normal(size=len(s)), 1200, 8000) * np.exp(-crack * 42) + .5 * band(rng.normal(size=len(s)), 200, 1400) * np.exp(-crack * 9)), .8, 'characters/stalker')
s = t(1.0)
wood = lambda at, f, d=20: (s > at) * np.exp(-np.clip(s - at, 0, 9) * d) * (np.sin(2 * np.pi * f * s) + .8 * band(rng.normal(size=len(s)), 200, 3600))
save('pews_hit', np.tanh(1.6 * (wood(0, 88, 11) + .8 * wood(.012, 214) + .5 * wood(.09, 390, 34) + .35 * wood(.21, 520, 40) + .25 * wood(.36, 460, 40))), .9, '')
s = t(2.4)
save('pews_break', np.tanh(1.9 * (1.3 * wood(0, 62, 6) + wood(.02, 148, 12) + sum(a * wood(k, f, 22) for k, f, a in ((.12, 310, .8), (.2, 190, .9), (.31, 420, .6), (.44, 130, 1), (.55, 260, .7), (.68, 150, .8), (.83, 340, .4), (1.02, 170, .45), (1.3, 230, .25))))), .95, '')

# The pager of the security desk: the speaker in the cafeteria clicks on, a bell strikes six times, and it clicks off.
s = t(3.4)
ding = lambda at: (s > at) * np.exp(-np.clip(s - at, 0, 9) * 4.2) * sum(a * np.sin(2 * np.pi * f * (s - at)) for f, a in ((1244, 1), (1567, .7), (2489, .45), (3710, .2)))
ringing = sum(ding(.12 + .42 * i) for i in range(6))
speaker = band(rng.normal(size=len(s)), 700, 3200) * (.05 + .5 * np.exp(-np.abs(s - .03) * 90) + .5 * np.exp(-np.abs(s - 3.2) * 90)) * (s < 3.25)
save('pager_bell', np.tanh(1.5 * band(ringing, 500, 3400)) + speaker, .9, '')
s = t(.09)
save('switch', (np.sin(2 * np.pi * 1900 * s) * np.exp(-s * 160) + .9 * band(rng.normal(size=len(s)), 700, 4200) * np.exp(-s * 95) + .6 * np.sin(2 * np.pi * 210 * s) * np.exp(-s * 60)) * np.minimum(1, s * 900), .7, '')

# PING in co-op: two short radio blips, and three low ones for a threat.
s = t(.26)
blip = lambda at, f: (s > at) * np.clip((s - at) * 400, 0, 1) * np.clip((at + .08 - s) * 70, 0, 1) * (np.sin(2 * np.pi * f * s) + .3 * np.sin(4 * np.pi * f * s))
save('ping', blip(0, 1180) + blip(.11, 1570), .5, '')
s = t(.44)
save('ping_threat', np.tanh(1.8 * (blip(0, 740) + blip(.13, 590) + blip(.26, 740))), .7, '')


def sound(name, start, end, low=150):
    """A sound of the stalker from tools/voices, its peak at 1, without the rumble a phone cannot play."""
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(VOICES, 'stalker', name + '.mp3'), '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], check=True, capture_output=True).stdout
    x = band(np.frombuffer(raw, '<f4').astype(float), low, 9000)[int(start * RATE):int(end * RATE)]
    return x / np.abs(x).max()


def drawn(name, seconds):
    """What was made above under this name, its peak at 1."""
    with wave.open(os.path.join(OUT, 'characters/stalker/sounds', name + '.wav'), 'rb') as f:
        x = np.frombuffer(f.readframes(f.getnframes()), '<i2').astype(float)
    x = np.pad(x, (0, max(0, int(seconds * RATE) - len(x))))[:int(seconds * RATE)]
    return x / np.abs(x).max()


def put(x, at, seconds):
    y = np.zeros(int(seconds * RATE))
    x = x[:len(y) - int(at * RATE)]
    y[int(at * RATE):][:len(x)] = x
    return y * np.clip((seconds - np.arange(len(y)) / RATE) * 25, 0, 1)


# The recorded stalker takes the place of the drawn one. What hits must hit when the body in the game does: the blade after
# 0.46 s, the snares after 0.45 s, the feet at once. A little of the drawn sound stays under it.
save('hiss', put(sound('hiss', 0, 1.7), 0, 1.7) + .25 * drawn('hiss', 1.7), .8, 'characters/stalker')
save('strike', put(sound('strike', .20, .75), .36, .95) + .45 * drawn('strike', .95), .9, 'characters/stalker')
save('thud', put(sound('thud', .47, 1.0, 90), 0, .7) + .6 * drawn('thud', .7), .95, 'characters/stalker')
save('lash', put(sound('lash', .49, 1.1), .44, 1.1) + .5 * drawn('lash', 1.1) * (t(1.1)[:int(1.1 * RATE)] < .46), .85, 'characters/stalker')
save('slither', put(np.tanh(3 * sound('slither', .3, 2.45)), .05, 2.3) + .5 * drawn('slither', 2.3), .7, 'characters/stalker')
# It goes round without a seam: band() wraps too, and the recording was made as a loop.
save('breath', np.tanh(2 * sound('breath', 0, 4)) + .5 * drawn('breath', 4), .6, 'characters/stalker')

# Something stands right behind him: a blow, and strings that all slide apart at once.
s = t(2.0)
strings = sum(a * np.sin(2 * np.pi * np.cumsum(f * (1 + bend * (1 - np.exp(-s * 5)))) / RATE * h + k) / h
              for k, (f, a, bend) in enumerate(((587, 1, .10), (622, 1, .16), (831, .9, -.06), (880, .9, .13), (1175, .7, -.09), (1245, .7, .08))) for h in (1, 2, 3, 5))
rasp = strings * (.7 + .3 * np.sin(2 * np.pi * 31 * s)) * np.clip(s * 160, 0, 1) * np.exp(-s * 2.3)
blow = np.sin(2 * np.pi * (46 * s + 5 * (1 - np.exp(-s * 14)))) * np.exp(-s * 4.5) * 5 + band(rng.normal(size=len(s)), 60, 900) * np.exp(-s * 16) * 1.2
save('fright', np.tanh(.5 * rasp + .8 * blow * np.clip(s * 400, 0, 1)) * np.clip((2 - s) * 3, 0, 1), .92, '')

# Fighting back: a blow that lands, a bottle, a blade on tile, a steel dish, an iron pipe, his feet after a jump.
s = t(.42)
k = np.clip(s - .006, 0, None)
thump = np.sin(2 * np.pi * (74 * s + 46 * (1 - np.exp(-s * 34)) / 34 * 3)) * np.exp(-s * 15)
wet = band(rng.normal(size=len(s)), 300, 2400) * (np.exp(-k * 42) + .35 * np.exp(-((s - .09) / .022) ** 2))
save('hit', thump + wet * .8, .9, '')

s = t(1.15)
glass = band(rng.normal(size=len(s)), 1800, 9000) * np.exp(-s * 26) * 1.2
for _ in range(46):
    at, f = rng.exponential(.16), rng.uniform(2300, 8200)
    k = np.clip(s - at, 0, None)
    glass += (s >= at) * rng.uniform(.08, .5) * np.exp(-k * rng.uniform(24, 90)) * np.sin(2 * np.pi * f * k)
save('glass_break', glass * np.clip((1.15 - s) * 6, 0, 1), .9, '')

save('blade_clink', clank(.75, .0, (1840, 3170, 4930, 6420), 15, .35) + .4 * clank(.75, .13, (2210, 3560, 5300), 24, .3) + .2 * clank(.75, .21, (2360, 3720), 34, .3), .7, '')

s = t(1.7)
ring = clank(1.7, 0, (612, 1033, 1790, 2688, 3920), 4.2, 1.1)
for at, size in ((.17, .5), (.29, .34), (.375, .24), (.43, .17), (.47, .12)):
    ring += size * clank(1.7, at, (640, 1090, 1850, 2740), 9, .8)
save('dish_clang', ring * (1 + .25 * np.sin(2 * np.pi * 11 * s)), .9, '')

save('pipe_drop', clank(1.5, 0, (402, 1108, 2170, 3587), 6, .9) + .5 * clank(1.5, .2, (418, 1130, 2230), 9, .7) + .25 * clank(1.5, .34, (431, 1163), 14, .6), .9, '')

s = t(.3)
save('jump_land', (np.sin(2 * np.pi * 61 * s) * np.exp(-s * 24) + band(rng.normal(size=len(s)), 180, 1500) * np.exp(-s * 48) * .8 + .4 * band(rng.normal(size=len(s)), 500, 2500) * np.exp(-((s - .1) / .03) ** 2)) * np.minimum(1, s * 400), .75, '')


# What they give of themselves when it hurts: a throat, driven too hard.
def cry(length, pitch, formants, rough, breath, fall):
    s = t(length)
    way = np.interp(s / length, np.linspace(0, 1, len(pitch)), pitch) * (1 + .02 * np.sin(2 * np.pi * 27 * s) + band(rng.normal(size=len(s)), 3, 45) * rough)
    phase = 2 * np.pi * np.cumsum(way) / RATE
    throat = sum(np.sin(phase * n) / n ** .8 for n in range(1, 14)) + .55 * np.sin(phase * .5)
    voice = np.tanh(throat * 1.4)
    air = rng.normal(size=len(s))
    out = sum(size * band(voice + air * breath, f * .8, f * 1.25) for f, size in formants)
    return out * np.minimum(1, s * 28) * np.exp(-np.clip(s - length * .35, 0, None) * fall) * np.clip((length - s) * 10, 0, 1)


save('hurt', cry(1.15, (128, 176, 150, 104, 82), ((430, 1), (980, .8), (2300, .35)), .5, .5, 2.6), .9)
save('hurt', cry(1.05, (520, 980, 1240, 1010, 640), ((950, .8), (1900, 1), (3600, .7)), .35, .7, 2.2), .8, 'characters/nurse')
s = t(1.35)
twin = cry(1.35, (210, 690, 520, 760, 330), ((700, .8), (1500, 1), (3100, .8)), .9, .9, 1.6)
save('hurt', twin + .6 * cry(1.35, (150, 480, 610, 390, 190), ((520, 1), (1250, .7)), 1.1, .6, 1.6), .85, 'characters/stalker')


# Doors, locks, steps and what he takes in his hands: free recordings by Kenney, see tools/recordings/kenney/LICENSE.txt,
# slowed down to the weight of a hospital door, in an empty tiled building.
halls = np.random.default_rng(1988)


def heard(name, speed=1.0, low=60):
    """A recording, its peak at 1. A speed below 1 makes it longer and deeper."""
    path = os.path.join(os.path.dirname(__file__), 'recordings', 'kenney', name + '.mp3')
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], check=True, capture_output=True).stdout
    x = np.frombuffer(raw, '<f4').astype(float)
    x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    x = band(np.pad(x, (0, 400)), low, 10000)
    return x / np.abs(x).max()


def near(x, more):
    """What a phone's small speaker can play of it, lifted."""
    return x + more * band(x, 420, 5000)


def mix(seconds, *parts):
    """parts: (sound, when in s, how loud)."""
    return sum(size * put(x, at, seconds) for x, at, size in parts)


def hall(x, wet, dies=5.0):
    """The same in an empty hall. dies: how fast the echo goes."""
    s = np.arange(int(RATE * .9)) / RATE
    echo = band(halls.normal(size=len(s)), 250, 2600) * np.exp(-s * dies) * np.clip((s - .012) * 60, 0, 1)
    size = 2 ** int(np.ceil(np.log2(len(x) + len(s))))
    far = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(echo, size), size)[:len(x)]
    far = far / np.abs(far).max() * np.abs(x).max()
    return (x + far * wet) * np.clip((len(x) - np.arange(len(x))) / RATE * 8, 0, 1)


def boom(seconds, deep, dies):
    s = t(seconds)
    return np.sin(2 * np.pi * deep * s) * np.exp(-s * dies) * np.clip(s * 400, 0, 1)


# DoubleDoor swings open in 1.2 s, and shuts in 0.8 s: the leaves meet when it bangs. See scripts/double_door.gd.
save('door_open', hall(mix(2.1, (heard('metalLatch', .7), 0, .55), (heard('doorOpen_1', .72), .03, 1), (heard('creak2', .62), .22, .42), (heard('creak1', .5), .5, .22), (boom(.4, 88, 14), 1.16, .3)), .35), .8, '')
save('door_shut', hall(near(mix(2.0, (heard('creak1', .8), .02, .24), (heard('doorClose_4', .7), .68, 1), (heard('doorClose_2', .8), .77, .5), (boom(.5, 74, 11), .79, .55), (heard('metalLatch', .75), .93, .4)), 1.6), .45), .9, '')
save('door_locked', hall(mix(.95, (heard('metalLatch', .8), 0, .8), (heard('doorClose_2', .95), .1, .55), (boom(.2, 96, 30), .13, .5), (heard('metalLatch', .72), .3, .6), (heard('doorClose_2', .88), .38, .5), (boom(.2, 90, 30), .41, .5)), .25), .75, '')
save('key_turn', mix(.75, (heard('beltHandle1', .9), 0, .4), (heard('metalClick', .85), .12, .9), (heard('metalLatch', .8), .42, 1)), .6, '')
links = [(heard('impactMetal_light_00%d' % halls.integers(4), halls.uniform(.8, 1.3), 500), .1 + .75 * halls.random() ** 1.6, halls.uniform(.12, .45)) for _ in range(26)]
save('chain_cut', hall(mix(1.5, (heard('impactMetal_heavy_000', .9), 0, 1), (heard('metalLatch', .55), .005, .8), *links, (heard('impactMetal_heavy_002', .8), .62, .5)), .3), .85, '')
save('gate_locked', hall(mix(.85, *[(heard('impactMetal_light_00%d' % (k % 4), .62 + .05 * k, 200), at, size) for k, (at, size) in enumerate(((0, .8), (.07, .5), (.13, .7), (.2, .4), (.28, .25)))], (heard('metalLatch', .7), .02, .6)), .35), .65, '')

# The card readers: a clear tone and the lock lets go, or a growl twice.
s = t(.5)
save('reader_yes', mix(.5, (np.sin(2 * np.pi * 1870 * s) * np.clip(s * 300, 0, 1) * np.clip((.16 - s) * 90, 0, 1), 0, .55), (heard('metalLatch', .8), .2, 1)), .5, '')
growl = (np.sign(np.sin(2 * np.pi * 208 * s)) + .7 * np.sign(np.sin(2 * np.pi * 621 * s))) * np.clip(s * 200, 0, 1) * np.clip((.13 - s) * 90, 0, 1)
save('reader_no', mix(.5, (growl, 0, 1), (growl, .2, 1)), .45, '')

# In his hands and round his body.
save('take', near(mix(.5, (heard('cloth2', .95), 0, .8), (heard('handleSmallLeather', .9), .1, .7)), 1.5), .75, '')
save('take_key', mix(.6, (heard('beltHandle2'), 0, .9), (heard('beltHandle1', .92), .2, .5), (heard('cloth2', .9), .16, .5)), .8, '')
save('take_metal', mix(.65, (heard('impactMetal_light_001', .55, 200), 0, .7), (heard('metalClick', .8), .04, .4), (heard('cloth1', .95), .1, .7)), .75, '')
save('paper', mix(.75, (heard('bookFlip1', .95), 0, 1), (heard('bookFlip3', .9), .42, .35)), .8, '')
save('cloth', near(heard('cloth3', .92, 90), 2), .7, '')
save('lamp_click', mix(.16, (heard('metalLatch', 1.05, 400), 0, 1)), .85, '')
save('menu_click', mix(.2, (heard('metalLatch', .62, 300), 0, 1)), .95, '')

# His boots on tile, five of them.
for n, take in enumerate(('footstep00', 'footstep01', 'footstep05', 'footstep07', 'footstep08')):
    grit = band(halls.normal(size=int(.12 * RATE)), 2200, 7000) * np.exp(-t(.12) * 45)
    save('boot_%d' % (n + 1), hall(near(mix(.42, (heard(take, .95, 90), 0, 1), (grit / np.abs(grit).max(), .012, .1)), 2.2), .16, 9), .7, '')

# The ambulance in the ending: two notes of an old horn, twice, the rise and fall of its siren as it drives off, and Pedro's
# call on the radio of the desk.
s = t(1.5)
blown = np.clip(np.minimum(np.clip(s * 40, 0, 1), np.clip((.38 - s) * 40, 0, 1)) + np.minimum(np.clip((s - .52) * 40, 0, 1), np.clip((1.3 - s) * 22, 0, 1)), 0, 1)
save('car_horn', hall(blown * sum(np.tanh(2.2 * np.sin(2 * np.pi * f * s)) for f in (349, 440)), .3), .8, '')
s = t(9)
pitch = 760 + 260 * np.sin(2 * np.pi * s / 3.0 - np.pi / 2)
save('siren', hall(np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) * np.clip(s * 2, 0, 1) * np.clip((9 - s) / 2.5, 0, 1), .25), .6, '')
s = t(2.4)
hiss = band(halls.normal(size=len(s)), 500, 3400)
beep = np.sin(2 * np.pi * 1120 * s) * np.clip(s * 200, 0, 1) * np.clip((.14 - s) * 120, 0, 1)
save('radio_call', beep * .5 + .30 * hiss / np.abs(hiss).max() * np.clip((s - .15) * 30, 0, 1) * np.clip((2.4 - s) * 8, 0, 1) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 3.1 * s))), .6, '')

# Somebody alive in the drawer wall of the morgue: three knocks from the inside.
save('drawer_knock', hall(mix(1.6, *[(heard('impactMetal_heavy_00%d' % (0, 2, 0)[k], .62 + .03 * k, 70), .38 * k, .9 - .15 * k) for k in range(3)], *[(boom(.2, 88, 40), .38 * k, .6) for k in range(3)]), .35), .75, '')

# The clip after the ride, "October 1988". A gurney at a run down the hallway: loose wheels, rattling rails and two people
# in soft shoes. Loops.
s = t(2.48)


def round_and_round(*parts):
    """parts: (sound, when in s, how loud). What goes over the end comes in at the beginning."""
    x = np.zeros(len(s))
    for one, at, size in parts:
        np.add.at(x, (int(at * RATE) + np.arange(len(one))) % len(s), size * one)
    return x


rolls = band(halls.normal(size=len(s)), 160, 1500) * (.6 + .4 * np.sin(2 * np.pi * s * 8 / 2.48 * 2) ** 2)
steps = [(heard(('footstep01', 'footstep07', 'footstep05')[k % 3], 1.05 + .06 * (k % 2), 120), .31 * k + (.17 if who else 0), .55 if who else .8) for who in range(2) for k in range(8)]
rattle = [(heard('impactMetal_light_00%d' % halls.integers(4), halls.uniform(.9, 1.5), 500), halls.uniform(0, 2.48), halls.uniform(.10, .30)) for _ in range(22)]
save('gurney', round_and_round((rolls / np.abs(rolls).max(), 0, .55), *steps, *rattle), .7, '')

# Under the bad part of it: low notes that lie too close together, with something breathing in them. Loops.
s = t(12)
low = sum(size * np.sin(2 * np.pi * round(f * 12) / 12 * s + phase) for f, size, phase in ((41.2, 1, 0), (43.7, .8, 1), (61.7, .5, 2), (82.4, .5, .5), (87.3, .45, 1.7), (123.5, .3, 0), (174.6, .26, 1), (185.0, .24, 2.2), (261.6, .12, .3), (277.2, .12, 1.1)))
air = band(halls.normal(size=len(s)), 180, 900)
save('october', low * (.8 + .2 * np.sin(2 * np.pi * s / 6)) + 1.1 * air / np.abs(air).max() * np.sin(np.pi * s / 4) ** 4, .8, '')

# The sleepless of Craben: doctors full of coffee. A throat with something thick in it.
def bubbles(length, count, low, high, first=0., last=1.):
    """Air going up through coffee: each a short tone that rises."""
    s, out = t(length), np.zeros(int(RATE * length))
    for _ in range(count):
        at, f, size = halls.uniform(first, last) * length, halls.uniform(low, high), halls.uniform(.3, 1)
        k = np.clip(s - at, 0, None)
        out += (s >= at) * size * np.sin(2 * np.pi * (f * k + f * 3.2 * k ** 2)) * np.exp(-k * halls.uniform(28, 60))
    return out / np.abs(out).max()


unit = lambda x: x / np.abs(x).max()
fluid = lambda x: x * (.55 + .45 * np.sin(2 * np.pi * 19 * np.arange(len(x)) / RATE + 2 * np.sin(2 * np.pi * 5 * np.arange(len(x)) / RATE)))
scuff = band(halls.normal(size=int(RATE * .34)), 500, 3400) * np.exp(-((t(.34) - .13) / .07) ** 2)
save('step', mix(.45, (heard('footstep05', .74, 70), 0, 1), (unit(scuff), .02, .30), (bubbles(.3, 5, 180, 420), .06, .10)), .75, 'characters/sleepless')
save('gulp', mix(1.5, *[(unit(bubbles(.30, 3, 130 + 14 * k, 240, 0, .4)), .06 + .42 * k, 1 - .12 * k) for k in range(3)], (unit(band(halls.normal(size=int(RATE * 1.2)), 900, 3200) * np.sin(np.pi * t(1.2) / 1.2) ** 2), .15, .07)), .6, 'characters/sleepless')
save('wake', mix(1.9, (unit(fluid(cry(1.7, (74, 82, 96, 118, 104, 80), ((390, 1), (840, .8), (2100, .25)), .7, .8, 1.0))), 0, 1), (bubbles(1.6, 26, 140, 520), .1, .35)), .85, 'characters/sleepless')
save('grab', mix(1.2, (unit(fluid(cry(.95, (98, 150, 190, 150, 96), ((520, 1), (1150, .8), (2500, .35)), .7, .8, 2.4))), 0, 1), (unit(band(halls.normal(size=int(RATE * .5)), 350, 2400) * np.exp(-((t(.5) - .22) / .08) ** 2)), .36, .55)), .85, 'characters/sleepless')
save('hurt', mix(1.0, (unit(fluid(cry(.8, (170, 236, 190, 130), ((610, 1), (1300, .9), (2700, .4)), .8, .7, 3.0))), 0, 1), (bubbles(.7, 14, 200, 700), .05, .4)), .85, 'characters/sleepless')
save('die', mix(3.4, (unit(fluid(cry(2.1, (188, 210, 150, 112, 84, 58, 44), ((480, 1), (1000, .8), (2300, .3)), .8, .9, 1.1))), 0, 1), (boom(.5, 62, 10), 1.32, .8), (heard('footstep07', .6, 60), 1.34, .7),
                     (bubbles(2.0, 60, 110, 460, 0, .9), 1.3, .5)), .9, 'characters/sleepless')
# He is thrown on the floor: a body, and the air going out of it.
save('knocked_down', mix(1.3, (unit(cry(.5, (170, 140, 110), ((560, 1), (1250, .6)), .3, 1.6, 6.0)), 0, .45), (boom(.5, 58, 12), .20, 1), (heard('footstep07', .62, 60), .20, .8), (heard('footstep05', .8, 60), .37, .45)), .9, '')
# Four seconds with a bandage: it is torn off, and goes round and round.
save('bandage', mix(3.9, (unit(band(halls.normal(size=int(RATE * .5)), 1200, 6000) * np.sin(np.pi * t(.5) / .5) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 46 * t(.5))))), 0, .5),
                         *[(unit(band(halls.normal(size=int(RATE * .42)), 500, 3000) * np.sin(np.pi * t(.42) / .42) ** 2), .75 + .52 * k, .5 + .08 * (k % 2)) for k in range(6)]), .4, '')

# The spills: a drain that gives something back, feet of coffee, a bite of broken cups, and a splash.
save('rise', mix(1.6, (bubbles(1.5, 70, 90, 520), 0, 1), (unit(band(halls.normal(size=int(RATE * 1.4)), 200, 1500) * np.sin(np.pi * t(1.4) / 1.4) * (.5 + .5 * np.sin(2 * np.pi * 11 * t(1.4)))), .05, .6)), .85, 'characters/spill')
save('step', mix(.22, (bubbles(.2, 5, 240, 620, 0, .5), 0, .8), (unit(band(halls.normal(size=int(RATE * .12)), 600, 3600) * np.exp(-t(.12) * 34)), 0, .8)), .7, 'characters/spill')
save('cry', mix(.8, (unit(fluid(cry(.6, (330, 480, 560, 390), ((900, 1), (2100, .9), (3600, .5)), .5, .8, 3.0))), 0, 1), (bubbles(.6, 16, 320, 900), 0, .5)), .8, 'characters/spill')
save('bite', mix(.6, (unit(fluid(cry(.32, (420, 620, 500), ((1000, 1), (2300, .9)), .4, .9, 4.0))), 0, .7), *[(unit(band(halls.normal(size=int(RATE * .05)), 2600, 7800) * np.exp(-t(.05) * 90)), .27 + .035 * k, .9 - .2 * k) for k in range(3)]), .85, 'characters/spill')
save('splash', mix(1.3, (unit(band(halls.normal(size=int(RATE * .7)), 350, 5200) * np.exp(-t(.7) * 8) * np.minimum(1, t(.7) * 120)), 0, 1), (bubbles(1.1, 40, 160, 900, .05, .9), .05, .8),
                       *[(unit(band(halls.normal(size=int(RATE * .06)), 3000, 8000) * np.exp(-t(.06) * 70)), .10 + .07 * k, .35) for k in range(4)]), .9, 'characters/spill')
# The revolver of the guard: the shot and the hall after it, the empty click, and six new bullets.
s = t(1.7)
shot = unit(halls.normal(size=len(s)) * np.exp(-s * 60)) * 1.2 + unit(band(halls.normal(size=len(s)), 120, 1900) * np.exp(-s * 13)) + 1.1 * np.sin(2 * np.pi * (58 * s + 5 * (1 - np.exp(-s * 40)))) * np.exp(-s * 16)
rings = np.zeros(len(s))
for late, size in ((.055, .34), (.095, .28), (.16, .22), (.25, .16), (.38, .11), (.55, .07)):
    k = int(RATE * late)
    rings[k:] += size * band(shot, 150, 2600)[:-k]
save('gunshot', np.tanh(1.6 * (shot + rings)) * np.minimum(1, (1.7 - s) * 6), .95, '')
tick = lambda f, long: unit((np.sin(2 * np.pi * f * t(long)) + .8 * np.sin(2 * np.pi * f * 1.73 * t(long)) + 1.2 * halls.normal(size=int(RATE * long))) * np.exp(-t(long) * 95))
save('gun_click', mix(.25, (tick(2100, .06), .0, .6), (tick(1500, .08), .07, 1)), .6, '')
save('gun_load', mix(2.0, (tick(1300, .09), 0, .9), *[(tick(1900 + 130 * (k % 3), .05), .34 + .19 * k, .5) for k in range(6)], (tick(1000, .12), 1.62, 1), (tick(2400, .05), 1.72, .6)), .6, '')
# One key of the lock at the security room.
s = t(.13)
save('keypad', np.sin(2 * np.pi * 1180 * s) * np.minimum(1, s * 300) * np.minimum(1, (.13 - s) * 60) + .3 * tick(2600, .13), .45, '')
# The alarm of the lobby: a bell with a clapper. Loops.
s = t(2.0)
bell = np.zeros(len(s))
for k in range(26):
    at = int(len(s) * k / 26)
    q = t(.5)
    one = sum(a * np.sin(2 * np.pi * f * q) * np.exp(-q * d) for f, a, d in ((1420, 1, 9), (2236, .7, 12), (3790, .5, 17), (5310, .3, 24)))
    bell[(at + np.arange(len(q))) % len(s)] += one * halls.uniform(.8, 1)
save('alarm_bell', bell, .6, '')

# Brian: hands and shoes on a hard floor, a voice through a throat that is bent the wrong way, and what he does to a door.
slap = lambda f: unit(band(halls.normal(size=int(RATE * .09)), f, f * 5) * np.exp(-t(.09) * 60))
save('step', mix(.2, (slap(420), 0, .9), (heard('footstep05', 1.25, 120), .012, .55), (slap(1500), .045, .22)), .7, 'characters/brian')
save('roar', mix(2.3, (unit(fluid(cry(2.1, (96, 150, 235, 260, 210, 150, 92), ((430, 1), (980, .9), (2300, .5)), .9, .9, 1.0))), 0, 1), (unit(cry(1.8, (190, 300, 470, 520, 380, 240), ((900, 1), (2400, .7)), .8, 1.2, 1.3)), .10, .40), (bubbles(1.8, 36, 130, 560), .2, .3)), .9, 'characters/brian')
save('lunge', mix(1.1, (unit(fluid(cry(.85, (150, 270, 330, 210, 120), ((560, 1), (1300, .9), (2700, .5)), .8, .9, 2.4))), 0, 1), (slap(300), .42, .9), (boom(.4, 66, 13), .42, .7)), .9, 'characters/brian')
save('hurt', mix(1.0, (unit(fluid(cry(.8, (240, 380, 300, 180), ((700, 1), (1600, .9), (3000, .4)), .9, .8, 2.8))), 0, 1), (bubbles(.7, 12, 200, 700), .05, .3)), .85, 'characters/brian')
save('door_bang', hall(mix(1.1, (boom(.5, 58, 9), 0, 1), (heard('impactMetal_heavy_000', .55, 60), 0, .85), (heard('doorClose_4', .55), .01, .8), (heard('metalLatch', .8), .09, .35), (heard('doorClose_2', .7), .14, .3)), .4), .95, '')
save('door_burst', hall(mix(2.4, (boom(.8, 46, 6), 0, 1.1), (heard('impactMetal_heavy_002', .5, 50), 0, 1), (heard('doorClose_4', .5), .0, 1), (heard('impactMetal_heavy_000', .7, 60), .22, .7), (heard('creak1', .8), .25, .3), (heard('impactMetal_light_001', .8, 300), .5, .3), (heard('impactMetal_light_003', .9, 300), .72, .2)), .45), .97, '')
# All the lamps of a floor go out: a clack far away, and the hum runs down.
s = t(3.2)
sinks = 2 * np.pi * np.cumsum(120 * np.exp(-s * .75)) / RATE
save('power_down', hall(mix(3.2, (clank(1.2, .02, (96, 240, 610), 11, 1.2)[:int(RATE * 1.2)], 0, .8), (unit(np.sin(sinks) + .6 * np.sin(2 * sinks) + .35 * np.sin(4 * sinks)) * np.exp(-s * 1.1) * np.minimum(1, s * 30), .05, .6)), .3), .85, '')

# The draggers: two hands and wet cloth over the floor, a throat full of coffee, hands that close round a leg, and the end.
cloth = lambda long: unit(band(halls.normal(size=int(RATE * long)), 260, 2600) * np.sin(np.pi * t(long) / long) ** 1.5)
save('step', mix(.34, (slap(360), 0, .9), (heard('footstep05', .92, 90), .01, .5), (cloth(.28), .04, .55), (bubbles(.2, 3, 200, 460), .05, .12)), .7, 'characters/dragger')
save('rasp', mix(2.6, (unit(fluid(cry(1.0, (70, 92, 84, 66), ((560, 1), (1300, .8), (2600, .4)), 1.1, 1.6, 1.2))), .05, .9), (unit(fluid(cry(.9, (112, 96, 80), ((480, 1), (1050, .8)), 1.0, 1.8, 1.4))), 1.35, .6), (bubbles(2.2, 22, 150, 520), .1, .25)), .6, 'characters/dragger')
save('grab', mix(1.2, (unit(fluid(cry(.8, (180, 330, 410, 300, 170), ((640, 1), (1450, .9), (2900, .5)), .9, .9, 2.4))), 0, .9), (cloth(.22), .30, .5), (slap(520), .43, 1), (slap(900), .49, .6), (boom(.3, 82, 16), .43, .6)), .9, 'characters/dragger')
save('cry', mix(.9, (unit(fluid(cry(.7, (260, 410, 330, 210), ((760, 1), (1700, .9), (3100, .4)), .9, .8, 3.0))), 0, 1), (bubbles(.6, 14, 220, 760), .04, .4)), .85, 'characters/dragger')
save('die', mix(2.6, (unit(fluid(cry(1.7, (290, 330, 220, 150, 96, 60), ((620, 1), (1350, .8), (2600, .3)), .9, .9, 1.3))), 0, 1), (slap(300), .62, .7), (heard('footstep07', .66, 60), .64, .7), (bubbles(1.7, 46, 110, 480, 0, .9), .8, .5)), .9, 'characters/dragger')
# Mission 7: a tap that nobody turned since September, and the one blow against the wall, with the steps that go away after it.
s = t(2.4)
way = 520 + 160 * np.sin(2 * np.pi * .9 * s) + 60 * np.sin(2 * np.pi * 3.1 * s)
squeal = unit(sum(np.sin(2 * np.pi * np.cumsum(way * k) / RATE) / k for k in (1, 2.02, 3.05)) * (.35 + .65 * np.clip(np.sin(2 * np.pi * 1.25 * s), 0, 1) ** 2) * (1 + .7 * band(halls.normal(size=len(s)), 8, 60)))
flows = unit(band(halls.normal(size=int(RATE * 1.2)), 200, 1500) * np.minimum(1, t(1.2) * 2) * np.minimum(1, (1.2 - t(1.2)) * 3))
save('tap_turns', mix(2.4, (band(squeal, 300, 5000), 0, .6), (flows, 1.2, .5), (bubbles(1.1, 26, 120, 420), 1.25, .35)), .6, '')
save('wall_bang', hall(mix(4.6, (boom(1.2, 41, 4), 0, 1.3), (boom(.5, 83, 9), 0, .8), (heard('impactMetal_heavy_002', .42, 45), 0, 1), (heard('doorClose_4', .42), .01, 1), (heard('impactMetal_light_001', .8, 300), .34, .25), (heard('impactMetal_light_003', .9, 300), .55, .18),
                               *[(boom(.5, 52, 9) + .8 * put(heard('footstep07', .5, 45), 0, .5), 1.55 + .62 * k, .75 * .72 ** k) for k in range(5)]), .5), .98, '')

# The kettle: it boils all the time, its whistle climbs before it spits, and at the end it bursts.
def air(long, low, high, shape): return unit(band(halls.normal(size=int(RATE * long)), low, high) * shape(t(long)))
def whistle(long, first, last): s = t(long); way = np.interp(s / long, (0, .7, 1), (first, last, last * .7)) * (1 + .015 * np.sin(2 * np.pi * 13 * s)); return unit((np.sin(2 * np.pi * np.cumsum(way) / RATE) + .4 * np.sin(4 * np.pi * np.cumsum(way) / RATE)) * np.minimum(1, s * 6) * np.minimum(1, (long - s) * 6))
s = t(2.4)
boils = np.zeros(len(s))
for _ in range(90):
    at, f = halls.integers(len(s)), halls.uniform(120, 420); k = t(.12); boils[(at + np.arange(len(k))) % len(s)] += halls.uniform(.3, 1) * np.sin(2 * np.pi * (f * k + f * 3 * k * k)) * np.exp(-k * 40)
save('gulp', unit(boils) + .22 * unit(band(halls.normal(size=len(s)), 1800, 6000)) * (.6 + .4 * np.sin(2 * np.pi * s / 1.2)), .55, 'characters/kettle')
save('step', mix(.4, (heard('footstep01', .7, 60), 0, 1), (bubbles(.36, 9, 90, 260), .02, .6)), .75, 'characters/kettle')
save('wake', mix(2.0, (whistle(1.9, 500, 1500), 0, .6), (bubbles(1.9, 60, 90, 420), 0, .8), (air(1.8, 1500, 6000, lambda s: s / 1.8), .1, .4)), .8, 'characters/kettle')
save('grab', mix(1.5, (whistle(.56, 900, 2100), 0, .5), (air(.5, 700, 4200, lambda s: np.exp(-((s - .12) / .10) ** 2)), .50, 1), (bubbles(.8, 30, 160, 700), .5, .6), (slap(700), .56, .5)), .85, 'characters/kettle')
save('splash', mix(1.4, (slap(500), 0, 1), (air(1.3, 2500, 8000, lambda s: np.exp(-s * 3.2)), .02, .7), (bubbles(.8, 22, 300, 900), .03, .4)), .8, 'characters/kettle')
save('hurt', mix(1.0, (whistle(.8, 1700, 1100), 0, .5), (unit(fluid(cry(.8, (130, 190, 150, 100), ((420, 1), (1000, .8), (2300, .4)), .8, 1.2, 2.6))), 0, 1), (heard('impactMetal_heavy_000', .8, 80), 0, .5)), .85, 'characters/kettle')
save('die', hall(mix(2.6, (whistle(.4, 1500, 2600), 0, .5), (boom(.9, 48, 5), .36, 1.2), (air(1.2, 300, 5000, lambda s: np.exp(-s * 5)), .36, 1), (heard('impactMetal_heavy_002', .7, 60), .36, .8), (bubbles(1.6, 60, 120, 700, 0, .8), .5, .5), (air(1.8, 2500, 8000, lambda s: np.exp(-s * 2)), .45, .4)), .4), .95, 'characters/kettle')

# The orderly: a bed on wheels before two heavy feet, and iron on iron when somebody hits its front.
wheels = lambda long: unit(band(halls.normal(size=int(RATE * long)), 900, 4200) * np.clip(np.sin(2 * np.pi * 9 * t(long)), 0, 1) ** 3 * np.sin(np.pi * t(long) / long))
save('step', mix(.55, (heard('footstep07', .6, 50), 0, 1), (boom(.3, 58, 14), 0, .7), (heard('impactMetal_light_001', .8, 300), .05, .25), (wheels(.4), .1, .3)), .85, 'characters/orderly')
save('gulp', mix(2.8, (unit(cry(1.2, (62, 74, 66), ((330, 1), (800, .5)), .6, 2.2, .8)), .1, .8), (unit(cry(1.0, (58, 50), ((300, 1), (700, .5)), .6, 2.6, .8)), 1.6, .6), (heard('creak1', .7), 1.3, .15)), .5, 'characters/orderly')
save('wake', mix(2.0, (unit(fluid(cry(1.8, (70, 110, 150, 140, 100, 70), ((360, 1), (820, .9), (2000, .3)), .9, .9, 1.0))), 0, 1), (heard('impactMetal_heavy_000', .6, 60), .5, .5)), .9, 'characters/orderly')
save('grab', mix(1.5, (unit(fluid(cry(.9, (90, 160, 210, 140), ((420, 1), (950, .9), (2200, .4)), .8, .9, 2.0))), 0, .8), (wheels(.4), .45, .5), (heard('impactMetal_heavy_002', .55, 50), .62, 1), (boom(.5, 54, 10), .62, .9)), .92, 'characters/orderly')
save('clang', hall(mix(1.0, (heard('impactMetal_heavy_000', .85, 90), 0, 1), (heard('impactMetal_light_002', .7, 300), .03, .5), (tick(1450, .3), 0, .3)), .3), .85, 'characters/orderly')
save('hurt', mix(1.1, (unit(fluid(cry(.95, (120, 210, 260, 170), ((520, 1), (1200, .9), (2500, .4)), .9, .8, 2.4))), 0, 1)), .9, 'characters/orderly')
save('die', mix(3.2, (unit(fluid(cry(2.0, (210, 190, 130, 90, 60, 44), ((420, 1), (950, .8), (2100, .3)), .9, 1.0, 1.0))), 0, 1), (heard('impactMetal_heavy_002', .5, 45), 1.55, 1), (boom(.8, 46, 7), 1.55, 1), (heard('impactMetal_light_003', .8, 300), 1.8, .4), (bubbles(1.4, 40, 110, 420, 0, .9), 1.7, .4)), .95, 'characters/orderly')

# Doc: steps that a whole floor feels, three voices that breathe over one, and his roar.
save('step', mix(.8, (boom(.6, 43, 8), 0, 1.2), (heard('footstep07', .42, 40), 0, 1), (boom(.3, 92, 16), 0, .5), (heard('impactMetal_light_000', .9, 300), .10, .12)), .95, 'characters/doc')
save('breath', mix(4.0, *[(unit(cry(1.5, p, ((340 + 60 * k, 1), (900 + 150 * k, .6)), .7, 2.6, .7)), .15 + .5 * k, .7 - .1 * k) for k, p in enumerate(((52, 60, 54), (84, 96, 82), (120, 140, 118)))], (unit(cry(1.3, (48, 44), ((300, 1), (800, .5)), .6, 3.0, .7)), 2.3, .7)), .6, 'characters/doc')
save('roar', hall(mix(3.0, *[(unit(fluid(cry(2.5, p, ((q, 1), (q * 2.3, .9), (2300, .4)), .9, .9, .8))), .03 * k, v) for k, (p, q, v) in enumerate((((60, 96, 140, 130, 90, 56), 380, 1), ((140, 230, 340, 300, 190), 620, .5), ((260, 420, 610, 540, 330), 900, .35)))], (boom(1.4, 40, 3), .1, .7)), .4), .97, 'characters/doc')
save('sweep', mix(1.3, (air(.5, 150, 1400, lambda s: np.exp(-((s - .25) / .10) ** 2)), .30, .9), (unit(fluid(cry(.8, (80, 150, 190, 110), ((400, 1), (900, .9)), .8, .9, 2.0))), 0, .7), (boom(.5, 46, 9), .56, 1), (heard('doorClose_4', .5), .57, .7)), .95, 'characters/doc')
save('hurt', mix(1.4, *[(unit(fluid(cry(1.1, p, ((q, 1), (q * 2.2, .8)), .9, .9, 2.0))), .02 * k, .8 - .2 * k) for k, (p, q) in enumerate((((80, 130, 90), 400), ((210, 330, 240), 700)))]), .9, 'characters/doc')

# Bella: heels, a lullaby hummed behind a mask, the scream of six mouths, and her bell.
bell_note = lambda f, long, dies: unit(sum(a * np.sin(2 * np.pi * f * q * t(long)) * np.exp(-t(long) * dies * d) for q, a, d in ((1, 1, 1), (2.41, .5, 1.6), (3.9, .3, 2.4), (5.4, .15, 3.2))) * np.minimum(1, t(long) * 600))
save('step', mix(.3, (heard('footstep00', 1.2, 200), 0, 1), (tick(900, .05), 0, .3)), .55, 'characters/bella')
hum = lambda f, long: unit((np.sin(2 * np.pi * f * t(long) + .8 * np.sin(2 * np.pi * 5 * t(long))) + .35 * np.sin(4 * np.pi * f * t(long))) * np.sin(np.pi * t(long) / long) ** .6)
save('gulp', hall(mix(4.2, *[(hum(f, .85), .1 + .92 * k, .8) for k, f in enumerate((294, 349, 349, 262))], (air(4.0, 400, 1800, lambda s: np.sin(np.pi * s / 4)), .1, .05)), .5), .5, 'characters/bella')
save('wake', hall(mix(1.6, (unit(cry(1.4, (230, 260, 240, 300), ((800, 1), (1700, .7)), .3, 1.4, 1.0)), 0, 1)), .5), .6, 'characters/bella')
save('scream', hall(mix(3.2, *[(unit(cry(2.9, tuple(q * m for q in (.7, 1.1, 1.3, 1.25, 1.3, 1.2, .8)), ((900 + 170 * k, 1), (2100 + 200 * k, .9), (3500, .5)), .5 + .1 * k, .8, .25)), .02 * k, .8 - .08 * k) for k, m in enumerate((410, 520, 612, 690, 835, 960))]), .5), .95, 'characters/bella')
save('grab', mix(1.3, (unit(cry(.9, (420, 700, 860, 520), ((950, 1), (2200, .9), (3400, .5)), .6, .8, 1.8)), 0, .9), (air(.3, 600, 4000, lambda s: np.exp(-((s - .15) / .06) ** 2)), .42, .6), (slap(900), .60, .7)), .9, 'characters/bella')
save('bell', hall(mix(2.6, *[(bell_note(1190, 1.5, 3.2), .16 * k, .9 - .09 * k) for k in range(5)]), .5), .8, 'characters/bella')
save('hurt', mix(1.0, (unit(cry(.85, (560, 980, 860, 520), ((950, 1), (2100, 1), (3500, .5)), .6, .8, 2.4)), 0, 1)), .85, 'characters/bella')
save('die', hall(mix(4.2, *[(unit(cry(2.6, tuple(q * m for q in (1.3, 1.1, .8, .5, .3)), ((900 + 170 * k, 1), (2000, .8)), .7, 1.0, .9)), .1 * k, .7) for k, m in enumerate((400, 560, 720))], (heard('footstep07', .7, 60), 2.0, .7), (bell_note(1190, 1.6, 3), 2.15, .6), (bell_note(1190, .9, 5), 2.5, .35), (bubbles(1.5, 40, 120, 460, 0, .9), 2.2, .4)), .4), .95, 'characters/bella')

# Missions 8 to 15: steam out of a pipe, hair that shrinks, the door of the freezer, a wall that comes down, the paddles, fire, the
# music box, and the machine that spins.
s = t(4.0)
save('steam', hall(unit(band(halls.normal(size=len(s)), 1200, 8000)) * np.minimum(1, s * 7) * np.clip((4 - s) * .9, 0, 1) + .5 * unit(band(halls.normal(size=len(s)), 200, 900)) * np.exp(-s * 1.5), .25), .85, '')
save('hair_burns', mix(3.0, (air(2.8, 1800, 7500, lambda s: np.sin(np.pi * s / 2.8) * (.6 + .4 * np.sin(2 * np.pi * 17 * s))), 0, .8), (unit(cry(2.2, (900, 1200, 1500, 1100), ((1500, 1), (3200, .8)), .9, 1.0, .8)), .3, .25), (unit(sum(np.roll(np.pad(tick(halls.uniform(1500, 3800), .05), (0, int(RATE * 2.4))), halls.integers(int(RATE * 2.3))) for _ in range(40))), .2, .5)), .7, '')
save('freezer_shut', hall(mix(2.4, (heard('doorClose_4', .5), 0, 1), (boom(.8, 50, 6), .02, 1), (heard('impactMetal_heavy_000', .6, 60), .30, .9), (heard('metalLatch', .5), .5, .9), (air(1.6, 500, 3000, lambda s: np.exp(-s * 2)), .55, .25)), .4), .95, '')
save('wall_breaks', hall(mix(3.6, (boom(1.6, 38, 3), 0, 1.4), (boom(.6, 78, 8), 0, .8), (air(1.4, 90, 2400, lambda s: np.exp(-s * 4)), 0, 1.2), (heard('impactMetal_heavy_002', .4, 45), 0, .7), *[(heard('footstep0%d' % (1, 5, 7, 8)[k % 4], halls.uniform(.4, .9), 60), .15 + 2.2 * halls.random() ** 1.7, halls.uniform(.2, .7)) for k in range(26)], (air(2.6, 1500, 6000, lambda s: np.exp(-s * 1.8)), .2, .3)), .4), .98, '')
s = t(2.2)
way = 300 * (2.0 ** (s / 2.2 * 2.4))
save('paddles_load', unit(np.sin(2 * np.pi * np.cumsum(way) / RATE) + .3 * np.sin(4 * np.pi * np.cumsum(way) / RATE)) * np.minimum(1, s * 5) * np.minimum(1, (2.2 - s) * 20), .4, '')
s = t(1.1)
save('paddles_shock', hall(mix(1.1, (unit(np.sign(np.sin(2 * np.pi * 100 * s)) * band(halls.normal(size=len(s)), 800, 7000) * np.exp(-s * 7)), 0, 1), (boom(.4, 62, 12), 0, 1), (tick(3000, .1), 0, .6)), .3), .92, '')
save('fire_burst', hall(mix(2.8, (air(2.6, 90, 1600, lambda s: np.minimum(1, s * 14) * np.exp(-s * 1.7)), .02, 1.2), (boom(.7, 55, 7), 0, .8), (unit(sum(np.roll(np.pad(tick(halls.uniform(900, 3000), .05), (0, int(RATE * 2.4))), halls.integers(int(RATE * 2.3))) for _ in range(50))), .1, .4)), .25), .92, '')
notes = {'moon': 523.25, 'star': 659.25, 'bird': 392.0}
chime = lambda f, long: unit(sum(a * np.sin(2 * np.pi * f * q * t(long)) * np.exp(-t(long) * d) for q, a, d in ((1, 1, 3.2), (2.0, .3, 5), (4.07, .25, 9), (6.8, .1, 16))) * np.minimum(1, t(long) * 900))
for name, f in notes.items(): save('box_' + name, hall(mix(1.4, (chime(f * 2, 1.3), 0, 1), (tick(3500, .03), 0, .12)), .3), .6, '')
song = [(0, 523.25), (.5, 659.25), (1.0, 659.25), (1.5, 392.0), (2.25, 440.0), (2.75, 523.25), (3.25, 392.0), (4.0, 349.23), (4.5, 440.0), (5.0, 440.0), (5.5, 329.63), (6.25, 392.0), (6.75, 293.66), (7.25, 261.63)]
save('craben_lullaby', hall(mix(9.6, *[(chime(f * 2, 1.6), at * 1.08 + .012 * k % .03, .8) for k, (at, f) in enumerate(song)]), .45), .6, '')
s = t(2.0)
spins = sum(a * np.sin(2 * np.pi * f * s) for f, a in ((92, 1), (184, .6), (276, .3), (740, .12), (1480, .06)))
save('spinner_loop', spins * (.85 + .15 * np.sin(2 * np.pi * 7 * s)) + .5 * unit(band(halls.normal(size=len(s)), 500, 3000)), .55, '')
save('foams_over', mix(2.4, (air(2.3, 900, 6500, lambda s: np.minimum(1, s * 5) * np.exp(-s * .9)), 0, 1), (bubbles(2.0, 80, 300, 1100), 0, .6)), .7, '')
save('crash_cot', hall(mix(1.2, (heard('impactMetal_light_002', .7, 200), 0, 1), (heard('impactMetal_light_000', .6, 200), .12, .6)), .4), .7, '')

# Missions 16 to 20. The shotgun, a bed on its wheels, a match, and a house that comes down.
blast = lambda long: unit(np.tanh(3 * (unit(band(halls.normal(size=int(RATE * long)), 40, 5200)) * np.exp(-t(long) * 15) + .9 * boom(long, 52, 6))))
save('shotgun', hall(mix(2.4, (blast(1.6), 0, 1), (boom(1.2, 38, 5), 0, 1), (heard('doorClose_4', .5, 50), .01, .5)), .5), .96, '')
save('bed_rolls', mix(1.4, (wheels(1.1), 0, .9), (unit(band(halls.normal(size=int(RATE * 1.1)), 80, 700)) * np.sin(np.pi * t(1.1) / 1.1), 0, .5), (heard('impactMetal_heavy_000', .8, 80), 1.02, 1), (heard('doorClose_4', .6), 1.02, .7)), .85, '')
save('match', mix(1.2, (air(.5, 1500, 9000, lambda s: np.exp(-s * 7) * np.minimum(1, s * 40)), 0, 1), (air(1.0, 200, 1400, lambda s: np.sin(np.pi * s) * .6), .15, .35)), .55, '')
save('house_falls', hall(mix(5.4, (boom(2.6, 31, 1.6), 0, 1.4), (air(4.6, 45, 420, lambda s: np.sin(np.pi * s / 4.6) ** .7), 0, 1), *[(heard(('impactMetal_heavy_000', 'impactMetal_heavy_002')[k % 2], .4 + .05 * k, 45), .5 + .55 * k, .5) for k in range(6)], *[(heard('doorClose_4', .4 + .04 * k), .3 + .7 * k, .6) for k in range(5)]), .5), .96, '')

# The Mother: ropes of hair on stone, blades in them, a laugh that is also a sob, and a lullaby without a voice.
rope = lambda long: unit(band(halls.normal(size=int(RATE * long)), 300, 2600) * np.abs(np.sin(2 * np.pi * 13 * t(long))) * np.sin(np.pi * t(long) / long))
save('step', mix(.42, (rope(.34), 0, .6), (heard('footstep07', .7, 60), .08, .8), (boom(.25, 66, 15), .08, .5)), .7, 'characters/mother')
save('scissors', mix(1.5, (air(.42, 900, 6500, lambda s: np.exp(-((s - .26) / .08) ** 2)), .34, 1), *[(tick(f, .4), at, v) for f, at, v in ((3100, .02, .35), (4200, .10, .3), (2700, .62, .8), (3900, .635, .6))], (heard('impactMetal_heavy_000', 1.2, 200), .63, .8)), .9, 'characters/mother')
ha = lambda k, f: (unit(cry(.20, (f, f * 1.25, f * .8), ((820, 1), (1500, .8), (2900, .4)), .45, 1.3, 1.6)), .06 + .20 * k + .012 * k * k, .9 - .05 * k)
save('laugh', hall(mix(3.0, *[ha(k, 330 + 60 * (k % 3) - 14 * k) for k in range(9)], (unit(cry(1.0, (300, 250, 190), ((700, 1), (1300, .7)), .6, 1.8, .7)), 1.9, .5)), .5), .9, 'characters/mother')
save('hurt', hall(mix(1.8, (unit(cry(1.4, (420, 900, 760, 500, 300), ((900, 1), (1900, 1), (3300, .5)), .7, .9, 1.6)), 0, 1), (rope(.7), .1, .6), (unit(cry(1.2, (840, 1500, 900), ((1200, 1), (2600, .6)), .4, 1.2, 2.0)), .04, .3)), .4), .92, 'characters/mother')
save('cry', hall(mix(3.6, *[(unit(cry(.75, (330 - 20 * k, 400 - 25 * k, 270 - 20 * k), ((600, 1), (1100, .7), (2600, .2)), .3, 2.0, 1.2)), .1 + .95 * k, .9 - .12 * k) for k in range(3)], (air(3.4, 700, 3000, lambda s: .5 + .5 * np.sin(2 * np.pi * s * 1.05)), 0, .12)), .6), .6, 'characters/mother')
save('drops', mix(1.6, (air(.5, 200, 2400, lambda s: s ** 2 * 4), 0, .7), (boom(.8, 44, 7), .48, 1.3), (rope(.6), .45, .9), (heard('footstep07', .4, 40), .48, 1)), .95, 'characters/mother')
save('hums', hall(mix(6.0, *[(hum(f / 2, .8), .1 + .72 * k, .8) for k, f in enumerate((587, 698, 698, 523, 587, 440, 440, 392))]), .7), .5, 'characters/mother')
