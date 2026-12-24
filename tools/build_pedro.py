"""Builds assets/characters/pedro/pedro.glb from the sizes on docs/sketches/characters/02_char_pedro.svg.

    python3 tools/build_pedro.py        (needs numpy)

This overwrites the .glb. Stop using it once the model is edited by hand in Blender.
"""
import math
import os

import numpy as np

import human
from charkit import Legs, Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'pedro', 'pedro.glb')
SHIRT, NAVY, GAUZE, BRASS, LED = '#4a647d', '#1d2633', '#b8afa0', '#b59a57', '#ff3b30'
SKIN, HAIR, GRAY, BOOT, BELT, METAL = '#b88a68', '#2b2624', '#77726b', '#24211f', '#17181a', '#8b979c'
RADIO, BLOOD, SOLE, UNDER, LEATHER = '#2b2f30', '#6e1f1c', '#121110', '#c4c2b8', '#33271d'

# He is rigged standing straight. The hunch is in his animations.
bones = [('Hips', None, (0, .92, 0)), ('Spine', 'Hips', (0, 1.01, 0)), ('Chest', 'Spine', (0, 1.12, -.005)), ('UpperChest', 'Chest', (0, 1.28, -.01)),
         ('Neck', 'UpperChest', (0, 1.43, -.012)), ('Head', 'Neck', (0, 1.49, -.005)), ('Jaw', 'Head', (0, 1.57, .005))]
for side, s in (('Left', 1), ('Right', -1)):
    bones += [(side + 'Shoulder', 'UpperChest', (s * .055, 1.44, -.005)), (side + 'UpperArm', side + 'Shoulder', (s * .215, 1.41, -.005)),
              (side + 'LowerArm', side + 'UpperArm', (s * .281, 1.10, -.004)), (side + 'Hand', side + 'LowerArm', (s * .326, .86, .040)),
              (side + 'MiddleProximal', side + 'Hand', (s * .328, .757, .046)),
              (side + 'UpperLeg', 'Hips', (s * .105, .89, 0)), (side + 'LowerLeg', side + 'UpperLeg', (s * .135, .47, 0)),
              (side + 'Foot', side + 'LowerLeg', (s * .142, .10, -.015)), (side + 'Toes', side + 'Foot', (s * .143, .035, .10))]
bones.append(('Keys', 'Hips', (-.145, .90, .125)))
sk = Skeleton(bones)
m = Mesh(seed=174)
cap = Mesh(seed=175)
only = lambda b: {b: 1.}
HD, JAW, UC, HIPS, KEYS = only('Head'), only('Jaw'), only('UpperChest'), only('Hips'), only('Keys')


# ---------------------------------------------------------------- weights
def trunk(p):
    w = {'Hips': 1.}
    for name, y in (('Spine', 1.01), ('Chest', 1.12), ('UpperChest', 1.28)):
        w = blend(w, {name: 1.}, smooth((p[1] - y) / .10 + .5))
    return w


def arm(side):
    def f(p):
        w = blend({'UpperChest': .5, side + 'Shoulder': .5}, {side + 'UpperArm': 1.}, smooth((abs(p[0]) - .175) / .06))
        w = blend(w, {side + 'LowerArm': 1.}, smooth((1.10 - p[1]) / .07 + .5))
        return blend(w, {side + 'Hand': 1.}, smooth((.868 - p[1]) / .03 + .5))
    return f


def limb(side):
    def f(p):
        w = blend({'Hips': 1.}, {side + 'UpperLeg': 1.}, smooth((.87 - p[1]) / .12 + .5))
        w = blend(w, {side + 'LowerLeg': 1.}, smooth((.47 - p[1]) / .10 + .5))
        return blend(w, {side + 'Foot': 1.}, smooth((.13 - p[1]) / .06 + .5))
    return f


def foot(side):
    return lambda p: blend({side + 'Foot': 1.}, {side + 'Toes': 1.}, smooth((p[2] - .10) / .04 + .5))


