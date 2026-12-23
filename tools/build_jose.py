"""Builds assets/characters/jose/jose.glb from the sizes on docs/sketches/characters/03_char_jose.svg.

    python3 tools/build_jose.py        (needs numpy)

This overwrites the .glb. Stop using it once the model is edited by hand in Blender.
"""
import math
import os

import numpy as np

from charkit import Legs, Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'jose', 'jose.glb')
GOWN, APRON, STEEL, LATEX, LAMP = '#415e56', '#241114', '#7a848c', '#c7c2b0', '#dceeff'
VEIN, FLESH, RUST, LEG, BLOOD, STRAP, DARK = '#3b171c', '#8d8f84', '#8a5230', '#3d3537', '#4a1a1c', '#4b2b2c', '#14100f'

bones = [('Hips', None, (0, 1.10, -.02)), ('Spine', 'Hips', (0, 1.20, -.02)), ('Chest', 'Spine', (0, 1.33, -.035)),
         ('UpperChest', 'Chest', (0, 1.48, -.055)), ('Neck', 'UpperChest', (.005, 1.64, 0)), ('NeckTilt', 'Neck', (.022, 1.73, .035)),
         ('Head', 'NeckTilt', (.03, 1.82, .075)),
         ('LeftShoulder', 'UpperChest', (.05, 1.64, -.01)), ('LeftUpperArm', 'LeftShoulder', (.205, 1.67, -.03)),
         ('LeftLowerArm', 'LeftUpperArm', (.285, 1.29, -.02)), ('LeftHand', 'LeftLowerArm', (.345, .98, .03)),
         ('RightShoulder', 'UpperChest', (-.05, 1.60, -.01)), ('RightUpperArm', 'RightShoulder', (-.20, 1.57, -.035)),
         ('RightLowerArm', 'RightUpperArm', (-.315, 1.19, .01)), ('RightHand', 'RightLowerArm', (-.345, .95, .085))]
for side, s in (('Left', 1), ('Right', -1)):
    bones += [(side + 'UpperLeg', 'Hips', (s * .09, 1.06, -.01)), (side + 'LowerLeg', side + 'UpperLeg', (s * .10, .56, -.01)),
              (side + 'Foot', side + 'LowerLeg', (s * .095, .11, -.03)), (side + 'Toes', side + 'Foot', (s * .10, .035, .09))]
sk = Skeleton(bones)
m = Mesh(seed=205, jitter=.05)
only = lambda b: {b: 1.}
UC, HD, LH, RH = only('UpperChest'), only('Head'), only('LeftHand'), only('RightHand')


# ---------------------------------------------------------------- weights
def trunk(p):
    w = {'Hips': 1.}
    for name, y in (('Spine', 1.20), ('Chest', 1.33), ('UpperChest', 1.48)):
        w = blend(w, {name: 1.}, smooth((p[1] - y) / .12 + .5))
    return w


def cloth(p):
    """The skirt hangs from the hips and is pushed about by both thighs."""
    left = smooth(p[0] / .24 + .5)
    return blend(trunk(p), {'LeftUpperLeg': left, 'RightUpperLeg': 1 - left}, .85 * smooth((1.08 - p[1]) / .40))


def arm(side):
    _, shoulder, elbow, wrist = (sk.pivot[sk.index[side + n]] for n in ('Shoulder', 'UpperArm', 'LowerArm', 'Hand'))

    def f(p):
        w = blend({'UpperChest': .4, side + 'Shoulder': .6}, {side + 'UpperArm': 1.}, smooth((abs(p[0]) - .15) / .07))
        w = blend(w, {side + 'LowerArm': 1.}, smooth((elbow[1] - p[1]) / .08 + .5))
        return blend(w, {side + 'Hand': 1.}, smooth((wrist[1] - p[1]) / .04 + .5))
    return f


def limb(side):
    def f(p):
        w = blend({'Hips': 1.}, {side + 'UpperLeg': 1.}, smooth((1.04 - p[1]) / .12 + .5))
        w = blend(w, {side + 'LowerLeg': 1.}, smooth((.56 - p[1]) / .10 + .5))
        return blend(w, {side + 'Foot': 1.}, smooth((.13 - p[1]) / .06 + .5))
    return f


