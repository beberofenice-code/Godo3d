"""Builds assets/characters/lukas/lukas.glb from the sizes on docs/sketches/characters/01_char_lukas.svg.

    python3 tools/build_lukas.py        (needs numpy)

This overwrites the .glb. Stop using it once the model is edited by hand in Blender.
"""
import math
import os

import numpy as np

from charkit import Mesh, Skeleton, euler, leg, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'lukas', 'lukas.glb')
OLIVE, CHARCOAL, LEATHER, SKIN = '#4d5947', '#2b3036', '#8c6239', '#c99e7a'
SHIRT, HAIR, BOOT, SOLE, GLOVE = '#535960', '#2a211c', '#3a322c', '#1a1816', '#34383b'
WRAP, TAPE, METAL, DARK, BRASS = '#d9d2bd', '#a9aba4', '#8b979c', '#1d2124', '#c9a94a'

bones = [('Hips', None, (0, .95, 0)), ('Spine', 'Hips', (0, 1.05, -.005)), ('Chest', 'Spine', (0, 1.17, -.01)),
         ('UpperChest', 'Chest', (0, 1.30, -.01)), ('Neck', 'UpperChest', (0, 1.48, -.012)), ('Head', 'Neck', (0, 1.56, -.005))]
for side, s in (('Left', 1), ('Right', -1)):
    bones += [(side + 'Shoulder', 'UpperChest', (s * .05, 1.44, -.005)), (side + 'UpperArm', side + 'Shoulder', (s * .2, 1.42, -.005)),
              (side + 'LowerArm', side + 'UpperArm', (s * .262, 1.115, -.004)), (side + 'Hand', side + 'LowerArm', (s * .312, .885, .046)),
              (side + 'MiddleProximal', side + 'Hand', (s * .318, .785, .05)),
              (side + 'UpperLeg', 'Hips', (s * .095, .92, 0)), (side + 'LowerLeg', side + 'UpperLeg', (s * .118, .485, 0)),
              (side + 'Foot', side + 'LowerLeg', (s * .128, .10, -.015)), (side + 'Toes', side + 'Foot', (s * .131, .035, .10))]
bones.append(('Satchel', 'Hips', (.15, .95, .09)))
sk = Skeleton(bones)
m = Mesh(seed=178)


# ---------------------------------------------------------------- weights
def blend(a, b, t):
    out = {k: v * (1 - t) for k, v in a.items()}
    for k, v in b.items():
        out[k] = out.get(k, 0) + v * t
    return out


def trunk(p):
    w = {'Hips': 1.}
    for name, y in (('Spine', 1.05), ('Chest', 1.17), ('UpperChest', 1.30)):
        w = blend(w, {name: 1.}, smooth((p[1] - y) / .10 + .5))
    return w


