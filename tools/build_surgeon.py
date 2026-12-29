"""Builds assets/characters/surgeon/surgeon.glb: Jose as he was, the survivor of the co-op game. The monster he
becomes in the story of Lukas is build_jose.py. After his portrait on the character select: scrubs, head mirror, stethoscope.

    python3 tools/build_surgeon.py        (needs numpy)

This overwrites the .glb. Stop using it once the model is edited by hand in Blender.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb
from human import arm, foot, limb, trunk

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'surgeon', 'surgeon.glb')
SCRUBS, SKIN, HAIR, CLOG, SOLE = '#3d6e62', '#b98a66', '#1f1a18', '#d8d4c6', '#8d8a80'
MASK, BAND, METAL, DARK, BLOOD, PAPER, UNDER = '#a9c4bf', '#2b2624', '#a9b4b8', '#17191b', '#5a1f1e', '#e9e4d4', '#c9cdc8'
COAT, CLEAN = '#e4e6df', '#b7c8bf'

sk = Skeleton(human.bones())
only = lambda b: {b: 1.}
UC, HD, HIPS = only('UpperChest'), only('Head'), only('Hips')


def shirt(p):
    """The scrub top hangs loose over the thighs."""
    return blend(trunk(p), {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .45 * smooth((.93 - p[1]) / .12) * min(1, abs(p[0]) / .08))



def body(before=False, coat=False, masked=False, mirror=True, plain=False):
    """before: without the blood, for the clip of October 1988. coat: a white one over it, and no gloves. masked: at the
    table, with a cap and a clean apron cut like the one the monster wears. mirror: on his forehead. plain:
    any man in a shirt, with nothing of a doctor on him."""
    m = Mesh(seed=188)
    over = .018 if coat else .030 if masked else 0.                                                        # how far the clothes lie over the scrubs
    # ---------------------------------------------------------------- legs and clogs
    PANTS = shade(SCRUBS, -.10)
    m.loft([((0, .98, 0), .160, .10, .112), ((0, .90, 0), .176, .102, .118), ((0, .83, 0), .172, .09, .105), ((0, .79, 0), .10, .05, .06)],
           PANTS, lambda p: blend(HIPS, only(('Left' if p[0] > 0 else 'Right') + 'UpperLeg'), .4 * smooth((.88 - p[1]) / .09)), n=12)
    for side, s in (('Left', 1), ('Right', -1)):
        L, F = limb(side), foot(side)
        m.loft([((s * .092, .93, 0), .090, .10, .118), ((s * .098, .84, 0), .096, .102, .120), ((s * .106, .69, 0), .086, .096, .102), ((s * .115, .545, 0), .075, .084, .082),
                ((s * .118, .485, .002), .073, .086, .076), ((s * .120, .425, 0), .071, .078, .084), ((s * .123, .30, -.004), .071, .072, .090), ((s * .127, .16, -.006), .074, .074, .088), ((s * .127, .105, -.006), .076, .078, .090)],
               lambda j, a: shade(PANTS, (.10 if (a < 50 or a > 310) and j in (3, 4) else .05 if a < 90 or a > 270 else -.10) - .05 * (int(a / 40) % 2)), L, n=9, caps=(False, True))
        m.loft([((s * .128, .145, -.010), .036, .042, .044), ((s * .129, .075, -.008), .040, .050, .050)], UNDER, L, n=8)                          # sock
        m.loft([((s * .129, .058, -.085), .046, .040, .030), ((s * .129, .062, -.04), .058, .046, .036), ((s * .130, .064, .03), .067, .052, .036), ((s * .132, .056, .09), .074, .044, .030),
                ((s * .133, .048, .145), .068, .030, .024), ((s * .133, .042, .172), .044, .014, .018)], lambda j, a: shade(CLOG, .05 if a < 60 or a > 300 else -.10), F, n=8, axis='z')
        m.loft([((s * .129, .014, -.092), .050, .016, .014), ((s * .129, .014, -.03), .062, .016, .014), ((s * .131, .014, .05), .073, .016, .014), ((s * .133, .014, .12), .076, .016, .014), ((s * .133, .014, .178), .048, .016, .012)],
               SOLE, F, n=8, power=6, axis='z')
        for z in (.02, .05, .08):                                                                              # holes of the clog
            m.box((s * .131 + s * .028, .101 - abs(z - .02) * .12, z), (.010, .006, .010), DARK, F)
    m.ribbon([(-.018, .955, .121), (-.030, .90, .128), (-.024, .86, .126)], .012, UNDER, shirt, lambda p: (0, 0, 1), .004)                       # drawstring

    # ---------------------------------------------------------------- scrub top, V neck
    TOP = [((0, .835, 0), .206, .114, .130), ((0, .90, 0), .197, .112, .126), ((0, .98, 0), .188, .110, .120), ((0, 1.09, 0), .184, .110, .116), ((0, 1.19, 0), .190, .114, .120),
           ((0, 1.31, -.004), .200, .117, .126), ((0, 1.40, -.008), .194, .108, .124), ((0, 1.445, -.012), .150, .086, .106), ((0, 1.478, -.014), .078, .062, .076)]
    m.loft(TOP, lambda j, a: shade(SCRUBS, (.08 if j >= 6 else .04 if j == 0 else 0) - (.12 if 70 < a < 110 or 250 < a < 290 else 0) - .05 * (int(a / 24) % 2)), shirt, n=15, power=2.4, caps=(True, False))


    def on_top(x, y, extra=0., back=False):
        """A point on the front of the scrub top."""
        for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(TOP, TOP[1:]):
            if y <= c1[1] or c1 is TOP[-1][0]:
                t = min(1, max(0, (y - c0[1]) / (c1[1] - c0[1])))
                w, d, cz = w0 + (w1 - w0) * t, (b0 + (b1 - b0) * t if back else f0 + (f1 - f0) * t), c0[2] + (c1[2] - c0[2]) * t
                k = max(0, 1 - min(1, abs(x) / w) ** 2.4) ** (1 / 2.4)
                return np.array([x, y, cz + (-1 if back else 1) * (d * k + extra)])


    front = lambda p: (0, .1, 1)
    m.tri((on_top(-.058, 1.468, .006), on_top(.058, 1.468, .006), on_top(0, 1.345, .006)), shade(SKIN, -.10), UC, out_dir=(0, .2, 1))           # the open neck
    for s in (-1, 1):
        m.ribbon([on_top(s * .066, 1.476, .008), on_top(s * .034, 1.405, .010), on_top(0, 1.338, .010)], .020, shade(SCRUBS, .16), UC, front, .005)
    z = on_top(.092, 1.275)[2]
    m.box((.092, 1.275, z - .002), (.090, .100, .012), shade(SCRUBS, .05), trunk, euler(y=16))                                                     # chest pocket
    m.box((.092, 1.322, z + .001), (.094, .012, .014), shade(SCRUBS, .15), trunk, euler(y=16))
    if not plain:
        for x, c in ((.074, '#2f4d8a'), (.090, DARK)):
            m.box((x, 1.330, z + .006), (.007, .050, .007), c, trunk, euler(y=16))
        B = on_top(-.094, 1.265) + (0, 0, .010)                                                                    # his badge, hangs a little askew
        m.box(B, (.058, .078, .005), PAPER, trunk, euler(y=-16, z=5))
        m.box(B + (0, .029, .003), (.058, .018, .004), '#9b2b23', trunk, euler(y=-16, z=5))
        m.box(B + (-.013, -.004, .003), (.020, .026, .004), '#7c8a90', trunk, euler(y=-16, z=5))
        for i in range(3):
            m.box(B + (.013, .004 - i * .010, .003), (.022, .004, .004), '#6d6a60', trunk, euler(y=-16, z=5))
        m.box(B + (0, .046, -.002), (.012, .022, .008), METAL, trunk, euler(y=-16, z=5))
    for x, y, w, h in () if before else ((-.050, 1.09, .10, .13), (.070, .955, .08, .11), (-.105, .90, .06, .08), (.020, 1.175, .05, .06)):    # not all of it is his
        pts = [on_top(x + u * w / 2, y + v * h / 2, .003) for u, v in ((-1, -.7), (.8, -1), (1, .6), (-.6, 1))]
        m.quad(pts, BLOOD, shirt, out_dir=(0, 0, 1))

    # neck
    m.loft([((0, 1.42, -.012), .062, .054, .062), ((0, 1.50, -.010), .049, .046, .054), ((0, 1.58, -.004), .050, .046, .056)], shade(SKIN, -.16),
           lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))

    if coat or masked:
        # What lies over the scrubs, as rings like TOP, but down to the shins or the knees.
        RINGS = [((0, .50, 0), .232, .158, .170), ((0, .70, 0), .224, .150, .158), ((0, .88, 0), .214, .132, .144), ((0, 1.09, 0), .200, .126, .132), ((0, 1.19, 0), .205, .130, .135),
                 ((0, 1.31, -.004), .215, .133, .141), ((0, 1.40, -.008), .209, .123, .139), ((0, 1.450, -.012), .160, .099, .120), ((0, 1.490, -.014), .088, .072, .088)]

        def round_him(angle, y, out=0.):
            for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(RINGS, RINGS[1:]):
                if y <= c1[1] or c1 is RINGS[-1][0]:
                    t = min(1, max(0, (y - c0[1]) / (c1[1] - c0[1])))
                    mix = lambda p, q: p + (q - p) * t
                    s, k = math.sin(math.radians(angle)), math.cos(math.radians(angle))
                    u, v = math.copysign(abs(s) ** (2 / 2.4), s), math.copysign(abs(k) ** (2 / 2.4), k)
                    return np.array([u * (mix(w0, w1) + out), y, mix(c0[2], c1[2]) + v * ((mix(f0, f1) if k > 0 else mix(b0, b1)) + out)])

        def hangs(p):
            """From the hips down it goes with both thighs, and a little with the shins."""
            left = smooth(p[0] / .24 + .5)
            w = blend(trunk(p), {'LeftUpperLeg': left, 'RightUpperLeg': 1 - left}, .85 * smooth((.95 - p[1]) / .24))
            return blend(w, {'LeftLowerLeg': left, 'RightLowerLeg': 1 - left}, .4 * smooth((.56 - p[1]) / .14))
    if coat:
        ys, open_at = (.52, .70, .88, 1.09, 1.19, 1.31, 1.40, 1.450, 1.490), (26, 22, 19, 17, 17, 20, 25, 34, 48)
        turns = 14
        grid = [[round_him(o + (360 - 2 * o) * i / turns, y) for i in range(turns + 1)] for y, o in zip(ys, open_at)]
        for j, (a, b) in enumerate(zip(grid, grid[1:])):
            for i in range(turns):
                mid = (a[i] + b[i + 1]) / 2 - (0, 0, -.004)
                m.quad((a[i], a[i + 1], b[i + 1], b[i]), shade(COAT, -.06 * (i % 2) - (.08 if 3 < i < 10 else 0) - (.05 if j == 0 else 0)), hangs, out_dir=mid * (1, 0, 1))
        for s in (-1, 1):                                                                                   # lapels, pockets
            m.ribbon([round_him(s * 46, 1.478, .012), round_him(s * 30, 1.40, .014), round_him(s * 21, 1.29, .012), round_him(s * 18, 1.18, .008)], .050, shade(COAT, .25), UC, front, .004)
            m.quad([round_him(s * a, y, .006) for a, y in ((28, .93), (58, .93), (58, .78), (28, .78))], shade(COAT, -.10), hangs, out_dir=(s * .6, 0, 1))
            m.quad([round_him(s * a, y, .008) for a, y in ((28, .94), (58, .94), (58, .915), (28, .915))], shade(COAT, .10), hangs, out_dir=(s * .6, 0, 1))
        P = round_him(38, 1.27, .008)
        for d, c in ((-.012, '#2f4d8a'), (.006, DARK)):
            m.box(P + (d, .035, .002), (.007, .055, .007), c, trunk, euler(y=30))
        B = round_him(-36, 1.25, .014)                                                                       # the badge again, on top
        m.box(B, (.058, .078, .005), PAPER, trunk, euler(y=-28, z=3))
        m.box(B + (-.002, .029, .003), (.058, .018, .004), '#9b2b23', trunk, euler(y=-28, z=3))
        m.box(B + (-.014, -.004, .000), (.020, .026, .008), '#7c8a90', trunk, euler(y=-28, z=3))
    if masked:
        n = 6
        rows = [(1.38, 30), (1.30, 36), (1.16, 54), (1.0, 60), (.84, 56), (.68, 54), (.52, 54)]
        grid = [[round_him(-h + 2 * h * i / n, y, .010) for i in range(n + 1)] for y, h in rows]
        for j, (a, b) in enumerate(zip(grid, grid[1:])):
            for i in range(n):
                m.quad((a[i], a[i + 1], b[i + 1], b[i]), shade(CLEAN, -.08 * (i % 2) - .03 * j), hangs, out_dir=(a[i] + b[i + 1]) * (1, 0, 1) + (0, 0, .1))
        for s in (-1, 1):
            m.ribbon([round_him(s * 27, 1.375, .012), round_him(s * 32, 1.43, .012), np.array([s * .070, 1.492, -.03])], .028, CLEAN, UC, lambda p: (p[0], .25, p[2] + .01), .004)
        m.loft([((0, 1.075, 0), .207, .137, .137), ((0, 1.105, 0), .207, .137, .137)], shade(CLEAN, .10), trunk, n=15, caps=(False, False), power=2.4)
        # the cap, over his hair and under the mirror
        m.loft([((0, 1.668, -.030), .084, .02, .082), ((0, 1.706, -.006), .0845, .080, .106), ((0, 1.752, -.008), .086, .082, .108), ((0, 1.786, -.012), .064, .060, .084), ((0, 1.798, -.014), .030, .028, .040)],
               lambda j, a: shade(SCRUBS, .08 - .07 * (int(a / 26) % 2)), HD, n=14)
    # ---------------------------------------------------------------- stethoscope
    if not masked and not plain:
        TUBE = '#22282c'
        left = [(.050, 1.505 + over / 2, -.055), (.082, 1.482 + over, -.006), on_top(.080, 1.42, .014 + over), on_top(.056, 1.34, .016 + over), on_top(.022, 1.25, .016 + over / 2), on_top(.002, 1.20, .016)]
        right = [(-q[0], q[1], q[2]) for q in left]
        m.tube(left, .0068, TUBE, UC, n=5, sub=2)
        m.tube(right, .0068, TUBE, UC, n=5, sub=2)
        m.tube([left[0], (0, 1.515, -.078), right[0]], .0068, TUBE, UC, n=5, sub=2)
        m.tube([on_top(.002, 1.205, .016), on_top(.012, 1.14, .017), on_top(.044, 1.095, .018)], .0074, TUBE, trunk, n=5, sub=2)
        D = on_top(.052, 1.082, .020)
        m.loft([(D + (0, 0, -.004), .021, .021, .021), (D + (0, 0, .006), .022, .022, .022), (D + (0, 0, .010), .015, .015, .015)], METAL, trunk, n=10, power=2, axis='z')
    if masked:
        m.loft([((0, 1.548, .036), .032, .040, .030), ((0, 1.572, .020), .054, .070, .040), ((0, 1.598, .004), .070, .098, .060), ((0, 1.622, 0), .0775, .114, .070), ((0, 1.644, 0), .0785, .096, .085)],
               lambda j, a: shade(MASK, (.10 if j == 3 else 0) - .08 * (j % 2)), HD, n=11, arc=(-88, 88))
        for s in (-1, 1):
            for y in (1.575, 1.640):
                m.ribbon([(s * .070, y, .012), (s * .083, 1.650, -.020), (s * .070, 1.665, -.070)], .006, PAPER, HD, lambda p, s=s: (s, 0, 0), .004)
    elif not plain:
        m.loft([((0, 1.500, .052), .034, .030, .030), ((0, 1.525, .050), .052, .036, .036), ((0, 1.548, .046), .058, .036, .034)], lambda j, a: shade(MASK, -.10 * (j % 2)), only('Neck'), n=9, arc=(-86, 86))
        for s in (-1, 1):
            m.ribbon([(s * .056, 1.545, .050), (s * .060, 1.535, .000), (s * .040, 1.530, -.050)], .006, PAPER, only('Neck'), lambda p, s=s: (s, 0, 0), .003)

    # ---------------------------------------------------------------- head: longer than Lukas's, tired, gray at the sides
    m.loft([((0, 1.540, .040), .027, .030, .028), ((0, 1.562, .022), .045, .060, .040), ((0, 1.605, 0), .063, .081, .062), ((0, 1.645, 0), .071, .080, .086), ((0, 1.695, 0), .075, .080, .096),
            ((0, 1.742, 0), .070, .070, .092), ((0, 1.772, -.005), .044, .042, .060)],
           lambda j, a: shade('#94745a' if j < 2 and (a < 110 or a > 250) else SKIN, -.10 if 60 < a < 300 else 0), HD, n=14, power=2.4)
    m.tri(((-.014, 1.612, .077), (.014, 1.612, .077), (0, 1.617, .109)), shade(SKIN, -.24), HD, out_dir=(0, -1, .3))
    for s in (-1, 1):
        m.tri(((s * .014, 1.612, .077), (0, 1.617, .109), (0, 1.674, .081)), shade(SKIN, -.10 if s > 0 else .06), HD, out_dir=(s, 0, .6))
        m.quad(((s * .013, 1.672, .0805), (s * .057, 1.673, .0670), (s * .053, 1.640, .0685), (s * .017, 1.641, .0825)), shade(SKIN, -.40), HD, out_dir=(0, 0, 1))
        m.quad(((s * .018, 1.6660, .0828), (s * .049, 1.6650, .0733), (s * .046, 1.6530, .0743), (s * .021, 1.6530, .0840)), '#ddd8cc', HD, out_dir=(0, 0, 1))
        m.quad(((s * .028, 1.6660, .0812), (s * .039, 1.6660, .0782), (s * .039, 1.6530, .0787), (s * .028, 1.6530, .0820)), '#2b2119', HD, out_dir=(0, 0, 1))
        m.box((s * .036, 1.6790, .0785), (.052, .009, .012), HAIR, HD, euler(y=s * 17, z=-s * 6))                # brows, up in the middle
        m.box((s * .034, 1.6480, .0800), (.034, .0040, .008), shade(SKIN, -.45), HD, euler(y=s * 17, z=s * 6))    # bags under the eyes
        m.quad(((s * .020, 1.612, .0830), (s * .024, 1.612, .0820), (s * .036, 1.585, .0720), (s * .031, 1.585, .0745)), shade(SKIN, -.30), HD, out_dir=(0, 0, 1))
        m.loft([((s * .076, 1.636, -.010), .006, .008, .010), ((s * .081, 1.654, -.012), .009, .014, .016), ((s * .082, 1.676, -.012), .008, .012, .016)], shade(SKIN, -.08), HD, n=6)
    if coat:
        m.box((0, 1.5885, .0845), (.026, .005, .006), '#6b4034', HD)
        for s in (-1, 1):
            m.box((s * .0185, 1.5915, .0825), (.016, .005, .006), '#6b4034', HD, euler(z=s * 26, y=s * 14))
    else:
        m.box((0, 1.5895, .0845), (.042, .005, .006), '#6b4034', HD)
    m.box((0, 1.5815, .0815), (.028, .006, .008), shade(SKIN, -.12), HD)
    m.loft([((0, 1.716, -.004), .081, .078, .100), ((0, 1.745, -.006), .080, .076, .100), ((0, 1.772, -.008), .062, .058, .078), ((0, 1.784, -.010), .030, .028, .040)], shade(HAIR, .08), HD, n=14)
    m.loft([((0, 1.612, -.010), .060, .02, .078), ((0, 1.655, -.006), .078, .02, .097), ((0, 1.722, -.004), .082, .03, .101)],
           lambda j, a: '#5d5852' if j == 0 and (a < 125 or a > 235) else HAIR, HD, n=9, arc=(92, 268))
    for a, y, l, r in ((-66, 1.722, .030, .068), (-44, 1.728, .026, .074), (-22, 1.732, .020, .077), (2, 1.733, .018, .078), (26, 1.732, .022, .077), (50, 1.727, .030, .072), (70, 1.721, .030, .066)):
        t = math.radians(a)                                                                                   # combed back, some of it falling
        d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
        c = np.array([0, y, -.002])
        m.spike((c + d * (r + .005) - e * .018, c + d * (r + .005) + e * .018, c + d * (r - .014) + (0, .022, 0)), c + d * (r + .010) + e * .006 - (0, l * .7, 0), shade(HAIR, .10), HD)
    # the head mirror, with a small lamp in it
    if mirror:
        m.loft([((0, 1.700, -.002), .082, .086, .102), ((0, 1.722, -.004), .083, .085, .102)], BAND, HD, n=14, caps=(False, False), power=2.4)
        MX, MY = -.012, 1.716
        m.loft([((MX, MY, .080), .018, .018, .018), ((MX, MY, .092), .034, .034, .034), ((MX, MY, .104), .037, .037, .037)], METAL, HD, n=14, power=2, axis='z')
        m.loft([((MX, MY, .1035), .031, .031, .031), ((MX, MY, .1050), .030, .030, .030)], '#dceeff', HD, n=14, power=2, axis='z', material='lamp')
        m.box((MX, MY, .1055), (.012, .012, .003), DARK, HD)

    # ---------------------------------------------------------------- bare arms, thin gloves
    GLOVE = shade(SKIN, -.04) if coat or plain else '#c9c6b4'
    for side, s in (('Left', 1), ('Right', -1)):
        A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
        m.loft([((s * .146, 1.448, -.010), .030, .044, .054), ((s * .190, 1.428, -.008), .041, .058, .066), ((s * .222, 1.375, -.006), .050, .064, .070), ((s * .236, 1.28, -.005), .056, .066, .070), ((s * .243, 1.225, -.004), .060, .069, .071)],
               lambda j, a: shade(SCRUBS, (.12 if j < 2 else 0) - .06 * (int(a / 40) % 2)), A, n=9)
        m.loft([((s * .240, 1.240, -.004), .0605, .0695, .0715), ((s * .243, 1.218, -.004), .0615, .0705, .0725)], shade(SCRUBS, .14), A, n=9, caps=(False, False))
        m.loft([((s * .238, 1.27, -.005), .038, .044, .046), ((s * .252, 1.17, -.004), .038, .043, .044), ((s * .262, 1.115, 0), .037, .041, .042), ((s * .270, 1.06, .008), .038, .043, .042), ((s * .288, .98, .025), .034, .039, .038), ((s * .310, .888, .045), .024, .029, .029)],
               lambda j, a: shade(SKIN, -.03 if a < 90 or a > 270 else -.14), A, n=8)
        if coat:                                                                                              # the sleeve of the coat, down to the wrist
            m.loft([((s * .138, 1.462, -.010), .034, .050, .060), ((s * .192, 1.446, -.008), .048, .068, .076), ((s * .228, 1.385, -.006), .058, .074, .080), ((s * .244, 1.27, -.005), .060, .071, .074),
                    ((s * .256, 1.17, -.004), .054, .060, .062), ((s * .265, 1.11, 0), .051, .056, .057), ((s * .274, 1.05, .010), .050, .055, .054), ((s * .292, .965, .028), .046, .052, .051), ((s * .305, .905, .042), .043, .049, .048)],
                   lambda j, a: shade(COAT, (0 if j < 3 else -.05) - .07 * (int(a / 40) % 2) - (.10 if 100 < a < 260 else 0)), A, n=9, caps=(False, False))
        m.loft([((s * .300, .930, .036), .031, .036, .036), ((s * .310, .893, .044), .027, .032, .032), ((s * .314, .855, .048), .026, .042, .038), ((s * .318, .805, .050), .024, .044, .042), ((s * .319, .775, .050), .020, .042, .040)],
               lambda j, a: shade(GLOVE, .10 if j == 0 else 0), H, n=8)
        if s < 0 and not before:
            m.loft([((s * .3165, .850, .048), .0275, .043, .040), ((s * .3180, .800, .050), .0262, .0452, .0432)], BLOOD, H, n=8, caps=(False, False))
        for i, (z, end) in enumerate(((.083, .706), (.061, .695), (.039, .700), (.018, .717))):
            x = s * .319
            tip = shade(BLOOD, .05) if s < 0 and i < 3 and not before else shade(GLOVE, -.06)
            m.loft([((x, .790, z), .0100, .0100, .0100), ((x - s * .002, .752, z), .0095, .0095, .0095)], shade(GLOVE, -.04), G, n=6, power=2.8, caps=(False, True))
            m.loft([((x - s * .002, .756, z), .0092, .0092, .0092), ((x - s * .009, end, z), .0074, .0074, .0074)], tip, G, n=6)
        m.loft([((s * .309, .850, .078), .0115, .0115, .0115), ((s * .299, .775, .110), .0080, .0080, .0080)], shade(GLOVE, -.04), H, n=6)
    if coat:
        return m
    W = arm('Left')                                                                                           # wrist watch, over the glove's edge
    m.loft([((.2925, .960, .030), .0355, .0405, .0400), ((.2965, .942, .033), .0345, .0395, .0390)], DARK, W, n=9, caps=(False, False))
    m.box((.330, .950, .036), (.010, .030, .030), METAL, W, euler(z=11))
    m.box((.3355, .951, .036), (.003, .023, .023), PAPER, W, euler(z=11))
    return m


# ---------------------------------------------------------------- movement
if __name__ == '__main__':
    m = body()
    print(f'{m.count} triangles, {len(sk.names)} bones')
    rest = skin(m, sk, {}, (0, 0, 0))
    print(f'rest: height {rest[:, 1].max():.3f}  width {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}')
    animations = human.report(human.Moves(human.legs(), .92).takes(), m, sk)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    write_glb(OUT, 'Surgeon', m, sk, animations, {
        'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}},
        'lamp': {'name': 'Lamp', 'emissiveFactor': [.86, .93, 1], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}})
    print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