def foot(side):
    return lambda p: blend(only(side + 'Foot'), only(side + 'Toes'), smooth((p[2] - .09) / .05 + .5))


def neck(p):
    w = blend(UC, only('Neck'), smooth((p[1] - 1.61) / .06))
    w = blend(w, only('NeckTilt'), smooth((p[1] - 1.73) / .05 + .5))
    return blend(w, HD, smooth((p[1] - 1.83) / .05 + .5))


def vein(points, radius, weights):
    m.tube(points, radius, VEIN, weights, material='vein')


# ---------------------------------------------------------------- legs, bare feet, braces
for side, s in (('Left', 1), ('Right', -1)):
    L, F = limb(side), foot(side)
    m.loft([((s * .085, 1.09, -.01), .085, .085, .09), ((s * .09, .90, -.01), .072, .075, .080), ((s * .098, .64, -.008), .050, .058, .056), ((s * .10, .56, -.006), .050, .058, .050),
            ((s * .098, .47, -.012), .042, .046, .056), ((s * .096, .36, -.018), .040, .042, .056), ((s * .095, .20, -.026), .028, .032, .036), ((s * .095, .11, -.030), .032, .038, .040)],
           lambda j, a: shade(LEG, .12 if a < 60 or a > 300 else -.12), L, n=8, caps=(False, True))
    m.loft([((s * .095, .040, -.083), .034, .035, .038), ((s * .095, .062, -.03), .042, .058, .060), ((s * .098, .044, .05), .054, .034, .042), ((s * .100, .030, .11), .062, .020, .028),
            ((s * .101, .024, .135), .058, .014, .022)], lambda j, a: shade(LEG, .14 if a < 60 or a > 300 else 0), F, n=8, axis='z')
    for i in range(5):                                                                                    # long toes, broken nails
        x, z = s * (.052 + i * .0245), .178 - abs(i - 1.2) * .012
        m.loft([((x, .020, .125), .0115, .013, .018), ((x + s * .001, .015, z), .0095, .010, .013)], shade(LEG, .05), F, n=5, axis='z')
        m.box((x + s * .001, .019, z + .004), (.012, .005, .022), shade(FLESH, -.35), F, euler(x=14))
    m.tube([(s * .143, .50, -.012), (s * .138, .33, -.022), (s * .132, .15, -.030)], .0075, STEEL, L, n=4, sub=1, material='metal')
    for y, r in ((.345, .046), (.158, .038)):
        m.loft([((s * .096, y - .014, -.020), r, r, r + .012), ((s * .096, y + .014, -.020), r, r, r + .012)], shade(STEEL, -.35), L, n=8, caps=(False, False), material='metal')
        m.box((s * (.096 + r), y, -.022), (.014, .018, .018), RUST, L)
    vein([(s * .125, .66, .038), (s * .142, .52, .035), (s * .118, .40, .034), (s * .126, .26, .010), (s * .105, .12, .012)], .0085, L)
    vein([(s * .060, .62, .040), (s * .062, .46, .032), (s * .072, .30, .020), (s * .080, .13, .016)], .007, L)

# ---------------------------------------------------------------- gown
GR = [((0, .485, -.02), .222, .150, .165), ((0, .72, -.015), .208, .155, .150), ((0, 1.0, -.012), .178, .138, .120), ((0, 1.17, -.012), .152, .116, .102), ((0, 1.30, -.022), .160, .128, .108),
      ((0, 1.44, -.032), .174, .146, .118), ((0, 1.55, -.032), .176, .128, .118), ((.004, 1.625, -.020), .128, .085, .092), ((.004, 1.672, -.006), .074, .060, .058)]
m.loft(GR, lambda j, a: shade(GOWN, (.12 if j >= 6 else 0) - (.22 if 60 < a < 300 else 0) - .12 * (int(a / 24) % 2)), cloth, n=15, caps=(False, False), power=2.2)


def on_gown(angle, y, out=0.):
    """A point on the gown, degrees from the front toward his left."""
    for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(GR, GR[1:]):
        if y <= c1[1] or c1 is GR[-1][0]:
            t = max(-.35, (y - c0[1]) / (c1[1] - c0[1]))
            mix = lambda p, q: p + (q - p) * t
            s, k = math.sin(math.radians(angle)), math.cos(math.radians(angle))
            u, v = math.copysign(abs(s) ** (2 / 2.2), s), math.copysign(abs(k) ** (2 / 2.2), k)
            return np.array([mix(c0[0], c1[0]) + u * (mix(w0, w1) + out), y, mix(c0[2], c1[2]) + v * (mix(f0, f1) if k > 0 else mix(b0, b1)) + math.copysign(out, v)])