def jacket(p):
    """The hem follows the thighs a little."""
    return blend(trunk(p), {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .45 * smooth((.95 - p[1]) / .11) * min(1, abs(p[0]) / .08))


def arm(side):
    def f(p):
        w = blend({'UpperChest': .5, side + 'Shoulder': .5}, {side + 'UpperArm': 1.}, smooth((abs(p[0]) - .165) / .06))
        w = blend(w, {side + 'LowerArm': 1.}, smooth((1.115 - p[1]) / .07 + .5))
        return blend(w, {side + 'Hand': 1.}, smooth((.892 - p[1]) / .03 + .5))
    return f


def limb(side):
    def f(p):
        w = blend({'Hips': 1.}, {side + 'UpperLeg': 1.}, smooth((.90 - p[1]) / .12 + .5))
        w = blend(w, {side + 'LowerLeg': 1.}, smooth((.485 - p[1]) / .10 + .5))
        return blend(w, {side + 'Foot': 1.}, smooth((.13 - p[1]) / .06 + .5))
    return f


def foot(side):
    return lambda p: blend({side + 'Foot': 1.}, {side + 'Toes': 1.}, smooth((p[2] - .10) / .04 + .5))


only = lambda b: {b: 1.}
UC, HD = only('UpperChest'), only('Head')

# ---------------------------------------------------------------- legs and boots
m.loft([((0, .98, 0), .165, .10, .115), ((0, .90, 0), .178, .102, .118), ((0, .83, 0), .172, .09, .105), ((0, .79, 0), .10, .05, .06)],
       CHARCOAL, lambda p: blend({'Hips': 1.}, {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .4 * smooth((.88 - p[1]) / .09)), n=12)
for side, s in (('Left', 1), ('Right', -1)):
    L = limb(side)
    cloth = lambda j, a: shade(CHARCOAL, (.13 if (a < 50 or a > 310) and j in (3, 4) else .05 if a < 90 or a > 270 else -.08))
    m.loft([((s * .092, .93, 0), .088, .10, .118), ((s * .098, .84, 0), .092, .10, .118), ((s * .106, .69, 0), .080, .092, .098),
            ((s * .115, .545, 0), .065, .076, .072), ((s * .118, .485, .002), .066, .080, .068), ((s * .120, .425, 0), .062, .072, .078),
            ((s * .123, .33, -.004), .063, .066, .090), ((s * .127, .20, -.006), .066, .066, .076), ((s * .127, .165, -.006), .071, .070, .076)],
           cloth, L, n=9, caps=(False, True))
    m.box((s * .186, .70, -.005), (.022, .15, .11), shade(CHARCOAL, .07), L, euler(z=s * 3))            # cargo pocket
    m.box((s * .192, .757, -.005), (.024, .045, .118), shade(CHARCOAL, .13), L, euler(z=s * 3))
    F = foot(side)
    m.loft([((s * .127, .20, -.006), .058, .058, .064), ((s * .128, .12, -.008), .060, .064, .070), ((s * .129, .06, -.01), .062, .075, .075)],
           BOOT, lambda p: blend(L(p), {side + 'Foot': 1.}, .5), n=9)
    m.loft([((s * .129, .055, -.083), .048, .055, .032), ((s * .129, .06, -.04), .060, .07, .037), ((s * .130, .055, .04), .068, .06, .032),
            ((s * .132, .05, .10), .074, .038, .027), ((s * .133, .045, .145), .066, .024, .022), ((s * .133, .04, .168), .042, .012, .017)],
           lambda j, a: shade(BOOT, .12 if a < 60 or a > 300 else 0), F, n=8, axis='z')
    m.loft([((s * .129, .012, -.092), .050, .014, .012), ((s * .129, .012, -.03), .063, .014, .012), ((s * .131, .012, .05), .073, .014, .012),
            ((s * .133, .012, .12), .076, .014, .012), ((s * .133, .012, .175), .048, .014, .010)], SOLE, F, n=8, power=6, axis='z')
    for y, z in ((.165, .062), (.135, .068), (.108, .078)):                                               # laces
        m.box((s * .128, y, z), (.05, .008, .012), '#8f8575', L if y > .12 else only(side + 'Foot'))

# ---------------------------------------------------------------- trunk
m.loft([((0, .95, 0), .165, .096, .108), ((0, 1.05, 0), .160, .094, .103), ((0, 1.17, 0), .168, .098, .104), ((0, 1.32, -.004), .180, .104, .110),
        ((0, 1.41, -.01), .150, .092, .100), ((0, 1.465, -.012), .075, .062, .068)], lambda j, a: shade(SHIRT, -.1 if 60 < a < 300 else 0), trunk, n=12)
m.loft([((0, .948, 0), .176, .106, .118), ((0, .986, 0), .176, .106, .118)], '#3a2c20', trunk, n=12, caps=(False, False))
m.box((0, .967, .108), (.046, .046, .014), METAL, trunk)
JK = [((0, .838, 0), .203, .112, .128), ((0, .90, 0), .196, .110, .124), ((0, .98, 0), .190, .110, .122), ((0, 1.09, 0), .190, .112, .120),
      ((0, 1.19, 0), .196, .116, .124), ((0, 1.31, -.004), .206, .120, .130), ((0, 1.40, -.008), .198, .112, .128),
      ((0, 1.445, -.012), .155, .090, .112), ((0, 1.483, -.014), .080, .070, .082)]
m.loft(JK, lambda j, a: shade(OLIVE, (.10 if j >= 6 else .05 if j == 0 else 0) - (.10 if 70 < a < 110 or 250 < a < 290 else 0)), jacket, n=15, power=2.5, arc=(24, 336))


def surface(x, y, extra=.0, back=False):
    """A point on the jacket at x, y."""
    for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(JK, JK[1:]):
        if y <= c1[1] or c1 is JK[-1][0]:
            t = min(1, max(0, (y - c0[1]) / (c1[1] - c0[1])))
            w, d, cz = w0 + (w1 - w0) * t, (b0 + (b1 - b0) * t if back else f0 + (f1 - f0) * t), c0[2] + (c1[2] - c0[2]) * t
            k = max(0, 1 - min(1, abs(x) / w) ** 2.5) ** .4
            return np.array([x, y, cz + (-1 if back else 1) * (d * k + extra)])


for s in (-1, 1):
    for x, y, w, h, flap in ((.132, 1.265, .085, .125, .045), (.142, .925, .09, .12, .05)):              # pockets with flaps
        z = surface(x, y)[2]
        turn = euler(y=s * 26)
        m.box((s * x, y, z - .003), (w, h, .018), shade(OLIVE, .03), jacket, turn)
        m.box((s * x, y + h / 2 - flap / 2 + .004, z + .001), (w + .008, flap, .020), shade(OLIVE, .12), jacket, turn)
        m.box(np.array([s * x, y + h / 2 - flap + .012, z + .002]) + turn @ np.array([0, 0, .011]), (.01, .01, .004), '#1a1d18', jacket, turn)
    edge = [surface(s * .055, y) for y in (.845, .95, 1.07, 1.19, 1.31, 1.40)]                            # front edges
    m.ribbon(edge, .022, shade(OLIVE, .16), jacket, lambda p: (0, 0, 1), .004)
    m.quad([surface(s * .058, 1.462, .004), surface(s * .112, 1.435, .010), surface(s * .105, 1.372, .012), surface(s * .045, 1.352, .010)],
           shade(OLIVE, .15), jacket, out_dir=(0, .2, 1))                                                # lapels
m.loft([((0, 1.455, -.012), .092, .072, .090), ((0, 1.490, -.016), .080, .066, .086), ((0, 1.522, -.022), .078, .062, .084)],
       shade(OLIVE, .13), lambda p: blend(UC, only('Neck'), .35 * smooth((p[1] - 1.46) / .05)), n=12, arc=(42, 318))

# neck
m.loft([((0, 1.44, -.012), .058, .052, .060), ((0, 1.50, -.010), .049, .046, .054), ((0, 1.58, -.004), .050, .046, .056)], shade(SKIN, -.18),
       lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))

# ---------------------------------------------------------------- head
STUBBLE = '#9b7a61'
m.loft([((0, 1.543, .038), .030, .032, .030), ((0, 1.562, .020), .049, .060, .040), ((0, 1.60, 0), .067, .082, .062), ((0, 1.640, 0), .074, .080, .086),
        ((0, 1.690, 0), .077, .079, .096), ((0, 1.735, 0), .071, .068, .092), ((0, 1.762, -.005), .045, .042, .060)],
       lambda j, a: shade(STUBBLE if j < 2 and (a < 110 or a > 250) else SKIN, -.10 if 60 < a < 300 else 0), HD, n=14, power=2.4)
m.tri(((-.013, 1.612, .078), (.013, 1.612, .078), (0, 1.618, .106)), shade(SKIN, -.22), HD, out_dir=(0, -1, .3))     # nose
for s in (-1, 1):
    m.tri(((s * .013, 1.612, .078), (0, 1.618, .106), (0, 1.668, .081)), shade(SKIN, -.10 if s > 0 else .06), HD, out_dir=(s, 0, .6))
    m.quad(((s * .013, 1.668, .0805), (s * .057, 1.669, .0675), (s * .053, 1.643, .0690), (s * .017, 1.644, .0825)), shade(SKIN, -.36), HD, out_dir=(0, 0, 1))
    m.quad(((s * .018, 1.6625, .0828), (s * .049, 1.6625, .0735), (s * .046, 1.6485, .0745), (s * .021, 1.6485, .0840)), '#e9e4d8', HD, out_dir=(0, 0, 1))
    m.quad(((s * .028, 1.6625, .0812), (s * .039, 1.6625, .0782), (s * .039, 1.6490, .0787), (s * .028, 1.6490, .0820)), '#26302c', HD, out_dir=(0, 0, 1))
    m.box((s * .036, 1.6745, .0785), (.052, .010, .012), HAIR, HD, euler(y=s * 17, z=s * 11))              # brows, down in the middle
    m.box((s * .034, 1.6655, .0795), (.036, .0045, .008), shade(SKIN, -.5), HD, euler(y=s * 17))
    m.loft([((s * .079, 1.632, -.010), .006, .008, .010), ((s * .084, 1.650, -.012), .009, .014, .016), ((s * .085, 1.672, -.012), .008, .012, .016)],
           shade(SKIN, -.08), HD, n=6)
m.box((0, 1.5915, .0845), (.046, .006, .006), '#6b4034', HD)
m.box((0, 1.5835, .0815), (.030, .006, .008), shade(SKIN, -.12), HD)
# hair: a cap, the back and sides, then tufts
m.loft([((0, 1.706, -.004), .083, .080, .100), ((0, 1.735, -.006), .083, .078, .100), ((0, 1.760, -.008), .064, .060, .078), ((0, 1.771, -.010), .032, .030, .040)],
       shade(HAIR, .06), HD, n=14)
m.loft([((0, 1.605, -.010), .062, .02, .078), ((0, 1.650, -.006), .080, .02, .097), ((0, 1.712, -.004), .084, .03, .101)], HAIR, HD, n=9, arc=(92, 268))
for a, y, l, r in ((-62, 1.712, .034, .07), (-38, 1.716, .046, .075), (-14, 1.718, .040, .078), (8, 1.718, .050, .078), (30, 1.717, .036, .075), (52, 1.714, .044, .07)):
    t = math.radians(a)                                                                                   # fringe, falls on the forehead
    d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
    c = np.array([0, y, -.002])
    m.spike((c + d * (r + .006) - e * .020, c + d * (r + .006) + e * .020, c + d * (r - .012) + (0, .022, 0)), c + d * (r + .012) + e * .010 - (0, l * .8, 0), shade(HAIR, .06), HD)
for a, r, y, up in ((0, .045, 1.752, .032), (50, .055, 1.750, .026), (110, .058, 1.748, .028), (165, .062, 1.745, .026), (215, .060, 1.747, .030),
                    (265, .056, 1.748, .024), (310, .052, 1.751, .030), (90, .015, 1.764, .016), (270, .018, 1.764, .014), (140, .088, 1.700, .012), (200, .092, 1.695, .010)):
    t = math.radians(a)                                                                                   # crown, tousled
    d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
    c = np.array([0, y, -.008]) + d * r
    m.spike((c - e * .022, c + e * .022, c - d * .030 + (0, .010, 0)), c + d * .020 + e * .012 + (0, up, 0), shade(HAIR, .14), HD)

# ---------------------------------------------------------------- arms
for side, s in (('Left', 1), ('Right', -1)):
    A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
    m.loft([((s * .150, 1.452, -.010), .030, .045, .055), ((s * .192, 1.430, -.008), .040, .058, .066), ((s * .222, 1.375, -.006), .046, .060, .068),
            ((s * .236, 1.28, -.005), .048, .057, .064), ((s * .250, 1.18, -.004), .047, .056, .060), ((s * .260, 1.10, 0), .049, .056, .058)],
           lambda j, a: shade(OLIVE, .12 if j < 2 else 0), A, n=9)
    m.loft([((s * .257, 1.128, -.002), .056, .062, .063), ((s * .267, 1.055, .008), .057, .062, .061)], shade(OLIVE, .16), A, n=9)      # rolled sleeve
    m.loft([((s * .266, 1.075, .004), .037, .042, .042), ((s * .280, 1.01, .018), .038, .043, .042), ((s * .298, .94, .034), .030, .034, .034), ((s * .310, .888, .045), .024, .029, .029)],
           shade(SKIN, -.04), A, n=8)
    m.loft([((s * .309, .898, .044), .027, .033, .032), ((s * .314, .855, .048), .026, .042, .038), ((s * .318, .805, .050), .024, .044, .042), ((s * .319, .775, .050), .020, .042, .040)], GLOVE, H, n=8)
    m.loft([((s * .3165, .826, .049), .0275, .046, .043), ((s * .3175, .806, .050), .0270, .047, .044)], TAPE, H, n=8, caps=(False, False))
    for z, end in ((.083, .708), (.061, .698), (.039, .702), (.018, .718)):                                # fingers, bare past the glove
        x = s * .319
        m.loft([((x, .790, z), .0105, .0105, .0105), ((x - s * .002, .752, z), .0105, .0105, .0105)], GLOVE, G, n=6, power=2.8, caps=(False, True))
        m.loft([((x - s * .002, .756, z), .0088, .0088, .0088), ((x - s * .009, end, z), .0072, .0072, .0072)], shade(SKIN, -.03), G, n=6)
    m.loft([((s * .309, .850, .078), .012, .012, .012), ((s * .303, .812, .101), .011, .011, .011)], GLOVE, H, n=6)
    m.loft([((s * .3035, .816, .099), .0092, .0092, .0092), ((s * .299, .775, .110), .0075, .0075, .0075)], shade(SKIN, -.03), H, n=6)
A = arm('Left')
m.loft([((.290, .972, .026), .037, .041, .041), ((.299, .938, .034), .035, .039, .039), ((.306, .905, .041), .032, .037, .036), ((.310, .884, .045), .030, .036, .034)],
       lambda j, a: shade(WRAP, -.14 * (j % 2)), A, n=9)
m.loft([((.2995, .938, .034), .0375, .042, .042), ((.3035, .918, .038), .0365, .041, .041)], DARK, A, n=9, caps=(False, False))
m.box((.340, .930, .037), (.013, .040, .042), METAL, A, euler(z=9))
m.box((.3475, .931, .037), (.003, .030, .032), '#e6e4d4', A, euler(z=9))
m.box((.3485, .924, .037), (.003, .009, .020), '#7f8f74', A, euler(z=9))

# ---------------------------------------------------------------- strap, satchel, shoulder light
front = [(-.100, 1.466), (-.085, 1.41), (-.05, 1.335), (-.005, 1.255), (.045, 1.17), (.095, 1.08), (.130, 1.00), (.140, .955)]
pts = [surface(x, y) for x, y in front]
for p, (x, _) in zip(pts, front):
    if abs(x) < .06:
        p[2] = max(p[2], .112)
out = lambda p: (p[0] * 1.6, .25 if p[1] > 1.44 else 0, .1 if p[2] > 0 else -.1)
m.ribbon(pts, .036, LEATHER, trunk, out, .010)
back = [surface(x, y, back=True) for x, y in ((-.100, 1.466), (-.09, 1.40), (-.05, 1.31), (.0, 1.22), (.06, 1.12), (.12, 1.02), (.165, .955))]
m.ribbon(back, .036, shade(LEATHER, -.1), trunk, out, .010)
m.ribbon([pts[0], surface(-.102, 1.476, -.03), back[0]], .036, LEATHER, trunk, lambda p: (-.3, 1, 0), .014)
m.ribbon([back[-1], (.200, .945, -.03), (.205, .94, .03)], .030, shade(LEATHER, -.1), trunk, lambda p: (1, 0, -.2), .010)
m.box(pts[2] + np.array([0, .004, .020]), (.044, .030, .012), BRASS, trunk, euler(z=-32))
S, R = only('Satchel'), euler(y=32)
bag = np.array([.180, .838, .122])
m.box(bag, (.205, .205, .080), LEATHER, S, R)
m.box(bag + R @ np.array([0, .062, .012]), (.215, .095, .082), shade(LEATHER, .10), S, R)
m.box(bag + R @ np.array([0, .108, 0]), (.215, .012, .092), shade(LEATHER, -.12), S, R)
for x in (-.055, .055):
    m.box(bag + R @ np.array([x, .035, .054]), (.020, .080, .006), '#5e3f22', S, R)
    m.box(bag + R @ np.array([x, .003, .058]), (.028, .020, .006), BRASS, S, R)
x, z = -.150, surface(-.150, 1.35)[2] + .024
m.loft([((x, 1.258, z), .026, .026, .026), ((x, 1.284, z), .026, .026, .026)], '#5b666b', UC, n=10, power=2)
m.loft([((x, 1.284, z), .0225, .0225, .0225), ((x, 1.425, z), .0225, .0225, .0225)], METAL, UC, n=10, power=2)
for y in (1.315, 1.335, 1.355, 1.375):
    m.loft([((x, y - .003, z), .0238, .0238, .0238), ((x, y + .003, z), .0238, .0238, .0238)], '#4b565b', UC, n=10, power=2, caps=(False, False))
m.loft([((x, 1.438, z - .022), .024, .024, .024), ((x, 1.440, z + .015), .025, .025, .025), ((x, 1.442, z + .045), .038, .038, .038), ((x, 1.442, z + .058), .039, .039, .039)],
       lambda j, a: shade(METAL, -.05 - .1 * (j == 2)), UC, n=12, power=2, axis='z')
m.loft([((x, 1.442, z + .0585), .033, .033, .033), ((x, 1.442, z + .0605), .031, .031, .031)], '#fff1cf', UC, n=12, power=2, axis='z', material='lamp')
m.box((x, 1.40, z - .022), (.036, .055, .012), '#5b666b', UC)

# ---------------------------------------------------------------- movement
L1, L2 = .435, math.hypot(.385, .015)
SHIN_TILT = math.degrees(math.atan2(.015, .385))         # the ankle sits a little behind the knee
BALL, HEEL = np.array([.065, -.115]), np.array([.10, .07])    # ankle from the ball and from the heel, (y, z)


def turn2(v, deg):
    a = math.radians(deg)
    return np.array([v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a)])


