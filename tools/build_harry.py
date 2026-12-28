"""Builds assets/characters/harry/harry.glb: Harry, the ambulance driver of Craben, as on docs/sketches/craben/08_fighting.svg.
An orange jacket with a reflecting band, a short beard, and a flashlight in his left hand. The right one is for what he hits with.

    python3 tools/build_harry.py        (needs numpy)

This overwrites the .glb.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb
from human import arm, foot, limb, trunk

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'harry', 'harry.glb')
ORANGE, HEM, BAND, NAVY = '#b5622f', '#5f2f14', '#e9e2cf', '#3b4656'
SHIRT, HAIR, BOOT, SOLE, SKIN, BEARD = '#dcd6c6', '#4a3a30', '#2a211c', '#171513', '#b98764', '#4f3c30'
METAL, BLACK, PATCH, EYE = '#8b979c', '#1d2124', '#22384d', '#2f4658'

sk = Skeleton(human.bones())
m = Mesh(seed=1014)


def jacket(p):
    """The hem follows the thighs a little."""
    return blend(trunk(p), {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .45 * smooth((.95 - p[1]) / .11) * min(1, abs(p[0]) / .08))


only = lambda b: {b: 1.}
UC, HD = only('UpperChest'), only('Head')

# ---------------------------------------------------------------- trousers and work boots
m.loft([((0, .98, 0), .168, .104, .118), ((0, .90, 0), .182, .106, .122), ((0, .83, 0), .176, .094, .108), ((0, .79, 0), .10, .05, .06)],
       NAVY, lambda p: blend({'Hips': 1.}, {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .4 * smooth((.88 - p[1]) / .09)), n=12)
for side, s in (('Left', 1), ('Right', -1)):
    L, F = limb(side), foot(side)
    cloth = lambda j, a: shade(NAVY, .10 if (a < 50 or a > 310) and j in (3, 4) else .04 if a < 90 or a > 270 else -.10)
    m.loft([((s * .092, .93, 0), .092, .104, .122), ((s * .098, .84, 0), .097, .106, .122), ((s * .106, .69, 0), .085, .097, .102),
            ((s * .115, .545, 0), .071, .082, .077), ((s * .118, .485, .002), .071, .084, .073), ((s * .120, .425, 0), .068, .077, .083),
            ((s * .123, .33, -.004), .070, .072, .092), ((s * .127, .20, -.006), .073, .074, .084), ((s * .127, .135, -.006), .079, .080, .088)],
           cloth, L, n=9, caps=(False, True))
    for y in (.415, .375):                                                                                  # the same reflecting band as on his jacket
        m.loft([((s * .1215, y - .017, -.002), .0735, .080, .0905), ((s * .1210, y + .017, -.001), .0735, .081, .089)], shade(BAND, -.06), L, n=9, caps=(False, False))
        if y == .415:
            continue
    m.box((s * .192, .70, -.005), (.020, .15, .10), shade(NAVY, .07), L, euler(z=s * 3))
    m.box((s * .197, .757, -.005), (.022, .040, .108), shade(NAVY, .15), L, euler(z=s * 3))
    m.loft([((s * .127, .19, -.006), .064, .064, .072), ((s * .128, .12, -.008), .066, .070, .076), ((s * .129, .06, -.01), .066, .079, .079)],
           BOOT, lambda p: blend(L(p), {side + 'Foot': 1.}, .5), n=9)
    m.loft([((s * .129, .057, -.088), .052, .058, .034), ((s * .129, .062, -.04), .065, .074, .039), ((s * .130, .058, .04), .073, .064, .034),
            ((s * .132, .055, .10), .080, .045, .030), ((s * .133, .050, .145), .073, .034, .027), ((s * .133, .044, .172), .050, .020, .021)],
           lambda j, a: shade(BOOT, .22 if j >= 3 and (a < 80 or a > 280) else .08 if a < 60 or a > 300 else 0), F, n=8, axis='z')
    m.loft([((s * .129, .013, -.096), .054, .016, .013), ((s * .129, .013, -.03), .068, .016, .013), ((s * .131, .013, .05), .078, .016, .013),
            ((s * .133, .013, .12), .082, .016, .013), ((s * .133, .013, .180), .054, .016, .011)], SOLE, F, n=8, power=6, axis='z')
    for y, z in ((.165, .066), (.135, .072), (.108, .082)):
        m.box((s * .128, y, z), (.052, .008, .012), '#a08a5c', L if y > .12 else only(side + 'Foot'))

# ---------------------------------------------------------------- the jacket, closed
m.loft([((0, 1.32, -.004), .185, .108, .114), ((0, 1.41, -.01), .152, .096, .102), ((0, 1.47, -.012), .078, .068, .070)], lambda j, a: shade(SHIRT, -.1 if 60 < a < 300 else 0), trunk, n=12)
JK = [((0, .855, 0), .212, .124, .138), ((0, .875, 0), .216, .128, .142), ((0, .93, 0), .216, .130, .142), ((0, 1.02, 0), .210, .130, .138), ((0, 1.10, 0), .210, .132, .136),
      ((0, 1.19, 0), .215, .134, .138), ((0, 1.31, -.004), .222, .134, .140), ((0, 1.385, -.008), .214, .124, .138),
      ((0, 1.440, -.012), .168, .098, .120), ((0, 1.480, -.014), .090, .078, .088)]
def dye(first):
    return lambda j, a: shade(HEM if j + first == 0 else ORANGE, (.09 if j + first >= 7 else 0) - (.11 if 70 < a < 110 or 250 < a < 290 else 0) - (.05 if 110 < a < 250 else 0))


m.loft(JK[:8], dye(0), jacket, n=20, power=2.5, caps=(False, False))
m.loft(JK[7:], dye(7), jacket, n=20, power=2.5, arc=(14, 346))
m.loft([((0, .842, 0), .206, .120, .134), ((0, .868, 0), .213, .126, .140)], HEM, jacket, n=20, power=2.5, caps=(False, False))


def surface(x, y, extra=.0, back=False):
    """A point on the jacket at x, y."""
    for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(JK, JK[1:]):
        if y <= c1[1] or c1 is JK[-1][0]:
            t = min(1, max(0, (y - c0[1]) / (c1[1] - c0[1])))
            w, d, cz = w0 + (w1 - w0) * t, (b0 + (b1 - b0) * t if back else f0 + (f1 - f0) * t), c0[2] + (c1[2] - c0[2]) * t
            k = max(0, 1 - min(1, abs(x) / w) ** 2.5) ** .4
            return np.array([x, y, cz + (-1 if back else 1) * (d * k + extra)])


m.ribbon([surface(0, y) for y in (.845, .93, 1.02, 1.10, 1.19, 1.31, 1.375)], .046, shade(ORANGE, .12), jacket, lambda p: (0, 0, 1), .004)   # over the zip
m.ribbon([surface(0, y) for y in (.845, .93, 1.02, 1.10, 1.19, 1.31, 1.375)], .010, HEM, jacket, lambda p: (0, 0, 1), .0075)
m.box(surface(0, 1.352, .014), (.012, .032, .008), METAL, jacket)
for y, c in ((1.185, BAND), (.985, BAND)):                                                                 # the band that shines in a lamp
    a, b = (surface(0, y - .026), surface(0, y + .026))
    lo, hi = next((r for r in zip(JK, JK[1:]) if r[1][0][1] >= y), (JK[-2], JK[-1]))
    t = (y - lo[0][1]) / (hi[0][1] - lo[0][1])
    w, f, k = (lo[i] + (hi[i] - lo[i]) * t + .006 for i in (1, 2, 3))
    m.loft([((0, y - .034, 0), w - .001, f - .001, k - .001), ((0, y - .024, 0), w, f, k), ((0, y + .024, 0), w, f, k), ((0, y + .034, 0), w - .001, f - .001, k - .001)],
           lambda j, a: c if j == 1 else HEM, jacket, n=20, power=2.5, caps=(False, False))
for s in (-1, 1):
    m.ribbon([surface(s * .118, y) for y in (1.225, 1.30, 1.37)] + [surface(s * .108, 1.425)], .040, shade(BAND, -.04), trunk, lambda p: (0, .3 if p[1] > 1.4 else 0, 1), .005)
    m.ribbon([surface(s * .108, y, back=True) for y in (1.425, 1.36, 1.29, 1.225)], .040, shade(BAND, -.1), trunk, lambda p: (0, .3 if p[1] > 1.4 else 0, -1), .005)
    z = surface(.118, .905)[2]                                                                               # slanted pockets
    m.box((s * .118, .905, z), (.095, .020, .016), shade(ORANGE, -.22), jacket, euler(y=s * 20, z=-s * 24))
m.box(surface(-.075, 1.305, .003), (.062, .046, .008), PATCH, trunk, euler(y=-6))                            # the badge of the ambulance, a plain cross
m.box(surface(-.075, 1.305, .008), (.030, .009, .006), BAND, trunk, euler(y=-6))
m.box(surface(-.075, 1.305, .008), (.009, .030, .006), BAND, trunk, euler(y=-6))
m.box(surface(0, 1.32, .004, back=True), (.20, .050, .008), PATCH, trunk)                                    # and the plate on his back
m.box(surface(0, 1.32, .009, back=True), (.16, .010, .004), BAND, trunk)
m.loft([((0, 1.440, -.012), .104, .086, .100), ((0, 1.482, -.016), .092, .080, .094), ((0, 1.520, -.022), .088, .074, .090)],  # collar, open
       shade(ORANGE, .15), lambda p: blend(UC, only('Neck'), .35 * smooth((p[1] - 1.46) / .05)), n=13, arc=(36, 324))
for s in (-1, 1):
    m.quad([np.array([s * .054, 1.516, .048]), np.array([s * .092, 1.470, .058]), surface(s * .074, 1.395, .012), surface(s * .012, 1.378, .010)], shade(ORANGE, .19), trunk, out_dir=(0, .3, 1))
    m.quad([(s * .006, 1.440, .066), (s * .050, 1.500, .046), (s * .058, 1.462, .070), (s * .024, 1.410, .094)], shade(SHIRT, .02), trunk, out_dir=(0, .3, 1))

# neck
m.loft([((0, 1.44, -.012), .064, .058, .064), ((0, 1.50, -.010), .056, .052, .058), ((0, 1.58, -.004), .056, .050, .060)], shade(SKIN, -.18),
       lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))

# ---------------------------------------------------------------- head
m.loft([((0, 1.540, .040), .036, .034, .032), ((0, 1.560, .020), .056, .062, .042), ((0, 1.60, 0), .073, .082, .064), ((0, 1.640, 0), .078, .081, .088),
        ((0, 1.690, 0), .079, .080, .097), ((0, 1.738, 0), .074, .070, .093), ((0, 1.768, -.005), .047, .044, .062)],
       lambda j, a: shade(SKIN, -.10 if 60 < a < 300 else 0), HD, n=14, power=2.5)
m.loft([((0, 1.526, .044), .030, .034, .030), ((0, 1.545, .034), .050, .056, .040), ((0, 1.572, .014), .068, .076, .052), ((0, 1.598, .002), .0775, .0845, .066), ((0, 1.622, 0), .0805, .0845, .050)],
       lambda j, a: shade(BEARD, .10 * (int(a / 26) % 2) - .05), HD, n=17, power=2.5, arc=(-100, 100))                     # beard
m.box((0, 1.6060, .0850), (.058, .013, .012), shade(BEARD, .06), HD)                                                    # moustache
for s in (-1, 1):
    m.box((s * .034, 1.5985, .0800), (.018, .022, .012), shade(BEARD, .02), HD, euler(y=s * 14, z=s * 24))
m.box((0, 1.5925, .0860), (.038, .0075, .008), '#7d4c3b', HD)
m.tri(((-.015, 1.614, .079), (.015, 1.614, .079), (0, 1.620, .111)), shade(SKIN, -.22), HD, out_dir=(0, -1, .3))
for s in (-1, 1):
    m.tri(((s * .015, 1.614, .079), (0, 1.620, .111), (0, 1.672, .083)), shade(SKIN, -.10 if s > 0 else .06), HD, out_dir=(s, 0, .6))
    m.quad(((s * .013, 1.671, .0815), (s * .058, 1.672, .0690), (s * .054, 1.644, .0705), (s * .017, 1.645, .0840)), shade(SKIN, -.34), HD, out_dir=(0, 0, 1))
    m.quad(((s * .018, 1.6640, .0840), (s * .049, 1.6640, .0750), (s * .046, 1.6500, .0760), (s * .021, 1.6500, .0855)), '#e9e4d8', HD, out_dir=(0, 0, 1))
    m.quad(((s * .028, 1.6640, .0826), (s * .039, 1.6640, .0796), (s * .039, 1.6505, .0801), (s * .028, 1.6505, .0834)), EYE, HD, out_dir=(0, 0, 1))
    m.box((s * .036, 1.6780, .0800), (.054, .012, .013), HAIR, HD, euler(y=s * 17, z=s * 6))
    m.box((s * .034, 1.6670, .0810), (.036, .0045, .008), shade(SKIN, -.5), HD, euler(y=s * 17))
    m.box((s * .046, 1.6350, .0770), (.026, .004, .004), shade(SKIN, -.24), HD, euler(y=s * 28, z=-s * 14))                # tired
    m.loft([((s * .081, 1.632, -.010), .006, .008, .010), ((s * .087, 1.650, -.012), .009, .014, .016), ((s * .088, 1.672, -.012), .008, .012, .016)], shade(SKIN, -.08), HD, n=6)
    m.quad(((s * .0810, 1.700, -.004), (s * .0825, 1.600, -.006), (s * .0820, 1.600, .030), (s * .0805, 1.700, .026)), HAIR, HD, out_dir=(s, 0, 0))
# short hair, combed back
m.loft([((0, 1.708, -.004), .085, .080, .102), ((0, 1.742, -.006), .084, .079, .102), ((0, 1.770, -.008), .066, .062, .080), ((0, 1.783, -.010), .034, .032, .042)], lambda j, a: shade(HAIR, .10 if int(a / 24) % 2 else .02), HD, n=14)
m.loft([((0, 1.600, -.010), .066, .02, .080), ((0, 1.650, -.006), .083, .02, .099), ((0, 1.714, -.004), .086, .03, .103)], HAIR, HD, n=9, arc=(92, 268))
for a, r, y, up in ((-28, .066, 1.756, .020), (4, .070, 1.758, .026), (34, .064, 1.757, .018), (90, .052, 1.768, .012), (180, .05, 1.772, .010), (270, .052, 1.768, .012)):
    t = math.radians(a)
    d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
    c = np.array([0, y, -.008]) + d * r
    m.spike((c - e * .026, c + e * .026, c - d * .040 + (0, .012, 0)), c - d * .006 + e * .010 + (0, up, 0), shade(HAIR, .16), HD)

# ---------------------------------------------------------------- arms
for side, s in (('Left', 1), ('Right', -1)):
    A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
    m.loft([((s * .152, 1.452, -.010), .034, .052, .062), ((s * .198, 1.430, -.008), .046, .066, .074), ((s * .228, 1.375, -.006), .054, .069, .076),
            ((s * .240, 1.28, -.005), .056, .066, .073), ((s * .253, 1.18, -.004), .054, .063, .068), ((s * .262, 1.115, 0), .055, .062, .067),
            ((s * .274, 1.04, .012), .053, .060, .062), ((s * .292, .965, .028), .049, .056, .057), ((s * .302, .925, .037), .046, .052, .053)],
           lambda j, a: shade(ORANGE, (.09 if j < 2 else 0) - (.10 if 100 < a < 260 else 0) - (.06 if j == 5 else 0)), A, n=10)
    m.loft([((s * .2445, 1.255, -.005), .058, .070, .076), ((s * .2505, 1.205, -.004), .0575, .068, .074)], BAND, A, n=10, caps=(False, False))
    m.loft([((s * .3005, .935, .035), .040, .046, .047), ((s * .3075, .900, .043), .036, .042, .042)], HEM, A, n=9)      # cuff
    m.loft([((s * .308, .905, .043), .027, .032, .032), ((s * .314, .855, .048), .027, .044, .040), ((s * .318, .805, .050), .025, .046, .044), ((s * .319, .775, .050), .021, .044, .041)], shade(SKIN, -.03), H, n=8)
    for z, end in ((.083, .706), (.061, .696), (.039, .700), (.018, .716)):
        x = s * .319
        m.loft([((x, .790, z), .0108, .0108, .0108), ((x - s * .004, .750, z), .0102, .0102, .0102), ((x - s * .010, end, z), .0076, .0076, .0076)], shade(SKIN, -.05), G, n=6)
    m.loft([((s * .309, .850, .078), .0125, .0125, .0125), ((s * .303, .812, .101), .0112, .0112, .0112), ((s * .299, .773, .110), .0080, .0080, .0080)], shade(SKIN, -.04), H, n=6)
m.loft([((-.3055, .902, .042), .0385, .044, .044), ((-.3085, .885, .044), .0365, .042, .042)], BLACK, arm('Right'), n=9, caps=(False, False))   # watch
m.box((-.348, .893, .044), (.008, .026, .028), METAL, arm('Right'), euler(z=-9))

# ---------------------------------------------------------------- flashlight, in his left fist, shining the way his fingers would point
LH = only('LeftHand')
tx, tz = .284, .058
m.loft([((tx, .865, tz), .020, .020, .020), ((tx, .690, tz), .020, .020, .020)], BLACK, LH, n=10, power=2)
for y in (.86, .70):
    m.loft([((tx, y - .005, tz), .0215, .0215, .0215), ((tx, y + .005, tz), .0215, .0215, .0215)], METAL, LH, n=10, power=2, caps=(False, False))
m.loft([((tx, .692, tz), .022, .022, .022), ((tx, .650, tz), .036, .036, .036), ((tx, .628, tz), .037, .037, .037)], METAL, LH, n=12, power=2)
m.loft([((tx, .6275, tz), .032, .032, .032), ((tx, .6255, tz), .030, .030, .030)], '#fff1cf', LH, n=12, power=2, material='lamp')
m.box((tx - .021, .785, tz), (.006, .022, .010), '#a33226', LH)


# ---------------------------------------------------------------- movement
def wear(r, p, lean):
    """The left hand keeps the flashlight level and ahead, whatever the rest of him does."""
    hips = math.degrees(math.asin(r['Hips'][2, 1]))
    r['LeftUpperArm'] = euler(x=-6 - lean * .6 + 3 * math.sin(math.tau * p), z=6)
    r['LeftLowerArm'] = euler(x=-81 - lean * .4 - hips + 2.5 * math.sin(math.tau * (2 * p + .1)), y=-8)
    r['LeftHand'] = euler(x=0)
    r['LeftMiddleProximal'] = euler(z=-74)
    r['RightMiddleProximal'] = euler(z=26)


print(f'{m.count} triangles, {len(sk.names)} bones')
rest = skin(m, sk, {}, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  width {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}')
print('lamp_at', np.round(np.array([tx, .624, tz]) - sk.pivot[sk.index['LeftHand']], 3))
animations = human.report(human.Moves(human.legs(), .92, 2., wear).takes(), m, sk)
write_glb(OUT, 'Harry', m, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}},
    'lamp': {'name': 'Lamp', 'emissiveFactor': [1, .88, .62], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}})
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
