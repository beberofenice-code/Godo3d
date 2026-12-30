"""Builds the infected of Bagakay: a man and a woman of the town, and Nicole after the change, in assets/characters/bagakay/.
Black eyes, and a black mass on the stomach, where it began: that is where it hurts them. Two materials: Body, and Glow for
what is black and moves.

    python3 tools/build_bagakay_foes.py [who ...]        (needs numpy)
"""
import math, os, sys

import numpy as np

import human
from charkit import blend, euler, shade, skin, smooth, write_glb
from craben_body import *

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'bagakay')
TAR, WET, PALE = '#0b090d', '#1b1622', '#8f8a84'
sin, cos, tau = math.sin, math.cos, math.tau
SIZE = {'townsman': .97, 'townswoman': .92, 'nicole': 1.40, 'brute': 1.30}
T = human.trunk


def mass(b, rings, x, y, r, weights, many=11, long=.13):
    """Black and wet, with arms that run out over the skin."""
    a, c, d = (b.round(rings, x, y, r * k, w, l, 14) for k, w, l in ((1.35, .16, .004), (1.0, .10, .022), (.45, .05, .040)))
    b.between(a, c, lambda i: TAR if i % 2 else '#121016', weights, 'glow'); b.between(c, d, lambda i: WET if i % 3 else TAR, weights, 'glow'); b.fill(d, '#2a2334', weights, 'glow')
    for i in range(many):
        t = tau * i / many + .2; l = long * (.6 + .4 * ((i * 5) % 3) / 2)
        b.vein(rings, [(x + sin(t + .25 * sin(q * 2.2 + i)) * (r * 1.1 + l * q / 4), y + cos(t + .25 * sin(q * 2.2 + i)) * (r * 1.1 + l * q / 4)) for q in range(5)], .010, weights, TAR)


def scratch(b, rings, x, y, l, a, weights, back=False):
    for k in (-1, 0, 1):
        s, c = sin(math.radians(a)), cos(math.radians(a)); px, py = x + k * .014 * c, y + k * .014 * s
        b.vein(rings, [(px + s * l * (q / 3 - .5), py - c * l * (q / 3 - .5)) for q in range(4)], .0042, weights, '#4a1210', 'body', back, .003)


def limb_scratch(b, at, ways, weights):
    for k in ways: p = np.array(at) + (k * .014, 0, 0); b.m.box(p, (.0045, .085, .003), '#4a1210', weights, euler(z=16))


def moves(b, A, wear_still, wear_walk, wear_hunt, back=.135):
    """What everybody here can do. A: how he holds himself."""
    s0, h0 = b.stand(12, {**A, 'Spine': (12, 0, 0)})
    s1, h1 = b.stand(20, {**A, 'Spine': (-6, -18, 0), 'Chest': (-8, -14, 0), 'Head': (-8, 0, 0), 'RightUpperArm': (-118, 0, -24), 'RightLowerArm': (-40, 0, 0), 'LeftUpperArm': (-60, 0, 20), 'LeftLowerArm': (-30, 0, 0)})
    s2, h2 = b.stand(30, {**A, 'Spine': (22, 18, 0), 'Chest': (18, 20, 0), 'Head': (-20, 0, 0), 'RightUpperArm': (-62, 20, 6), 'RightLowerArm': (-14, 0, 0), 'LeftUpperArm': (-78, 0, 0), 'LeftLowerArm': (-26, 0, 0)})
    grab = b.keyed(1.3, [(0, s0, h0, 0), (.34, s1, h1, -.05), (.44, s1, h1, -.06), (.57, s2, h2, .20), (.70, s2, h2, .20), (1, s0, h0, 0)], 32)
    fall = b.fall(1.8, A, {'RightUpperArm': (6, 0, -58), 'RightLowerArm': (-14, 0, 0), 'LeftUpperArm': (6, 0, 54), 'LeftLowerArm': (-20, 0, 0)}, back)
    return {'Drink': b.still(3.6, .900, 0, wear_still), 'Idle': b.still(2.8, .895, 0, wear_still), 'Walk': b.moving(1.0, 1.15, .62, .30, .880 - .92, .012, .04, -4, 18, 9, 0, 14, 6, wear=wear_walk),
            'Hunt': b.moving(2.4, .74, .50, .40, .860 - .92, .020, .11, -4, 32, 18, 0, 24, 8, wear=wear_hunt), 'Grab': grab, 'Fall': fall}