def gait(speed, cycle, stance, front_reach, hip, bob, lift, strike, push, lean, lift_y=0.):
    """One leg over a cycle: phase -> ankle (y, z), foot pitch, toe pitch. While the foot is down it moves
    back at exactly the walking speed, so it does not slide."""
    travel = speed * cycle * stance

    def down(u):
        base = front_reach - travel * u                    # where a flat ankle would be
        if u < .15:
            pitch = strike * (1 - u / .15)
            return turn2(HEEL, pitch) + (0, base - HEEL[1]), pitch, 0.
        rise = push * smooth((u - .5) / .5) if u > .5 else 0.
        return turn2(BALL, rise) + (.035, base - BALL[1]), rise, -rise

    def at(p):
        p %= 1
        if p <= stance:
            return down(p / stance)
        u = (p - stance) / (1 - stance)
        (a, pa, ta), (b, pb, tb) = down(1.), down(0.)
        v = -speed * cycle * (1 - stance) * .6
        h = lambda x0, x1: (2 * u ** 3 - 3 * u * u + 1) * x0 + (u ** 3 - 2 * u * u + u) * v + (3 * u * u - 2 * u ** 3) * x1 + (u ** 3 - u * u) * v
        e = smooth(u)
        return np.array([a[0] + (b[0] - a[0]) * e + lift * math.sin(math.pi * u) ** 1.2, h(a[1], b[1])]), pa * (1 - smooth(u * 1.5)) + pb * smooth(u * 1.5 - .5), ta * (1 - smooth(u * 2))
    return at