def ragged(a0, a1, y, count, shortest, longest, color, out=0., material='body'):
    """Torn strips along a hem."""
    step = (a1 - a0) / count
    for i in range(count):
        a, drop = a0 + step * i, m.random.uniform(shortest, longest)
        top = [on_gown(a - step * .06, y, out), on_gown(a + step * 1.06, y, out)]
        low = [on_gown(a + step * m.random.uniform(.15, .45), y - drop, out), on_gown(a + step * m.random.uniform(.55, .85), y - drop * m.random.uniform(.6, 1), out)]
        away = on_gown(a + step / 2, y, .5) - on_gown(a + step / 2, y)
        m.quad((top[0], top[1], low[1], low[0]), shade(color, m.random.uniform(-.25, .05)), cloth, out_dir=away, material=material)


ragged(0, 360, .487, 22, .03, .14, GOWN)
for a, y, w, h in ((38, .58, 13, .15), (-52, .60, 12, .13), (118, .66, 16, .16), (205, .85, 14, .22), (-100, 1.42, 12, .16)):   # old blood, set into the cloth
    m.quad([on_gown(a - w / 2, y - h / 2, .004), on_gown(a + w / 2, y - h * .35, .004), on_gown(a + w * .3, y + h / 2, .004), on_gown(a - w * .4, y + h * .4, .004)], BLOOD, cloth,
           out_dir=on_gown(a, y, .5) - on_gown(a, y))
for s in (-1, 1):                                                                                         # collar
    m.quad(((s * .070, 1.685, .035), (s * .105, 1.655, .055), (s * .060, 1.585, .105), (s * .018, 1.605, .100)), shade(GOWN, .16), UC, out_dir=(0, .3, 1))


# ---------------------------------------------------------------- butcher's apron, wet
def sheet(rows, color, out=.012):
    """rows: (height, half angle). Follows the gown."""
    n = 6
    grid = [[on_gown(-h + 2 * h * i / n, y, out) for i in range(n + 1)] for y, h in rows]
    for a, b in zip(grid, grid[1:]):
        for i in range(n):
            m.quad((a[i], a[i + 1], b[i + 1], b[i]), shade(color, .05 if i == 2 else -.1 if i > 3 else 0), cloth, out_dir=a[i] + b[i + 1] - (0, a[i][1] + b[i][1], 0) + (0, 0, .1), material='wet')


sheet([(1.50, 40), (1.40, 40), (1.28, 46), (1.14, 62), (1.0, 60), (.80, 55), (.60, 54)], APRON)
ragged(-54, 54, .602, 8, .03, .10, APRON, .012, 'wet')
for path in (((4, 1.38), (12, 1.30), (5, 1.20), (9, 1.08), (2, .98), (6, .84)), ((-20, 1.05), (-12, .95), (-22, .86), (-16, .72))):   # runs of blood
    pts = [on_gown(a, y, .015) for a, y in path]
    m.ribbon(pts, .036, '#5a2023', cloth, lambda p: (p[0], 0, .2), .002)
for s, x, y in ((-1, -.045, 1.60), (1, .070, 1.63)):
    m.ribbon([on_gown(s * 34, 1.495, .014), on_gown(s * 26, 1.57, .012), (x + .01, y + .045, .062)], .022, STRAP, trunk, lambda p: (0, .3, 1), .006)
m.loft([((0, 1.125, -.012), .172, .134, .116), ((0, 1.150, -.012), .168, .130, .112)], STRAP, trunk, n=14, caps=(False, False))
m.ribbon([(-.02, 1.13, -.128), (-.055, 1.06, -.150), (-.040, .95, -.150)], .02, STRAP, cloth, lambda p: (0, 0, -1), .004)

