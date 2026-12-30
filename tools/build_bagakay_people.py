"""Builds the people of Bagakay in assets/characters/bagakay/: Nicole as she was, her friend, and three who are still alive in
the town, for the game (Cower, Idle, Walk, Sit) and for the two clips, scripts/bagakay/story_clip.gd.

    python3 tools/build_bagakay_people.py [who ...]        (needs numpy)
"""
import math
import os
import sys

import numpy as np

import charkit
from charkit import smooth
from build_bagakay_foes import mass, OUT, TAR
from build_craben_clip import actor, man, walk, wave, woman, STAND
from build_october import BODY
from craben_body import Body
import human

VEIN = {'name': 'Glow', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}


def stain(skin, wide):
    """What she sees in the mirror: she holds her blouse up a little. Its own part, so that it can be hidden."""
    b = Body(1992); T = human.trunk
    B = [((0, .97, .004), .155 * wide, .112 * wide, .100), ((0, 1.03, .004), .149 * wide, .110 * wide, .100), ((0, 1.10, .004), .148 * wide, .112 * wide, .100), ((0, 1.16, .004), .150 * wide, .116 * wide, .100)]
    b.m.loft(B, lambda j, a: skin, T, n=22, arc=(-70, 70), caps=(False, False))
    mass(b, B, 0, 1.062, .026, T, 13, .10)
    return b.m


def dressed(m, top=None, below=None, waist=.93, coat=None):
    """Trousers of another color than the shirt, and nothing of a hospital on a coat: no badge, no pen."""
    out = []
    for one in m.tris['body']:
        p, c = np.asarray(one[0]), one[2]
        y, x, z = p[:, 1].mean(), p[:, 0].mean(), p[:, 2].mean()
        if below is not None and .12 < y < waist and abs(x) < .24 and near(c, top):
            one = (one[0], one[1], tint(c, top, below), one[3])
        if coat is not None and .60 < y < 1.30 and z > .05 and abs(x) > .035 and abs(x) < .2 and np.ptp(p[:, 0]) < .08 and not near(c, coat) and not brown(c):
            continue
        out.append(one)
    m.tris['body'] = out
    return m


line = lambda h: charkit.linear(charkit.rgb(h))
near = lambda c, h: np.linalg.norm(c / max(1e-6, c.max()) - line(h) / line(h).max()) < .25
tint = lambda c, was, now: np.clip(line(now) * (c.max() / line(was).max()), 0, 1)
brown = lambda c: c.max() < .045 or c[0] > c[2] * 1.8


# ---------------------------------------------------------------- takes for the game
SEAT = dict(y=.46 - .95, lean=6, up=-4, lf=.42, rf=.38, lx=.15, ly=.62, lz=.36, rx=-.15, ry=.62, rz=.36, lout=.7, rout=.7, curl=20)


def cower(who):
    """4 s on the floor, arms round the knees."""
    low = dict(y=.24 - .95, lean=38, up=-20, lf=.34, rf=.30, lx=.16, ly=.46, lz=.34, rx=-.14, ry=.44, rz=.34, lout=.9, rout=.9, curl=30)
    return who.take(4., [(0, low), (4., {})], lambda t, k: k.update(turn=9 * wave(t, 4.), lean=k['lean'] + .8 * wave(t, .5)))


def idle(who):
    return who.take(4., [(0, dict(lx=.24, ly=.94, lz=.14, rx=-.24, ry=.94, rz=.14, **STAND)), (4., {})], lambda t, k: k.update(turn=8 * wave(t, 4.)))


def hurry(who):
    return who.run(3.0, .72, lambda p: dict(ly=1.02, ry=1.02, lz=.16 - .24 * math.cos(math.tau * p), rz=.16 + .24 * math.cos(math.tau * p), lx=.27, rx=-.27), frames=18, lean=9., hip=-.045, stance=.46, reach=.34)


def sit(who):
    return who.take(4., [(0, SEAT), (4., {})], lambda t, k: k.update(turn=6 * wave(t, 4.), up=k['up'] + 3 * wave(t, 4., .3)))


def shows(who):
    """4 s: his left arm held out, so that one can look at it."""
    return who.take(4., [(0, dict(lx=-.03, ly=1.24, lz=.40, lout=1.1, rx=-.26, ry=.94, rz=.12, up=-10, lean=3, turn=6, **STAND)), (4., {})], lambda t, k: k.update(ly=k['ly'] + .006 * wave(t, .5), turn=k['turn'] + 3 * wave(t, 4.)))