def legs(rotations, offset, targets, hip_pitch):
    worst = 0
    for side, (ankle, pitch, toe) in targets.items():
        thigh, knee, miss = leg((.92 + offset[1], offset[2]), ankle, L1, L2)
        knee -= SHIN_TILT
        worst = max(worst, miss)
        rotations[side + 'UpperLeg'] = euler(x=thigh - hip_pitch)
        rotations[side + 'LowerLeg'] = euler(x=knee)
        rotations[side + 'Foot'] = euler(x=pitch - thigh - knee)
        rotations[side + 'Toes'] = euler(x=toe)
    return worst


def upper(r, lean, twist, swing, elbow, head_up, spread=0., curl=18.):
    """swing: how far the left arm is forward, in degrees."""
    r['Spine'] = euler(x=lean * .4, y=twist * .3)
    r['Chest'] = euler(x=lean * .35, y=twist * .4)
    r['UpperChest'] = euler(x=lean * .25, y=twist * .6)
    r['Neck'] = euler(x=-head_up * .4, y=-twist * .5)
    r['Head'] = euler(x=-head_up * .6, y=-twist * .5)
    for side, s in (('Left', 1), ('Right', -1)):
        r[side + 'UpperArm'] = euler(x=-s * swing - lean * .3, z=s * spread)
        r[side + 'LowerArm'] = euler(x=-elbow - max(0, s * swing) * .5)
        r[side + 'MiddleProximal'] = euler(z=-s * curl)