# ---------------------------------------------------------------- neck and head. The 15 degree tilt is on the bone.
m.loft([((.003, 1.60, -.006), .062, .050, .062), ((.012, 1.68, .014), .050, .044, .050), ((.022, 1.75, .040), .045, .042, .048), ((.030, 1.86, .080), .048, .044, .052)],
       lambda j, a: shade(FLESH, -.3 if a < 50 or a > 310 or 130 < a < 230 else -.5), neck, n=9, caps=(False, False))
vein([(-.10, 1.60, .02), (-.062, 1.67, .035), (-.046, 1.74, .06), (-.036, 1.80, .085), (-.052, 1.87, .09)], .0115, neck)
vein([(.09, 1.63, .01), (.072, 1.70, .03), (.074, 1.77, .05), (.075, 1.86, .07)], .009, neck)
vein([(.02, 1.61, -.07), (.035, 1.70, -.04), (.018, 1.78, -.005), (.03, 1.88, .005)], .010, neck)
HX, HZ = .03, .088
m.loft([((HX, 1.812, HZ + .035), .034, .045, .034), ((HX, 1.840, HZ + .010), .058, .080, .062), ((HX, 1.895, HZ), .072, .086, .084), ((HX, 1.945, HZ), .077, .083, .090),
        ((HX, 1.990, HZ - .002), .074, .084, .086), ((HX, 2.028, HZ - .004), .054, .060, .062), ((HX, 2.048, HZ - .006), .026, .032, .032)],
       lambda j, a: shade(FLESH, .10 if j > 4 else -.12 if 60 < a < 300 else 0), HD, n=12, power=2.4)
for s in (-1, 1):
    x = lambda v: HX + s * v
    m.quad(((x(.012), 1.950, .1735), (x(.064), 1.955, .1500), (x(.062), 1.912, .1540), (x(.016), 1.906, .1765)), '#1c1718', HD, out_dir=(s * .3, 0, 1))
    m.box((x(.038), 1.962, .1655), (.060, .012, .020), shade(FLESH, -.35), HD, euler(y=s * 24, z=s * 6))   # brow
    m.box((x(.037), 1.930, .1665), (.0085, .0085, .004), '#c9d6da', HD, euler(y=s * 22), material='lamp')  # pinpoint eye
    m.loft([((x(.078), 1.888, .080), .006, .010, .012), ((x(.086), 1.915, .076), .009, .016, .020), ((x(.084), 1.942, .076), .007, .012, .018)], shade(FLESH, -.25), HD, n=6)
    m.ribbon([(x(.068), 1.893, .125), (x(.080), 1.930, .080)], .007, LATEX, HD, lambda p, s=s: (s, 0, .3), .004)
    m.ribbon([(x(.060), 1.845, .125), (x(.076), 1.880, .070)], .007, LATEX, HD, lambda p, s=s: (s, 0, .3), .004)
m.loft([((HX, 1.803, HZ + .042), .036, .052, .03), ((HX, 1.836, HZ + .018), .060, .088, .03), ((HX, 1.866, HZ + .010), .070, .096, .03), ((HX, 1.892, HZ + .006), .074, .096, .03), ((HX, 1.916, HZ + .004), .064, .092, .03)],
       lambda j, a: shade(LATEX, -.12 * (j % 2) - (.12 if 40 < a < 180 else 0)), HD, n=9, arc=(-84, 84))                                # mask
for color, lift, pts in (('#7d4a42', .004, ((-24, 1.886), (4, 1.892), (15, 1.868), (-21, 1.846))), ('#7d4a42', .004, ((-21, 1.846), (13, 1.858), (9, 1.832), (-14, 1.822))),
                         ('#7d4a42', .004, ((-14, 1.822), (9, 1.832), (15, 1.812), (-6, 1.806))), (BLOOD, .007, ((-13, 1.874), (1, 1.877), (3, 1.846), (-9, 1.838)))):   # blood that came through the mask
    r, d = (lambda y: (.060 + (y - 1.836) * .30, .088 + (y - 1.836) * .20, HZ + .016)), lambda a: (math.sin(math.radians(a)), math.cos(math.radians(a)))
    m.quad([(HX + d(a)[0] * (r(y)[0] + lift), y, r(y)[2] + d(a)[1] * (r(y)[1] + lift)) for a, y in pts], color, HD, out_dir=(0, 0, 1))
