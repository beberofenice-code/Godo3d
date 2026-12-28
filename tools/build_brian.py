"""Builds assets/characters/brian/brian.glb: Brian of Craben, as on docs/sketches/craben/05_monsters.svg. He runs on his hands
and feet with his belly up, and his head hangs the wrong way round. 1.3 m high, 1.9 m long.

    python3 tools/build_brian.py        (needs numpy)

This overwrites the .glb. scripts/craben/brian.gd expects the speeds below, and the takes by their names.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, rot, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'brian', 'brian.glb')
SKIN, VEIN, SHIRT, TROUSERS, SHOE, SOLE = '#a4988b', '#6b3f22', '#6f9a97', '#41646a', '#d8d4c8', '#8b8578'
HAIR, AMBER, CORE, TOOTH, DARK, STAIN = '#33251b', '#ff9a2e', '#ffd890', '#d8cba6', '#1a0e07', '#5b3b22'
WALK, HUNT = 1.8, 4.7

BONES = [('Hips', None, (0, .92, -.32)), ('Spine', 'Hips', (0, .98, -.06)), ('Chest', 'Spine', (0, .98, .22)), ('Neck', 'Chest', (0, .97, .50)), ('Head', 'Neck', (0, 1.05, .76))]
for side, s in (('Left', 1), ('Right', -1)):
    BONES += [(side + 'UpperLeg', 'Hips', (s * .12, .90, -.38)), (side + 'LowerLeg', side + 'UpperLeg', (s * .25, 1.30, -.70)), (side + 'Foot', side + 'LowerLeg', (s * .27, .09, -.78)),
              (side + 'UpperArm', 'Chest', (s * .20, .95, .42)), (side + 'LowerArm', side + 'UpperArm', (s * .43, .80, .60)), (side + 'Hand', side + 'LowerArm', (s * .33, .06, .56))]
sk = Skeleton(BONES)
AT = {b[0]: np.array(b[2], float) for b in BONES}
m = Mesh(seed=510)
only = lambda b: {b: 1.}
HD = only('Head')


def trunk(p):
    w = only('Hips')
    for name, z in (('Spine', -.08), ('Chest', .20)):
        w = blend(w, only(name), smooth((p[2] - z) / .16 + .5))
    return w


def pipe(points, radii, color, weights, n=8, material='body', caps=True):
    """A limb: points along it, how thick it is at each."""
    pts = [np.asarray(p, float) for p in points]
    side, loops = np.array([1., 0, 0]), []
    for i, (p, r) in enumerate(zip(pts, radii)):
        along = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        along /= np.linalg.norm(along)
        side = side - along * (side @ along)
        side /= np.linalg.norm(side)
        up = np.cross(along, side)
        loops.append([p + r * (side * math.cos(math.tau * k / n) + up * math.sin(math.tau * k / n)) for k in range(n)])
    pick = color if callable(color) else lambda j, i: color
    for j in range(len(pts) - 1):
        for i in range(n):
            k = (i + 1) % n
            m.quad((loops[j][i], loops[j][k], loops[j + 1][k], loops[j + 1][i]), pick(j, i), weights, out_from=(pts[j] + pts[j + 1]) / 2, material=material)
    if caps:
        for loop, p, q in ((loops[0], pts[0], pts[1]), (loops[-1], pts[-1], pts[-2])):
            for i in range(n):
                m.tri((p, loop[i], loop[(i + 1) % n]), pick(0 if loop is loops[0] else len(pts) - 2, 0), weights, out_dir=p - q, material=material)


# ---------------------------------------------------------------- his trunk, the belly up
BODY = [((0, .90, -.52), .10, .06, .07), ((0, .92, -.44), .165, .105, .10), ((0, .95, -.30), .172, .125, .105), ((0, .99, -.12), .150, .115, .10), ((0, 1.01, .06), .158, .115, .115),
        ((0, 1.00, .24), .182, .120, .130), ((0, .98, .38), .188, .115, .120), ((0, .965, .47), .150, .095, .090), ((0, .965, .53), .085, .070, .065)]
m.loft(BODY[:4], lambda j, a: shade(TROUSERS, .06 if a < 60 or a > 300 else -.12 if 120 < a < 240 else 0), trunk, n=14, axis='z')
m.loft(BODY[3:], lambda j, a: shade(SHIRT, (.06 if a < 60 or a > 300 else -.16 if 120 < a < 240 else -.02) - (.06 if j % 2 else 0)), trunk, n=14, axis='z')


def top(x, z, extra=.0):
    """A point on his belly."""
    for (c0, w0, f0, _), (c1, w1, f1, _) in zip(BODY, BODY[1:]):
        if z <= c1[2]:
            t = (z - c0[2]) / (c1[2] - c0[2])
            w, f, y = w0 + (w1 - w0) * t, f0 + (f1 - f0) * t, c0[1] + (c1[1] - c0[1]) * t
            return np.array([x, y + f * max(0, 1 - min(1, abs(x) / w) ** 2.3) ** (1 / 2.3) + extra, z])


hole = [(-.03, -.115), (.055, -.095), (.090, -.02), (.070, .07), (.02, .115), (-.055, .095), (-.085, .02), (-.075, -.06)]           # the shirt is torn there
for i in range(1, 7):
    m.tri([top(*hole[k], .004) for k in (0, i, i + 1)], shade(SKIN, -.10 - .05 * (i % 2)), trunk, out_dir=(0, 1, 0))
inner = [(x * .5, z * .5 + .002) for x, z in hole]
for i in range(1, 7):
    m.tri([top(*inner[k], .009) for k in (0, i, i + 1)], shade(STAIN, -.05 * (i % 2)), trunk, out_dir=(0, 1, 0))
for i in range(8):                                                                                                               # its rags
    a, b = hole[i], hole[(i + 1) % 8]
    m.tri((top(*a, .005), top(*b, .005), top((a[0] + b[0]) * .39, (a[1] + b[1]) * .39, .030)), shade(SHIRT, -.18), trunk, out_dir=(0, 1, 0))
for x, z, w, d, c in ((-.09, -.20, .05, .06, STAIN), (.10, .17, .045, .05, STAIN), (-.10, .33, .04, .04, STAIN)):
    m.quad([top(x - w * .7, z - d), top(x + w, z - d * .6), top(x + w * .6, z + d), top(x - w, z + d * .5)], shade(c, .18), trunk, out_dir=(0, 1, 0))
c = top(.075, .315, .012)                                                                                                        # BRIAN. Here to help.
turn = rot('x', -84) @ rot('z', 8)
m.box(c, (.092, .058, .008), '#efece0', trunk, turn)
m.box(c + turn @ np.array([0, .020, .005]), (.092, .018, .006), '#2f6cab', trunk, turn)
for k, x in enumerate((-.030, -.015, 0, .015, .030)):
    m.box(c + turn @ np.array([x, -.010, .005]), (.008, .022 - .003 * (k % 2), .004), '#1b1f24', trunk, turn)
pipe([(0, .935, -.515), (.03, .86, -.55), (.05, .78, -.545)], (.012, .010, .006), '#2a2320', only('Hips'), n=5)                      # his belt hangs down

# ---------------------------------------------------------------- legs: the knees stand above him
for side, s in (('Left', 1), ('Right', -1)):
    U, L, F = side + 'UpperLeg', side + 'LowerLeg', side + 'Foot'
    a, b, f = AT[U], AT[L], AT[F]
    thigh = lambda p: blend(blend(only('Hips'), only(U), smooth(((p - a) @ (b - a) / ((b - a) @ (b - a)) + .10) / .25)), only(L), .5 * smooth(((p - a) @ (b - a) / ((b - a) @ (b - a)) - .88) / .12))
    pipe([a + (s * -.02, -.02, .02), a + (b - a) * .25, a + (b - a) * .55, a + (b - a) * .85, b + (0, .02, -.01)], (.100, .098, .086, .074, .060), lambda j, i: shade(TROUSERS, .10 if i in (1, 2) else -.08 if i > 4 else 0), thigh, n=9)
    shin = lambda p: blend(blend(only(U), only(L), smooth((b[1] + .05 - p[1]) / .10)), only(F), smooth((.17 - p[1]) / .08))
    bow = lambda t: b + (f - b) * t + np.array([s * .05 * math.sin(math.pi * t), 0, -.085 * math.sin(math.pi * min(1, t * 1.25))])
    pipe([b + (0, .03, .0), bow(.10), bow(.22), bow(.34)], (.066, .078, .076, .070), lambda j, i: shade(TROUSERS, .06 if i in (4, 5, 6) else -.08), shin, n=9)
    for i in range(8):                                                                                                           # torn below the knee
        d = np.array([math.sin(math.tau * i / 8), 0, math.cos(math.tau * i / 8)]) * .068
        e = np.array([d[2], 0, -d[0]]) * .45
        q = bow(.34)
        m.tri((q + d - e, q + d + e, q + d * .95 + (0, -.05 - .03 * (i % 3), 0)), shade(TROUSERS, -.2), only(L), out_dir=d)
    pipe([bow(t) for t in (.30, .45, .60, .75, .90, 1.0)], (.052, .050, .044, .037, .034, .036), lambda j, i: shade(SKIN, -.04 - .10 * (i % 2)), shin, n=8)
    for k, t in enumerate((.42, .58, .72)):
        q, r = bow(t) + (s * .010, 0, -.046 + .008 * k), bow(t + .13) + (-s * .012, 0, -.041 + .006 * k)
        m.quad((q - (.005, 0, 0), q + (.005, 0, 0), r + (.003, 0, 0), r - (.003, 0, 0)), VEIN, only(L), out_dir=(0, 0, -1))
    m.loft([((f[0], .058, f[2] - .10), .034, .036, .030), ((f[0], .062, f[2] - .04), .050, .060, .036), ((f[0], .055, f[2] + .05), .056, .048, .032), ((f[0], .046, f[2] + .13), .056, .030, .026), ((f[0], .040, f[2] + .19), .038, .018, .022)],
           lambda j, a: shade(SHOE, .06 if a < 50 or a > 310 else -.10), only(F), n=8, axis='z')
    m.loft([((f[0], .011, f[2] - .11), .040, .012, .011), ((f[0], .011, f[2] + .05), .060, .012, .011), ((f[0], .011, f[2] + .20), .036, .012, .011)], SOLE, only(F), n=8, power=5, axis='z')

    # ------------------------------------------------------------ arms: the hands are turned back too, the fingers far apart
    U, L, H = side + 'UpperArm', side + 'LowerArm', side + 'Hand'
    a, b, h = AT[U], AT[L], AT[H]
    upper = lambda p: blend(blend(only('Chest'), only(U), smooth(((p - a) @ (b - a) / ((b - a) @ (b - a)) + .12) / .3)), only(L), .5 * smooth(((p - a) @ (b - a) / ((b - a) @ (b - a)) - .85) / .15))
    pipe([a + (-s * .03, .0, -.02), a + (b - a) * .3, a + (b - a) * .7, a + (b - a) * .95], (.082, .078, .068, .064), lambda j, i: shade(SHIRT, .08 if i in (1, 2, 3) else -.10), upper, n=9)
    fore = lambda p: blend(blend(only(U), only(L), smooth((b[1] + .04 - p[1]) / .08)), only(H), smooth((.13 - p[1]) / .06))
    bend = lambda t: b + (h - b) * t + np.array([s * .035 * math.sin(math.pi * t), 0, .055 * math.sin(math.tau * t)])
    pipe([b + (-s * .015, .02, -.01), bend(.10), bend(.22), bend(.36), bend(.52), bend(.68), bend(.84), bend(1.0)], (.052, .052, .050, .045, .038, .034, .031, .036), lambda j, i: shade(SKIN, -.02 - .10 * (i % 2)), fore, n=8)
    for i in range(7):
        d = np.array([math.sin(math.tau * i / 7), 0, math.cos(math.tau * i / 7)]) * .060
        e = np.array([d[2], 0, -d[0]]) * .5
        q = b + (0, .005, 0)
        m.tri((q + d - e, q + d + e, q + d * 1.05 + (0, -.05 - .03 * (i % 3), 0)), shade(SHIRT, -.2), blend(only(U), only(L), .6), out_dir=d)
    for t in (.30, .5, .66):
        q, r = bend(t) + (s * .042, 0, .012), bend(t + .13) + (s * .034, 0, -.010)
        m.quad((q - (0, 0, .005), q + (0, 0, .005), r + (0, 0, .003), r - (0, 0, .003)), VEIN, only(L), out_dir=(s, 0, 0))
    if s < 0:
        pipe([bend(.86) + (0, .010, 0), bend(.86) - (0, .010, 0)], (.037, .037), '#17191c', only(L), n=8)                            # a watch
    m.loft([((h[0], .062, h[2] - .035), .034, .020, .020), ((h[0], .050, h[2] + .02), .042, .022, .022), ((h[0], .034, h[2] + .075), .044, .016, .016)], shade(SKIN, -.12), only(H), n=7, axis='z')
    for k, (dx, far) in enumerate(((-.075, .20), (-.026, .245), (.026, .24), (.078, .19))):
        root = np.array([h[0] + dx * .45, .036, h[2] + .070])
        tip = np.array([h[0] + dx * 1.5, .009, h[2] + far])
        mid = (root + tip) / 2 + (0, .030, 0)
        pipe([root, mid, tip], (.011, .010, .005), shade(SKIN, -.16), only(H), n=5)
    pipe([(h[0] - s * .025, .045, h[2] - .01), (h[0] - s * .075, .045, h[2] + .02), (h[0] - s * .105, .010, h[2] + .06)], (.012, .010, .005), shade(SKIN, -.16), only(H), n=5)

# ---------------------------------------------------------------- the neck, much too long, and the head hanging from it
neck = lambda p: blend(blend(only('Chest'), only('Neck'), smooth((p[2] - .47) / .08)), HD, smooth((p[2] - .72) / .10))
pipe([(0, .965, .47), (0, .985, .56), (0, 1.030, .65), (0, 1.060, .73), (0, 1.050, .81), (0, 1.005, .86)], (.074, .060, .052, .049, .050, .054), lambda j, i: shade(SKIN, -.06 - .12 * (i % 2)), neck, n=9)
for x in (-.03, .0, .034):
    pts = [np.array([x * 1.2, .965 + .072, .50]), np.array([x, 1.030 + .054, .64]), np.array([x * .8, 1.060 + .050, .74])]
    for p, q in zip(pts, pts[1:]):
        m.quad((p - (.004, 0, 0), p + (.004, 0, 0), q + (.003, 0, 0), q - (.003, 0, 0)), VEIN, neck, out_dir=(0, 1, 0))
C = np.array([0, .895, .885])                                                                                                    # the middle of his head. His chin is up
u = lambda x, y, z=0.: C + np.array([x, -y, z])
m.loft([(u(0, -.142, .012), .030, .036, .034), (u(0, -.115, .004), .052, .068, .050), (u(0, -.070, 0), .067, .084, .068), (u(0, -.010, 0), .076, .088, .090), (u(0, .050, 0), .080, .086, .100), (u(0, .100, 0), .072, .074, .092), (u(0, .134, -.005), .044, .046, .060)],
       lambda j, a: shade(SKIN, .02 if a < 60 or a > 300 else -.12), HD, n=14, power=2.3)
face = lambda x, y, z=0.: u(x, y, .0900 - 4.2 * x * x - (.9 * max(0, -.075 - y)) + z)


def patch(pts, color, z, material='body'):
    q = [face(x, y, z) for x, y in pts]
    for i in range(1, len(q) - 1):
        m.tri((q[0], q[i], q[i + 1]), color, HD, out_dir=(0, 0, 1), material=material)


oval = lambda x, y, w, h, n=10: [(x + w * math.sin(math.tau * i / n), y + h * math.cos(math.tau * i / n)) for i in range(n)]
patch(oval(0, -.066, .056, .034, 14), DARK, .002)                                                                                   # the mouth, far too wide
patch(oval(0, -.066, .040, .020, 12), AMBER, .004, 'glow')
for i in range(9):
    x = -.044 + .011 * i
    edge = .034 * math.sqrt(max(0, 1 - (x / .056) ** 2))
    for up in (-1, 1):
        y = -.066 + up * edge
        m.tri((face(x - .0052, y, .008), face(x + .0052, y, .008), face(x + .001, y - up * (.017 + .005 * (i % 2)), .013)), TOOTH, HD, out_dir=(0, 0, 1))
m.tri((face(-.013, -.018, .0), face(.013, -.018, .0), face(0, -.022, .026)), shade(SKIN, -.35), HD, out_dir=(0, 1, .4))
for s in (-1, 1):
    m.tri((face(s * .013, -.018), face(0, -.022, .026), face(0, .030, .003)), shade(SKIN, -.06 if s > 0 else -.20), HD, out_dir=(s, 0, .5))
    patch(oval(s * .036, .030, .026, .025), shade(SKIN, -.62), .002)
    patch(oval(s * .036, .030, .0205, .0200), AMBER, .0045, 'glow')
    patch(oval(s * .036, .030, .0130, .0130), CORE, .0062, 'glow')
    patch(oval(s * .036, .030, .0045, .0050, 7), '#140a05', .0078)
    m.box(face(s * .036, .064, .004), (.046, .009, .012), HAIR, HD, euler(y=s * 14, z=s * 16))
    m.loft([(u(s * .080, .020, -.012), .008, .012, .014), (u(s * .083, -.004, -.012), .009, .014, .016), (u(s * .078, -.026, -.010), .006, .009, .010)], shade(SKIN, -.10), HD, n=6)
for line in ([(.052, .070), (.060, .100), (.040, .122)], [(-.055, -.030), (-.066, -.052), (-.060, -.080)], [(.058, -.010), (.066, -.046), (.056, -.090)], [(-.030, .070), (-.036, .100), (-.014, .118)]):
    for p, q in zip(line, line[1:]):
        p, q = np.array(p), np.array(q)
        d = np.array([-(q - p)[1], (q - p)[0]]) / np.linalg.norm(q - p) * .0028
        z = lambda v: u(v[0], v[1], .096 - 5.6 * v[0] ** 2 - 3.4 * max(0, v[1] - .05) ** 2 - .5 * max(0, -.075 - v[1]))
        m.quad((z(p - d), z(p + d), z(q + d), z(q - d)), VEIN, HD, out_dir=(p[0], 0, .1))
m.loft([(u(0, .066, -.012), .084, .060, .100), (u(0, .105, -.010), .079, .074, .098), (u(0, .138, -.012), .054, .054, .070), (u(0, .150, -.012), .028, .028, .036)], lambda j, a: shade(HAIR, .10 * (int(a / 24) % 2)), HD, n=14)
m.loft([(u(0, -.060, -.012), .064, .02, .074), (u(0, .0, -.008), .081, .02, .094), (u(0, .070, -.010), .086, .03, .104)], HAIR, HD, n=10, arc=(98, 262))
for i in range(20):                                                                                                              # and his hair hangs to the floor
    a = math.tau * i / 20
    r = .062 if i % 2 else .036
    d = np.array([math.sin(a), 0, math.cos(a)])
    e = np.array([d[2], 0, -d[0]])
    base = u(0, .115, -.010) + d * r
    m.spike((base - e * .017, base + e * .017, base - d * .022), base + d * .006 + e * .012 * (1 if i % 3 else -1) + (0, -.17 - .035 * (i * 7 % 4), .010), shade(HAIR, .06 * (i % 3)), HD)


# ---------------------------------------------------------------- movement
def frame(along, side):
    x = along / np.linalg.norm(along)
    y = side - x * (x @ side)
    y /= np.linalg.norm(y)
    return np.array([x, y, np.cross(x, y)]).T


LIMBS = [(side + a, side + b, side + c, 'Hips' if a == 'UpperLeg' else 'Chest') for side in ('Left', 'Right') for a, b, c in (('UpperLeg', 'LowerLeg', 'Foot'), ('UpperArm', 'LowerArm', 'Hand'))]
worst = [0.]


def solve(r, offset, targets):
    """Hands and feet go where they are told: targets[limb] = (place of the wrist or ankle, how far it is pitched)."""
    pose = sk.pose(r, np.asarray(offset, float))
    for a, b, c, root in LIMBS:
        base, _ = pose[sk.index[root]]
        start = pose[sk.index[a]][1]
        goal, pitch = targets[c]
        goal = np.asarray(goal, float)
        v1, v2 = AT[b] - AT[a], AT[c] - AT[b]
        l1, l2 = np.linalg.norm(v1), np.linalg.norm(v2)
        to = goal - start
        far = np.linalg.norm(to)
        if far > (l1 + l2) * .995:
            worst[0] = max(worst[0], far - (l1 + l2) * .995)
            to *= (l1 + l2) * .995 / far
            far = np.linalg.norm(to)
        s = 1 if AT[a][0] > 0 else -1
        pole = np.array([s * .30, 1., -.75]) if 'Leg' in a else np.array([s * 1., .35, .70])                                      # where knee and elbow point
        d = to / far
        pole = pole - d * (pole @ d)
        pole /= np.linalg.norm(pole)
        k = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
        joint = start + d * k + pole * math.sqrt(max(0, l1 * l1 - k * k))
        rest_side = np.cross(v1, v2)
        now_side = np.cross(joint - start, start + to - joint)
        if np.linalg.norm(now_side) < 1e-6:
            now_side = np.cross(d, pole)
        upper = frame(joint - start, now_side) @ frame(v1, rest_side).T
        lower = frame(start + to - joint, now_side) @ frame(v2, rest_side).T
        r[a] = base.T @ upper
        r[b] = upper.T @ lower
        r[c] = lower.T @ euler(x=pitch)


FOOT = {c: AT[c].copy() for limb in LIMBS for c in limb[2:3]}
sin = lambda p, k=1: math.sin(math.tau * k * p)
STILL = {c: (at, 0) for c, at in FOOT.items()}


def take(seconds, frames, f):
    out = []
    for i in range(frames + 1):
        r, offset, targets = f(i / frames)
        r = {n: euler(*v) for n, v in r.items()}
        solve(r, offset, {**STILL, **targets})
        out.append((r, np.asarray(offset, float)))
    return seconds, out, worst[0]


def twitch(p, at, wide=.05):
    return max(0., 1 - abs(p - at) / wide)


def idle(p):
    """He stands still. His head does not."""
    n = 34 * twitch(p, .30) - 26 * twitch(p, .42, .03) + 18 * twitch(p, .80, .06)
    return {'Hips': (0, 0, 1.5 * sin(p)), 'Chest': (-2 * sin(p), 0, 0), 'Neck': (3 * sin(p), n * .4, 0), 'Head': (2 * sin(p, 2), n * .5, n * .7 + 5 * sin(p))}, (0, -.02 + .012 * sin(p), 0), {}


def run(speed, cycle, stance, lift, bob, sway):
    """Left hand and right foot together, and the other two after them."""
    travel = speed * cycle * stance

    def at(limb, p):
        p %= 1
        home = FOOT[limb]
        if p < stance:
            return home + (0, 0, travel * (.5 - p / stance)), 0
        t = (p - stance) / (1 - stance)
        return home + (0, lift * math.sin(math.pi * t), travel * (smooth(t) - .5)), (34 if 'Foot' in limb else 46) * math.sin(math.pi * t)

    def f(p):
        targets = {'LeftHand': at('LeftHand', p), 'RightFoot': at('RightFoot', p + .04), 'RightHand': at('RightHand', p + .5), 'LeftFoot': at('LeftFoot', p + .54)}
        return ({'Hips': (3 * sin(p, 2), sway * sin(p), sway * .6 * sin(p)), 'Spine': (0, -sway * .5 * sin(p), 0), 'Chest': (-3 * sin(p, 2), -sway * sin(p), -sway * .5 * sin(p)),
                 'Neck': (-4 + 3 * sin(p, 2), sway * .6 * sin(p), 0), 'Head': (6 * sin(p + .1, 2), 0, 1.6 * sway * sin(p + .1))}, (0, -.05 + bob * sin(p + .1, 2), 0), targets)
    return f


def keys(p, table):
    j = max(i for i in range(len(table)) if table[i][0] <= p)
    a, b = table[j], table[min(j + 1, len(table) - 1)]
    t = smooth((p - a[0]) / max(1e-6, b[0] - a[0])) if a is not b else 0
    return [x + (y - x) * t for x, y in zip(a[1:], b[1:])]


def lunge(p):
    """Back on his feet, up, and both hands down on him. By rows: raised, ahead, height of the hands, how far out they are."""
    up, ahead, high, out = keys(p, [(0, 0, 0, 0, 0), (.24, -9, -.16, .02, -.05), (.44, -44, .10, 1.10, .22), (.56, -30, .26, .92, .52), (.70, -6, .22, .10, .40), (1, 0, 0, 0, 0)])
    hands = {side + 'Hand': (FOOT[side + 'Hand'] + (0, high * (1 if s > 0 else .86), out), -70 * min(1, high)) for side, s in (('Left', 1), ('Right', -1))}
    return {'Hips': (up * .55, 0, 0), 'Spine': (up * .25, 0, 0), 'Chest': (up * .2, 0, 0), 'Neck': (-up * .5, 0, 0), 'Head': (-up * .45, 0, 14 * sin(p, 2))}, (0, -.02 + .10 * min(1, max(0, -up) / 44), ahead), hands


def bang(p):
    """At a shut door: up on his feet, one hand after the other, and then the head."""
    knock = lambda at: math.exp(-((((p - at + .5) % 1) - .5) / .05) ** 2)
    left, right, head = knock(.12) + knock(.45), knock(.28) + knock(.62), knock(.84)
    hands = {'LeftHand': (np.array([.24, 1.30 - .10 * left, .52 + .28 * left]), -80), 'RightHand': (np.array([-.24, 1.24 - .10 * right, .52 + .28 * right]), -80)}
    return {'Hips': (-26, 0, 3 * (left - right)), 'Spine': (-10, 0, 0), 'Chest': (-8, 8 * (right - left), 0), 'Neck': (22 + 20 * head, 0, 0), 'Head': (16 - 18 * head, 0, 16 * sin(p))}, (0, .02, -.10 + .06 * (left + right) + .12 * head), hands


def fall(p):
    """The end: up on his feet once more, and then on his back, his arms and legs in the air until they sink."""
    up, high, down = keys(p, [(0, 0, 0, 0), (.22, -30, .55, 0), (.40, -6, .10, .30), (.52, 0, .0, 1), (.62, 0, .05, .9), (.72, 0, 0, 1), (1, 0, 0, 1)])
    curl = smooth((p - .5) / .4)
    targets = {c: (at + (0, (high + .30 * down * (1 - curl)) * (1 if 'Hand' in c else .3), 0), 20 * down) for c, at in FOOT.items()}
    return {'Hips': (up * .6, 0, 7 * down), 'Spine': (up * .2, 0, 4 * down), 'Chest': (up * .2, 0, 0), 'Neck': (20 * down, 0, 0), 'Head': (22 * down, 0, 24 * curl)}, (0, -.02 - .46 * down, 0), targets


print(f'{m.count} triangles, {len(sk.names)} bones')
rest = skin(m, sk, {}, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  long {np.ptp(rest[:, 2]):.3f} ({rest[:, 2].min():.2f} to {rest[:, 2].max():.2f})  wide {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}')
takes = {}
for title, args in {'Idle': (3.0, 40, idle), 'Walk': (.74, 24, run(WALK, .74, .58, .10, .012, 5)), 'Hunt': (.40, 20, run(HUNT, .40, .42, .20, .035, 9)), 'Lunge': (.95, 30, lunge), 'Bang': (1.5, 36, bang), 'Fall': (2.2, 44, fall)}.items():
    worst[0] = 0.
    takes[title] = take(*args)
for i, (r, offset) in enumerate(takes['Fall'][1]):
    takes['Fall'][1][i] = r, offset + (0, max(0., -skin(m, sk, r, offset)[:, 1].min()), 0)
animations = human.report(takes, m, sk)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
write_glb(OUT, 'Brian', m, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .7}},
    'glow': {'name': 'Glow', 'doubleSided': True, 'emissiveFactor': [1, .6, .2], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}})
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
