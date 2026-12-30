"""Makes the sounds of Bagakay: the doorbell nobody finds, near and far, the bell of the church, the wind in the streets,
and the voices of the infected and of Nicole, which are the sleepless of Craben, turned and drowned in something thick.

    python3 tools/bagakay/sounds.py        (needs numpy)
"""
import os
import wave

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets')
RATE = 22050
dice = np.random.default_rng(610)
t = lambda s: np.arange(int(RATE * s)) / RATE
unit = lambda x: x / max(1e-9, np.abs(x).max())


def band(x, low, high):
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) * np.exp(-(np.clip(low - f, 0, None) / (low * .3)) ** 2) * np.exp(-(np.clip(f - high, 0, None) / (high * .3)) ** 2), len(x))


def save(name, x, peak, where='bagakay'):
    x = unit(x) * peak
    fade = int(RATE * .01); x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(ROOT, where, 'sounds', name + '.wav'), 'wb') as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE); f.writeframes((x * 32767).astype('<i2').tobytes())


def load(path):
    with wave.open(os.path.join(ROOT, path)) as f:
        return np.frombuffer(f.readframes(f.getnframes()), '<i2') / 32768, f.getframerate()


def mix(seconds, *parts):
    out = np.zeros(int(RATE * seconds))
    for x, at, loud in parts:
        a = int(RATE * at); x = x[:max(0, len(out) - a)]; out[a:a + len(x)] += x * loud
    return out


def streets(x, wet, seconds=2.6):
    """The walls of an empty town answer, late and dull."""
    tail = dice.normal(size=int(RATE * seconds)) * np.exp(-t(seconds) * 2.4); tail[:int(RATE * .05)] = 0
    n = len(x) + len(tail); far = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(band(tail, 160, 1800), n), n)
    return np.concatenate([x, np.zeros(len(tail))]) + unit(far) * wet * np.abs(x).max()


def plate(pitch, seconds, sag=0.):
    """One plate of a chime, struck once. sag: it goes flat while it rings."""
    s = t(seconds); way = pitch * (1 - sag * s / seconds); p = 2 * np.pi * np.cumsum(way) / RATE
    return sum(a * np.sin(k * p + k) * np.exp(-s * d) for k, a, d in ((1, 1, 2.3), (2.76, .35, 4.5), (5.4, .16, 9), (8.9, .07, 16))) + band(dice.normal(size=len(s)), 1500, 5000) * np.exp(-s * 160) * .5


ding = mix(3.0, (unit(plate(659, 2.2)), 0, 1), (unit(plate(523, 2.2, .012)), .62, .95))
save('doorbell', streets(ding, .25, 1.6), .8)
save('doorbell_far', band(streets(ding, .9, 3.2), 180, 1300), .8)
save('doorbell_last', streets(mix(4.4, (unit(plate(659, 2.4)), 0, 1), (unit(plate(523, 3.6, .10)), .9, 1)), .35, 2.4), .85)


def bell(pitch, seconds):
    s = t(seconds)
    return sum(a * np.sin(2 * np.pi * pitch * k * s + k * 3) * np.exp(-s * d) for k, a, d in ((.5, .8, .5), (1, 1, .8), (1.19, .75, 1.1), (1.5, .5, 1.5), (2, .7, 1.7), (2.67, .35, 2.8), (3.0, .3, 3.4), (4.1, .2, 5))) + band(dice.normal(size=len(s)), 600, 3500) * np.exp(-s * 60) * .5


save('church_bell', streets(unit(bell(196, 4.5)), .3, 2.4), .92)
s = t(1.3); rope = band(dice.normal(size=len(s)), 300, 1400) * (np.sin(2 * np.pi * 9 * s) > .3) * np.sin(np.pi * s / 1.3)
save('rope', unit(rope), .5)
# 10 s of wind that goes round: only whole waves in it.
n = RATE * 10; s = np.arange(n) / RATE; w = band(dice.normal(size=n), 90, 420) * (1 + .5 * np.sin(2 * np.pi * s / 10)) + .35 * band(dice.normal(size=n), 500, 720) * (1 + .8 * np.sin(2 * np.pi * s / 5 + 1))
with wave.open(os.path.join(ROOT, 'bagakay/sounds/wind.wav'), 'wb') as f:
    f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE); f.writeframes((unit(w) * .6 * 32767).astype('<i2').tobytes())