m.loft([((HX, 1.968, HZ), .080, .089, .093), ((HX, 1.990, HZ - .002), .078, .088, .090)], '#4a3a2c', HD, n=12, caps=(False, False), power=2.4)
LX, LY = HX, 1.988
m.loft([((LX, LY, .172), .022, .022, .022), ((LX, LY, .190), .038, .038, .038), ((LX, LY, .205), .040, .040, .040)], shade(STEEL, -.1), HD, n=12, power=2, axis='z', material='metal')
m.loft([((LX, LY, .2045), .034, .034, .034), ((LX, LY, .2070), .033, .033, .033)], LAMP, HD, n=12, power=2, axis='z', material='lamp')
m.box((LX, LY, .2075), (.013, .013, .003), DARK, HD)
for x0, y0, x1, y1 in ((-.026, -.016, -.004, -.004), (-.004, -.004, .010, -.024), (.003, .004, .004, .020), (.004, .020, .024, .026), (.004, .020, -.012, .029)):   # cracks
    dx, dy = x1 - x0, y1 - y0
    m.box((LX + (x0 + x1) / 2, LY + (y0 + y1) / 2, .2075), (math.hypot(dx, dy), .0022, .002), '#33424a', HD, euler(z=math.degrees(math.atan2(dy, dx))))
vein([(-.040, 1.86, .10), (-.052, 1.91, .085), (-.046, 1.96, .10), (-.040, 2.005, .09), (-.008, 2.040, .085), (.03, 2.050, .07)], .0085, HD)
vein([(.080, 1.84, .10), (.106, 1.885, .10), (.104, 1.925, .115)], .006, HD)
vein([(.04, 1.88, -.006), (.02, 1.94, -.010), (.05, 2.00, .005), (.03, 2.035, .035)], .008, HD)

# ---------------------------------------------------------------- left arm: torn glove
A = arm('Left')
m.loft([((.150, 1.672, -.018), .046, .050, .055), ((.205, 1.665, -.026), .048, .062, .066), ((.240, 1.600, -.028), .044, .060, .062), ((.262, 1.50, -.026), .042, .054, .056), ((.276, 1.41, -.022), .046, .056, .056)],
       lambda j, a: shade(GOWN, .14 if j < 2 else -.15 if 90 < a < 270 else 0), A, n=9, caps=(True, False))
for i in range(7):
    a = math.tau * i / 7
    q = lambda b, y, k=1.: np.array([.276 + .044 * math.sin(b) * k, y, -.022 + .052 * math.cos(b) * k])
    m.tri((q(a - .1, 1.412), q(a + 1.0, 1.412), q(a + .45, 1.412 - m.random.uniform(.03, .085), 1.05)), shade(GOWN, -.12), A, out_dir=(math.sin(a + .45), 0, math.cos(a + .45)))
m.loft([((.262, 1.46, -.026), .030, .034, .034), ((.285, 1.29, -.020), .027, .030, .030), ((.300, 1.21, -.008), .028, .030, .030), ((.330, 1.06, .018), .020, .023, .023), ((.345, .98, .030), .019, .024, .024)],
       lambda j, a: shade(FLESH, -.12 if a < 180 else -.35), A, n=7)
m.loft([((.336, 1.045, .020), .030, .034, .033), ((.345, .985, .030), .025, .031, .030), ((.352, .930, .036), .026, .043, .040), ((.356, .880, .040), .023, .046, .043)],
       lambda j, a: shade(LATEX, -.15 if a > 180 else 0), A, n=8)
for i in range(6):                                                                                        # torn cuff
    a = math.tau * i / 6
    m.tri(((.336 + .030 * math.sin(a), 1.043, .020 + .034 * math.cos(a)), (.336 + .030 * math.sin(a + 1), 1.043, .020 + .034 * math.cos(a + 1)),
           (.334 + .034 * math.sin(a + .5), 1.043 + m.random.uniform(.012, .034), .020 + .038 * math.cos(a + .5))), shade(LATEX, .1), A, out_dir=(math.sin(a + .5), 0, math.cos(a + .5)))