# ---------------------------------------------------------------- legs and boots
m.loft([((0, .945, 0), .208, .132, .124), ((0, .87, 0), .212, .118, .128), ((0, .80, 0), .200, .100, .112), ((0, .755, 0), .11, .05, .06)],
       NAVY, lambda p: blend({'Hips': 1.}, {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .4 * smooth((.85 - p[1]) / .09)), n=12)
for side, s in (('Left', 1), ('Right', -1)):
    L, F = limb(side), foot(side)
    m.loft([((s * .106, .90, 0), .104, .108, .122), ((s * .113, .81, 0), .107, .106, .122), ((s * .125, .66, 0), .096, .098, .102), ((s * .131, .53, 0), .082, .084, .080),
            ((s * .132, .47, .002), .080, .088, .076), ((s * .135, .41, 0), .076, .080, .084), ((s * .139, .30, -.004), .076, .074, .092), ((s * .141, .17, -.006), .075, .072, .082), ((s * .141, .12, -.006), .078, .075, .084)],
           lambda j, a: shade(NAVY, (.15 if (a < 50 or a > 310) and j in (3, 4) else .06 if a < 80 or a > 280 else -.08)), L, n=10, caps=(False, True))
    for (x0, y0), (x1, y1) in zip(((.218, .92), (.224, .66), (.213, .46), (.216, .13)), ((.224, .66), (.213, .46), (.216, .13))):   # pale side stripe
        m.quad(((s * x0, y0, -.012), (s * x0, y0, .012), (s * x1, y1, .012), (s * x1, y1, -.012)), '#4a5c74', L, out_dir=(s, 0, 0))
    m.loft([((s * .141, .165, -.006), .068, .064, .072), ((s * .142, .10, -.008), .070, .072, .078), ((s * .142, .06, -.01), .073, .082, .082)], BOOT, lambda p: blend(L(p), only(side + 'Foot'), .5), n=9)
    m.loft([((s * .142, .055, -.090), .056, .055, .032), ((s * .142, .06, -.045), .070, .07, .037), ((s * .142, .055, .04), .078, .060, .032),
            ((s * .143, .05, .10), .082, .040, .027), ((s * .143, .045, .145), .072, .026, .022), ((s * .143, .04, .170), .046, .013, .017)],
           lambda j, a: shade(BOOT, .22 if a < 60 or a > 300 else 0), F, n=8, axis='z')
    m.loft([((s * .142, .012, -.100), .058, .014, .012), ((s * .142, .012, -.035), .074, .014, .012), ((s * .142, .012, .05), .083, .014, .012), ((s * .143, .012, .12), .085, .014, .012), ((s * .143, .012, .178), .054, .014, .010)],
           SOLE, F, n=8, power=6, axis='z')
    m.loft([((s * .143, .064, .118), .044, .022, .01), ((s * .143, .052, .150), .036, .018, .01)], shade(BOOT, .4), F, n=8, axis='z')                                  # worn toe
    for y, z in ((.125, .074), (.10, .080)):
        m.box((s * .142, y, z), (.055, .008, .012), '#6d675f', L if y > .12 else only(side + 'Foot'))

# ---------------------------------------------------------------- shirt
SR = [((0, .925, 0), .212, .138, .126), ((0, 1.00, 0), .217, .152, .124), ((0, 1.10, 0), .214, .154, .120), ((0, 1.22, -.002), .222, .144, .126), ((0, 1.33, -.006), .228, .130, .132),
      ((0, 1.405, -.010), .208, .108, .122), ((0, 1.452, -.012), .150, .086, .106), ((0, 1.492, -.014), .082, .064, .078)]
m.loft(SR, lambda j, a: shade(SHIRT, (.14 if j >= 5 else 0) - (.20 if 75 < a < 115 or 245 < a < 285 else .06 if 115 < a < 245 else 0) - (.06 if j == 1 else 0)), trunk, n=15, power=2.4)


def surface(x, y, extra=0.):
    """A point on the front of the shirt."""
    for (c0, w0, f0, _), (c1, w1, f1, _) in zip(SR, SR[1:]):
        if y <= c1[1] or c1 is SR[-1][0]:
            t = min(1, max(0, (y - c0[1]) / (c1[1] - c0[1])))
            w, f, cz = w0 + (w1 - w0) * t, f0 + (f1 - f0) * t, c0[2] + (c1[2] - c0[2]) * t
            return np.array([x, y, cz + f * max(0, 1 - min(1, abs(x) / w) ** 2.4) ** (1 / 2.4) + extra])


front = lambda p: (p[0] * .8, 0, 1)
m.ribbon([surface(0, y) for y in (.945, 1.03, 1.12, 1.22, 1.32)], .034, shade(SHIRT, .07), trunk, front, .004)
for y in (.99, 1.06, 1.14, 1.30):
    m.box(surface(.004, y, .006), (.011, .011, .005), '#c9ced0', trunk)
m.tri((surface(-.052, 1.485, .004), surface(.052, 1.485, .004), surface(0, 1.335, .006)), UNDER, UC, out_dir=(0, 0, 1))
for s in (-1, 1):                                                                                         # pockets, collar, shoulder loops
    c, turn = surface(s * .115, 1.255), euler(y=s * 22)
    m.box(c, (.098, .115, .014), shade(SHIRT, .04), trunk, turn)
    m.box(c + (0, .046, .001), (.104, .038, .018), shade(SHIRT, .12), trunk, turn)
    m.box(c + turn @ np.array([0, .036, .011]), (.010, .010, .004), '#c9ced0', trunk, turn)
    m.ribbon([(s * .095, 1.482, .012), (s * .155, 1.455, .010), (s * .212, 1.425, .008)], .036, shade(SHIRT, .2), lambda p: blend(UC, only(('Left' if p[0] > 0 else 'Right') + 'Shoulder'), .5), lambda p: (p[0] * .8, 1, .1), .010)
    m.box((s * .112, 1.486, .012), (.010, .008, .010), BRASS, UC)
m.quad((surface(-.050, 1.490, .006), surface(-.100, 1.462, .012), surface(-.070, 1.392, .016), surface(-.014, 1.418, .012)), shade(SHIRT, .20), UC, out_dir=(0, .2, 1))
for tri in (((.050, 1.490), (.100, 1.462), (.095, 1.418)), ((.050, 1.490), (.095, 1.418), (.070, 1.385)), ((.050, 1.490), (.070, 1.378), (.045, 1.395)), ((.050, 1.490), (.045, 1.400), (.024, 1.410))):
    m.tri([surface(x, y, .010 + .004 * i) for i, (x, y) in enumerate(tri)], shade(SHIRT, .16), UC, out_dir=(0, .2, 1))                                               # torn collar
m.loft([((0, 1.468, -.014), .096, .07, .094), ((0, 1.515, -.024), .080, .06, .084)], shade(SHIRT, .16), lambda p: blend(UC, only('Neck'), .35 * smooth((p[1] - 1.46) / .05)), n=11, arc=(50, 310))
for x, y, w, h in ((-.036, 1.085, .034, .036), (-.088, 1.02, .022, .026), (-.176, 1.25, .022, .030)):
    m.quad((surface(x - w / 2, y + h / 2, .003), surface(x + w / 2, y + h * .3, .003), surface(x + w * .3, y - h / 2, .003), surface(x - w * .4, y - h * .3, .003)), BLOOD if y < 1.2 else '#28323b', trunk, out_dir=(0, 0, 1))
B = surface(.117, 1.345, .010)                                                                            # badge
place = lambda u, v, w: B + euler(y=22) @ np.array([u, v, w])
m.plate([(0, .042), (.030, .030), (.030, -.006), (.018, -.028), (0, -.040), (-.018, -.028), (-.030, -.006), (-.030, .030)], .010, place, BRASS, UC)
m.box(place(0, 0, .007), (.008, .028, .004), shade(BRASS, -.55), UC, euler(y=22))
m.box(place(0, .002, .007), (.026, .008, .004), shade(BRASS, -.55), UC, euler(y=22))
C, turn = surface(-.112, 1.250, .016), euler(y=-22)                                                       # ID clip
m.box(C, (.070, .042, .006), '#dcd8ca', trunk, turn)
m.box(C + turn @ np.array([0, .015, .0015]), (.070, .012, .006), shade(SHIRT, -.3), trunk, turn)
m.box(C + turn @ np.array([-.022, -.006, .0015]), (.016, .022, .006), '#7d8a90', trunk, turn)
m.box(C + (0, .026, .002), (.014, .018, .010), BRASS, trunk, turn)

# ---------------------------------------------------------------- belt, keys, empty holster
m.loft([((0, .895, 0), .219, .144, .134), ((0, .955, 0), .219, .146, .134)], BELT, HIPS, n=15, caps=(True, True), power=2.4)
m.box((0, .925, .147), (.064, .072, .014), BRASS, HIPS)
m.box((0, .925, .152), (.036, .044, .010), BELT, HIPS)
for x in (-.085, .085):
    m.box((x, .925, .140), (.016, .068, .014), '#2c2e31', HIPS, euler(y=math.copysign(10, x)))
KX, KZ = -.145, .142
m.box((KX, .918, KZ - .012), (.030, .062, .014), '#3a3026', HIPS, euler(y=-20))
m.tube([(KX + .034 * math.sin(math.tau * i / 10), .856 + .034 * math.cos(math.tau * i / 10), KZ) for i in range(11)], .0045, '#c3ccd0', KEYS, n=4, sub=1, material='metal')
for i, (a, size, color) in enumerate(((-34, .095, BRASS), (-17, .115, '#aab4b8'), (0, .125, '#8f999d'), (16, .110, BRASS), (33, .090, '#c3ccd0'))):
    R, z = euler(z=a), KZ + (i - 2) * .005
    key = lambda u, v, w: np.array([KX, .856, z]) + R @ np.array([u, v - .028, w])
    m.plate([(-.011, .006), (.011, .006), (.013, -.012), (.005, -.024), (-.005, -.024), (-.013, -.012)], .003, key, color, KEYS, 'metal')
    m.plate([(-.005, -.022), (.005, -.022), (.005, -size), (-.005, -size)], .003, key, color, KEYS, 'metal')
    m.plate([(.004, -size + .026), (.015, -size + .026), (.013, -size + .004), (.004, -size)], .003, key, color, KEYS, 'metal')
HX = .205
HW = lambda p: blend(HIPS, only('LeftUpperLeg'), .6 * smooth((.90 - p[1]) / .15))
m.loft([((HX - .012, .675, .072), .010, .012, .012), ((HX - .008, .72, .072), .019, .022, .022), ((HX, .945, .070), .023, .027, .027)], lambda j, a: shade(LEATHER, -.2 if a > 180 else 0), HW, n=8, caps=(True, False))
m.loft([((HX, .945, .070), .025, .030, .030), ((HX + .003, .985, .070), .031, .035, .035)], '#6b523a', HIPS, n=8, caps=(False, False))
m.loft([((HX, .950, .070), .020, .024, .024), ((HX, .953, .070), .020, .024, .024)], '#050607', HIPS, n=8)
m.loft([((HX - .003, .850, .071), .025, .029, .029), ((HX - .002, .870, .071), .025, .029, .029)], '#4d3b2a', HW, n=8, caps=(False, False))

# ---------------------------------------------------------------- neck and head
m.loft([((0, 1.42, -.012), .066, .058, .068), ((0, 1.49, -.012), .062, .054, .064), ((0, 1.565, -.004), .062, .050, .066)], shade(SKIN, -.3),
       lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.435) / .05)), HD, smooth((p[1] - 1.525) / .06 + .5)), n=10, caps=(False, False))