k = lambda seconds, deep, dies: np.sin(2 * np.pi * (deep * t(seconds) + deep * .5 * (1 - np.exp(-t(seconds) * 25)) / 25)) * np.exp(-t(seconds) * dies)
save('knock', mix(1.0, *[(unit(k(.2, 170, 26) + band(dice.normal(size=int(RATE * .2)), 300, 1800) * np.exp(-t(.2) * 70) * .5), .28 * i, 1 - .08 * i) for i in range(3)]), .7)


def drowned(path, speed, thick, low=70, high=4200):
    x, rate = load(path); at = np.arange(0, len(x) - 1, rate / RATE * speed); x = np.interp(at, np.arange(len(x)), x); s = t(1)[:0]; s = np.arange(len(x)) / RATE
    wet = x * (1 + .8 * np.sin(2 * np.pi * (31 + 9 * np.sin(2 * np.pi * 2.3 * s)) * s))
    return band(unit(x) * (1 - thick) + unit(wet) * thick, low, high)


OLD = 'characters/sleepless/sounds/'
for name, speed, thick, peak in (('step', 1.12, 0, .7), ('wake', 1.22, .6, .85), ('grab', 1.16, .5, .85), ('hurt', 1.2, .5, .85), ('die', 1.15, .6, .9)):
    save(name, drowned(OLD + name + '.wav', speed, thick), peak, 'characters/bagakay')
s = t(2.4)                                                                                                  # what they breathe
save('gulp', band(dice.normal(size=len(s)), 260, 1500) * np.maximum(0, np.sin(2 * np.pi * s / 2.4)) ** 2 + .7 * band(dice.normal(size=len(s)), 200, 700) * np.maximum(0, -np.sin(2 * np.pi * s / 2.4)) ** 2 * (1 + np.sin(2 * np.pi * 27 * s)), .5, 'characters/bagakay')


def voice(seconds, pitch, rough, dies):
    """Her own voice is still in it, a third above the other one."""
    s = t(seconds); way = np.interp(s, np.linspace(0, seconds, len(pitch)), pitch); out = 0
    for k, loud in ((1, 1), (.5, .8), (1.26, .5)):
        p = 2 * np.pi * np.cumsum(way * k * (1 + .02 * np.sin(2 * np.pi * 6.1 * s + k)) * (1 + rough * .03 * band(dice.normal(size=len(s)), 20, 90) / .1)) / RATE
        saw = sum(np.sin(p * h) / h for h in range(1, 14)); out = out + loud * sum(a * band(saw, f * .8, f * 1.2) for f, a in ((620, 1), (1250, .8), (2900, .45)))
    return (unit(out) + rough * .3 * unit(band(dice.normal(size=len(s)), 800, 4000))) * np.minimum(1, s * 14) * np.minimum(1, (seconds - s) * dies)


save('nicole_scream', streets(voice(2.2, (300, 620, 780, 700, 520, 260), 1., 2.), .35, 1.6), .92, 'characters/bagakay')
save('nicole_grab', voice(1.1, (240, 460, 520, 300), 1., 4.), .85, 'characters/bagakay')
save('nicole_hurt', voice(1.0, (640, 820, 560, 420), .8, 4.), .85, 'characters/bagakay')
save('nicole_wake', voice(1.8, (180, 210, 260, 230, 170), .5, 1.6), .7, 'characters/bagakay')
hum = voice(4.8, (392, 392, 330, 330, 392, 440, 392, 330, 294, 294, 330, 262), .06, 1.2)
save('nicole_hum', streets(band(hum, 200, 1500), .5, 2.), .55, 'characters/bagakay')
x, r = load('characters/bagakay/sounds/step.wav'); save('nicole_step', mix(.7, (unit(x), 0, 1), (unit(k(.4, 58, 11)), 0, .8), *[(unit(band(dice.normal(size=600), 1500, 6000) * np.exp(-np.arange(600) / 90)), a, .2) for a in (.16, .24, .30, .41)]), .85, 'characters/bagakay')


# ---- the Stormglass
def crackle(seconds, many, high=7000):
    out = np.zeros(int(RATE * seconds))
    for _ in range(many):
        a = dice.integers(0, len(out) - 400); n = dice.integers(20, 300)
        out[a:a + n] += dice.normal(size=n) * np.exp(-np.arange(n) / (n * .25)) * dice.uniform(.2, 1)
    return band(out, 900, high)