# ---------------------------------------------------------------- a man who was at home in his undershirt
def townsman():
    b = Body(1992); m = b.m
    b.legs('#4a4a42', PALE, 1.02, toes=PALE)
    B = [((0, .85, 0), .176, .126, .134), ((0, .92, 0), .172, .125, .130), ((0, 1.04, .004), .168, .135, .120), ((0, 1.18, 0), .176, .125, .125), ((0, 1.31, -.006), .188, .112, .130), ((0, 1.40, -.010), .160, .085, .110), ((0, 1.46, -.012), .078, .062, .072)]
    m.loft(B, lambda j, a: shade('#a8a290', (.05 if a < 60 or a > 300 else -.14) - .06 * (j % 2)) if j < 5 else shade(PALE, -.08), T, n=16)
    for x, y, w, h in ((-.10, 1.24, .09, .08), (.09, .98, .10, .07), (.05, 1.30, .05, .06)): b.patch(B, x, y, w, h, '#5a4a38', T)
    mass(b, B, .01, 1.06, .062, T)
    scratch(b, B, -.10, 1.33, .10, 24, T); scratch(b, B, .10, 1.36, .09, -30, T)
    b.arm('Left', PALE, PALE, 1.0, .85, True); b.arm('Right', PALE, PALE, 1.0, .85, True)
    b.neck(PALE, 1.0); P, face, spot = b.head(PALE, eyes='black', mouth=False, brow='#2a2522')
    spot(0, 1.574, .024, .022, .030, '#0c0608'); spot(.012, 1.550, .010, .026, .030, TAR)
    for s, x, y in ((-1, -.050, 1.625), (1, .046, 1.700)):
        for k in range(3): m.box(face(x + k * .010, y - k * .004, .005), (.004, .044, .003), '#4a1210', only('Head'), euler(z=20))
    m.loft([((0, 1.722, -.010), .082, .074, .102), ((0, 1.768, -.012), .076, .068, .096), ((0, 1.806, -.016), .044, .040, .056)], lambda j, a: shade('#1d1a18', .10 * (int(a / 24) % 2)), only('Head'), n=14)
    A = {'LeftUpperArm': (-14, 0, 14), 'LeftLowerArm': (-24, 0, 0), 'RightUpperArm': (4, 0, -8), 'RightLowerArm': (-10, 0, 0), 'LeftMiddleProximal': (0, 0, -16), 'RightMiddleProximal': (0, 0, 24)}
    def hangs(r, k=0.): r.update({n: euler(*v) for n, v in A.items()}); r['LeftUpperArm'] = euler(x=-14 + k, z=14); r['RightUpperArm'] = euler(x=4 - k, z=-8)
    def listens(r, p): r['Spine'] = euler(x=14 + 2 * sin(tau * p), z=5 * sin(tau * p)); hangs(r, 4 * sin(tau * p)); r['Neck'] = euler(z=14 + 6 * sin(tau * p)); r['Head'] = euler(x=10, y=22 * sin(tau * p) ** 3, z=8 * (1 if (p * 7) % 1 < .12 else 0))
    def drags(r, p): r['Spine'] = euler(x=15, z=8 * sin(tau * p)); hangs(r, 14 * cos(tau * p)); r['Neck'] = euler(z=12); r['Head'] = euler(x=2, z=8 * sin(tau * p + .8))
    def reaches(r, p):
        r['Spine'] = euler(x=20, z=5 * sin(tau * p)); r['Head'] = euler(x=-20, z=9 * sin(tau * 2 * p))
        for side, s in (('Left', 1), ('Right', -1)): r[side + 'UpperArm'] = euler(x=-64 - s * 16 * cos(tau * p), z=s * 10); r[side + 'LowerArm'] = euler(x=-22); r[side + 'MiddleProximal'] = euler(z=-s * 24)
    return b, moves(b, A, listens, drags, reaches), np.array([.01, 1.06, .16])