STUBBLE = '#7d6a5c'
jaw = lambda p: blend(HD, JAW, smooth((1.572 - p[1]) / .02) * smooth((p[2] + .035) / .05))
m.loft([((0, 1.503, .038), .032, .034, .032), ((0, 1.522, .020), .057, .062, .045), ((0, 1.552, .006), .073, .080, .064), ((0, 1.566, .003), .077, .083, .075), ((0, 1.610, 0), .083, .082, .092),
        ((0, 1.655, 0), .083, .083, .098), ((0, 1.695, 0), .078, .074, .094), ((0, 1.718, -.005), .050, .046, .064)],
       lambda j, a: shade(STUBBLE if j < 3 and (a < 105 or a > 255) else SKIN, -.10 if 60 < a < 300 else 0), jaw, n=14, power=2.4)
m.tri(((-.017, 1.571, .080), (.017, 1.571, .080), (0, 1.577, .110)), shade(SKIN, -.25), HD, out_dir=(0, -1, .3))
for s in (-1, 1):
    m.tri(((s * .017, 1.571, .080), (0, 1.577, .110), (0, 1.630, .084)), shade(SKIN, -.10 if s > 0 else .08), HD, out_dir=(s, 0, .6))
    m.quad(((s * .012, 1.633, .0850), (s * .064, 1.631, .0700), (s * .060, 1.590, .0700), (s * .015, 1.588, .0850)), '#5b3f3b', HD, out_dir=(0, 0, 1))          # deep sockets
    m.quad(((s * .018, 1.6265, .0865), (s * .055, 1.6255, .0758), (s * .052, 1.6005, .0758), (s * .021, 1.6000, .0862)), '#e2d9cc', HD, out_dir=(0, 0, 1))     # eyes wide open
    m.quad(((s * .031, 1.6215, .0838), (s * .042, 1.6215, .0808), (s * .042, 1.6070, .0808), (s * .031, 1.6070, .0838)), '#2a1c14', HD, out_dir=(0, 0, 1))
    m.box((s * .036, 1.6275, .0815), (.042, .004, .008), shade(SKIN, -.55), HD, euler(y=s * 17))
    m.box((s * .040, 1.6435, .0795), (.058, .012, .012), HAIR, HD, euler(y=s * 17, z=-s * 13))              # brows, up in the middle
    m.loft([((s * .087, 1.578, -.010), .006, .008, .010), ((s * .094, 1.600, -.012), .010, .015, .018), ((s * .094, 1.624, -.012), .008, .012, .016)], shade(SKIN, -.1), HD, n=6)
    m.quad(((s * .0835, 1.655, .022), (s * .0850, 1.655, -.012), (s * .0850, 1.585, -.006), (s * .0830, 1.578, .018)), GRAY, HD, out_dir=(s, 0, 0))              # gray temples
    m.plate([(0, .006), (.022, .004), (.040, -.010), (.047, -.034), (.038, -.034), (.026, -.020), (0, -.016)], .014, lambda u, v, w, s=s: (s * u, 1.562 + v, .0935 - u * .30 + w), HAIR, HD)   # mustache
