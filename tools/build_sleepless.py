"""Builds assets/characters/sleepless/sleepless.glb: a doctor of Craben who drank the coffee, as on docs/sketches/craben/08_fighting.svg.
His neck is bent, his eyes are taped open, and in his chest burns the light that hurts him. He still holds the cup.

    python3 tools/build_sleepless.py        (needs numpy)

This overwrites the .glb. scripts/craben/sleepless.gd expects the speeds below, and the takes by their names.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb
from human import arm, foot, limb, trunk

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'sleepless', 'sleepless.glb')
COAT, SHIRT, TROUSERS, SHOE, SOLE = '#d2cdbd', '#8d9791', '#4d5560', '#1b1918', '#0f0e0e'
SKIN, HAIR, TAPE, STAIN, DARK_STAIN = '#a39788', '#3a332c', '#e6e0cd', '#7d5636', '#4c2f1a'
AMBER, CORE, CUP, TIE, HOLE = '#ff9a2e', '#ffd890', '#ece8dc', '#3c2a2a', '#2a160b'
WALK, HUNT = 1.1, 2.3

sk = Skeleton(human.bones())
m = Mesh(seed=1410)
only = lambda b: {b: 1.}
UC, CH, HD = only('UpperChest'), only('Chest'), only('Head')


def coat(p):
    """Below the hips it goes with the legs."""
    side = max(-1., min(1., p[0] / .10))
    low = .80 * smooth((.95 - p[1]) / .24)
    w = blend(trunk(p), only('LeftUpperLeg'), low * (1 + side) / 2)
    return blend(w, only('RightUpperLeg'), low * (1 - side) / 2 / max(.15, 1 - low * (1 + side) / 2))


# ---------------------------------------------------------------- legs
m.loft([((0, .98, 0), .158, .096, .110), ((0, .90, 0), .170, .098, .114), ((0, .83, 0), .164, .086, .100), ((0, .79, 0), .10, .05, .06)],
       TROUSERS, lambda p: blend({'Hips': 1.}, {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .4 * smooth((.88 - p[1]) / .09)), n=12)
for side, s in (('Left', 1), ('Right', -1)):
    L, F = limb(side), foot(side)
    m.loft([((s * .092, .93, 0), .084, .096, .112), ((s * .098, .84, 0), .086, .095, .110), ((s * .106, .69, 0), .073, .084, .090),
            ((s * .115, .545, 0), .060, .070, .067), ((s * .118, .485, .002), .060, .073, .063), ((s * .120, .425, 0), .058, .066, .072),
            ((s * .123, .33, -.004), .061, .062, .082), ((s * .127, .20, -.006), .066, .066, .076), ((s * .127, .10, -.006), .073, .074, .084)],
           lambda j, a: shade(TROUSERS, (.10 if (a < 30 or a > 330) else .02 if a < 90 or a > 270 else -.10) - (.08 if j > 6 else 0)), L, n=9, caps=(False, True))
    m.loft([((s * .129, .050, -.083), .044, .046, .030), ((s * .129, .055, -.04), .055, .058, .035), ((s * .130, .050, .04), .060, .046, .030),
            ((s * .132, .046, .10), .062, .030, .025), ((s * .133, .040, .155), .054, .020, .020), ((s * .133, .036, .190), .032, .010, .015)],
           lambda j, a: shade(SHOE, .25 if j > 2 and (a < 40 or a > 320) else 0), F, n=8, axis='z')
    m.loft([((s * .129, .010, -.090), .046, .012, .010), ((s * .129, .010, -.03), .058, .012, .010), ((s * .131, .010, .06), .064, .012, .010), ((s * .133, .010, .195), .036, .012, .010)], SOLE, F, n=8, power=6, axis='z')

# ---------------------------------------------------------------- shirt, torn open over the light
SH = [((0, .95, 0), .160, .094, .106), ((0, 1.05, 0), .156, .092, .101), ((0, 1.17, 0), .162, .096, .102), ((0, 1.32, -.004), .172, .102, .108),
      ((0, 1.41, -.01), .146, .090, .098), ((0, 1.465, -.012), .072, .060, .066)]
m.loft(SH, lambda j, a: shade(SHIRT, -.12 if 60 < a < 300 else .02 if j < 2 else -.03), trunk, n=14)
m.loft([((0, .950, 0), .170, .103, .115), ((0, .984, 0), .170, .103, .115)], '#241c18', trunk, n=14, caps=(False, False))
m.box((0, .967, .106), (.040, .040, .012), '#7f8a8e', trunk)
for x, y, w, h, c in ((.022, 1.405, .030, .060, STAIN), (-.030, 1.375, .022, .075, STAIN), (.080, 1.110, .026, .060, STAIN), (-.075, 1.060, .040, .050, DARK_STAIN), (.030, 1.025, .030, .030, STAIN)):  # coffee
    k = lambda u, v: np.array([u, v, .003 + np.interp(v, [r[0][1] for r in SH], [r[0][2] + r[2] for r in SH]) * (1 - min(1, abs(u) / .165) ** 2.3) ** (1 / 2.3)])
    m.quad((k(x - w * .7, y + h / 2), k(x + w, y + h * .4), k(x + w * .6, y - h / 2), k(x - w, y - h * .35)), shade(c, .16), trunk, out_dir=(0, 0, 1))
LIGHT = np.array([0., 1.215, .100])


def ring(r, z, wobble, n=14):
    return [LIGHT + (r * (1 + wobble * math.sin(i * 2.4 + 1)) * math.sin(math.tau * i / n), 1.12 * r * (1 + wobble * math.cos(i * 3.1)) * math.cos(math.tau * i / n), z - 1.1 * (r * math.sin(math.tau * i / n)) ** 2) for i in range(n)]


def disc(a, b, color, material='body'):
    for i in range(len(a)):
        k = (i + 1) % len(a)
        m.quad((a[i], a[k], b[k], b[i]), color(i) if callable(color) else color, trunk, out_dir=(0, 0, 1), material=material)


cloth, flesh, rim, glow, core = ring(.098, .007, .10), ring(.082, .010, .12), ring(.052, .012, .10), ring(.043, .013, .08), ring(.020, .015, .0)
disc(cloth, flesh, shade(SHIRT, -.35))
disc(flesh, rim, lambda i: shade(SKIN, -.26 - .10 * (i % 2)))
disc(rim, glow, HOLE)
disc(glow, core, AMBER, 'glow')
for i in range(1, 13):
    m.tri((core[0], core[i], core[i + 1]), CORE, trunk, out_dir=(0, 0, 1), material='glow')


def vein(points, wide, dark=False):
    """On the skin and on the shirt, thinner to its end."""
    pts = [LIGHT + np.array([x, y, 0]) for x, y in points]
    for p in pts:
        p[2] = LIGHT[2] + .0165 - 1.1 * p[0] ** 2 - (.10 * max(0, p[1] - 1.30) if p[1] > 1.30 else .04 * max(0, 1.17 - p[1]))
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        w0, w1 = (wide * (1 - (i + k) / len(pts)) for k in (0, 1))
        d = b - a
        side = np.array([-d[1], d[0], 0]) / max(1e-6, math.hypot(d[0], d[1]))
        m.quad((a - side * w0, a + side * w0, b + side * w1, b - side * w1), DARK_STAIN if dark else AMBER, trunk, out_dir=(0, 0, 1), material='body' if dark else 'glow')


for line in ([(.04, .02), (.066, .035), (.080, .066), (.104, .082)], [(.066, .035), (.092, .030), (.112, .046)], [(-.04, .015), (-.070, .024), (-.090, .058), (-.112, .066)],
             [(.01, .045), (.018, .085), (.006, .118), (.020, .150)], [(-.02, .040), (-.030, .080), (-.048, .108)], [(.03, -.035), (.050, -.072), (.044, -.110), (.066, -.150)],
             [(.050, -.072), (.080, -.090), (.096, -.122)], [(-.025, -.038), (-.034, -.080), (-.060, -.104), (-.058, -.146)], [(-.045, -.010), (-.078, -.026), (-.098, -.018)], [(0, -.045), (.004, -.09), (-.012, -.13)]):
    vein(line, .0050)

# ---------------------------------------------------------------- the coat, open
CT = [((0, .640, .002), .206, .134, .152), ((0, .76, 0), .200, .126, .142), ((0, .86, 0), .192, .118, .132), ((0, .98, 0), .180, .112, .120), ((0, 1.09, 0), .178, .112, .116),
      ((0, 1.19, 0), .184, .116, .120), ((0, 1.31, -.004), .194, .120, .126), ((0, 1.40, -.008), .190, .110, .126),
      ((0, 1.445, -.012), .148, .088, .110), ((0, 1.480, -.014), .078, .068, .080)]
OPEN = (46, 314)
m.loft(CT, lambda j, a: shade(COAT, (.05 if j >= 7 else 0) - (.12 if 70 < a < 110 or 250 < a < 290 else 0) - (.06 * (int(a / 19) % 2) if j < 3 else 0) - (.10 if j == 0 else 0)), coat, n=17, power=2.5, arc=OPEN)


def side_of(y, angle, extra=.003):
    """A point on the coat."""
    for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(CT, CT[1:]):
        if y <= c1[1] or c1 is CT[-1][0]:
            t = (y - c0[1]) / (c1[1] - c0[1])
            w, f, b, z = w0 + (w1 - w0) * t, f0 + (f1 - f0) * t, b0 + (b1 - b0) * t, c0[2] + (c1[2] - c0[2]) * t
            a = math.radians(angle)
            u, v = math.sin(a), math.cos(a)
            return np.array([math.copysign(abs(u) ** .8, u) * (w + extra), y, z + math.copysign(abs(v) ** .8, v) * ((f if v > 0 else b) + extra)])


for i in range(18):                                                                                         # the hem in rags
    a0, a1 = (OPEN[0] + (OPEN[1] - OPEN[0]) * k / 18 for k in (i, i + 1))
    low = .640 - (.035 + .055 * ((i * 7) % 5) / 4)
    p, q = side_of(.641, a0, 0), side_of(.641, a1, 0)
    t = side_of(.640, (a0 + a1) / 2 + (3 if i % 2 else -3), .004)
    t[1] = low
    m.tri((p, q, t), shade(COAT, -.20 - .08 * (i % 2)), coat, out_dir=(p + q) * (1, 0, 1))
for a, y, w, h, c in ((62, 1.00, 15, .10, STAIN), (58, .90, 11, .07, STAIN), (66, .80, 8, .05, DARK_STAIN), (298, 1.10, 9, .06, STAIN), (292, .74, 12, .06, STAIN), (150, .90, 16, .08, STAIN), (215, 1.12, 10, .06, STAIN), (200, .72, 12, .05, DARK_STAIN)):
    m.quad([side_of(y - h / 2, a - w / 3), side_of(y - h / 3, a + w / 2), side_of(y + h / 2, a + w / 3), side_of(y + h / 3, a - w / 2)], shade(c, .12), coat, out_dir=side_of(y, a) * (1, 0, 1))
for s in (-1, 1):
    edge = OPEN[0] if s > 0 else OPEN[1]
    m.ribbon([side_of(y, edge + s * 1.5) for y in (.645, .76, .86, .98, 1.09, 1.18)], .020, shade(COAT, .06), coat, lambda p: (p[0] * .5, 0, 1), .003)
    m.quad([side_of(1.46, edge - s * 8, .006), side_of(1.42, edge + s * 22, .010), side_of(1.27, edge + s * 9, .012), side_of(1.17, edge, .006)], shade(COAT, .09), trunk, out_dir=(0, .2, 1))
    m.box(side_of(.885, s * 66 % 360), (.095, .105, .012), shade(COAT, .03), coat, euler(y=s * 54))                    # pockets
m.box(side_of(1.285, 302, .006), (.066, .062, .010), shade(COAT, .04), trunk, euler(y=-34))
m.box(side_of(1.322, 303, .010), (.010, .034, .008), '#2c4a78', trunk, euler(y=-34, z=6))                                # a pen still in it
m.box(side_of(1.262, 62, .010), (.052, .032, .006), '#e8e6dc', trunk, euler(y=32, z=-14))                                # his name plate hangs down
m.loft([((0, 1.445, -.012), .098, .080, .096), ((0, 1.482, -.016), .084, .070, .090), ((0, 1.508, -.022), .080, .064, .086)], shade(COAT, .07), lambda p: blend(UC, only('Neck'), .3 * smooth((p[1] - 1.46) / .05)), n=12, arc=(52, 308))
m.ribbon([(.012, 1.445, .058), (.030, 1.38, .092), (.050, 1.335, .098), (.064, 1.275, .096)], .030, TIE, trunk, lambda p: (0, .2, 1), .006)

# ---------------------------------------------------------------- the neck, too long and broken, and the head
m.loft([((0, 1.44, -.012), .054, .050, .058), ((0, 1.49, -.010), .043, .042, .050), ((0, 1.54, -.006), .040, .038, .046), ((0, 1.60, -.002), .044, .042, .052)], lambda j, a: shade(SKIN, -.22 - .08 * (int(a / 40) % 2)),
       lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))
m.loft([((0, 1.525, .040), .026, .028, .026), ((0, 1.548, .024), .042, .060, .038), ((0, 1.590, .004), .056, .078, .056), ((0, 1.640, 0), .068, .080, .084),
        ((0, 1.692, 0), .074, .080, .095), ((0, 1.742, 0), .069, .070, .091), ((0, 1.772, -.005), .043, .042, .058)],
       lambda j, a: shade(SKIN, (-.22 if j in (1, 2) and (30 < a < 80 or 280 < a < 330) else 0) - (.12 if 60 < a < 300 else 0)), HD, n=14, power=2.4)
m.tri(((-.013, 1.618, .078), (.013, 1.618, .078), (0, 1.622, .103)), shade(SKIN, -.26), HD, out_dir=(0, -1, .3))
face = lambda x, y, z=.0: np.array([x, y, .0870 - 3.6 * x * x - .4 * abs(y - 1.655) + z])


def spot(x, y, w, h, z, color, material='body', n=10):
    pts = [face(x + w * math.sin(math.tau * i / n), y + h * math.cos(math.tau * i / n), z) for i in range(n)]
    for i in range(1, n - 1):
        m.tri((pts[0], pts[i], pts[i + 1]), color, HD, out_dir=(0, 0, 1), material=material)


for s in (-1, 1):
    m.tri(((s * .013, 1.618, .078), (0, 1.622, .103), (0, 1.676, .082)), shade(SKIN, -.14 if s > 0 else .02), HD, out_dir=(s, 0, .6))
    x, y = s * .034, 1.664
    spot(x, y, .026, .025, .0020, shade(SKIN, -.62))
    spot(x, y, .0195, .0195, .0045, AMBER, 'glow')
    spot(x, y, .0125, .0125, .0060, CORE, 'glow')
    spot(x, y, .0042, .0046, .0075, '#140a05')
    for up in (-1, 1):                                                                                      # tape holds the lids
        m.box(face(x + s * .001, y + up * .030, .004), (.013, .034, .004), TAPE, HD, euler(x=-up * 20, z=s * up * 7))
    m.box(face(s * .034, 1.7100, .006), (.050, .007, .010), HAIR, HD, euler(y=s * 14, z=-s * 16))
    m.loft([((s * .073, 1.636, -.010), .006, .008, .010), ((s * .079, 1.654, -.012), .009, .014, .016), ((s * .080, 1.676, -.012), .008, .012, .016)], shade(SKIN, -.12), HD, n=6)
JAW = .0300                                                                                                 # his chin stands out from there
spot(0, 1.5720, .025, .027, JAW, '#1a0c06')
spot(.001, 1.5700, .0165, .018, JAW + .0025, AMBER, 'glow')
for x in (-.012, 0, .012):
    m.box(face(x, 1.5930, JAW - .001), (.0085, .010, .006), '#c9bfa2', HD)
for x, y, w, h in ((-.004, 1.546, .018, .026), (.010, 1.538, .009, .034)):                                  # what ran down his chin
    m.quad((face(x - w, 1.548, JAW), face(x + w, 1.548, JAW), (x + w * .5, y - h, .072), (x - w * .5, y - h, .072)), DARK_STAIN, HD, out_dir=(0, 0, 1))
for a in ([(.045, 1.700), (.058, 1.726), (.050, 1.744)], [(-.050, 1.640), (-.060, 1.612), (-.052, 1.592)], [(.055, 1.636), (.062, 1.606), (.050, 1.580)], [(-.02, 1.70), (-.028, 1.730), (-.012, 1.748)]):
    for p, q in zip(a, a[1:]):
        p, q = np.array([p[0], p[1], 0]), np.array([q[0], q[1], 0])
        side = np.array([-(q - p)[1], (q - p)[0], 0]) / np.linalg.norm(q - p) * .0022
        z = lambda v: (*v[:2], .097 - 5.2 * v[0] ** 2 - 6.5 * max(0, v[1] - 1.69) ** 2 - .55 * max(0, 1.64 - v[1]))
        m.quad((z(p - side), z(p + side), z(q + side), z(q - side)), '#6b3f22', HD, out_dir=(p[0], 0, .1))
m.loft([((0, 1.716, -.010), .078, .062, .098), ((0, 1.745, -.010), .077, .064, .098), ((0, 1.772, -.012), .059, .050, .076), ((0, 1.786, -.014), .030, .026, .038)], lambda j, a: shade(HAIR, .08 * (int(a / 22) % 2)), HD, n=14)
m.loft([((0, 1.612, -.012), .060, .02, .076), ((0, 1.665, -.008), .076, .02, .096), ((0, 1.716, -.008), .079, .03, .100)], HAIR, HD, n=10, arc=(96, 264))
for i in range(12):
    t = math.radians(-150 + i * 27)
    d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
    c = np.array([0, 1.752, -.010]) + d * .052
    m.spike((c - e * .018, c + e * .018, c - d * .030 + (0, .012, 0)), c + d * .030 + e * .018 + (0, .006 + .010 * (i % 3), 0), shade(HAIR, .14), HD)

# ---------------------------------------------------------------- arms
for side, s in (('Left', 1), ('Right', -1)):
    A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
    m.loft([((s * .146, 1.448, -.010), .030, .044, .054), ((s * .188, 1.428, -.008), .040, .056, .064), ((s * .220, 1.375, -.006), .045, .058, .065),
            ((s * .236, 1.28, -.005), .046, .054, .060), ((s * .250, 1.18, -.004), .044, .052, .056), ((s * .260, 1.10, 0), .046, .052, .054), ((s * .272, 1.04, .010), .046, .052, .052)] +
           ([] if s < 0 else [((s * .290, .965, .028), .043, .048, .049), ((s * .300, .930, .036), .044, .049, .050)]),
           lambda j, a: shade(COAT, (.06 if j < 2 else 0) - (.12 if 100 < a < 260 else 0) - (.05 if j == 5 else 0)), A, n=9)
    m.loft([((s * .262, 1.11, .001), .030, .034, .035), ((s * .272, 1.04, .010), .030, .034, .035), ((s * .290, .965, .028), .025, .029, .030), ((s * .310, .888, .045), .019, .023, .024)], lambda j, a: shade(SKIN, -.10 - .06 * (int(a / 45) % 2)), A, n=8)
    if s < 0:                                                                                               # the sleeve is torn off here
        for i in range(8):
            a = math.tau * i / 8
            d, e = np.array([math.sin(a), 0, math.cos(a)]), np.array([math.cos(a), 0, -math.sin(a)])
            c = np.array([-.272, 1.04, .010]) + d * .048
            m.tri((c - e * .020, c + e * .020, c + (-.006, -.030 - .022 * (i % 3), .008)), shade(COAT, -.16), A, out_dir=d)
        for y in (1.02, .985, .95):
            m.box((-.300 + (1.0 - y) * .2 - .012, y, .028 + (1.0 - y) * .16 + .012), (.004, .030, .004), '#6b3f22', A, euler(z=20 * (y - .98) * 10))
    m.loft([((s * .310, .893, .044), .019, .025, .025), ((s * .314, .855, .048), .021, .037, .033), ((s * .318, .805, .050), .019, .039, .037), ((s * .319, .775, .050), .016, .037, .035)], shade(SKIN, -.10), H, n=8)
    long = .040 if s < 0 else 0
    for z, end in ((.081, .706), (.061, .695), (.040, .700), (.020, .717)):
        m.loft([((s * .319, .790, z), .0090, .0090, .0090), ((s * .322, (.79 + end - long) / 2, z), .0092, .0092, .0092), ((s * .306, end - long, z), .0056, .0056, .0056)], shade(SKIN, -.14), G, n=5)
        m.box((s * .3035, end - long - .004, z), (.004, .016, .008), '#3a2c22', G, euler(z=-s * 14))
    m.loft([((s * .309, .850, .076), .0100, .0100, .0100), ((s * .299, .775, .106), .0066, .0066, .0066)], shade(SKIN, -.12), H, n=5)

# ---------------------------------------------------------------- the cup in his left hand: with the forearm level it stands up
LH = only('LeftHand')
at = np.array([.270, .782, .052])
turn = lambda v: at + np.array([v[0], -v[2], v[1]])                                                             # its up is his +Z
n, wall = 10, []
for r, up in ((.030, 0), (.038, .030), (.043, .082)):
    wall.append([turn((r * math.sin(math.tau * i / n), up, r * math.cos(math.tau * i / n))) for i in range(n)])
for a, b in zip(wall, wall[1:]):
    for i in range(n):
        k = (i + 1) % n
        m.quad((a[i], a[k], b[k], b[i]), CUP if i not in (2, 3) else STAIN, LH, out_from=at + (0, 0, .04))
mid, brim = turn((0, .004, 0)), turn((0, .080, 0))
for i in range(n):
    k = (i + 1) % n
    m.tri((wall[0][i], wall[0][k], mid), shade(CUP, -.2), LH, out_dir=(0, 0, -1))
    m.tri((wall[2][i] * .96 + brim * .04, wall[2][k] * .96 + brim * .04, turn((0, .012, 0))), shade(DARK_STAIN, .05), LH, out_dir=(0, 0, 1))
m.tube([turn((-.040, .066, 0)), turn((-.066, .060, 0)), turn((-.068, .034, 0)), turn((-.036, .020, 0))], .0060, CUP, LH)


# ---------------------------------------------------------------- movement
legs, moves = human.legs(), human.Moves(human.legs(), .92)
NECK, HEAD = 30, 16


def bent(r, more=0., nod=0.):
    r['Neck'] = r['Neck'] @ euler(z=-NECK - more, x=6)
    r['Head'] = r['Head'] @ euler(z=-HEAD, x=nod)


def cup(r, up=0., sway=0.):
    """up: 0 before his belly, 1 at his mouth."""
    low, high = ((-4 + sway, 0, 8), (-84, -14, 0), (0, 0, 0)), ((-53 + sway, -33, -4), (-131, 1, -29), (47, -25, 24))
    for bone, a, b in zip(('LeftUpperArm', 'LeftLowerArm', 'LeftHand'), low, high):
        r[bone] = euler(*(np.array(a, float) * (1 - up) + np.array(b, float) * up))
    r['LeftMiddleProximal'] = euler(z=-66)


def hang(r, sway=0., out=4.):
    r['RightUpperArm'] = euler(x=10 + sway, z=-out)
    r['RightLowerArm'] = euler(x=-8 - sway * .3)
    r['RightMiddleProximal'] = euler(z=18)


def drink():
    """He does not notice that it is empty. Up, a swallow, down again."""
    seconds, out, worst = moves.still(5., .895 - .92, 7, 10, 0, {'Left': legs.flat(.03), 'Right': legs.flat(-.06)}, 0, frames=60)
    for i, (r, _) in enumerate(out):
        p = i / (len(out) - 1)
        up = smooth((p - .12) / .16) * (1 - smooth((p - .62) / .18))
        gulp = up * .5 * (1 + math.sin(math.tau * p * 7))
        bent(r, more=-10 * up, nod=-14 * up - 2 * gulp)
        cup(r, up, 2 * math.sin(math.tau * p))
        hang(r, 3 * math.sin(math.tau * p + 1))
        r['Chest'] = r['Chest'] @ euler(z=-3 + 1.5 * math.sin(math.tau * p))
    return seconds, out, worst


def idle():
    seconds, out, worst = moves.still(2.6, .890 - .92, 12, 10, 0, {'Left': legs.flat(.06), 'Right': legs.flat(-.05)}, 0)
    for i, (r, _) in enumerate(out):
        p = i / (len(out) - 1)
        bent(r, 5 * math.sin(math.tau * p), 3 * math.sin(math.tau * 2 * p))
        cup(r, .12, 3 * math.sin(math.tau * p))
        hang(r, 5 * math.sin(math.tau * p + 1))
        r['Chest'] = r['Chest'] @ euler(z=-4 + 3 * math.sin(math.tau * p))
    return seconds, out, worst


def shamble(speed, cycle, stance, reach, lean, arms, lift):
    """One leg drags. In the hunt the long arm is already out for him."""
    seconds, out, worst = moves.moving(speed, cycle, stance, reach, .870 - .92, .014, lift, -5, 22, lean, 14, 30, 8, phase=.13)
    for i, (r, _) in enumerate(out):
        p = i / (len(out) - 1)
        s, c = math.sin(math.tau * p), math.cos(math.tau * p)
        bent(r, 7 * s, 4 * c)
        r['Chest'] = r['Chest'] @ euler(z=-4 + 7 * s)
        cup(r, .10, 5 * c)
        if arms:
            r['RightUpperArm'] = euler(x=-62 + 6 * c, z=-10 + 4 * s, y=10)
            r['RightLowerArm'] = euler(x=-24 - 6 * s)
            r['RightHand'] = euler(x=-16)
            r['RightMiddleProximal'] = euler(z=34 + 10 * s)
        else:
            hang(r, 12 * c)
    return seconds, out, worst


def keyed(seconds, keys, frames):
    """keys: [(part of the time, {bone: (x, y, z)}, hip height, hip forward)]. Bones not named go to 0."""
    names = sorted({b for k in keys for b in k[1]})
    out = []
    for i in range(frames + 1):
        p = i / frames
        j = max(k for k in range(len(keys)) if keys[k][0] <= p)
        a, b = keys[j], keys[min(j + 1, len(keys) - 1)]
        t = smooth((p - a[0]) / max(1e-6, b[0] - a[0])) if b is not a else 0
        r = {n: euler(*(np.array(a[1].get(n, (0, 0, 0)), float) * (1 - t) + np.array(b[1].get(n, (0, 0, 0)), float) * t)) for n in names}
        out.append((r, np.array([0., a[2] + (b[2] - a[2]) * t - .95, a[3] + (b[3] - a[3]) * t])))
    return seconds, out, 0


def stance(bend, lean, twist, right, elbow, left=-4, tilt=0.):
    """Feet on the floor, bend: degrees in the knees."""
    a = math.radians(bend)
    hip = .10 + .385 * math.cos(a * .55) + .435 * math.cos(a * .45) + .03
    pose = {'Spine': (lean * .4, twist * .3, 0), 'Chest': (lean * .35, twist * .4, -4), 'UpperChest': (lean * .25, twist * .5, 0), 'Neck': (-lean * .3 + 6, -twist * .5, -NECK + tilt), 'Head': (-lean * .4, -twist * .5, -HEAD),
            'RightUpperArm': right, 'RightLowerArm': (elbow, 0, 0), 'RightHand': (-10, 0, 0), 'RightMiddleProximal': (0, 0, 30),
            'LeftUpperArm': (left, 0, 8), 'LeftLowerArm': (-84, -14, 0), 'LeftMiddleProximal': (0, 0, -66)}
    for side, f in (('Left', 1.), ('Right', .8)):
        pose[side + 'UpperLeg'] = (-bend * .45 * f, 0, 0)
        pose[side + 'LowerLeg'] = (bend * f, 0, 0)
        pose[side + 'Foot'] = (-bend * .55 * f, 0, 0)
    return pose, hip


def grab():
    """The long arm goes back and up, and comes down across him."""
    a, h0 = stance(12, 10, 0, (-60, 10, -10), -24)
    b, h1 = stance(20, -4, -34, (-128, -10, -36), -58)
    c, h2 = stance(34, 34, 40, (-64, 30, 12), -10, 16)
    d, h3 = stance(30, 30, 46, (-20, 40, 24), -20, 10)
    return keyed(1.35, [(0, a, h0, 0), (.36, b, h1, -.04), (.46, b, h1, -.05), (.58, c, h2, .16), (.70, d, h3, .16), (1., a, h0, 0)], 40)


def fall():
    """The light goes out, his knees give way, and he goes down on his back."""
    a, h0 = stance(12, 6, 0, (0, 0, -8), -10)
    b, h1 = stance(16, -26, 14, (-30, 0, -48), -40, -50, 20)
    c, h2 = stance(70, -20, 8, (-20, 0, -40), -30, -30, 14)
    c['Hips'] = (-18, 0, 0)
    lying = {'Hips': (-88, 0, 4), 'Spine': (3, 0, 0), 'Chest': (4, 0, -3), 'UpperChest': (4, 0, 0), 'Neck': (6, 14, -NECK), 'Head': (6, 18, -HEAD),
             'RightUpperArm': (6, 0, -52), 'RightLowerArm': (-6, 0, 0), 'RightMiddleProximal': (0, 0, 26), 'LeftUpperArm': (6, 0, 40), 'LeftLowerArm': (-10, -50, 0), 'LeftMiddleProximal': (0, 0, -20),
             'LeftUpperLeg': (-26, 0, 4), 'LeftLowerLeg': (52, 0, 0), 'LeftFoot': (24, 0, 0), 'RightUpperLeg': (1, 0, -9), 'RightLowerLeg': (3, 0, 0), 'RightFoot': (28, 0, 0)}
    bounce = {**lying, 'Hips': (-84, 0, 4), 'RightUpperArm': (0, 0, -60), 'RightLowerArm': (-26, 0, 0), 'LeftUpperLeg': (-36, 0, 4), 'LeftLowerLeg': (66, 0, 0)}
    seconds, out, worst = keyed(1.9, [(0, a, h0, 0), (.16, b, h1, -.04), (.34, b, h1 - .01, -.05), (.52, c, h2, -.14), (.72, lying, .135, -.46), (.80, bounce, .165, -.46), (.90, lying, .135, -.46), (1., lying, .135, -.46)], 57)
    for i, (r, offset) in enumerate(out):                                                                   # nothing of him goes through the floor
        out[i] = r, offset + (0, max(0., -skin(m, sk, r, offset)[:, 1].min()), 0)
    return seconds, out, worst


print(f'{m.count} triangles, {len(sk.names)} bones, light {np.round(LIGHT - sk.pivot[sk.index["Chest"]], 3)}')
rest = skin(m, sk, {}, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  width {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}')
animations = human.report({'Drink': drink(), 'Idle': idle(), 'Walk': shamble(WALK, 1.10, .62, .32, 12, False, .035), 'Hunt': shamble(HUNT, .66, .50, .36, 20, True, .06), 'Grab': grab(), 'Fall': fall()}, m, sk)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
write_glb(OUT, 'Sleepless', m, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}},
    'glow': {'name': 'Glow', 'doubleSided': True, 'emissiveFactor': [1, .6, .2], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}})
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