# ---------------------------------------------------------------- a woman in a house dress
def townswoman():
    b = Body(1993); m = b.m; HD = only('Head'); F = '#948b86'; D = '#5c6a63'
    b.legs(F, F, .84, toes=F)
    skirt = lambda p: blend(blend(T(p), only('LeftUpperLeg'), .7 * smooth((.95 - p[1]) / .2) * (1 + max(-1, min(1, p[0] / .1))) / 2), only('RightUpperLeg'), .6 * smooth((.95 - p[1]) / .2) * (1 - max(-1, min(1, p[0] / .1))) / 2)
    B = [((0, .52, 0), .210, .155, .165), ((0, .68, 0), .190, .140, .150), ((0, .84, 0), .170, .122, .132), ((0, .95, 0), .160, .118, .122), ((0, 1.06, 0), .142, .118, .105), ((0, 1.18, 0), .145, .118, .105), ((0, 1.30, -.004), .160, .112, .112), ((0, 1.39, -.010), .140, .080, .096), ((0, 1.45, -.012), .070, .054, .064)]
    m.loft(B, lambda j, a: shade(D, (.06 if a < 60 or a > 300 else -.14) - .07 * (int(a / 19) % 2 if j < 3 else j % 2)), skirt, n=18)
    for i in range(18):                                                                                     # small flowers
        x, y = -.12 + .24 * ((i * 7) % 18) / 17, .60 + .78 * i / 17
        if abs(y - 1.05) > .12: b.patch(B, x, y, .018, .018, '#a8926a', skirt, .005)
    b.patch(B, .08, .74, .10, .12, '#4a3a2c', skirt); mass(b, B, 0, 1.05, .058, T, 12, .15)
    scratch(b, B, -.08, 1.33, .10, 30, T)
    b.arm('Left', D, F, .82, .8, True); b.arm('Right', D, F, .82, .8, True)
    b.neck(F, .82); P, face, spot = b.head(F, size=.95, eyes='black', mouth=False, brow='#1c1513')
    spot(0, 1.578, .022, .026, .028, '#0c0608'); spot(-.008, 1.546, .008, .030, .028, TAR)
    H = '#1a1412'
    m.loft([((0, 1.60, -.020), .070, .020, .080), ((0, 1.68, -.012), .080, .064, .098), ((0, 1.735, -.012), .078, .078, .098), ((0, 1.775, -.015), .058, .052, .074), ((0, 1.79, -.016), .02, .02, .03)], lambda j, a: shade(H, .12 * (int(a / 24) % 2)), HD, n=14, arc=(48, 312))
    m.loft([((0, 1.715, .0), .079, .079, .092), ((0, 1.752, -.006), .072, .070, .090), ((0, 1.785, -.012), .042, .040, .052)], lambda j, a: shade(H, .12 * (int(a / 24) % 2)), HD, n=14)
    hair(b, H, 13, 1.30, .85)
    A = {'LeftUpperArm': (-6, 0, 10), 'LeftLowerArm': (-34, 0, 0), 'RightUpperArm': (-20, 0, -10), 'RightLowerArm': (-50, 0, 0), 'LeftMiddleProximal': (0, 0, -22), 'RightMiddleProximal': (0, 0, 22)}
    def hangs(r, k=0.): r.update({n: euler(*v) for n, v in A.items()}); r['LeftUpperArm'] = euler(x=-6 + k, z=10); r['RightUpperArm'] = euler(x=-20 - k, z=-10)
    def listens(r, p): r['Spine'] = euler(x=10, z=6 * sin(tau * p)); hangs(r, 5 * sin(tau * p)); r['Neck'] = euler(z=-20 + 4 * sin(tau * p)); r['Head'] = euler(x=14, y=18 * sin(tau * p) ** 3, z=-8 * (1 if (p * 6) % 1 < .1 else 0))
    def drags(r, p): r['Spine'] = euler(x=11, z=7 * sin(tau * p)); hangs(r, 12 * cos(tau * p)); r['Neck'] = euler(z=-16); r['Head'] = euler(x=6, z=7 * sin(tau * p + .6))
    def reaches(r, p):
        r['Spine'] = euler(x=17, z=6 * sin(tau * p)); r['Head'] = euler(x=-16, z=-10 + 8 * sin(tau * 2 * p))
        for side, s in (('Left', 1), ('Right', -1)): r[side + 'UpperArm'] = euler(x=-70 - s * 12 * cos(tau * p), z=s * 16); r[side + 'LowerArm'] = euler(x=-30); r[side + 'MiddleProximal'] = euler(z=-s * 24)
    return b, moves(b, A, listens, drags, reaches), np.array([0, 1.05, .145])


def hair(b, H, many, low, k=1.):
    for i in range(many):
        a = math.radians(66 + i * 228 / (many - 1)); x, z = .072 * sin(a), -.012 + .088 * cos(a); l = low - .10 * ((i * 5) % 4) / 3; w = lambda p: blend(T(p), only('Head'), smooth((p[1] - 1.44) / .12))
        b.m.ribbon([(x, 1.68, z), (x * 1.18, 1.56, z * 1.10), (x * 1.6 * k, 1.42, z * 1.25 - .012), (x * 1.65 * k, l, z * 1.2 - .03)], .034, shade(H, .10 * (i % 2)), w, lambda p: (p[0], 0, p[2] + .01), .004)