m.box((0, 1.5385, .0835), (.042, .009, .006), '#4a2522', JAW)
m.box((0, 1.5290, .0800), (.034, .008, .008), '#96604f', JAW)
m.quad(((-.062, 1.590, .0735), (-.043, 1.580, .0815), (-.045, 1.574, .0805), (-.064, 1.583, .0720)), BLOOD, HD, out_dir=(-.3, 0, 1))
m.loft([((0, 1.670, -.004), .087, .080, .102), ((0, 1.695, -.006), .086, .082, .101), ((0, 1.716, -.008), .066, .064, .078), ((0, 1.727, -.010), .032, .034, .040)], lambda j, a: shade(HAIR, .10 if j else 0), HD, n=14)
m.loft([((0, 1.560, -.012), .064, .02, .078), ((0, 1.610, -.006), .086, .02, .097), ((0, 1.675, -.004), .088, .03, .103)], HAIR, HD, n=9, arc=(100, 260))
# cap: its own mesh, so it can be hidden. It sits a little crooked.
TILT = euler(z=4)
ring = lambda y, w, f, b, z=-.004: ((TILT @ np.array([0, y - 1.67, z])) + (0, 1.67, 0), w, f, b)
cap.loft([ring(1.655, .091, .089, .106), ring(1.686, .092, .091, .107)], '#10161e', HD, n=16, caps=(False, False))
cap.loft([ring(1.686, .092, .091, .107), ring(1.712, .114, .118, .118), ring(1.730, .098, .104, .102), ring(1.739, .050, .056, .054)], lambda j, a: shade(NAVY, .16 if j == 2 else .08 if j == 1 else -.05), HD, n=16)
cap.loft([ring(1.659, .0925, .0905, .1075), ring(1.665, .0925, .0905, .1075)], BRASS, HD, n=16, caps=(False, False))
for a0, a1 in ((-62, -38), (-38, -13), (-13, 13), (13, 38), (38, 62)):
    p = lambda a, r, y: (TILT @ np.array([math.sin(math.radians(a)) * r[0], y - 1.67, math.cos(math.radians(a)) * r[1]])) + (0, 1.67, 0)
    out = lambda a: (.100, .100 + .060 * math.cos(math.radians(a * 1.35)))
    cap.quad((p(a0, (.091, .086), 1.662), p(a1, (.091, .086), 1.662), p(a1, out(a1), 1.642), p(a0, out(a0), 1.642)), shade('#0e1319', .06), HD, out_dir=(0, 1, .3))
    cap.quad((p(a0, (.091, .086), 1.657), p(a1, (.091, .086), 1.657), p(a1, out(a1), 1.639), p(a0, out(a0), 1.639)), '#0b0f14', HD, out_dir=(0, -1, 0))
