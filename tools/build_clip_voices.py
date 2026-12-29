"""Makes assets/voices/clips/*.wav out of the recordings in tools/voices/clips: without the silence at both ends, all
equally loud, and the voice on the phone as a phone sounds. Needs ffmpeg and numpy.
The voices are from ElevenLabs (model eleven_v4): George tells, Sarah is Fiona, Lily calls, Harry is the survivor, Brian is Dr. Jose.
In October 1988 Matilda is Cruz and Bill is Santos."""
import os, subprocess, wave
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
FROM, TO = os.path.join(HERE, 'voices/clips'), os.path.join(HERE, '../assets/voices/clips')
RATE, LOUD, PEAK = 24000, .115, .92
FASTER = {'opening_077_0': 1.10, 'october_cruz_017_8': 1.13, 'october_santos_017_8': 1.13, 'october_santos_013_2': 1.06, 'october_santos_060_6': 1.05}
PHONE = 'highpass=f=420,highpass=f=420,lowpass=f=3000,lowpass=f=3000,'

os.makedirs(TO, exist_ok=True)
for file in sorted(os.listdir(FROM)):
    name = file[:-4]
    way = (PHONE if name == 'caller' else 'highpass=f=70,') + f"atempo={FASTER.get(name, 1)}"
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(FROM, file), '-af', way, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True, stdin=subprocess.DEVNULL).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    step = RATE // 100
    level = np.sqrt((x[:len(x) // step * step].reshape(-1, step) ** 2).mean(1))
    heard = np.flatnonzero(level > level.max() * .03)
    a, b = max(heard[0] * step - RATE // 20, 0), min((heard[-1] + 1) * step + RATE // 6, len(x))
    x, level = x[a:b].copy(), level[heard[0]:heard[-1] + 1]
    x *= LOUD / np.sqrt((level[level > level.max() * .1] ** 2).mean())
    x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + (PEAK - .6) * np.tanh((np.abs(x) - .6) / (PEAK - .6))), x)      # soft at the top
    n = RATE // 50
    x[:n] *= np.linspace(0, 1, n); x[-3 * n:] *= np.linspace(1, 0, 3 * n)
    with wave.open(os.path.join(TO, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((x * 32767).astype('<i2').tobytes())
    print(f'{name:16s} {len(x) / RATE:.2f} s, peak {np.abs(x).max():.2f}')