# ---------------------------------------------------------------- Nicole
def nicole():
    long = {}
    for side, s in (('Left', 1), ('Right', -1)): long |= {side + 'Shoulder': (s * .04, 1.42, 0), side + 'UpperArm': (s * .160, 1.40, -.005), side + 'LowerArm': (s * .205, 1.02, -.004), side + 'Hand': (s * .235, .66, .035), side + 'MiddleProximal': (s * .24, .55, .04)}
    # Four limbs out of her back, each of three parts: where it comes out, its knee, its hand.
    more, back = [], []
    for i, (s, root, knee, hand) in enumerate(((1, (.07, 1.36, -.09), (.42, 1.66, -.40), (.62, 1.16, .10)), (-1, (-.07, 1.36, -.09), (-.46, 1.60, -.38), (-.58, 1.24, .14)), (1, (.06, 1.20, -.09), (.50, 1.22, -.44), (.70, .72, -.06)), (-1, (-.06, 1.20, -.09), (-.44, 1.28, -.48), (-.66, .64, -.10)))):
        n = f'Limb{i + 1}'; more += [(n + 'A', 'UpperChest' if i < 2 else 'Chest', root), (n + 'B', n + 'A', knee), (n + 'C', n + 'B', hand)]; back.append((n, s, *map(np.array, (root, knee, hand))))
    b = Body(214, long, more); m = b.m; HD = only('Head'); F = '#a39a96'; D = '#b9b2a6'
    b.legs(F, F, .78, toes=F)
    skirt = lambda p: blend(blend(T(p), only('LeftUpperLeg'), .7 * smooth((.95 - p[1]) / .2) * (1 + max(-1, min(1, p[0] / .1))) / 2), only('RightUpperLeg'), .6 * smooth((.95 - p[1]) / .2) * (1 - max(-1, min(1, p[0] / .1))) / 2)
    B = [((0, .60, 0), .178, .130, .142), ((0, .76, 0), .165, .115, .128), ((0, .92, 0), .146, .100, .112), ((0, 1.05, 0), .122, .096, .092), ((0, 1.18, 0), .128, .098, .096), ((0, 1.30, -.004), .146, .098, .104), ((0, 1.39, -.008), .126, .072, .090), ((0, 1.445, -.012), .062, .050, .058)]
    m.loft(B, lambda j, a: shade(D, (.06 if a < 60 or a > 300 else -.12) - .06 * (int(a / 20) % 2 if j < 3 else j % 2)), skirt, n=18)
    for i in range(18):                                                                                     # the hem, torn
        a0, a1 = tau * i / 18, tau * (i + 1) / 18; q = lambda a, y: np.array([.178 * sin(a), y, (.13 if cos(a) > 0 else .142) * cos(a)]); m.tri((q(a0, .602), q(a1, .602), q((a0 + a1) / 2, .60 - .05 - .09 * ((i * 7) % 5) / 4)), shade(D, -.16 - .08 * (i % 2)), skirt, out_dir=q((a0 + a1) / 2, 0))
    for x, y, w, h in ((.07, .78, .09, .13), (-.08, .92, .07, .10)): b.patch(B, x, y, w, h, '#3a3036', skirt, .005)
    mass(b, B, 0, 1.06, .070, T, 14, .22)
    for x, y, l, a in ((-.07, 1.30, .13, 28), (.08, 1.26, .12, -24), (.06, .86, .14, 18), (-.09, .74, .12, -20)): scratch(b, B, x, y, l, a, skirt)
    for side, s in (('Left', 1), ('Right', -1)):
        b.arm(side, F, F, .74, .9, True); e, h = b.at(side + 'LowerArm'), b.at(side + 'Hand')
        limb_scratch(b, (e + h) / 2 + (0, .04, .036), (-1, 0, 1), only(side + 'LowerArm')); limb_scratch(b, (b.at(side + 'UpperArm') + e) / 2 + (0, 0, .046), (-1, 0, 1), only(side + 'UpperArm')); limb_scratch(b, (s * .122, .36, .058), (-1, 0, 1), only(side + 'LowerLeg'))
        c, d = b.at(side + 'Hand'), b.at(side + 'MiddleProximal')                                               # her own hands turn black
        m.loft([((c[0], c[1] + .09, c[2] - .008), .030, .034, .034), ((c[0], c[1] + .01, c[2]), .026, .031, .031), ((c[0], c[1] - .05, c[2] + .003), .026, .040, .036)], TAR, only(side + 'Hand'), n=8, caps=(False, False), material='glow')
    b.neck(F, .80); P, face, spot = b.head(F, size=.96, eyes='black', mouth=False, brow='#17110f')
    spot(0, 1.572, .027, .038, .028, '#0a0508')
    for i in range(6): m.box(face(-.018 + .0072 * i, 1.602 - .002 * abs(i - 2.5), .030), (.005, .012, .005), '#b9b19c', HD); m.box(face(-.015 + .006 * i, 1.543 + .002 * abs(i - 2.5), .028), (.0045, .009, .005), '#a49c88', HD)
    for s, x, y in ((-1, -.048, 1.622), (1, .050, 1.618)):
        spot(x * .72, 1.628, .007, .034, .0048, TAR)                                                        # it runs from her eyes
        for k in range(3): m.box(face(x + k * s * .008, y - .006 * k, .004), (.0035, .042, .003), '#4a1210', HD, euler(z=s * 22))
    H = '#120d0d'
    m.loft([((0, 1.60, -.02), .069, .02, .079), ((0, 1.68, -.012), .079, .063, .097), ((0, 1.735, -.012), .077, .077, .097), ((0, 1.775, -.015), .057, .051, .073), ((0, 1.79, -.016), .02, .02, .03)], lambda j, a: shade(H, .12 * (int(a / 24) % 2)), HD, n=14, arc=(48, 312))
    m.loft([((0, 1.715, .0), .078, .079, .091), ((0, 1.752, -.006), .071, .069, .089), ((0, 1.785, -.012), .041, .039, .051)], lambda j, a: shade(H, .12 * (int(a / 24) % 2)), HD, n=14)
    hair(b, H, 17, 1.16)
    for n, s, root, knee, hand in back:
        A1, B1, C1 = only(n + 'A'), only(n + 'B'), only(n + 'C'); up, down = knee - root, hand - knee; bow = np.array([0, .05, -.04])
        w = lambda p, r=root, k=knee, h=hand, A1=A1, B1=B1, C1=C1: blend(blend(T(p), A1, smooth(np.linalg.norm(p - r) / .10)), blend(B1, C1, smooth(np.dot(p - h, h - k) / np.linalg.norm(h - k) / .06 + .5)), smooth(np.dot(p - k, (h - r)) / np.linalg.norm(h - r) / .10 + .5)) if np.linalg.norm(p - r) > .05 else T(p)
        m.tube([root + (0, 0, .05), root + up * .3 + bow * .5, root + up * .65 + bow, knee], .034, TAR, w, n=7, sub=3, material='glow'); m.loft([(tuple(knee + (0, -.045, 0)), .030, .030, .030), (tuple(knee), .044, .044, .044), (tuple(knee + (0, .045, 0)), .026, .026, .026)], WET, B1, n=7, material='glow')
        m.tube([knee, knee + down * .35 + (s * .03, 0, 0), knee + down * .7 + (s * .02, 0, 0), hand], .024, TAR, w, n=6, sub=3, material='glow')
        d = down / np.linalg.norm(down); side = np.cross(d, (s, 0, 0)); side /= np.linalg.norm(side); out = np.cross(side, d)
        m.tube([hand - d * .02, hand + d * .055], .040, WET, C1, n=7, sub=1, material='glow')                   # a palm, four fingers and a thumb
        for i in range(5):
            f = (i - 1.5) / 1.5 if i < 4 else -1.7; a = hand + d * (.05 if i < 4 else .01) + side * .030 * f; k1 = a + d * (.085 if i < 4 else .05) + side * .022 * f + out * .020; e = k1 + d * .085 - out * .030 + side * .006 * f
            m.tube([a, k1, e], .0115, TAR, C1, n=5, sub=1, material='glow'); m.spike([e + side * .009, e - side * .009, e + out * .011], e + d * .045 - out * .020, '#3a3440', C1, material='glow')
    A = {'LeftUpperArm': (-10, 0, 10), 'LeftLowerArm': (-22, 0, 0), 'RightUpperArm': (-14, 0, -10), 'RightLowerArm': (-30, 0, 0), 'LeftMiddleProximal': (0, 0, -20), 'RightMiddleProximal': (0, 0, 20)}
    def limbs(r, p, much=1., cycle=1, lift=0.):
        for i, (n, s, *_) in enumerate(back):
            q = tau * (p * cycle + i * .27); r[n + 'A'] = euler(x=(10 * sin(q) - lift * .5) * much, y=s * 12 * much * cos(q), z=s * (6 * much * sin(q + 1) + lift * .4)); r[n + 'B'] = euler(x=16 * much * sin(q + 1.2) - lift, z=s * 12 * much * sin(q + .6)); r[n + 'C'] = euler(x=20 * much * sin(q + 2.2) - lift * .3, z=s * 14 * sin(q))
    def hangs(r, k=0.): r.update({n: euler(*v) for n, v in A.items()}); r['LeftUpperArm'] = euler(x=-10 + k, z=10); r['RightUpperArm'] = euler(x=-14 - k, z=-10)
    def waits(r, p): r['Spine'] = euler(x=8, z=4 * sin(tau * p)); hangs(r, 4 * sin(tau * p)); r['Neck'] = euler(z=16 * sin(tau * p)); r['Head'] = euler(x=16, y=14 * sin(tau * p) ** 3, z=10 * sin(tau * p + .5)); limbs(r, p, .7)
    def stalks(r, p): r['Spine'] = euler(x=14, z=6 * sin(tau * p)); hangs(r, 13 * cos(tau * p)); r['Neck'] = euler(z=9 * sin(tau * p)); r['Head'] = euler(x=0, z=9 * sin(tau * p + 1)); limbs(r, p, 1.)
    def storms(r, p):
        r['Spine'] = euler(x=26, z=6 * sin(tau * p)); r['Head'] = euler(x=-30, z=10 * sin(tau * 2 * p)); limbs(r, p, 1.5, 1, 22)
        for side, s in (('Left', 1), ('Right', -1)): r[side + 'UpperArm'] = euler(x=-60 - s * 26 * cos(tau * p), z=s * 18); r[side + 'LowerArm'] = euler(x=-30); r[side + 'MiddleProximal'] = euler(z=-s * 26)
    takes = moves(b, A, waits, stalks, storms, .13)
    for title, lift in (('Grab', 40), ('Fall', 0)):
        _, out, _ = takes[title]
        for i, (r, _) in enumerate(out): p = i / (len(out) - 1); limbs(r, p, 1.2 if title == 'Grab' else 1.6 * (1 - p), 2, lift * smooth(p / .3) * smooth((1 - p) / .3) if title == 'Grab' else -30 * smooth(p / .6))
    def grows(r, p):                                                                                       # bent over, and then they all rise
        k = smooth(p / .45); r['Spine'] = euler(x=44 - 40 * k, z=3 * sin(tau * p * 3)); r['Chest'] = euler(x=20 - 30 * k); hangs(r, 0); r['LeftUpperArm'] = euler(x=-40 + 60 * k, z=12 + 26 * k); r['RightUpperArm'] = euler(x=-44 + 62 * k, z=-12 - 26 * k); r['Neck'] = euler(x=20 - 26 * k); r['Head'] = euler(x=30 - 60 * k, z=5 * sin(tau * p * 5)); limbs(r, p, 1.2, 3, 50 * (1 - k))
    takes['Rise'] = b.still(4., .900, 0, grows, frames=60)
    takes['Walk'] = b.moving(1.05, 1.25, .62, .34, .885 - .92, .010, .05, -4, 18, 8, 0, 14, 5, wear=stalks)
    takes['Hunt'] = b.moving(3.0, .66, .44, .42, .860 - .92, .022, .13, -4, 36, 20, 0, 20, 8, wear=storms)
    return b, takes, np.array([0, 1.06, .13])