def hangs(who):
    """4 s in the nest: held up by the arms, the head down. She breathes, and once she looks up."""
    return who.take(4., [(0, dict(lx=.46, ly=1.40, lz=.04, rx=-.46, ry=1.34, rz=.04, lf=.05, rf=-.03, up=-26, lean=5)), (1.6, {}), (2.2, dict(up=2, turn=8)), (2.9, {}), (4., {})], lambda t, k: k.update(lean=k['lean'] + 1.2 * wave(t, 2.)))


GAME = {'Cower': cower, 'Idle': idle, 'Walk': hurry, 'Sit': sit}


# ---------------------------------------------------------------- takes for the clips
def talks(who):
    """8 s on the sofa. She tells something, laughs, and at 5.6 s she stops and lays a hand on her stomach."""
    def more(t, k):
        gay = smooth((5.2 - t) / .4)
        k['ry'] += .05 * wave(t, 1.3) * gay
        k['lean'] += 2.4 * wave(t, .5) * gay * smooth((t - 2.4) / .4) * smooth((4.4 - t) / .4)
    return who.take(8., [(0, dict(SEAT, twist=12, turn=26, rx=-.20, ry=1.02, rz=.38, up=2)), (2.2, {}), (2.8, dict(up=12, lean=-2)), (4.4, {}), (5.0, dict(up=0, lean=6)), (5.6, {}), (6.1, dict(turn=0, twist=0, up=-26, lean=16, rx=-.02, ry=.98, rz=.20, rout=1.)), (7., dict(turn=22, up=-6)), (8., {})], more)


def sees(who):
    """10 s before the mirror. She lifts the hem, and then she sees it, and her hand goes to her mouth."""
    stand = dict(lean=8, up=-6, lx=.17, ly=1.04, lz=.24, rx=-.17, ry=1.04, rz=.24, lout=.9, rout=.9, curl=40, **STAND)
    return who.take(10., [(0, stand), (1.6, {}), (2.8, dict(ly=1.20, ry=1.20, lz=.21, rz=.21, up=-22, lean=12)), (4.6, {}), (5.1, dict(up=2, lean=-4)), (6.4, {}), (7.0, dict(rx=-.03, ry=1.52, rz=.16, rout=1.2, lean=-6)), (10., {})],
                    lambda t, k: k.update(side=1.2 * wave(t, .23) * smooth((t - 5.) / .5), breath=1 + 3 * smooth((t - 5.) / .5)))


def listens(who):
    """8 s on the sofa. They nod, and then they lean over: is something wrong?"""
    return who.take(8., [(0, dict(SEAT, twist=-12, turn=-26, up=2)), (2.6, {}), (3.0, dict(up=12, lean=0)), (4.4, {}), (5.8, dict(up=0)), (6.6, dict(lean=18, turn=-34, lx=.05, ly=.82, lz=.44)), (8., {})],
                    lambda t, k: k.update(up=k['up'] + 5 * max(0., wave(t, 1.4)) * smooth((2.4 - t) / .3)))


def wonders(who):
    """8 s alone on the sofa. They look to the clock, then to the bathroom door, and get up."""
    up = dict(y=0., lean=4, lf=.10, rf=-.06, lx=.26, ly=.94, lz=.14, rx=-.26, ry=.94, rz=.14, up=0)
    return who.take(8., [(0, dict(SEAT, up=16, turn=24)), (2.2, {}), (3., dict(up=0, turn=-52)), (4.8, {}), (5.5, dict(lean=34)), (6.3, dict(up, turn=-40)), (8., {})])


def knocks(who):
    """6 s at a door. Three knocks, an ear at the wood, and then a step back."""
    hold = dict(lean=8, lx=.24, ly=.94, lz=.14, rx=-.12, ry=1.36, rz=.36, rout=.8, curl=52, **STAND)
    return who.take(6., [(0, hold), (1.8, {}), (2.4, dict(lean=16, turn=36, rz=.34, curl=8, lx=.16, ly=1.30, lz=.38)), (4.2, {}), (4.7, dict(z=-.30, lean=-12, up=14, turn=0, lx=.22, ly=1.30, lz=.34, rx=-.22, ry=1.34, rz=.34, lh=-50, rh=-50)), (6., {})],
                    lambda t, k: k.update(rz=k['rz'] + .07 * max(0., wave(t, .42)) * smooth((1.7 - t) / .1)))