def sweep(a, b, seconds, power=1.):
    f = a + (b - a) * (t(seconds) / seconds) ** power
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def zap(seconds, top, low, dies):
    s = t(seconds); f = low + (top - low) * np.exp(-s * dies); p = 2 * np.pi * np.cumsum(f) / RATE
    return np.sign(np.sin(p)) * .35 * np.exp(-s * 13) + band(dice.normal(size=len(s)), 700, 8000) * np.exp(-s * 26) + np.sin(2 * np.pi * 95 * s) * np.exp(-s * 18) * .8


bits = lambda n, seconds: mix(seconds, *[(np.sin(2 * np.pi * f * t(.5)) * np.exp(-t(.5) * dice.uniform(9, 26)), dice.uniform(0, seconds - .7) ** 1.0, dice.uniform(.1, .5)) for f in dice.uniform(2200, 7600, n)])
save('storm_bolt', mix(.42, (unit(zap(.3, 2600, 160, 24)), 0, 1), (unit(crackle(.4, 14)), .02, .4)), .8)
grow = np.linspace(0, 1, int(RATE * .9)) ** 1.4
save('storm_charge', (sweep(110, 1250, .9, 1.8) * .5 + sweep(166, 1880, .9, 1.8) * .3 + unit(crackle(.9, 60)) * .7) * grow, .6)
save('storm_big', streets(mix(1.3, (unit(zap(.9, 3400, 60, 11)), 0, 1), (np.sin(2 * np.pi * (52 * t(1.1) + 14 * np.exp(-t(1.1) * 9))) * np.exp(-t(1.1) * 5), 0, 1), (unit(crackle(1.2, 70)), .05, .5)), .35, 1.4), .95)
save('storm_shatter', streets(mix(1.7, (band(dice.normal(size=int(RATE * .4)), 1800, 9000) * np.exp(-t(.4) * 20), 0, 1.2), (np.sin(2 * np.pi * 60 * t(.5)) * np.exp(-t(.5) * 9), 0, .9), (unit(bits(90, 1.7)), .01, .9), (unit(crackle(.8, 30)), 0, .4)), .2, 1.0), .9)
clack = lambda f, s=.12: unit(band(dice.normal(size=int(RATE * s)), f, f * 3) * np.exp(-t(s) * 55))
wake = (sweep(90, 620, .42, .8) + .5 * sweep(180, 1240, .42, .8)) * np.sin(np.pi * t(.42) / .42) ** .6
save('storm_cell', mix(1.8, (clack(700), .10, .8), (band(dice.normal(size=int(RATE * .3)), 400, 2200) * np.linspace(1, 0, int(RATE * .3)), .14, .12), (clack(500), 1.28, 1), (clack(1400), 1.34, .6), (unit(wake), 1.33, .45), (unit(crackle(.35, 12)), 1.40, .35)), .75)
save('storm_wake', mix(1.6, (unit((sweep(60, 480, 1.3, 1.5) + .5 * sweep(121, 962, 1.3, 1.5)) * np.sin(np.pi * t(1.3) / 1.3)), 0, .8), (unit(crackle(1.0, 40)), .4, .5), (clack(900), 1.2, .7)), .7)


# ---- the ice box and the large one
def growl(seconds, pitch, rough):
    s = t(seconds); way = np.interp(s, np.linspace(0, seconds, len(pitch)), pitch) * (1 + rough * band(dice.normal(size=len(s)), 10, 45) / 3)
    p = 2 * np.pi * np.cumsum(way) / RATE; saw = sum(np.sin(p * h) / h for h in range(1, 18))
    out = sum(a * band(saw, f * .75, f * 1.3) for f, a in ((180, 1), (460, .9), (980, .5))) + band(dice.normal(size=len(s)), 300, 2600) * .10 * np.abs(np.sin(p / 2))
    return out * np.sin(np.pi * np.clip(s / seconds, 0, 1)) ** .5