cap.plate([(0, .018), (.013, .009), (.010, -.010), (0, -.018), (-.010, -.010), (-.013, .009)], .008, lambda u, v, w: (u - .002, 1.700 + v, .108 + v * .55 + w), BRASS, HD)

# ---------------------------------------------------------------- arms
for side, s in (('Left', 1), ('Right', -1)):
    A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
    m.loft([((s * .165, 1.452, -.010), .032, .046, .058), ((s * .206, 1.428, -.008), .044, .062, .070), ((s * .238, 1.365, -.006), .051, .066, .072), ((s * .255, 1.27, -.005), .052, .062, .066),
            ((s * .272, 1.17, -.004), .053, .061, .064), ((s * .280, 1.105, -.002), .056, .063, .065)], lambda j, a: shade(SHIRT, .15 if j < 2 else -.08 if 90 < a < 270 else .03), A, n=9)
    m.loft([((s * .272, 1.15, -.002), .044, .048, .048), ((s * .283, 1.08, .004), .043, .046, .046), ((s * .297, .99, .018), .042, .046, .044), ((s * .314, .92, .030), .032, .036, .036), ((s * .325, .865, .040), .027, .032, .032)],
           shade(SKIN, -.04 if s < 0 else -.1), A, n=8)
    m.loft([((s * .324, .872, .039), .028, .034, .033), ((s * .328, .83, .043), .029, .044, .040), ((s * .330, .785, .046), .026, .046, .044), ((s * .330, .745, .046), .021, .044, .042)], shade(SKIN, -.02), H, n=8)
    for z, end in ((.080, .678), (.057, .655), (.034, .657), (.012, .680)):
        x = s * .330
        m.loft([((x, .760, z), .0112, .0112, .0112), ((x - s * .002, .718, z), .0108, .0108, .0108), ((x - s * .009, end, z), .0080, .0080, .0080)], shade(SKIN, -.05), G, n=6)
    m.loft([((s * .320, .820, .076), .0125, .0125, .0125), ((s * .312, .775, .100), .0115, .0115, .0115), ((s * .307, .738, .108), .0085, .0085, .0085)], shade(SKIN, -.05), H, n=6)
