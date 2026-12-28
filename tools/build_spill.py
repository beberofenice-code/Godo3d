"""Builds assets/characters/spill/spill.glb: coffee that stands up, as on docs/sketches/craben/08_fighting.svg. About 0.42 m high,
eyes that glow, and the splinters of broken cups for teeth. It comes out of sinks and drains.

    python3 tools/build_spill.py        (needs numpy)

This overwrites the .glb. scripts/craben/spill.gd expects the speeds below, and the takes by their names.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'spill', 'spill.glb')
COFFEE, DEEP, FOAM, CUP, AMBER, CORE, PUPIL = '#4a2614', '#1a0c05', '#9a683e', '#f1ede0', '#ff9a2e', '#ffd890', '#1a0c05'

sk = Skeleton([('Root', None, (0, 0, 0)), ('Low', 'Root', (0, .04, 0)), ('High', 'Low', (0, .17, 0)),
               ('LeftArm', 'Low', (.105, .20, .02)), ('LeftHand', 'LeftArm', (.205, .23, .06)),
               ('RightArm', 'Low', (-.105, .20, .02)), ('RightHand', 'RightArm', (-.205, .23, .06))])
m = Mesh(seed=88, jitter=.05)
only = lambda b: {b: 1.}
body = lambda p: blend(blend(only('Root'), only('Low'), smooth((p[1] - .01) / .06)), only('High'), smooth((p[1] - .13) / .12))

RINGS = [((0, .002, 0), .245, .225, .235), ((.01, .016, 0), .205, .190, .200), ((0, .05, 0), .155, .145, .150), ((-.004, .11, 0), .138, .128, .130), ((0, .19, .004), .134, .122, .122),
         ((.004, .27, .008), .124, .112, .108), ((.006, .34, .010), .094, .086, .082), ((.012, .39, .006), .052, .048, .046), ((.026, .425, .000), .014, .013, .013)]
m.loft(RINGS, lambda j, a: shade(COFFEE, (.16 if int(a / 26 + j) % 3 == 0 else -.06) - (.14 if 110 < a < 250 else 0) + (.10 if j > 5 else 0)), body, n=14, power=2.)


def front(x, y, out=.0):
    ys = [r[0][1] for r in RINGS]
    w, f, cz = (float(np.interp(y, ys, [v(r) for r in RINGS])) for v in (lambda r: r[1], lambda r: r[2], lambda r: r[0][2]))
    return np.array([x, y, cz + f * math.sqrt(max(0, 1 - (x / w) ** 2)) + out])


def spot(x, y, w, h, out, color, material='body', n=9, tilt=0.):
    pts = []
    for i in range(n):
        u, v = w * math.sin(math.tau * i / n), h * math.cos(math.tau * i / n)
        pts.append(front(x + u * math.cos(tilt) - v * math.sin(tilt), y + u * math.sin(tilt) + v * math.cos(tilt), out))
    for i in range(1, n - 1):
        m.tri((pts[0], pts[i], pts[i + 1]), color, body, out_dir=(0, 0, 1), material=material)


for s, r in ((-1, 1.), (1, 1.22)):                                                                          # one eye larger than the other
    x, y = s * .046, .302 + .006 * s
    spot(x, y, .034 * r, .034 * r, .003, DEEP)
    spot(x, y, .027 * r, .028 * r, .006, AMBER, 'glow')
    spot(x, y, .017 * r, .018 * r, .009, CORE, 'glow')
    spot(x + .003, y - .002, .007, .009, .012, PUPIL)
spot(0, .186, .088, .058, .004, DEEP, n=12)                                                                 # the mouth
spot(0, .176, .050, .030, .006, '#5f2c10')
for i in range(7):                                                                                          # teeth: splinters of cups
    x = -.066 + .022 * i
    top, long = .186 + .054 * math.sqrt(1 - (x / .088) ** 2), .036 + .014 * ((i * 5) % 3)
    a, b, c = front(x - .011, top, .008), front(x + .011, top + .003, .008), front(x + .004 * (-1) ** i, top - long, .020)
    m.tri((a, b, c), shade(CUP, -.06 * (i % 2)), body, out_dir=(0, 0, 1))
for i in range(5):
    x = -.044 + .022 * i
    low, long = .186 - .054 * math.sqrt(1 - (x / .088) ** 2), .026 + .010 * ((i * 2) % 3)
    m.tri((front(x - .010, low, .008), front(x + .010, low, .008), front(x + .003, low + long, .018)), shade(CUP, -.12), body, out_dir=(0, 0, 1))
m.tube([front(.058, .385, .0) + (0, 0, -.03), front(.080, .400, .0) + (0, 0, -.03), front(.088, .372, .0) + (0, 0, -.035)], .008, CUP, only('High'))          # the handle of a cup
for a, y, r in ((40, .10, .020), (75, .22, .014), (150, .14, .022), (200, .26, .016), (290, .12, .018), (320, .24, .012)):          # foam
    t = math.radians(a)
    c = np.array([math.sin(t) * .135, y, math.cos(t) * .128])
    m.box(c, (r, r, r), FOAM, body, euler(x=30, y=a, z=20))
for i in range(9):                                                                                          # it runs out at the foot
    t = math.tau * (i + .3 * (i % 2)) / 9
    d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
    m.tri((d * .19 - e * .05 + (0, .006, 0), d * .19 + e * .05 + (0, .006, 0), d * (.27 + .05 * (i % 3)) + (0, .003, 0)), shade(COFFEE, -.10), only('Root'), out_dir=(0, 1, 0))
for side, s in (('Left', 1), ('Right', -1)):
    A, H = only(side + 'Arm'), only(side + 'Hand')
    m.loft([((s * .085, .195, .015), .030, .030, .030), ((s * .120, .205, .026), .026, .026, .026), ((s * .165, .220, .045), .020, .020, .020), ((s * .205, .232, .060), .019, .019, .019)], shade(COFFEE, .06), A, n=6, axis='x')
    m.loft([((s * .200, .230, .058), .019, .019, .019), ((s * .222, .262, .085), .020, .020, .020), ((s * .230, .285, .100), .016, .016, .016)], shade(COFFEE, .10), H, n=6)
    for k in (-1, 0, 1):
        c = np.array([s * .230, .285, .102])
        m.spike((c + (-.007 + k * .012, 0, 0), c + (.007 + k * .012, 0, 0), c + (k * .012, .004, .012)), c + (k * .026, .040, .030), shade(COFFEE, .16), H)

print(f'{m.count} triangles')


def take(seconds, frames, f):
    """f(part of the time) -> ({bone: (x, y, z)}, how high, how far ahead)"""
    out = []
    for i in range(frames + 1):
        turns, up, ahead = f(i / frames)
        out.append(({k: euler(*v) for k, v in turns.items()}, np.array([0., up, ahead])))
    return seconds, out, 0


sin = lambda p, times=1, late=0.: math.sin(math.tau * (p * times + late))
idle = lambda p: ({'Low': (4 * sin(p), 0, 5 * sin(p, 1, .25)), 'High': (6 * sin(p, 1, .1), 6 * sin(p), 9 * sin(p, 1, .35)), 'LeftArm': (0, 0, 14 * sin(p, 2)), 'RightArm': (0, 0, 14 * sin(p, 2, .3))}, 0, 0)


def slosh(hop, lean, reach):
    def f(p):
        up = max(0., sin(p, 2)) * hop
        return ({'Low': (lean + 9 * sin(p, 2, .1), 0, 8 * sin(p)), 'High': (lean * .7 + 12 * sin(p, 2, -.08), 0, 12 * sin(p, 1, -.1)),
                 'LeftArm': (-reach + 16 * sin(p), -20, 20 * sin(p, 2)), 'RightArm': (-reach - 16 * sin(p), 20, -20 * sin(p, 2)), 'LeftHand': (-14, 0, 0), 'RightHand': (-14, 0, 0)}, up, 0)
    return f


def leap(p):
    """Down, up at him with its mouth open, and back."""
    keys = [(0, -4, 0, 0, 0), (.24, 20, 0, -.01, 20), (.46, -26, .26, .22, -70), (.62, 26, .20, .30, -100), (.80, 18, .0, .12, -30), (1, 0, 0, 0, 0)]
    j = max(i for i in range(len(keys)) if keys[i][0] <= p)
    a, b = keys[j], keys[min(j + 1, len(keys) - 1)]
    t = smooth((p - a[0]) / max(1e-6, b[0] - a[0])) if a is not b else 0
    lean, up, ahead, arms = (x + (y - x) * t for x, y in zip(a[1:], b[1:]))
    return {'Low': (lean, 0, 0), 'High': (lean * .9, 0, 0), 'LeftArm': (arms, -14, 10), 'RightArm': (arms, 14, -10), 'LeftHand': (arms * .3, 0, 0), 'RightHand': (arms * .3, 0, 0)}, up, ahead


animations = human.report({'Idle': take(1.8, 24, idle), 'Walk': take(.80, 20, slosh(.025, 8, 10)), 'Hunt': take(.46, 14, slosh(.055, 18, 40)), 'Leap': take(.80, 24, leap)}, m, sk)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
write_glb(OUT, 'Spill', m, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}},
    'glow': {'name': 'Glow', 'doubleSided': True, 'emissiveFactor': [1, .6, .2], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}})
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