def moving(speed, cycle, stance, reach, hip, bob, lift, strike, push, lean, arms, elbow, twist, hip_pitch=0., frames=24, spread=0., head=0., phase=.0, curl=18.):
    at, out, worst = gait(speed, cycle, stance, reach, hip, bob, lift, strike, push, lean), [], 0
    for i in range(frames + 1):
        p = i / frames
        offset = np.array([.012 * math.sin(math.tau * p), hip - .92 + bob * math.cos(2 * math.tau * (p - phase)), 0.])
        r = {'Hips': euler(x=hip_pitch, z=1.5 * math.sin(math.tau * p))}
        worst = max(worst, legs(r, offset, {'Left': at(p), 'Right': at(p + .5)}, hip_pitch))
        c = math.cos(math.tau * p)
        upper(r, lean, twist * c, -arms * c, elbow, lean * .8 + hip_pitch * .8 + head, spread, curl)
        flex = max(0., -math.degrees(math.asin(r['LeftUpperLeg'][2, 1])) + 0.)
        r['Satchel'] = euler(x=-min(40, flex * .55) + 3 * math.sin(2 * math.tau * p), z=3 * math.sin(math.tau * p))
        out.append((r, offset))
    return cycle, out, worst


def still(seconds, hip, lean, elbow, hip_pitch, ankles, head, frames=36, spread=0., look=0.):
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        b = math.sin(math.tau * p)
        offset = np.array([.006 * math.sin(math.tau * p + 1), hip - .92 + .003 * b, 0.])
        r = {'Hips': euler(x=hip_pitch)}
        worst = max(worst, legs(r, offset, ankles, hip_pitch))
        upper(r, lean + 1.2 * b, 0, 0, elbow, lean * .8 + hip_pitch * .8 + head, spread)
        r['Head'] = r['Head'] @ euler(y=look * math.sin(math.tau * p) ** 3)
        r['Satchel'] = euler(x=-max(0., -math.degrees(math.asin(r['LeftUpperLeg'][2, 1]))) * .55)
        out.append((r, offset))
    return seconds, out, worst