A = arm('Right')
m.quad(((-.290, 1.355, -.030), (-.292, 1.355, .022), (-.307, 1.285, .018), (-.306, 1.285, -.030)), NAVY, A, out_dir=(-1, .2, 0))                                  # shoulder patch
m.quad(((-.2965, 1.348, -.008), (-.2965, 1.348, 0), (-.3085, 1.294, -.002), (-.3085, 1.294, -.010)), BRASS, A, out_dir=(-1, .2, 0))
m.quad(((-.3005, 1.330, -.020), (-.3005, 1.330, .012), (-.3025, 1.322, .012), (-.3025, 1.322, -.020)), BRASS, A, out_dir=(-1, .2, 0))
GZ = [((-.2865, 1.055, .008), .051, .054, .053), ((-.293, 1.015, .014), .050, .054, .052), ((-.3015, .970, .021), .048, .051, .050), ((-.312, .925, .029), .041, .045, .044), ((-.322, .882, .037), .035, .040, .039)]
m.loft(GZ, lambda j, a: shade(GAUZE, (.10 if a > 270 or a < 60 else -.12) - .06 * (j % 2)), A, n=10)
def gauze_at(y, k):
    for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(GZ, GZ[1:]):
        if y >= c1[1]:
            u = (c0[1] - y) / (c0[1] - c1[1])
            mix = lambda p, q: p + (q - p) * u
            return (mix(c0[0], c1[0]), y, mix(c0[2], c1[2])), mix(w0, w1) * k, mix(f0, f1) * k, mix(b0, b1) * k