save('ice_slides', mix(.42, (unit(band(dice.normal(size=int(RATE * .3)), 1400, 6500) * np.sin(np.pi * t(.3) / .3) ** 2), 0, .45), (unit(np.sin(2 * np.pi * 1900 * t(.12)) * np.exp(-t(.12) * 60)), .26, .5), (clack(380, .1), .26, .9)), .6)
save('big_roars', streets(growl(1.5, (62, 88, 104, 92, 58), .5), .3, 1.6), .95)
save('big_step', mix(.6, (np.sin(2 * np.pi * (46 * t(.45) + 9 * np.exp(-t(.45) * 14))) * np.exp(-t(.45) * 11), 0, 1), (clack(240, .2), 0, .4), (unit(bits(8, .7))[:int(RATE * .4)], .04, .10)), .85, 'characters/bagakay')


# ---- the jeepney
def horn(seconds, at=1.):
    s = t(seconds); p = 2 * np.pi * s * (1 + .004 * np.sin(2 * np.pi * 7 * s)); on = np.minimum(1, s * 60) * np.minimum(1, (seconds - s) * 30)
    return on * sum(np.sin(p * f * at * h) / h ** .8 for f in (349, 440) for h in range(1, 9))


save('jeep_horn', streets(horn(1.1), .3, 1.4), .8)
save('jeep_calls', streets(mix(1.5, (horn(.28), 0, 1), (horn(.75), .45, 1)), .25, 1.4), .8)
save('man_screams', band(streets(voice(1.7, (170, 330, 390, 350, 180), .35, 1.8), .6, 2.4), 150, 2600), .75)


# ---- the tower in the park, and who comes there at the end
s7 = t(7.0); way7 = np.interp(s7, (0, 1.6, 2.6, 3.6, 4.6, 7.0), (120, 560, 610, 520, 600, 90)); p7 = 2 * np.pi * np.cumsum(way7) / RATE
save('tower_siren', streets(band(sum(np.sin(p7 * h) / h for h in (1, 2, 3, 5, 7)), 140, 3600) * np.interp(s7, (0, .5, 5.0, 7.0), (0, 1, 1, 0)), .45, 2.2), .85)
save('giant_roars', streets(growl(3.0, (30, 44, 58, 62, 50, 26), .7) + .5 * np.pad(growl(2.4, (92, 140, 120, 70), .8), (0, int(RATE * 3.0) - int(RATE * 2.4))), .45, 2.6), .98)
save('giant_step', mix(1.0, (np.sin(2 * np.pi * (31 * t(.8) + 7 * np.exp(-t(.8) * 9))) * np.exp(-t(.8) * 6), 0, 1), (clack(130, .3), 0, .5), (band(dice.normal(size=int(RATE * .6)), 200, 1400) * np.exp(-t(.6) * 9), .03, .12)), .95, 'characters/bagakay')
save('giant_slams', streets(mix(1.2, (np.sin(2 * np.pi * (42 * t(.7) + 12 * np.exp(-t(.7) * 14))) * np.exp(-t(.7) * 8), 0, 1), (clack(420, .25), 0, .9), (clack(1200, .2), .03, .5), (band(dice.normal(size=int(RATE * .5)), 250, 2600) * np.exp(-t(.5) * 11), .02, .35)), .25, 1.2), .95)
save('giant_reaches', mix(1.1, (unit(band(dice.normal(size=int(RATE * 1.0)), 180, 1500) * np.sin(np.pi * t(1.0)) ** 2), 0, .7), (unit(growl(1.0, (50, 74, 96), .9)), 0, .5)), .7)
save('locker', mix(.8, (clack(500), 0, .8), (clack(1500), .07, .5), (unit(band(sweep(300, 900, .5), 200, 2000)) * np.exp(-t(.5) * 6), .12, .25)), .6)
rings = lambda f, seconds, dies: sum(a * np.sin(2 * np.pi * f * k * t(seconds) + k) * np.exp(-t(seconds) * dies * (1 + .5 * i)) for i, (k, a) in enumerate(((1, 1), (2.31, .7), (3.87, .5), (5.6, .3))))
save('steel_step', mix(.5, (clack(900, .1), 0, .5), (unit(rings(310, .42, 13)), 0, .8), (unit(band(dice.normal(size=int(RATE * .2)), 2500, 7000) * np.exp(-t(.2) * 40)), 0, .2)), .55)
save('steel_hit', streets(mix(2.2, (np.sin(2 * np.pi * 47 * t(.7)) * np.exp(-t(.7) * 8), 0, 1), (clack(700, .2), 0, .9), (unit(rings(142, 2.0, 2.6)), 0, .9), (unit(rings(233, 1.6, 4)), .01, .4)), .25, 1.6), .95)