# ---------------------------------------------------------------- the large one in the yard of the school
def brute():
    """Broad as a door. His right arm and his back are nearly all black, with splinters that stand out of them."""
    long = {'RightShoulder': (-.05, 1.42, 0), 'RightUpperArm': (-.235, 1.38, -.005), 'RightLowerArm': (-.32, 1.00, .0), 'RightHand': (-.35, .60, .04), 'RightMiddleProximal': (-.355, .47, .05), 'LeftShoulder': (.05, 1.42, 0), 'LeftUpperArm': (.225, 1.39, -.005), 'LeftLowerArm': (.29, 1.09, 0), 'LeftHand': (.32, .82, .03), 'LeftMiddleProximal': (.325, .74, .035)}
    b = Body(77, long); m = b.m; HD = only('Head'); C = '#5b4a3a'
    b.legs('#3a3f4a', '#2a2522', 1.22)
    B = [((0, .85, 0), .215, .165, .165), ((0, .93, .004), .225, .185, .165), ((0, 1.04, .008), .235, .200, .165), ((0, 1.18, .002), .255, .180, .180), ((0, 1.31, -.008), .275, .155, .190), ((0, 1.41, -.018), .225, .115, .160), ((0, 1.48, -.016), .100, .080, .095)]
    m.loft(B, lambda j, a: shade(C, (.06 if a < 60 or a > 300 else -.14) - .07 * (j % 2)) if j < 3 else shade(PALE, -.10 - .05 * (j % 2)), T, n=18)
    for x, y, w, h in ((-.13, 1.22, .10, .10), (.14, .96, .12, .08), (.10, 1.32, .08, .06)): b.patch(B, x, y, w, h, '#3c2f26', T)
    mass(b, B, 0, 1.06, .095, T, 15, .24)
    for x, y, l, a in ((.12, 1.30, .14, 26), (-.02, 1.34, .12, -20)): scratch(b, B, x, y, l, a, T)
    b.arm('Left', PALE, PALE, 1.35, .95, True)
    # The black arm: thick, and thickest at the fist.
    a, e, h, g = (b.at('Right' + n) for n in ('UpperArm', 'LowerArm', 'Hand', 'MiddleProximal')); U, L, H = only('RightUpperArm'), only('RightLowerArm'), only('RightHand')
    w = lambda p: blend(blend({'UpperChest': .6, 'RightShoulder': .4}, U, smooth((abs(p[0]) - .14) / .09)), blend(L, H, smooth((h[1] + .03 - p[1]) / .06 + .5)), smooth((e[1] - p[1]) / .10 + .5))
    m.tube([a + (.10, .03, 0), a + (.01, .015, 0), (a + e) / 2 + (-.012, 0, 0), e], .098, TAR, w, n=9, sub=3, material='glow')
    m.tube([e + (0, .03, 0), (e + h) / 2 + (-.02, 0, .01), h], .108, WET, w, n=9, sub=3, material='glow')
    m.loft([(tuple(h + (0, .07, 0)), .105, .105, .105), (tuple(h), .135, .145, .130), (tuple(g), .130, .150, .125), (tuple(g + (0, -.10, .01)), .075, .090, .070)], lambda j, q: TAR if int(q / 40) % 2 else WET, H, n=10, material='glow')
    dice = np.random.default_rng(7)
    def spikes(at, out, long, wide, weights):
        out = np.asarray(out, float); out /= np.linalg.norm(out); side = np.cross(out, (0, 1, .3)); side /= np.linalg.norm(side); up = np.cross(side, out)
        m.spike([at + side * wide, at - side * wide * .7 + up * wide * .7, at - up * wide], at + out * long, '#3d3550', weights, material='glow')
    for i in range(16):
        t_, q = (i + .5) / 16, i * 2.4; at = a + (h - a) * t_; out = np.array([-abs(cos(q)) - .15, .35 * sin(i * 1.7), sin(q) * .9]); spikes(at + out / np.linalg.norm(out) * .075, out + (0, .25, 0), .10 + .13 * dice.random(), .026, w)
    for i in range(7): q = tau * i / 7; out = np.array([cos(q), -.35, sin(q)]); spikes(g + out * .10, out, .13, .030, H)
    # Out of his back, the largest over the right shoulder.
    m.loft([((-.09, 1.20, -.12), .10, .05, .09), ((-.10, 1.33, -.14), .13, .06, .11), ((-.12, 1.44, -.09), .11, .08, .10), ((-.12, 1.51, -.05), .05, .05, .05)], lambda j, q: TAR if int(q / 36) % 2 else WET, T, n=10, material='glow')
    for i in range(12):
        x = .10 - .29 * (i % 6) / 5; y = 1.22 + .10 * (i // 6) + .04 * (i % 2); spikes(np.array([x, y + .10 * (x < 0), -.17 if i < 6 else -.15]), (x * .9, .75, -.8), .13 + .16 * dice.random() + .08 * (x < -.02), .032, T)
    b.neck(PALE, 1.35); P, face, spot = b.head(PALE, where=(.015, -.015, .025), eyes='black', mouth=False, brow='#1a1513')
    spot(0, 1.572, .028, .034, .030, '#0a0508')
    for i in range(5): m.box(face(-.016 + .008 * i, 1.600, .032), (.006, .012, .005), '#a89f8a', HD)
    spot(-.050, 1.655, .030, .046, .008, TAR); spot(-.040, 1.60, .010, .05, .007, TAR)
    for k in range(3): m.box(face(.046 + k * .010, 1.61 - k * .004, .005), (.004, .05, .003), '#4a1210', HD, euler(z=-20))
    A = {'LeftUpperArm': (-10, 0, 20), 'LeftLowerArm': (-34, 0, 0), 'RightUpperArm': (-4, 0, -14), 'RightLowerArm': (-14, 0, 0), 'LeftMiddleProximal': (0, 0, -30)}
    def hangs(r, k=0.): r.update({n: euler(*v) for n, v in A.items()}); r['LeftUpperArm'] = euler(x=-10 + k, z=20); r['RightUpperArm'] = euler(x=-4 - k * .7, z=-14)
    def listens(r, p): r['Spine'] = euler(x=16 + 3 * sin(tau * p), z=-6); hangs(r, 3 * sin(tau * p)); r['Neck'] = euler(z=6); r['Head'] = euler(x=2, y=16 * sin(tau * p) ** 3)
    def drags(r, p): r['Spine'] = euler(x=18, y=8 * sin(tau * p), z=-6 + 7 * sin(tau * p)); hangs(r, 16 * cos(tau * p)); r['Head'] = euler(x=-8, z=5 * sin(tau * p + .8))
    def comes(r, p): r['Spine'] = euler(x=24, y=10 * sin(tau * p), z=5 * sin(tau * p)); hangs(r, 26 * cos(tau * p)); r['RightUpperArm'] = euler(x=-30 - 18 * cos(tau * p), z=-20); r['RightLowerArm'] = euler(x=-30); r['Head'] = euler(x=-20)
    def rams(r, p): r['Spine'] = euler(x=34, y=26, z=3 * sin(tau * p)); r['Chest'] = euler(x=14, y=20); r['Head'] = euler(x=-34, y=-30); r['RightUpperArm'] = euler(x=-62, y=30, z=20); r['RightLowerArm'] = euler(x=-70); r['LeftUpperArm'] = euler(x=34 * cos(tau * p), z=26); r['LeftLowerArm'] = euler(x=-50)
    def warns(r, p):
        k = smooth(p / .3); r['Spine'] = euler(x=16 - 34 * k, z=3 * sin(tau * p * 5)); r['Chest'] = euler(x=-14 * k); r['Head'] = euler(x=-16 * k, z=6 * sin(tau * p * 6)); r['RightUpperArm'] = euler(x=-20 * k, z=-14 - 58 * k); r['RightLowerArm'] = euler(x=-14 - 50 * k); r['LeftUpperArm'] = euler(x=-20 * k, z=20 + 50 * k); r['LeftLowerArm'] = euler(x=-34 - 40 * k)
    def dazed(r, p): r['Spine'] = euler(x=40, y=8 * sin(tau * p), z=9 * sin(tau * p)); hangs(r, 6 * sin(tau * p)); r['Neck'] = euler(x=16, z=16 * sin(tau * p)); r['Head'] = euler(x=18, z=14 * sin(tau * p + .7)); r['LeftUpperArm'] = euler(x=-44, z=16); r['RightUpperArm'] = euler(x=-30, z=-14)
    takes = moves(b, A, listens, drags, comes, .19)
    s0, h0 = b.stand(14, {**A, 'Spine': (16, 0, 0)}); s1, h1 = b.stand(12, {**A, 'Spine': (-10, -24, 0), 'Chest': (-12, -16, 0), 'RightUpperArm': (-168, 0, -26), 'RightLowerArm': (-34, 0, 0)}); s2, h2 = b.stand(40, {**A, 'Spine': (34, 18, 0), 'Chest': (22, 14, 0), 'Head': (-24, 0, 0), 'RightUpperArm': (-62, 14, 4), 'RightLowerArm': (-8, 0, 0)})
    takes['Grab'] = b.keyed(1.5, [(0, s0, h0, 0), (.36, s1, h1, -.06), (.48, s1, h1, -.07), (.60, s2, h2, .22), (.74, s2, h2, .22), (1, s0, h0, 0)], 34)
    takes['Ram'] = b.moving(4.6, .40, .40, .40, .850 - .92, .030, .15, -4, 34, 20, 0, 6, 4, wear=rams)
    takes['Warns'] = b.still(1.0, .880, 0, warns); takes['Dazed'] = b.still(1.6, .820, 0, dazed)
    return b, takes, np.array([0, 1.06, .20])


MATERIALS = {'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .8}}, 'glow': {'name': 'Glow', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}}
if __name__ == '__main__':
    for title in sys.argv[1:] or list(SIZE):
        b, takes, light = globals()[title](); k = SIZE[title]; rest = skin(b.m, b.sk, {}, (0, 0, 0))
        print(f'--- {title}: {b.m.count} triangles, {rest[:, 1].max() * k:.2f} m high, black at {np.round((light - b.at("Chest")) * k, 3)} from Chest')
        animations = human.report(takes, b.m, b.sk); path = os.path.join(OUT, title + '.glb'); os.makedirs(os.path.dirname(path), exist_ok=True)
        write_glb(path, title.capitalize(), b.m, b.sk, animations, {n: v for n, v in MATERIALS.items() if n in b.m.tris}); print(f'{os.path.getsize(path) / 1024:.0f} KB')