for ys, k, c, turned in (((1.035, 1.015, .970, .925, .910), 1.035, '#9a5148', (248, 344)), ((1.012, .970, .935), 1.07, BLOOD, (268, 326))):                          # soaked through
    m.loft([gauze_at(y, k) for y in ys], c, A, n=10, caps=(False, False), arc=turned)
m.quad(((-.330, 1.005, -.010), (-.330, .965, -.004), (-.352, .925, -.030), (-.360, .960, -.036)), GAUZE, A, out_dir=(-1, 0, -.3))                                     # loose end
m.quad(((.332, .985, .046), (.337, .985, .040), (.342, .938, .050), (.338, .938, .056)), BLOOD, arm('Left'), out_dir=(1, 0, 1))

# ---------------------------------------------------------------- radio on the left shoulder
RW = {'LeftShoulder': .7, 'UpperChest': .3}
R, O = euler(x=-6, y=14), np.array([.186, 1.445, .128])
at = lambda x, y, z: O + R @ np.array([x, y, z])
m.box(O, (.064, .158, .040), RADIO, RW, R)
m.box(at(0, .005, .021), (.046, .064, .004), '#15181a', RW, R)
for i in range(5):
    m.box(at(0, .028 - i * .0115, .0235), (.038, .004, .003), '#6b757a', RW, R)
m.box(at(0, -.052, .021), (.042, .030, .004), METAL, RW, R)
m.box(at(-.034, .010, 0), (.008, .046, .022), '#a83832', RW, R)
m.box(at(-.018, .086, 0), (.020, .016, .020), '#4a5257', RW, R)
m.box(at(.019, .088, 0), (.018, .020, .018), '#101214', RW, R)
m.tube([at(.019, .095, 0), at(.024, .180, -.006), at(.032, .262, -.014)], .0050, '#59636a', RW, n=5, sub=1)
m.box(at(-.018, .058, .0215), (.013, .013, .006), LED, RW, R, material='lamp')
LED_AT = at(-.018, .058, .030)

# ---------------------------------------------------------------- movement
legs = Legs((.89, 0), .42, math.hypot(.37, .015), (.065, -.115), (.10, .07), math.degrees(math.atan2(.015, .37)))
STAND = {'Left': legs.flat(.045), 'Right': legs.flat(-.05)}
wave = lambda p, *parts: sum(a * math.sin(math.tau * (n * p + f)) for a, n, f in parts)