flat = lambda z, pitch=0.: (turn2(BALL, pitch) + (.035, z - BALL[1]), pitch, -pitch)
takes = {
    'Idle': still(4., .908, 4, 14, 0, {'Left': flat(.035), 'Right': flat(-.045)}, 0, look=9),
    'Walk': moving(2.4, .62, .55, .33, .862, .012, .06, -14, 38, 6, 24, 24, 9, phase=.13),
    'Run': moving(4.2, .56, .36, .34, .845, -.022, .20, -4, 46, 14, 40, 82, 14, phase=.10),
    'CrouchIdle': still(4., .365, 34, 48, 16, {'Left': flat(.17), 'Right': flat(-.13, 42)}, 4, spread=6),
    'CrouchWalk': moving(1.2, .60, .56, .31, .455, .008, .05, -4, 26, 50, 10, 58, 5, hip_pitch=18, spread=6, head=4),
}
animations = {}
print(f'{m.count} triangles, {len(sk.names)} bones')
rest = skin(m, sk, {}, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  width {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}')
for title, (seconds, frames, worst) in takes.items():
    animations[title] = (seconds, frames)
    v = [skin(m, sk, r, o) for r, o in frames[::3]]
    print(f'{title:11} top {max(q[:, 1].max() for q in v):.2f}  lowest {min(q[:, 1].min() for q in v):+.3f}  leg stretch {worst * 1000:.0f} mm')

os.makedirs(os.path.dirname(OUT), exist_ok=True)
write_glb(OUT, 'Lukas', m, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}},
    'lamp': {'name': 'Lamp', 'emissiveFactor': [1, .88, .62], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}})
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
