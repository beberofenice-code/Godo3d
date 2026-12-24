"""Makes the songs in assets/music from the recordings in tools/music. scripts/music.gd plays them.

    python3 tools/build_music.py        (needs numpy and ffmpeg)

All five are songs made with Google's Gemini. To change one, save the new one in tools/music and use whole() or loop() for it
below.
"""
import os
import re
import subprocess

import numpy as np

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, '..', 'assets', 'music')
RATE = 44100
## All songs are equally loud, in LUFS. How loud each is played stands in scripts/music.gd.
LOUD = -18.0


def read(name):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(HERE, 'music', name + '.mp3'), '-ac', '2', '-ar', str(RATE), '-f', 'f32le', '-'], check=True, capture_output=True).stdout
    return np.frombuffer(raw, '<f4').astype(float).reshape(-1, 2)


def loop(x, start, end, blend=1.5):
    """From start to end in seconds. The last part fades into what comes before the start, so the seam cannot be heard."""
    a, b, k = int(start * RATE), int(end * RATE), int(blend * RATE)
    y = x[a:b].copy()
    up = np.sin(np.linspace(0, np.pi / 2, k))[:, None]
    y[-k:] = y[-k:] * up[::-1] + x[a - k:a] * up
    return y


def whole(x, tail=2.0):
    """The song as it is, without the silence behind it, and with a short rest before it begins again."""
    loud = np.flatnonzero(np.abs(x).max(1) > .004)
    x = x[:loud[-1]]
    fade = np.clip(np.arange(len(x))[::-1] / RATE, 0, 1)[:, None]
    return np.concatenate([x * fade, np.zeros((int(tail * RATE), 2))])


def loudness(x):
    told = subprocess.run(['ffmpeg', '-v', 'info', '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-i', '-', '-af', 'ebur128', '-f', 'null', '-'], input=x.astype('<f4').tobytes(), capture_output=True).stderr.decode()
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', told)[-1])


def save(name, x):
    x = x * 10 ** ((LOUD - loudness(x)) / 20)
    # Peaks are rounded off, not cut.
    over = np.abs(x) > .7
    x = np.where(over, np.sign(x) * (.7 + .28 * np.tanh((np.abs(x) - .7) / .28)), x)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + '.ogg')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-map_metadata', '-1', path], input=x.astype('<f4').tobytes(), check=True)
    print('%-7s %6.1f s  %5.2f MB  peak %.2f' % (name, len(x) / RATE, os.path.getsize(path) / 1e6, np.abs(x).max()))


def main():
    save('menu', whole(read('derelict_wards')))
    save('ending', whole(read('dawn_after'), 0.5))

    breath = read('shrouded_breath')
    save('near', loop(breath, *NEAR))

    # It says everything twice, 80 s apart. So it plays once from its beginning, and then goes round from CALM on: that is
    # loop_offset in assets/music/calm.ogg.import.
    wards = read('deserted_wards')
    save('calm', np.concatenate([wards[:int(CALM[0] * RATE)], loop(wards, *CALM)]))

    # Without the quiet moment before the first hit: it has to be there when he is seen. After that it goes round from
    # CHASE on, 64 bars of 1.6 s, and the blend is over right before the beat.
    pursuit = read('terrifying_pursuit')
    save('chase', np.concatenate([pursuit[int(FIRST_HIT * RATE):int(CHASE[0] * RATE)], loop(pursuit, *CHASE, .3)]))


# Where the loops begin and end, in seconds: two places that sound alike.
NEAR = 14.42, 89.85
CALM = 45.8, 125.8
CHASE = 8.8, 111.2
FIRST_HIT = .8

if __name__ == '__main__':
    main()