def standing(seconds, talk, frames):
    """Hunched 20 degrees, nursing the right arm. The script turns the head and jaw."""
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        breath = wave(p, (1., 3 if talk else 2, 0))
        roll = .8 * wave(p, (1, 1, 0))
        offset = np.array([-.89 * math.sin(math.radians(roll)), -.022 + .002 * breath, -.02])
        r = {'Hips': euler(z=roll)}
        worst = max(worst, legs.solve(r, offset, STAND, 0))
        r['Spine'] = euler(x=5 + .4 * breath, z=-roll)
        r['Chest'] = euler(x=7 + .8 * breath, y=talk * wave(p, (3, 1, .2)))
        r['UpperChest'] = euler(x=8 + .5 * breath)
        r['Neck'] = euler(x=9)
        r['RightShoulder'] = euler(z=-2 - 1.2 * breath)
        r['LeftShoulder'] = euler(z=2 + 1.2 * breath)
        r['RightUpperArm'] = euler(x=-24 + wave(p, (1., 2, .1)), y=8, z=-4)
        r['RightLowerArm'] = euler(x=-66 + wave(p, (1.5, 2, .3)), y=42)
        r['RightHand'] = euler(x=-8)
        r['RightMiddleProximal'] = euler(z=38)
        up = talk * smooth(2.2 * math.sin(math.pi * p))
        r['LeftUpperArm'] = euler(x=-16 - 22 * up + talk * wave(p, (3, 3, 0)), z=4 + 6 * up)
        r['LeftLowerArm'] = euler(x=-14 - 52 * up + talk * up * wave(p, (12, 4, .1)), y=-16 * up)
        r['LeftHand'] = euler(z=-10 * up, x=-14 * up)
        r['LeftMiddleProximal'] = euler(z=-24 + 14 * up + wave(p, (2.5, 9, 0)))
        r['Keys'] = euler(x=-8 + wave(p, (3, 2, .2)), z=wave(p, (4, 1, .4)))
        out.append((r, offset))
    return seconds, out, worst


def wear(r, p, lean):
    """He holds the hurt arm to his body and a flashlight in the other hand, and his keys swing."""
    r['RightShoulder'] = euler(z=-2)
    r['RightUpperArm'] = euler(x=-24 - lean * .15 + wave(p, (3., 2, .1)), y=8, z=-4)
    r['RightLowerArm'] = euler(x=-66 + wave(p, (3., 2, .3)), y=42)
    r['RightHand'] = euler(x=-8)
    r['RightMiddleProximal'] = euler(z=38)
    r['LeftUpperArm'] = euler(x=-8 - lean * .6 + wave(p, (4., 1, .25)), z=5)
    hips = math.degrees(math.asin(r['Hips'][2, 1]))
    r['LeftLowerArm'] = euler(x=-80 - lean * .4 - hips + wave(p, (3., 2, .1)), y=-10)                      # keeps it level
    r['LeftMiddleProximal'] = euler(z=-62)
    r['Keys'] = euler(x=-r_leg(r) * .5 + wave(p, (9, 2, .2)), z=wave(p, (7, 1, .4)))


def r_leg(r):
    """How far his right thigh is up, in degrees. The keys hang on that side."""
    return max(0., -math.degrees(math.asin(r['RightUpperLeg'][2, 1])))


# Idle and Talk belong to the guard at his desk. The rest is for whoever plays him, who stands with Stand.
walks = human.Moves(legs, .89, 9., wear).takes()
walks['Stand'] = walks.pop('Idle')
takes = {'Idle': standing(6., 0, 48), 'Talk': standing(5., 1, 60), **walks}
animations = {}
print(f'{m.count} triangles + {cap.count} in the cap, {len(sk.names)} bones')
rest = np.vstack([skin(q, sk, {}, (0, 0, 0)) for q in (m, cap)])
print(f'rest: height {rest[:, 1].max():.3f}  width {np.ptp(rest[:, 0]):.3f}  lowest {rest[:, 1].min():.3f}  LED {np.round(LED_AT - sk.pivot[sk.index["LeftShoulder"]], 3)}')
for title, (seconds, frames, worst) in takes.items():
    animations[title] = (seconds, frames)
    v = [skin(m, sk, r, o) for r, o in frames[::6]]
    print(f'{title:6} top {max(q[:, 1].max() for q in v):.2f}  lowest {min(q[:, 1].min() for q in v):+.3f}  leg stretch {worst * 1000:.0f} mm')

os.makedirs(os.path.dirname(OUT), exist_ok=True)
write_glb(OUT, 'Pedro', {'Pedro': m, 'Cap': cap}, sk, animations, {
    'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}},
    'metal': {'name': 'Metal', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .4}},
    'lamp': {'name': 'Lamp', 'emissiveFactor': [1, .23, .19], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}}, free=('Head', 'Jaw'))
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