m.quad(((.3795, .965, .022), (.3795, .965, .044), (.3810, .905, .052), (.3805, .915, .030)), shade(FLESH, -.45), LH, out_dir=(1, 0, 0))
for i, (z, end, drop) in enumerate(((.078, .735, .010), (.053, .722, .022), (.028, .732, .026), (.004, .765, .018))):                    # long curled fingers
    skin_ = shade(FLESH, -.3) if i in (0, 2) else shade(LATEX, -.08)
    m.tube([(.357, .888, z), (.363, .830, z + .004), (.354, .785, z + .002)], .0125, shade(LATEX, -.05 * i), LH, n=6, sub=1)
    m.tube([(.356, .800, z + .002), (.350, .770, z), (.350 - drop * 1.2, end, z - .006)], .0105, skin_, LH, n=6, sub=1)
m.tube([(.348, .925, .072), (.338, .880, .098), (.330, .835, .100)], .0125, shade(LATEX, .05), LH, n=6, sub=1)
vein([(.10, 1.665, .03), (.165, 1.69, .02), (.225, 1.655, .030), (.262, 1.56, .034), (.280, 1.42, .038), (.296, 1.30, .012), (.315, 1.17, .024), (.336, 1.05, .040)], .0095, A)
vein([(.275, 1.40, -.070), (.300, 1.28, -.050), (.312, 1.17, -.030), (.338, 1.04, -.008)], .007, A)

# ---------------------------------------------------------------- right arm: grown shut around the saw
A = arm('Right')
m.loft([((-.140, 1.615, -.015), .050, .052, .056), ((-.200, 1.585, -.030), .052, .066, .066), ((-.248, 1.510, -.030), .048, .062, .062), ((-.272, 1.430, -.026), .046, .056, .056), ((-.290, 1.360, -.020), .048, .056, .056)],
       lambda j, a: shade(GOWN, .16 if j < 2 else -.15 if 90 < a < 270 else 0), A, n=9, caps=(True, False))
for i in range(7):
    a = math.tau * i / 7
    q = lambda b, y, k=1.: np.array([-.290 + .046 * math.sin(b) * k, y, -.020 + .052 * math.cos(b) * k])
    m.tri((q(a - .1, 1.362), q(a + 1.0, 1.362), q(a + .45, 1.362 - m.random.uniform(.03, .085), 1.05)), shade(GOWN, -.12), A, out_dir=(math.sin(a + .45), 0, math.cos(a + .45)))
m.loft([((-.268, 1.42, -.026), .034, .038, .038), ((-.315, 1.19, .010), .030, .034, .034), ((-.325, 1.11, .032), .034, .036, .036), ((-.345, .96, .080), .030, .034, .034)],
       lambda j, a: shade(FLESH, -.35 if a < 180 else -.12), A, n=7)
m.loft([((-.340, 1.035, .058), .036, .042, .042), ((-.346, .985, .078), .050, .056, .054), ((-.348, .925, .092), .052, .060, .056), ((-.350, .872, .100), .036, .046, .042)], shade(VEIN, .06), A, n=8, material='vein')
D = np.array([-.56, 0, -.83]) / math.hypot(.56, .83)          # the teeth point back and out, so they lead when the arm comes over his head
N, DOWN = np.array([D[2], 0, -D[0]]), euler(x=-10) @ np.array([0, -1., 0])
ROOT = np.array([-.350, .93, .098])
blade = lambda u, v, w: ROOT + D * u + DOWN * v + N * w
m.plate([(.050, -.03), (.056, .49), (.020, .525), (-.030, .47), (-.042, -.03)], .007, blade, STEEL, RH, 'metal')
for i in range(17):                                                                                       # teeth
    v = .02 + i * .0277
    m.plate([(.050, v), (.074, v + .018), (.052, v + .0277)], .006, blade, shade(STEEL, .15), RH, 'metal')
for u0, u1, v0, v1, c in ((.005, .053, .08, .24, RUST), (-.036, .030, .37, .46, shade(RUST, -.2)), (.012, .054, .35, .47, BLOOD), (-.040, .000, .16, .30, shade(RUST, -.3))):
    m.plate([(u0, v0 + .02), (u1, v0), (u1, v1 - .03), (u0 + .012, v1)], .0085, blade, c, RH)
for v in (.035, .16):
    m.plate([(-.030, v), (-.022, v + .008), (-.014, v), (-.022, v - .008)], .012, blade, shade(STEEL, -.5), RH, 'metal')