def huddles(who):
    """6 s behind a bed with others. She looks up, and quickly down again."""
    low = dict(y=.24 - .95, lean=34, up=-24, lf=.34, rf=.30, lx=.12, ly=.50, lz=.36, rx=-.10, ry=.48, rz=.36, lout=.9, rout=.9, curl=30)
    return who.take(6., [(0, low), (2., {}), (2.6, dict(up=20, turn=24)), (4., {}), (4.3, dict(up=-30, turn=0, lean=44)), (6., {})], lambda t, k: k.update(side=1.4 * wave(t, .27)))


CAST = {
    'nicole_before': (lambda: {'Nicole': dressed(woman('nicole', True, skin='#c69c7e', hair='#1c1413', top='#b99f66', skirt='#4a5a6c', leg='#b98f73', shoe='#6a4a38', inner='#e0d6bd', lip='#a5524a', brow='#1c1413', eye='#2c1d18'), coat='#b99f66'), 'Stain': stain('#c69c7e', 1.0)},
                      {'Cower': cower, 'Idle': idle, 'Walk': walk, 'Sit': sit, 'Talks': talks, 'Sees': sees, 'Huddles': huddles}, 9),
    'friend': (lambda: {'Friend': dressed(man(False, plain=True, SCRUBS='#6f8f86', SKIN='#b88a6c', HAIR='#201613', CLOG='#4a3a30', SOLE='#2a221c', UNDER='#c9c2ae'), '#6f8f86', '#46505e')}, GAME | {'Listens': listens, 'Wonders': wonders, 'Knocks': knocks}, 9),
    'keeper': (lambda: {'Keeper': dressed(man(False, plain=True, SCRUBS='#8f5a4a', SKIN='#a87a5c', HAIR='#3a3532', CLOG='#2a2a2c', UNDER='#e0dccc'), '#8f5a4a', '#4a4a46')}, GAME, 0),
    'carpenter': (lambda: {'Carpenter': dressed(man(False, plain=True, beard='#9c978c', SCRUBS='#6d6f58', SKIN='#9c6f52', HAIR='#8d887e', CLOG='#3a2a1e', UNDER='#b8b09a'), '#6d6f58', '#5a4c3e')}, GAME | {'Shows': shows}, 0),
    'teacher': (lambda: {'Teacher': dressed(woman('teacher', True, skin='#bd957a', hair='#5b5450', top='#6a5a6c', skirt='#33323c', leg='#a07f69', shoe='#221c1c', inner='#ded6c2', lip='#8f4a44', brow='#4a4340', eye='#2c1d18'), coat='#6a5a6c')}, GAME, 0),
    'cook': (lambda: {'Cook': dressed(woman('cook', True, skin='#b0805f', hair='#4a332a', top='#b8622e', skirt='#e0dac8', leg='#96694e', shoe='#3c3a38', inner='#e8e0cc', lip='#9a5048', brow='#241b18', eye='#2c1d18'), coat='#b8622e')}, GAME, 0),
    'nurse': (lambda: {'Nurse': dressed(woman('nurse', True, skin='#c0967a', hair='#2a1d18', top='#8fb3b0', skirt='#dfe2dc', leg='#c9c2b4', shoe='#d8d6ce', inner='#eceae0', lip='#9c524a', brow='#241a16', eye='#2c1d18'), coat='#8fb3b0')}, GAME | {'Hangs': hangs}, 0),
    'driver': (lambda: {'Driver': dressed(man(False, plain=True, SCRUBS='#c08a3a', SKIN='#946447', HAIR='#17120f', CLOG='#5a4632', UNDER='#d8d2c4'), '#c08a3a', '#3c4a60')}, GAME, 0),
}

if __name__ == '__main__':
    for title in sys.argv[1:] or CAST:
        make, takes, _ = CAST[title]
        parts, one, animations = make(), actor(), {}
        for name, take in takes.items():
            one.worst = 0.
            animations[name] = take(one)
            print(f'{title:13} {name:8} {animations[name][0]:5.2f} s  leg stretch {one.worst * 1000:.0f} mm')
        path = os.path.join(OUT, title + '.glb')
        used = {k: v for k, v in {'body': BODY, 'glow': VEIN}.items() if any(k in part.tris for part in parts.values())}
        charkit.write_glb(path, title.capitalize(), parts, one.sk, animations, used)
        print(f'{title:13} {" + ".join(f"{k} {part.count}" for k, part in parts.items())} triangles, {os.path.getsize(path) / 1024:.0f} KB')
