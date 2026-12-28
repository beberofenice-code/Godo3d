"""Builds assets/characters/dragger/dragger.glb: a patient without legs, as on docs/sketches/craben/08_fighting.svg. He is 0.7 m
high and 2 m long, crawls on his arms under beds and shelves, and the tubes behind him still look for a drip.

    python3 tools/build_dragger.py        (needs numpy)

This overwrites the .glb. scripts/craben/dragger.gd expects the speeds below, and the takes by their names.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'dragger', 'dragger.glb')
SKIN, GOWN, DOT, TIE, NAIL, HAIR = '#9d9184', '#8fa9b5', '#5f7d8a', '#4b626c', '#3a2c22', '#2b2622'
AMBER, CORE, MOUTH, TOOTH, VEIN = '#ff9a2e', '#ffd890', '#1a0c05', '#e0d5bb', '#5f3219'
WALK, HUNT = .8, 2.4

SHOULDER, ELBOW, WRIST = np.array([.165, .385, .24]), np.array([.330, .520, .420]), np.array([.300, .060, .600])
bones = [('Root', None, (0, 0, 0)), ('Hips', 'Root', (0, .11, -.36)), ('Spine', 'Hips', (0, .17, -.12)), ('Chest', 'Spine', (0, .30, .12)), ('Neck', 'Chest', (0, .43, .34)), ('Head', 'Neck', (0, .50, .46)), ('Jaw', 'Head', (0, .475, .50)),
         ('Tail1', 'Hips', (0, .08, -.50)), ('Tail2', 'Tail1', (0, .04, -.86))]
for side, s in (('Left', 1), ('Right', -1)):
    f = np.array([s, 1, 1])
    bones += [(side + 'UpperArm', 'Chest', SHOULDER * f), (side + 'LowerArm', side + 'UpperArm', ELBOW * f), (side + 'Hand', side + 'LowerArm', WRIST * f)]
sk = Skeleton(bones)
m = Mesh(seed=612)
only = lambda b: {b: 1.}


def body(p):
    z = p[2]
    w = blend(only('Hips'), only('Spine'), smooth((z + .34) / .22))
    w = blend(w, only('Chest'), smooth((z + .08) / .20))
    return blend(w, only('Neck'), smooth((z - .30) / .08))


# ---------------------------------------------------------------- the gown, open along his back
TRUNK = [((0, .072, -.560), .060, .060, .050), ((0, .088, -.500), .125, .095, .075), ((0, .102, -.400), .150, .105, .085), ((0, .128, -.260), .140, .100, .090), ((0, .178, -.120), .142, .102, .095),
         ((0, .250, .020), .165, .115, .112), ((0, .325, .150), .180, .118, .120), ((0, .385, .245), .165, .100, .112), ((0, .415, .315), .100, .072, .085)]
m.loft(TRUNK, lambda j, a: shade(GOWN, -.10 * ((int(a / 24) + j) % 2) - (.30 if 120 < a < 240 else 0) - (.12 if j < 2 else 0)), body, n=16, axis='z')
side_y = lambda z, k: float(np.interp(z, [r[0][2] for r in TRUNK], [r[k] if k else r[0][1] for r in TRUNK]))


def on_top(x, z, out=.004):
    w, up = side_y(z, 1), side_y(z, 2)
    return np.array([x, side_y(z, 0) + up * max(0, 1 - (abs(x) / w) ** 2.3) ** (1 / 2.3) + out, z])


back = [(-.40, .016), (-.30, .040), (-.18, .058), (-.05, .066), (.08, .070), (.19, .058), (.28, .030)]
for (z0, w0), (z1, w1) in zip(back, back[1:]):                                                              # his bare back
    for a, b in ((-1, 0), (0, 1)):
        m.quad((on_top(a * w0, z0), on_top(b * w0, z0), on_top(b * w1, z1), on_top(a * w1, z1)), shade(SKIN, -.10 if a else .02), body, out_dir=(0, 1, 0))
for i in range(10):                                                                                         # his spine stands out
    z = -.36 + i * .066
    m.box(on_top(0, z, .008), (.026, .024, .034), shade(SKIN, .14 if i % 2 else .04), body, euler(x=-14))
for i in range(5):
    z = -.02 + i * .05
    for s in (-1, 1):
        m.ribbon([on_top(s * x, z - x * .3, .005) for x in (.018, .040, .062)], .012, shade(SKIN, .12), body, lambda p: (0, 1, 0), .004)          # ribs
for z in (-.27, -.02, .20):                                                                                 # ties, all of them undone
    for s in (-1, 1):
        m.ribbon([on_top(s * .066, z), on_top(s * .10, z - .03), on_top(s * .13, z - .09)], .010, TIE, body, lambda p: (s * .6, 1, 0), .004)
for i in range(26):                                                                                         # the pattern of the gown
    z, x = -.46 + .028 * i, (-1) ** i * (.085 + .045 * ((i * 7) % 5) / 4)
    if abs(x) < side_y(z, 1) * .97:
        p = on_top(x, z, .003)
        n = np.array([x * 5, 1, 0])
        t = np.array([1, -x * 5, 0]) / math.hypot(1, x * 5)
        m.quad((p - t * .008 - (0, 0, .008), p + t * .008 - (0, 0, .008), p + t * .008 + (0, 0, .008), p - t * .008 + (0, 0, .008)), DOT, body, out_dir=n)
for x, z, w, c in ((.10, -.06, .034, '#7d5636'), (-.115, .12, .030, '#4c2f1a'), (-.10, -.30, .036, '#5a1712'), (.09, -.38, .030, '#7d5636')):                    # stains
    m.quad((on_top(x - w, z - w, .0045), on_top(x + w * .8, z - w * .7, .0045), on_top(x + w, z + w, .0045), on_top(x - w * .7, z + w * .8, .0045)), c, body, out_dir=(x * 4, 1, 0))
for i in range(14):                                                                                         # the hem in rags, where his legs were
    a0, a1 = (math.tau * k / 14 for k in (i, i + 1))
    ring = lambda a, z, r: np.array([math.sin(a) * .118 * r, .092 + math.cos(a) * .080 * r, z])
    q = ring((a0 + a1) / 2, -.60 - .05 * ((i * 5) % 3), .96)
    q[1] = max(q[1], .012)
    m.tri((ring(a0, -.50, 1.), ring(a1, -.50, 1.), q), shade(GOWN, -.25 - .1 * (i % 2)), body, out_dir=(math.sin((a0 + a1) / 2), math.cos((a0 + a1) / 2), 0))

# ---------------------------------------------------------------- tubes behind him
tail = lambda p: blend(blend(only('Hips'), only('Tail1'), smooth((-.44 - p[2]) / .12)), only('Tail2'), smooth((-.78 - p[2]) / .16))
for i in range(8):
    x0, x1 = -.075 + .021 * i, (-.22 + .062 * i) * (1.15 if i % 2 else .8)
    long = -1.02 - .23 * ((i * 5) % 4) / 3
    c, r = ((VEIN, .012), ('#8a5a34', .009), ('#6a4a3a', .014))[i % 3]
    pts = [(x0, .08 + .02 * (i % 3), -.50), (x0 * 1.5, .06, -.64), ((x0 + x1) * .7, .035 + .03 * (i % 2), -.80), (x1, .020, (long - .8) / 2), (x1 * 1.12, .018 + .05 * (i % 3 == 1), long)]
    m.tube(pts, r, c, tail, n=5, sub=2)
    if i % 2:
        m.tube([np.add(p, (0, r * .8, 0)) for p in pts[1:4]], .003, AMBER, tail, n=3, sub=2, material='glow')
    e = np.array(pts[-1])
    m.spike((e + (-.007, 0, .02), e + (.007, 0, .02), e + (0, .009, .02)), e + (0, 0, -.035), '#c9ccc4', tail)     # a needle at the end of each

# ---------------------------------------------------------------- neck and head: he looks up from below
neck = lambda p: blend(blend(only('Chest'), only('Neck'), smooth((p[2] - .27) / .07)), only('Head'), smooth((p[2] - .41) / .06))
m.loft([((0, .405, .27), .072, .058, .068), ((0, .435, .35), .052, .046, .050), ((0, .470, .42), .046, .042, .046), ((0, .500, .47), .050, .046, .046)], lambda j, a: shade(SKIN, -.16 - .10 * (int(a / 45) % 2)), neck, n=9, axis='z')
HD, JW = only('Head'), only('Jaw')
C = np.array([0, .560, .535])
m.loft([((0, .468, .560), .038, .058, .070), ((0, .490, .552), .056, .078, .086), ((0, .535, .540), .068, .082, .094), ((0, .585, .534), .074, .080, .096), ((0, .630, .530), .066, .066, .088), ((0, .658, .524), .038, .038, .054)],
       lambda j, a: shade(SKIN, (.10 if j > 2 else -.10) - (.10 if 70 < a < 290 else 0) - .05 * (int(a / 30) % 2)), HD, n=14, power=2.3)
ZF = lambda y: float(np.interp(y, [.468, .490, .535, .585, .630, .658], [.618, .630, .622, .614, .596, .562]))
face = lambda x, y, z=0.: np.array([x, y, ZF(y) - 4.2 * x * x + z])


def spot(x, y, w, h, z, color, material='body', n=10, weights=HD, at=face):
    pts = [at(x + w * math.sin(math.tau * i / n), y + h * math.cos(math.tau * i / n), z) for i in range(n)]
    for i in range(1, n - 1):
        m.tri((pts[0], pts[i], pts[i + 1]), color, weights, out_dir=(0, 0, 1), material=material)


for s in (-1, 1):                                                                                           # his eyes are shut with stitches
    spot(s * .031, .578, .024, .013, .002, shade(SKIN, -.50))
    m.ribbon([face(s * (.031 + d), .578 - .003 * (abs(d) < .01), .004) for d in (-.020, 0, .020)], .003, '#2a1a12', HD, lambda p: (0, 0, 1), .002)
    for d in (-.012, 0, .012):
        m.box(face(s * .031 + d, .578, .004), (.0025, .020, .003), '#1d1410', HD, euler(z=d * 900))
    m.tri((face(s * .012, .545, .002), face(0, .541, .024), face(0, .583, .006)), shade(SKIN, -.18 if s > 0 else 0), HD, out_dir=(s, 0, .5))
    m.loft([((s * .072, .545, .528), .005, .008, .010), ((s * .078, .562, .526), .008, .014, .016), ((s * .077, .584, .526), .007, .011, .015)], shade(SKIN, -.14), HD, n=6)
spot(0, .505, .043, .026, .001, MOUTH, n=12)                                                                # the mouth, and what burns in it
spot(0, .502, .030, .017, .004, AMBER, 'glow')
spot(0, .502, .016, .009, .006, CORE, 'glow')
for i in range(7):
    x = -.033 + .011 * i
    m.tri((face(x - .0055, .528 - 6 * x * x, .005), face(x + .0055, .528 - 6 * x * x, .005), face(x, .503 - 3 * x * x, .013)), shade(TOOTH, -.08 * (i % 2)), HD, out_dir=(0, 0, 1))
jaw = lambda p: JW
m.loft([((0, .436, .588), .028, .030, .040), ((0, .452, .580), .042, .050, .055), ((0, .474, .572), .050, .062, .060)], lambda j, a: shade(SKIN, -.14 - .06 * (int(a / 40) % 2)), JW, n=10)
for i in range(6):
    x = -.027 + .0108 * i
    b = np.array([x, .474, .634 - 9 * x * x])
    m.spike((b + (-.005, 0, 0), b + (.005, 0, 0), b + (0, 0, -.007)), b + (0, .024, .003), shade(TOOTH, -.12), JW)
for x, l in ((-.016, .055), (.006, .085), (.022, .045)):                                                    # coffee runs out of it
    m.quad((np.array([x - .005, .462, .632]), np.array([x + .005, .462, .632]), np.array([x + .003, .462 - l, .622]), np.array([x - .003, .462 - l, .622])), VEIN, JW, out_dir=(0, 0, 1))
for i in range(13):                                                                                         # what is left of his hair, wet
    a = math.radians(-150 + i * 25)
    c = np.array([math.sin(a) * .060, .628 + .012 * (i % 2), .528 + math.cos(a) * .070])
    d, e = np.array([math.sin(a), 0, math.cos(a)]), np.array([math.cos(a), 0, -math.sin(a)])
    m.spike((c - e * .016, c + e * .016, c - d * .020 + (0, .024, 0)), c + d * .026 + (0, -.055 - .02 * (i % 3), 0), shade(HAIR, .10 * (i % 2)), HD)
for line in ([(.040, .600), (.050, .622), (.040, .640)], [(-.050, .560), (-.058, .535), (-.048, .512)], [(.048, .552), (.056, .528), (.050, .506)], [(-.012, .612), (-.020, .634), (-.006, .646)]):
    m.ribbon([face(x, y, .002) for x, y in line], .004, VEIN, HD, lambda p: (p[0] * 6, 0, 1), .003)

# ---------------------------------------------------------------- arms, long and thin
turned = lambda a, b: (np.asarray(b, float) - a) / np.linalg.norm(np.asarray(b, float) - a)
for side, s in (('Left', 1), ('Right', -1)):
    S, E, W = (p * (s, 1, 1) for p in (SHOULDER, ELBOW, WRIST))
    U, L, H = (only(side + b) for b in ('UpperArm', 'LowerArm', 'Hand'))
    top = lambda p, S=S, U=U: blend(only('Chest'), U, smooth(np.linalg.norm(p - (S * (0, 1, 1) + (0, 0, -.02))) / .16 - .35))

    def bone(a, b, radii, color, weights, n=8):
        d = turned(a, b)
        u = np.cross(d, (0, 0, 1) if abs(d[2]) < .8 else (0, 1, 0)); u /= np.linalg.norm(u); v = np.cross(d, u)
        rings = [[a + (b - a) * t + r * (math.cos(math.tau * i / n) * u + math.sin(math.tau * i / n) * v) for i in range(n)] for t, r in radii]
        for k, (p, q) in enumerate(zip(rings, rings[1:])):
            mid = a + (b - a) * (radii[k][0] + radii[k + 1][0]) / 2
            for i in range(n):
                j = (i + 1) % n
                m.quad((p[i], p[j], q[j], q[i]), color(k, i) if callable(color) else color, weights, out_from=mid)
        for ring, o in ((rings[0], -d), (rings[-1], d)):
            for i in range(1, n - 1):
                m.tri((ring[0], ring[i], ring[i + 1]), color(0, i) if callable(color) else color, weights, out_dir=o)
    bone(S - (s * .075, .02, .015), S + (E - S) * .50, [(0, .058), (.35, .062), (.75, .052), (1, .050)], lambda k, i: shade(GOWN, -.12 * (i % 2) - (.15 if k == 2 else 0)), top, 9)                   # the short sleeve
    elbow = lambda p, E=E, U=U, L=L: blend(U, L, smooth(np.dot(p - E, turned(E, W) - turned(S, E)) / .05 + .5))
    bone(S + (E - S) * .3, E, [(0, .036), (.35, .036), (.75, .029), (1, .033)], lambda k, i: shade(SKIN, -.10 * (i % 2)), elbow)
    bone(E - turned(E, W) * .02, W, [(0, .031), (.12, .034), (.35, .037), (.7, .026), (1, .022)], lambda k, i: shade(SKIN, -.06 - .10 * (i % 2)), elbow)
    m.tube([E + (W - E) * t + np.array([s * .030, 0, .012]) for t in (.12, .35, .6, .9)], .0035, VEIN, L, n=4, sub=2)
    m.box(E + (W - E) * .80, (.060, .022, .060), '#e6e0cd', L, euler(x=20, z=s * 6))                         # the band with his number
    c = W + (s * .004, -.020, .040)
    m.box(c, (.080, .026, .095), shade(SKIN, -.10), H, euler(x=18))
    for k in range(4):
        b = c + ((k - 1.5) * .022, -.004, .042)
        tip = b + ((k - 1.5) * .010, -.028, .070 - .008 * abs(k - 1.5))
        mid = (b + tip) / 2 + (0, .016, 0)
        bone(b, mid, [(0, .0105), (1, .0095)], shade(SKIN, -.14), H, 5)
        bone(mid, tip, [(0, .0095), (1, .0060)], shade(SKIN, -.20), H, 5)
        m.spike((tip + (-.006, 0, -.004), tip + (.006, 0, -.004), tip + (0, .008, -.004)), tip + (0, -.008, .026), NAIL, H)
    b = c + (-s * .040, -.004, .0)
    bone(b, b + (-s * .034, -.018, .036), [(0, .011), (1, .006)], shade(SKIN, -.16), H, 5)

print(f'{m.count} triangles, {len(sk.names)} bones')
# ---------------------------------------------------------------- movement
REST_U, REST_L = turned(SHOULDER, ELBOW), turned(ELBOW, WRIST)
LU, LL = np.linalg.norm(ELBOW - SHOULDER), np.linalg.norm(WRIST - ELBOW)


def frame(d, n):
    y = np.cross(n, d)
    return np.stack([d, y / np.linalg.norm(y), n], 1)


def arm(r, offset, side, target, flat=0., high=1.):
    """The hand goes to target, the elbow stands up and out."""
    s = 1 if side == 'Left' else -1
    pose = sk.pose(r, np.asarray(offset, float))
    chest, S = pose[sk.index['Chest']][0], pose[sk.index[side + 'UpperArm']][1]
    to = np.asarray(target, float) - S
    far = min(np.linalg.norm(to), (LU + LL) * .995)
    d = to / np.linalg.norm(to)
    along = (LU ** 2 - LL ** 2 + far ** 2) / (2 * far)
    pole = np.array([s * .7, high, -.1])
    pole -= d * pole.dot(d)
    pole /= np.linalg.norm(pole)
    E = S + d * along + pole * math.sqrt(max(0, LU ** 2 - along ** 2))
    W = S + d * far
    ru, rl = REST_U * (s, 1, 1), REST_L * (s, 1, 1)
    n0 = np.cross(ru, rl); n0 /= np.linalg.norm(n0)
    n1 = np.cross(turned(S, E), turned(E, W)); n1 /= np.linalg.norm(n1)
    upper = frame(turned(S, E), n1) @ frame(ru, n0).T
    lower = frame(turned(E, W), n1) @ frame(rl, n0).T
    r[side + 'UpperArm'] = chest.T @ upper
    r[side + 'LowerArm'] = upper.T @ lower
    r[side + 'Hand'] = lower.T @ euler(x=flat, y=s * 6)


sin = lambda p, times=1, late=0.: math.sin(math.tau * (p * times + late))
FLOOR = .062
HANDS = {'Left': np.array([.27, FLOOR, .60]), 'Right': np.array([-.27, FLOOR, .60])}


def take(seconds, frames, f):
    """f(part of the time) -> ({bone: (x, y, z)}, offset, {side: (hand, how it is bent)})"""
    out = []
    for i in range(frames + 1):
        turns, offset, hands = f(i / frames)
        r = {k: euler(*v) for k, v in turns.items()}
        for side, (at, bend, *high) in hands.items():
            arm(r, offset, side, at, bend, *high)
        out.append((r, np.array(offset, float)))
    return seconds, out, 0


def idle(p):
    b = sin(p)
    twitch = 26 * max(0, sin(p, 1, .1)) ** 12 - 18 * max(0, sin(p, 1, .55)) ** 14
    return {'Spine': (-2 - 2 * b, 3 * sin(p, 1, .2), 0), 'Chest': (-4 - 3 * b, 0, 2 * b), 'Neck': (-6 + 4 * b, 10 * sin(p, 1, .3), 0), 'Head': (-4, 12 * sin(p, 1, .2) + twitch, 9 * sin(p, 1, .4) + twitch * .6), 'Jaw': (10 + 7 * b, 0, 0),
            'Tail1': (0, 9 * sin(p), 0), 'Tail2': (0, 14 * sin(p, 1, -.2), 0)}, (0, 0, 0), {s: (HANDS[s], 0) for s in HANDS}


def crawl(speed, cycle, reach, low, lift):
    """Hand over hand. One hand holds on for a bit more than half of the time and pulls him along."""
    hold = .56
    stride = speed * cycle * hold

    def f(p):
        hands = {}
        for side, late in (('Left', 0.), ('Right', .5)):
            q = (p + late) % 1.
            at = HANDS[side].copy()
            if q < hold:
                at[2] = reach - stride * q / hold
                bend = 0
            else:
                t = (q - hold) / (1 - hold)
                at[2] = reach - stride + stride * smooth(t)
                at[1] += lift * math.sin(math.pi * t)
                at[0] *= 1 + .25 * math.sin(math.pi * t)
                bend = 40 * math.sin(math.pi * t)
            hands[side] = at, bend
        w = sin(p, 1, .08)
        return {'Hips': (0, 9 * w, 0), 'Spine': (0, -9 * w, 5 * w), 'Chest': (low, -11 * w, 9 * w), 'Neck': (-8, 9 * w, -4 * w), 'Head': (-10 - low * .6, 6 * w, -8 * w), 'Jaw': (16 + 8 * sin(p, 2), 0, 0),
                'Tail1': (0, -16 * sin(p, 1, -.1), 0), 'Tail2': (0, -26 * sin(p, 1, -.25), 0)}, (0, .008 * sin(p, 2), 0), hands
    return f


def keyed(keys):
    """keys: (part of the time, {bone: (x, y, z)}, offset, left hand, right hand)"""
    names = sorted({b for k in keys for b in k[1]})

    def f(p):
        j = max(i for i in range(len(keys)) if keys[i][0] <= p + 1e-9)
        a, b = keys[j], keys[min(j + 1, len(keys) - 1)]
        t = smooth((p - a[0]) / max(1e-6, b[0] - a[0])) if a is not b else 0
        mix = lambda x, y: np.array(x, float) * (1 - t) + np.array(y, float) * t
        return {n: tuple(mix(a[1].get(n, (0, 0, 0)), b[1].get(n, (0, 0, 0)))) for n in names}, mix(a[2], b[2]), {'Left': (mix(a[3], b[3]), 0), 'Right': (mix(a[4], b[4]), 0)}
    return f


L, R = HANDS['Left'], HANDS['Right']
up = {'Chest': (-16, 0, 0), 'Neck': (-14, 0, 0), 'Head': (-8, 0, 0), 'Jaw': (34, 0, 0)}
# Back, and then his right hand shoots forward along the floor. In Hold he has the leg with both hands and pulls.
grab = keyed([(0, {'Jaw': (10, 0, 0)}, (0, 0, 0), L, R), (.30, {'Spine': (4, 0, 0), 'Chest': (6, 14, 0), 'Neck': (-12, 0, 0), 'Jaw': (6, 0, 0)}, (0, -.01, -.10), L + (0, 0, -.06), R + (-.04, .10, -.16)),
              (.46, {**up, 'Chest': (-6, -16, 0)}, (0, 0, .14), L + (0, 0, .02), (-.04, .20, .98)), (.60, {**up, 'Chest': (-8, -12, 0)}, (0, 0, .15), L + (-.10, .04, .14), (-.04, .18, .96)), (1, {'Jaw': (10, 0, 0)}, (0, 0, 0), L, R)])


def hold(p):
    j, k = sin(p, 3), sin(p, 1)
    return {'Spine': (2 * j, 0, 4 * k), 'Chest': (-9 + 4 * j, 5 * k, 5 * k), 'Neck': (-12 - 4 * j, 0, 0), 'Head': (-6 + 7 * j, 9 * k, 10 * sin(p, 2)), 'Jaw': (22 + 14 * j, 0, 0), 'Tail1': (0, 14 * k, 0), 'Tail2': (0, 24 * sin(p, 1, -.2), 0)}, \
        (0, .01 * j, .14 + .015 * j), {'Left': (np.array([.07, .16 + .012 * j, .90]), 0), 'Right': (np.array([-.06, .22 + .012 * j, .90]), 0)}


def lurk(p):
    """Flat under a shelf. Only one hand comes out."""
    k = sin(p)
    return {'Hips': (0, 4 * k, 0), 'Spine': (6, 0, 0), 'Chest': (12, 0, 4 * k), 'Neck': (4, 8 * k, 0), 'Head': (-10, 14 * sin(p, 1, .2), 12), 'Jaw': (8 + 6 * k, 0, 0)}, (0, -.005, 0), \
        {'Left': (np.array([.24, FLOOR, .52]), 0), 'Right': (np.array([-.20 + .05 * k, FLOOR + .03 * max(0, sin(p, 2)), .74]), 0)}


flat = {'Spine': (19, 0, 0), 'Chest': (15, 0, 8), 'Neck': (16, 0, 6), 'Head': (6, 26, 24), 'Jaw': (30, 0, 0)}
drops = keyed([(0, {'Jaw': (10, 0, 0)}, (0, 0, 0), L, R), (.18, {'Spine': (-10, 0, 0), 'Chest': (-26, 10, 0), 'Neck': (-20, 0, 0), 'Head': (-20, 0, 0), 'Jaw': (44, 0, 0)}, (0, 0, -.05), L + (.05, .16, .04), R + (-.05, .22, -.02)),
              (.48, flat, (0, -.012, -.02), (.42, .05, .56), (-.36, .05, .66)), (.58, {**flat, 'Chest': (9, 0, 8)}, (0, .005, -.02), (.42, .05, .56), (-.36, .05, .66)), (.70, flat, (0, -.012, -.02), (.43, .05, .55), (-.37, .05, .66)), (1, flat, (0, -.012, -.02), (.43, .05, .55), (-.37, .05, .66))])


def fall(p):
    turns, offset, hands = drops(p)
    return turns, offset, {s: (at, 0, 1 - .96 * smooth((p - .2) / .28)) for s, (at, _) in hands.items()}


animations = human.report({'Idle': take(2.8, 30, idle), 'Walk': take(1.05, 24, crawl(WALK, 1.05, .78, 2, .07)), 'Hunt': take(.44, 16, crawl(HUNT, .44, .84, 5, .10)), 'Grab': take(.95, 26, grab),
                           'Hold': take(1.2, 30, hold), 'Lurk': take(3.2, 26, lurk), 'Fall': take(1.4, 30, fall)}, m, sk)
rest = skin(m, sk, {}, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  long {np.ptp(rest[:, 2]):.3f}  wide {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}')
os.makedirs(os.path.dirname(OUT), exist_ok=True)
write_glb(OUT, 'Dragger', m, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .7}},
    'glow': {'name': 'Glow', 'doubleSided': True, 'emissiveFactor': [1, .6, .2], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}})
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