for u, w, size, wide in ((-.075, .012, .40, .013), (-.095, -.014, .33, .012)):                            # two long scalpels
    place = lambda a, v, t, u=u, w=w: ROOT + D * (u + a) + DOWN * v + N * (w + t)
    m.plate([(-wide * .6, -.04), (wide * .6, -.04), (wide * .9, size * .55), (wide * 1.2, size * .75), (-wide * .2, size), (-wide, size * .6)], .005, place, shade(STEEL, .22), RH, 'metal')
    m.plate([(-wide * .9, .02), (wide * .9, .03), (wide * .9, .09), (-wide * .9, .07)], .0065, place, RUST, RH)
vein([(-.10, 1.625, .040), (-.18, 1.605, .035), (-.262, 1.53, .034), (-.262, 1.43, .040), (-.318, 1.33, .022), (-.330, 1.23, .046)], .0135, A)
vein([(-.13, 1.60, -.07), (-.23, 1.53, -.09), (-.312, 1.44, -.060), (-.326, 1.31, -.030), (-.300, 1.21, -.020), (-.352, 1.10, .010), (-.345, .99, .030)], .012, A)
vein([(-.330, 1.24, .042), (-.366, 1.16, .045), (-.338, 1.07, .078), (-.392, .99, .090), (-.385, .89, .110), (-.402, .79, .085)], .0115, A)
vein([(-.300, 1.18, .040), (-.312, 1.08, .075), (-.300, .99, .120), (-.312, .88, .150), (-.330, .75, .150)], .010, A)
vein([(-.340, 1.02, .02), (-.392, .92, .045), (-.378, .82, .060), (-.392, .70, .050)], .0095, A)
vein([(-.03, 1.62, .085), (-.066, 1.55, .120), (-.052, 1.48, .135), (-.088, 1.40, .128)], .0085, trunk)
vein([(.055, 1.63, .075), (.088, 1.57, .105), (.072, 1.50, .130)], .0075, trunk)

# ---------------------------------------------------------------- movement
legs = Legs((1.06, -.01), .50, math.hypot(.45, .02), (.075, -.12), (.11, .045), math.degrees(math.atan2(.02, .45)))


def wave(p, *parts):
    """Sum of (size, whole turns per loop, phase), so it always loops."""
    return sum(a * math.sin(math.tau * (n * p + f)) for a, n, f in parts)


SHAKE = ((1.1, 7, .1), (.8, 11, .4), (.5, 17, .7))
TWITCH = ((5, 5, 0), (4, 13, .3))


def upper(r, lean, twist, saw, chain, elbow_saw, look, p, lift=0.):
    """saw, chain: degrees each arm is forward. look: degrees his head is up."""
    r['Spine'] = euler(x=lean * .35, y=twist * .3, z=-1.5)
    r['Chest'] = euler(x=lean * .35, y=twist * .4, z=-1.5)
    r['UpperChest'] = euler(x=lean * .30, y=twist * .6, z=-1)
    r['Neck'] = euler(x=-look * .4, y=-twist * .6)
    r['Head'] = euler(x=-look * .6 + wave(p, *SHAKE), y=-twist * .7 + wave(p + .37, *SHAKE), z=wave(p + .6, *SHAKE) * .6)
    r['RightShoulder'] = euler(z=-lift)
    r['RightUpperArm'] = euler(x=-saw - lean * .6, z=-4)
    r['RightLowerArm'] = euler(x=-elbow_saw)
    r['LeftUpperArm'] = euler(x=-chain - lean * .5, z=5)
    r['LeftLowerArm'] = euler(x=-10)
    r['LeftHand'] = euler(x=wave(p, *TWITCH) * .5, z=wave(p + .2, *TWITCH))


def sway(roll):
    """Moves the hips sideways as they roll, so the feet stay where they are."""
    return -1.07 * math.sin(math.radians(roll))


def moving(speed, cycle, stance, reach, hip, bob, lift, strike, push, lean, saw, swing, twist, frames=24, look=0.):
    at, out, worst = legs.gait(speed, cycle, stance, reach, lift, strike, push), [], 0
    for i in range(frames + 1):
        p = i / frames
        c = math.cos(math.tau * p)
        # He lurches over whichever leg is down, and drops harder onto the right, which carries the saw.
        roll = 1.5 - 2.5 * math.sin(math.tau * p)
        offset = np.array([sway(roll), hip - 1.06 + bob * math.cos(2 * math.tau * (p - .12)) + .010 * c, 0.])
        r = {'Hips': euler(z=roll)}
        worst = max(worst, legs.solve(r, offset, {'Left': at(p), 'Right': at(p + .5)}, 0))
        upper(r, lean, twist * c, saw + swing * c, -14 - swing * .3 * c, 12 + saw * .3, lean * .95 + look, p)
        out.append((r, offset))
    return cycle, out, worst


STAND = {'Left': legs.flat(.05), 'Right': legs.flat(-.09)}


def still(seconds, frames=60):
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        roll = 1.2 * math.sin(math.tau * p)
        offset = np.array([sway(roll), -.030 + .004 * math.sin(2 * math.tau * p), 0.])
        r = {'Hips': euler(z=roll)}
        worst = max(worst, legs.solve(r, offset, STAND, 0))
        upper(r, 7 + 1.5 * math.sin(2 * math.tau * p), 3 * math.sin(math.tau * p), 0, -6, 8, 6, p)
        out.append((r, offset))
    return seconds, out, worst


def strike(seconds=1.2, frames=48):
    """The arm goes up over his shoulder, then the saw comes down across. It cuts from 0.45 to 0.75 s."""
    keys = [(0, 7, 0, 0, 8, 0, 0, 0.), (.40, -8, -30, 172, 62, 14, 4, -.04), (.47, -6, -28, 166, 50, 14, 4, 0.), (.62, 30, 22, 72, 6, 0, 14, .14), (.75, 36, 30, 8, 4, 0, 18, .16), (1.2, 7, 0, 0, 8, 0, 0, 0.)]
    out, worst = [], 0
    for i in range(frames + 1):
        t = seconds * i / frames
        a, b = next((a, b) for a, b in zip(keys, keys[1:]) if t <= b[0] + 1e-9)
        u = smooth((t - a[0]) / (b[0] - a[0]))
        lean, twist, saw, elbow, lift, drop, step = (x + (y - x) * u for x, y in zip(a[1:], b[1:]))
        offset = np.array([0., -.030 - drop / 200, step])
        r = {'Hips': euler()}
        worst = max(worst, legs.solve(r, offset, {'Left': legs.flat(.05 + step * 1.4), 'Right': legs.flat(-.09, 90 * max(0, step))}, 0))
        upper(r, lean, twist, saw, -10, elbow, lean * .8, t / seconds, lift)
        out.append((r, offset))
    return seconds, out, worst


takes = {
    'Idle': still(5.),
    'Walk': moving(2.7, .72, .50, .40, .982, .012, .07, -10, 34, 9, 0, 9, 7),
    'Hunt': moving(4.4, .55, .39, .38, .975, -.024, .16, -6, 42, 20, 26, 16, 13, look=2),
    'DuckWalk': moving(2.7, .72, .50, .40, .965, .012, .07, -10, 34, 36, 0, 7, 5, look=-6),
    'Swing': strike(),
}
animations = {}
print(f'{m.count} triangles, {len(sk.names)} bones')
TILT = {'NeckTilt': euler(z=-15)}
rest = skin(m, sk, TILT, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  x {rest[:, 0].min():.3f} to {rest[:, 0].max():.3f}  lowest {rest[:, 1].min():.3f}')
for title, (seconds, frames, worst) in takes.items():
    animations[title] = (seconds, frames)
    v = [skin(m, sk, {**r, **TILT}, o) for r, o in frames[::6]]
    print(f'{title:9} top {max(q[:, 1].max() for q in v):.2f}  lowest {min(q[:, 1].min() for q in v):+.3f}  front {max(q[:, 2].max() for q in v):.2f}  leg stretch {worst * 1000:.0f} mm')

os.makedirs(os.path.dirname(OUT), exist_ok=True)
plain = lambda name, rough: {'name': name, 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': rough}}
write_glb(OUT, 'Jose', m, sk, animations, {
    'body': plain('Body', .85), 'wet': plain('Wet', .25), 'metal': plain('Metal', .55), 'vein': plain('Vein', .5),
    'lamp': {'name': 'Lamp', 'emissiveFactor': [.86, .93, 1], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}}, free=('NeckTilt',))
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
