"""Builds assets/characters/stalker/stalker.glb, the parasite amalgam of sheet 04: a hunched body of wet black flesh with
its ribs outside, that has swallowed a gown, a strap and surgical tubing. The right arm ends in three snares, the left in a
blade. It stands 2.15 m tall, and crawls on all fours over floors, walls and ceilings.

    python3 tools/build_stalker.py        (needs numpy)

This overwrites the .glb. Stop using it once the model is edited by hand in Blender.
"""
import math
import os

import numpy as np

from charkit import Mesh, Skeleton, blend, euler, rgb, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'stalker', 'stalker.glb')
OIL, BASE, SHEEN, EYE, MAW, TONGUE, RIB, FANG, CLAW, TUBE, GOWN, STAIN, STRAP, STEEL, BAND = (
    '#0a0c10', '#10141a', '#3a4b5c', '#eef4fa', '#360b12', '#401620', '#98a3a8', '#a89f84', '#a7b0b0', '#b9ac84', '#5f7d72', '#5a2624', '#5b3a22', '#8e9ba8', '#cfcaba')

V = lambda *p: np.array(p, float)
SIDES = (('Left', 1), ('Right', -1))
GAUZE, GAUZE_STAIN = '#77705f', '#46291f'
SNARES, SNARE_BONES, WISP_BONES = 3, 5, 3

# ---------------------------------------------------------------- bones
bones = [('Hips', None, (0, 1.00, -.04)), ('Spine', 'Hips', (0, 1.16, -.03)), ('Chest', 'Spine', (0, 1.36, -.03)), ('UpperChest', 'Chest', (0, 1.60, -.02)),
         ('Neck', 'UpperChest', (0, 1.84, .08)), ('Head', 'Neck', (0, 1.84, .18)), ('Jaw', 'Head', (0, 1.775, .20))]
TONGUE_AT = [V(0, 1.725, .36), V(.004, 1.700, .52), V(.012, 1.60, .60), V(-.014, 1.46, .61), V(.004, 1.33, .64), V(.014, 1.22, .66)]
for i in range(4):
    bones.append((f'Tongue{i + 1}', f'Tongue{i}' if i else 'Jaw', TONGUE_AT[i]))
for side, s in SIDES:
    bones += [(side + 'Shoulder', 'UpperChest', (s * .14, 1.84, -.03)), (side + 'UpperArm', side + 'Shoulder', (s * .43, 1.80, -.02)),
              (side + 'LowerArm', side + 'UpperArm', (s * .60, 1.36, -.06)), (side + 'Hand', side + 'LowerArm', (s * .64, .96, .02))]
snare_at = []
for i in range(SNARES):
    a = i - 1
    line = [V(-.64 + a * .045, .93, .02 + (.03 if i == 1 else 0)), V(-.66 + a * .10, .76, .05), V(-.65 + a * .125, .58, .02), V(-.67 + a * .12, .40, .06), V(-.65 + a * .14, .23, .03), V(-.66 + a * .15, .07, .08)]
    snare_at.append(line)
    for j in range(SNARE_BONES):
        bones.append((f'Snare{i + 1}{j + 1}', f'Snare{i + 1}{j}' if j else 'RightHand', line[j]))
for side, s in SIDES:
    bones += [(side + 'UpperLeg', 'Hips', (s * .16, .97, -.02)), (side + 'LowerLeg', side + 'UpperLeg', (s * .24, .55, .09)),
              (side + 'Foot', side + 'LowerLeg', (s * .25, .10, -.06)), (side + 'Toes', side + 'Foot', (s * .27, .04, .08))]
# Where a wisp grows, which way, how long, on which bone.
WISPS = [((-.30, 2.02, -.16), (-.7, .7, -.35), .42, 'UpperChest'), ((-.05, 2.11, -.20), (-.2, .8, -.6), .30, 'UpperChest'), ((.26, 2.04, -.18), (.6, .7, -.45), .44, 'UpperChest'),
         ((-.46, 1.78, -.12), (-.8, .25, -.5), .40, 'UpperChest'), ((.46, 1.76, -.14), (.8, .2, -.55), .36, 'UpperChest'), ((.10, 1.62, -.31), (.25, .1, -1), .46, 'Chest'),
         ((-.14, 1.42, -.26), (-.4, -.1, -1), .40, 'Chest'), ((.12, 1.12, -.18), (.3, -.3, -1), .34, 'Hips')]
wisp_at = []
for i, (at, way, long, bone) in enumerate(WISPS):
    way = V(*way) / np.linalg.norm(way)
    bend = np.cross(way, (0, 1, 0)) * (.25 if i % 2 else -.25) + V(0, -.12, 0)
    line = [V(*at) + way * long * u + bend * long * 1.5 * u * u + np.cross(way, (.3, .2, 1)) * .05 * math.sin(u * 7 + i) for u in (-.12, .30, .62, 1.)]
    wisp_at.append(line)
    for j in range(WISP_BONES):
        bones.append((f'Wisp{i + 1}{j + 1}', f'Wisp{i + 1}{j}' if j else bone, line[j]))
sk = Skeleton(bones)
at_rest = lambda n: sk.pivot[sk.index[n]]
m = Mesh(seed=88, jitter=.05)
only = lambda b: {b: 1.}
UC, HD, JW = only('UpperChest'), only('Head'), only('Jaw')


# ---------------------------------------------------------------- weights
def along(*chain, soft=6):
    """Each point follows the bones it is nearest to. chain: (bone, from, to)."""
    def f(p):
        w = {}
        for name, a, b in chain:
            a, b = V(*a), V(*b)
            u = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            w[name] = w.get(name, 0) + (np.linalg.norm(p - a - (b - a) * u) + .012) ** -soft
        total = sum(w.values())
        return {k: v / total for k, v in w.items()}
    return f


def trunk(p):
    w = {'Hips': 1.}
    for name, y in (('Spine', 1.16), ('Chest', 1.36), ('UpperChest', 1.60)):
        w = blend(w, {name: 1.}, smooth((p[1] - y) / .16 + .5))
    return w


def chain_of(name, line, count):
    return [(f'{name}{j + 1}', line[j], line[j + 1]) for j in range(count)]


# ---------------------------------------------------------------- shapes
def flesh(line, radii, color, weights, n=9, flat=1., groove=.13, turns=3, sub=3, material='body', cap=True):
    """A limb through points, with a radius at each and grooves along it like wet muscle. flat < 1 makes it thinner from front to back."""
    line = [V(*p) for p in line]
    p = [2 * line[0] - line[1]] + line + [2 * line[-1] - line[-2]]
    spine, size = [], []
    for k in range(len(line) - 1):
        a, b, c, d = p[k:k + 4]
        for i in range(sub):
            u = i / sub
            spine.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
            size.append(radii[k] + (radii[k + 1] - radii[k]) * smooth(u))
    spine.append(line[-1]); size.append(radii[-1])
    side, loops = V(1, 0, 0), []
    for i, q in enumerate(spine):
        way = spine[min(i + 1, len(spine) - 1)] - spine[max(i - 1, 0)]
        way /= np.linalg.norm(way)
        side = side - way * (side @ way)
        if np.linalg.norm(side) < 1e-3:
            side = np.cross(way, (0, 0, 1.))
        side /= np.linalg.norm(side)
        up = np.cross(way, side)
        loops.append([q + size[i] * (1 + groove * math.cos(turns * a + i * .5)) * (side * math.cos(a) + up * flat * math.sin(a)) for a in (math.tau * k / n for k in range(n))])
    for j in range(len(spine) - 1):
        for i in range(n):
            k = (i + 1) % n
            tone = color(j / (len(spine) - 1), i / n) if callable(color) else color
            m.quad((loops[j][i], loops[j][k], loops[j + 1][k], loops[j + 1][i]), tone, weights, out_from=(spine[j] + spine[j + 1]) / 2, material=material)
    if cap:
        for j, nxt in ((0, 1), (-1, -2)):
            for i in range(n):
                m.tri((spine[j], loops[j][i], loops[j][(i + 1) % n]), color(0, 0) if callable(color) else color, weights, out_dir=spine[j] - spine[nxt], material=material)


def wet(streak=.5):
    """Black, with long streaks where the light would run."""
    return lambda u, a: rgb(BASE) + (rgb(SHEEN) - rgb(BASE)) * (streak * max(0, math.cos(math.tau * (a - .22) * 2)) ** 6) * (.6 + .4 * math.sin(u * 9))


def claw(at, way, long, wide, weights, color=CLAW, hook=(0, -1, 0)):
    at, way = V(*at), V(*way) / np.linalg.norm(way)
    m.tube([at, at + way * long * .5, at + way * long + V(*hook) * long * .35], wide, color, weights, n=4, sub=1, material='hard')


# ---------------------------------------------------------------- trunk: a hump higher than the head
BODY = [((0, .90, -.03), .15, .11, .13), ((0, .99, -.035), .19, .13, .15), ((0, 1.10, -.03), .165, .11, .14), ((0, 1.22, -.025), .185, .12, .16), ((0, 1.36, -.03), .245, .16, .20), ((0, 1.52, -.04), .315, .20, .245),
        ((0, 1.67, -.05), .385, .215, .27), ((0, 1.80, -.055), .430, .205, .275), ((0, 1.92, -.075), .390, .180, .255), ((0, 2.03, -.095), .290, .140, .210), ((0, 2.11, -.115), .170, .085, .135), ((0, 2.15, -.125), .050, .03, .05)]


def on_body(angle, y, out=0.):
    for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(BODY, BODY[1:]):
        if y <= c1[1] or c1 is BODY[-1][0]:
            t = max(0, (y - c0[1]) / (c1[1] - c0[1]))
            mix = lambda p, q: p + (q - p) * t
            s, k = math.sin(math.radians(angle)), math.cos(math.radians(angle))
            u, v = math.copysign(abs(s) ** (2 / 2.2), s), math.copysign(abs(k) ** (2 / 2.2), k)
            return V(u * (mix(w0, w1) + out), y, mix(c0[2], c1[2]) + v * ((mix(f0, f1) if k > 0 else mix(b0, b1)) + out))


def hide(j, a):
    front = a < 48 or a > 312
    if front and 3 <= j <= 6:
        return shade(MAW, -.35 - .12 * (j % 2))                          # between the ribs
    ridge = .30 if a in (190., 170.) else .45 * max(0, math.cos(math.radians(a * 3 + 40))) ** 5
    return rgb(BASE) + (rgb(SHEEN) - rgb(BASE)) * ridge


m.loft(BODY, hide, trunk, n=20, power=2.2)
for i in range(9):                                                      # the spine stands out under the skin
    y = 1.08 + i * .118
    c = on_body(180, y, -.012)
    m.box(c, (.050, .060, .075), shade(BASE, .10), trunk, turn=euler(x=-25 + i * 9), taper=.6)
for s in (-1, 1):                                                       # muscle from the neck over the shoulders
    flesh([(s * .05, 1.93, .10), (s * .24, 1.95, .06), (s * .42, 1.88, 0), (s * .50, 1.74, -.02)], (.07, .11, .115, .085), wet(.5),
          along(('UpperChest', (s * .05, 1.92, .1), (s * .30, 1.93, .04)), (('Left' if s > 0 else 'Right') + 'Shoulder', (s * .30, 1.9, 0), (s * .42, 1.85, 0)), (('Left' if s > 0 else 'Right') + 'UpperArm', (s * .47, 1.80, 0), (s * .52, 1.70, 0))), n=8)
for i in range(6):                                                      # ribs, grown through to the outside
    y = 1.30 + i * .078
    for s in (-1, 1):
        drop = .05 + .012 * i
        points = [on_body(s * a, y + drop * (1 - (a / 96) ** 2) * -1 + .02, o) for a, o in ((100, -.02), (78, .016), (54, .030), (30, .034), (9, .022))]
        m.tube(points, .021 - .0015 * abs(i - 3), shade(RIB, -.05 * (i % 2)), trunk, n=5, sub=2, material='glow')
veins = np.random.default_rng(4)
for i in range(9):                                                      # sinews over the back, from the spine round to the ribs
    y = 1.14 + i * .098
    for s in (-1, 1):
        a = [on_body(s * (180 - u), y + .09 * math.sin(u / 34 + i) + u * .0011 * (1 if i > 3 else -.4), .004) for u in (6, 24, 42, 60, 76)]
        m.tube(a, veins.uniform(.020, .034), shade(BASE, .10 * (i % 3)), trunk, n=4, sub=2)
for s in (-1, 1):                                                       # and down the belly and flanks
    for a0, a1, r0 in ((62, 34, .020), (84, 58, .026), (108, 80, .022)):
        m.tube([on_body(s * (a0 + (a1 - a0) * u), 1.40 - .36 * u, .006) for u in (0, .3, .6, 1)], r0, shade(BASE, .12), trunk, n=4, sub=2)
m.tube([on_body(0, 1.27, .012), on_body(0, 1.42, .020), on_body(0, 1.60, .020), on_body(0, 1.72, .010)], .020, shade(RIB, -.12), trunk, n=5, sub=2, material='glow')

# ---------------------------------------------------------------- neck and a low, long head
flesh([(0, 1.80, .02), (0, 1.86, .12), (0, 1.86, .22)], (.15, .115, .10), wet(.4), along(('UpperChest', (0, 1.8, 0), (0, 1.84, .06)), ('Neck', (0, 1.84, .08), (0, 1.85, .16)), ('Head', (0, 1.85, .2), (0, 1.85, .3))), n=10)
SKULL = [((0, 1.855, .12), .070, .060, .070), ((0, 1.868, .18), .120, .095, .085), ((0, 1.862, .27), .150, .108, .078), ((0, 1.845, .36), .148, .092, .064), ((0, 1.822, .45), .118, .066, .048), ((0, 1.800, .53), .078, .038, .032), ((0, 1.788, .58), .036, .016, .016)]
m.loft(SKULL, lambda j, a: rgb(BASE) + (rgb(SHEEN) - rgb(BASE)) * (.55 if a < 24 or a > 336 else .12 if a < 70 or a > 290 else 0), HD, n=16, power=2.1, axis='z')


def on_skull(angle, z, out=0.):
    """angle: degrees from the top, over his left."""
    for (c0, w0, u0, d0), (c1, w1, u1, d1) in zip(SKULL, SKULL[1:]):
        if z <= c1[2] or c1 is SKULL[-1][0]:
            t = np.clip((z - c0[2]) / (c1[2] - c0[2]), 0, 1)
            mix = lambda p, q: p + (q - p) * t
            s, k = math.sin(math.radians(angle)), math.cos(math.radians(angle))
            return V(math.copysign(abs(s) ** (2 / 2.1), s) * (mix(w0, w1) + out), mix(c0[1], c1[1]) + math.copysign(abs(k) ** (2 / 2.1), k) * ((mix(u0, u1) if k > 0 else mix(d0, d1)) + out), z)


def eye(s, low, top, color=EYE):
    """A slit. low and top: (angle, z) along its two lids."""
    low, top = ([on_skull(s * a, z, .005) for a, z in line] for line in (low, top))
    for k in range(len(low) - 1):
        m.quad((low[k], low[k + 1], top[k + 1], top[k]), color, HD, out_dir=(s, .6, .6), material='glow')


# No two are alike. On his right one is cut open, with two small ones behind it. On his left one shines through old gauze.
eye(-1, [(43, .478), (60, .444), (73, .400), (76, .352)], [(38, .470), (44, .436), (54, .394), (70, .346)])
eye(-1, [(76, .336), (87, .316), (88, .292)], [(73, .332), (77, .310), (85, .288)])
eye(-1, [(56, .322), (66, .304), (68, .280)], [(53, .318), (55, .298), (64, .276)])
m.tube([on_skull(-a, z, .006) for a, z in ((31, .488), (37, .425), (47, .370), (50, .330), (50, .285))], .012, OIL, HD, n=4, sub=1)     # a heavy brow
eye(1, [(52, .432), (68, .402), (72, .366)], [(44, .424), (50, .392), (66, .360)], shade(EYE, -.35))
for k, (z0, z1, tilt) in enumerate(((.405, .462, 16), (.338, .398, 5), (.268, .330, -9))):     # the gauze: three turns, torn on his right
    for i in range(9):
        a0, a1 = -26 + i * 14, -12 + i * 14
        if k == 1 and i == 5:
            continue                                                    # a tear, over the eye
        lift = .010 + .003 * k
        q = [on_skull(a, np.clip(z + tilt * .0009 * (a - 40) / 14 + (.010 if i == 0 else 0) * (1 if j < 2 else -1), .13, .57), lift) for j, (a, z) in enumerate(((a0, z0), (a1, z0), (a1, z1), (a0, z1)))]
        m.quad(q, GAUZE_STAIN if (k, i) in ((1, 4), (0, 5), (1, 6), (2, 5)) else shade(GAUZE, -.12 * (k == 1)), HD, out_dir=(q[0] + q[2]) / 2 - V(0, 1.84, .33), material='hard')
m.ribbon([on_skull(96, .30, .012), V(.165, 1.76, .27), V(.150, 1.66, .25), V(.172, 1.56, .27)], .040, shade(GAUZE, -.2), HD, lambda p: (1, 0, .3), .004)      # a loose end hangs down
for i in range(6):                                                      # staples over a seam on the skull
    z = .17 + i * .030
    m.tube([on_skull(-13, z, .001), on_skull(-12, z, .009), on_skull(2, z + .004, .009), on_skull(3, z + .004, .001)], .0034, STEEL, HD, n=3, sub=1, material='hard')
m.tube([on_skull(-5, z, .001) for z in (.15, .20, .26, .31, .34)], .005, MAW, HD, n=3, sub=1)

JAW = [((0, 1.775, .17), .085, .030, .050), ((0, 1.745, .25), .125, .022, .055), ((0, 1.712, .34), .122, .016, .052), ((0, 1.690, .43), .094, .014, .042), ((0, 1.682, .50), .056, .012, .030), ((0, 1.682, .54), .022, .008, .012)]
m.loft(JAW, lambda j, a: shade(MAW, -.2) if a < 55 or a > 305 else BASE, JW, n=14, power=2.2, axis='z')
flesh([(0, 1.800, .16), (0, 1.775, .30), (0, 1.768, .46)], (.075, .085, .045), shade(MAW, -.35), HD, n=8, flat=.42, groove=0)      # the roof of the mouth
for s in (-1, 1):                                                       # torn cheeks: strings of skin
    for z, w in ((.205, .015), (.235, .010), (.262, .007)):
        a, b = V(s * .128, 1.835, z), V(s * .112, 1.735, z + .015)
        m.tube([a, (a + b) / 2 + (s * .012, 0, 0), b], w, BASE, along(('Head', a, a + (0, .02, 0)), ('Jaw', b, b - (0, .02, 0)), soft=3), n=4, sub=1)
R = np.random.default_rng(88)
for s in (-1, 1):                                                       # crooked needles, not a neat row
    for i in range(9):
        u = (i + .5) / 9
        z, x = .275 + .285 * u, s * (.132 - .108 * u ** 1.9)
        long = (.050 + .030 * math.sin(u * 3)) * R.uniform(.65, 1.2)
        root = V(x, 1.800 - .030 * u, z)
        m.spike([root + (-.0085, 0, 0), root + (.0085, 0, 0), root + (0, .004, -.013)], root + V(-s * .012 + R.uniform(-.006, .006), -long, .012 + R.uniform(-.01, .01)), shade(FANG, -.25 * R.random()), HD)
        if i % 4 != 3:
            u = (i + .8) / 9.6
            z, x = .27 + .255 * u, s * (.108 - .084 * u ** 1.9)
            root = V(x, 1.752 - .066 * u, z)
            m.spike([root + (-.008, 0, 0), root + (.008, 0, 0), root + (0, -.004, -.012)], root + V(-s * .006, long * .85, .004 + R.uniform(-.008, .008)), shade(FANG, -.30 * R.random()), JW)
flesh(TONGUE_AT, (.028, .030, .026, .021, .015, .005), lambda u, a: shade(TONGUE, .18 * (a < .3) - .15), along(('Jaw', (0, 1.74, .25), (0, 1.73, .34)), *chain_of('Tongue', TONGUE_AT[:4] + [TONGUE_AT[5]], 4)), n=6, flat=.55, groove=.05, sub=2)

# ---------------------------------------------------------------- arms
for side, s in SIDES:
    up, low, hand = (at_rest(side + n) for n in ('UpperArm', 'LowerArm', 'Hand'))
    W = along((side + 'Shoulder', at_rest(side + 'Shoulder'), up + (-s * .05, .03, 0)), (side + 'UpperArm', up, low), (side + 'LowerArm', low, hand), (side + 'Hand', hand, hand - (0, .10, 0)))
    flesh([up + (-s * .06, .05, 0), up + (s * .02, -.04, 0), (up + low) / 2 + (s * .02, .02, -.01), low + (0, .06, 0), low], (.10, .118, .088, .070, .064), wet(.8), W, n=10)
    flesh([low + (0, .03, 0), low + (s * .012, -.08, .012), (low + hand) / 2, hand + (0, .06, 0), hand], (.060, .080, .072, .050, .046), wet(.8), W, n=10)
    flesh([low + (0, .05, -.05), low + (0, 0, -.085), low + (0, -.06, -.05)], (.030, .036, .020), BASE, only(side + 'LowerArm'), n=5, sub=1)          # the elbow is a spur
    # Tubing that the flesh has grown over.
    m.tube([up + (s * .02, .03, .10), (up + low) / 2 + (s * .055, .03, .075), low + (s * .055, .06, .035), low + (-s * .03, -.03, .075), (low + hand) / 2 + (s * .02, 0, .075)], .015, TUBE, W, n=6, sub=3, material='hard')
# Right: a cuff, an old wristband, and three snares with hooks.
hand = at_rest('RightHand')
flesh([hand + (0, .09, -.012), hand + (0, .02, 0), hand - (0, .05, 0)], (.052, .066, .058), wet(.4), only('RightHand'), n=9, sub=2)
m.loft([((-.632, 1.055, -.002), .066, .066, .066), ((-.629, 1.100, -.010), .068, .068, .068)], BAND, only('RightLowerArm'), n=10, caps=(False, False), material='hard')
for i, line in enumerate(snare_at):
    W = along(('RightHand', line[0] + (0, .06, 0), line[0]), *chain_of(f'Snare{i + 1}', line, SNARE_BONES))
    flesh([line[0] + (0, .05, 0)] + line, (.030, .031, .027, .024, .020, .016, .008), wet(.6), W, n=6, sub=2, groove=.10)
    tip = line[-1]
    for a in (0, 120, 240):
        d = V(math.sin(math.radians(a)), 0, math.cos(math.radians(a)))
        claw(tip + d * .005 + (0, .015, 0), d * .75 + (0, -.6, 0), .055, .0075, only(f'Snare{i + 1}5'), hook=tuple(-d * .6 - (0, .5, 0)))
# Left: the forearm runs out into a blade.
hand = at_rest('LeftHand')
EDGE = [(1.20, .050, .060), (1.05, .062, .095), (.90, .050, .120), (.70, .040, .135), (.48, .032, .128), (.28, .022, .095), (.10, .004, .020)]
W = along(('LeftLowerArm', (.62, 1.25, 0), (.64, 1.08, 0)), ('LeftHand', (.64, .93, .02), (.66, .1, .06)))
rows = []
for y, thick, deep in EDGE:                                             # thick back, thin edge to the front
    c = V(.625 + (1.2 - y) * .035, y, -.03 + (1.2 - y) * .05)
    rows.append([c + (0, 0, -deep * .62), c + (thick * .55, 0, -deep * .25), c + (thick * .28, 0, deep * .45), c + (0, -.01, deep), c + (-thick * .28, 0, deep * .45), c + (-thick * .55, 0, -deep * .25)])
for a, b in zip(rows, rows[1:]):
    mid = (sum(a) + sum(b)) / 12
    for i in range(6):
        k = (i + 1) % 6
        m.quad((a[i], a[k], b[k], b[i]), shade(SHEEN, .10) if i in (2, 3) else shade(OIL, .06), W, out_from=mid, material='blade')
for i in range(6):
    m.tri((sum(rows[0]) / 6, rows[0][i], rows[0][(i + 1) % 6]), OIL, W, out_dir=(0, 1, 0), material='blade')
for y, z in ((.86, .08), (.66, .11), (.44, .115)):                      # notches: it breaks boards with this
    c = V(.625 + (1.2 - y) * .035, y, -.03 + (1.2 - y) * .05 + z)
    m.spike([c + (-.010, .025, -.01), c + (.010, .025, -.01), c + (0, -.03, -.012)], c + (0, .012, .055), shade(SHEEN, .25), only('LeftHand'))

# ---------------------------------------------------------------- legs with three claws
for side, s in SIDES:
    hip, knee, ankle, toes = (at_rest(side + n) for n in ('UpperLeg', 'LowerLeg', 'Foot', 'Toes'))
    W = along(('Hips', hip + (-s * .10, .10, 0), hip + (-s * .02, .06, 0)), (side + 'UpperLeg', hip, knee), (side + 'LowerLeg', knee, ankle), (side + 'Foot', ankle, toes))
    flesh([hip + (-s * .03, .06, -.01), hip + (s * .015, -.06, .01), (hip + knee) / 2 + (s * .012, .02, -.012), knee + (0, .05, -.01), knee], (.105, .118, .100, .070, .062), wet(.8), W, n=10)
    flesh([knee + (0, .03, .005), knee + (0, -.05, -.015), (knee + ankle) / 2 + (0, .05, -.045), ankle + (0, .08, -.005), ankle], (.056, .068, .068, .040, .044), wet(.8), W, n=10)
    F = along((side + 'Foot', ankle, toes), (side + 'Toes', toes, toes + (s * .02, -.01, .14)))
    flesh([ankle + (0, .01, -.05), ankle + (0, -.03, .02), toes + (0, -.005, .02)], (.030, .056, .050), BASE, F, n=8, flat=.7, sub=2)
    for a in (-26, 4, 34):
        d = V(math.sin(math.radians(a * s)), 0, math.cos(math.radians(a * s)))
        root = toes + (0, -.008, .01)
        flesh([root, root + d * .075 + (0, .012, 0), root + d * .14 + (0, -.006, 0)], (.030, .026, .016), BASE, F, n=6, sub=1)
        claw(root + d * .13 + (0, -.002, 0), d + V(0, .05, 0), .075, .015, only(side + 'Toes'), color='#1b222a', hook=(0, -.5, 0))
m.tube([(.20, .90, .10), (.30, .78, .09), (.21, .64, .16), (.30, .52, .13), (.25, .40, .09)], .015, TUBE, along(('LeftUpperLeg', at_rest('LeftUpperLeg'), at_rest('LeftLowerLeg')), ('LeftLowerLeg', at_rest('LeftLowerLeg'), at_rest('LeftFoot'))), n=6, sub=3, material='hard')

# ---------------------------------------------------------------- what it swallowed: a gown, a strap
HIP = lambda p: trunk(p)
m.loft([((0, 1.015, -.033), .196, .137, .158), ((0, 1.065, -.031), .186, .128, .152)], lambda j, a: shade(STRAP, -.12 * (int(a / 30) % 2)), HIP, n=18, caps=(False, False), power=2.2, material='hard')
m.box((-.035, 1.04, .108), (.066, .062, .012), STEEL, HIP, material='hard')
m.box((-.035, 1.04, .114), (.040, .036, .010), OIL, HIP)
m.ribbon([(.07, 1.04, .102), (.11, .95, .115), (.12, .82, .13), (.15, .70, .14)], .034, STRAP, along(('Hips', (.07, 1.04, .1), (.1, .97, .1)), ('LeftUpperLeg', (.12, .85, .1), (.15, .7, .12))), lambda p: (.2, 0, 1), .012)


def rag(a0, a1, ends, side, stain=None):
    """Torn cloth from the strap down over one thigh. ends: how low each corner hangs."""
    s = 1 if side == 'Left' else -1
    count = len(ends) - 1
    leg = along(('Hips', (s * .1, 1.05, 0), (s * .12, .99, 0)), (side + 'UpperLeg', at_rest(side + 'UpperLeg'), at_rest(side + 'LowerLeg')), soft=3)
    grid = []
    for k in range(4):
        row = []
        for i, end in enumerate(ends):
            y = 1.035 + (end - 1.035) * k / 3
            p = on_body(a0 + (a1 - a0) * i / count, max(y, .99), .016 + .045 * smooth((1.03 - y) / .4) + .012 * (i % 2))
            p[1] = y
            row.append(p)
        grid.append(row)
    for k in range(3):
        for i in range(count):
            tone = STAIN if stain and (k, i) in stain else shade(GOWN, -.30 - .12 * k - .08 * (i % 2))
            q = (grid[k][i], grid[k][i + 1], grid[k + 1][i + 1], grid[k + 1][i])
            m.quad(q, tone, leg, out_dir=q[0] * (1, 0, 1))


rag(-72, -8, (.70, .50, .62, .44, .80), 'Right', {(1, 1), (1, 2), (0, 2), (2, 1)})
rag(28, 80, (.86, .74, .82), 'Left')
rag(130, 205, (.80, .58, .72, .52, .84), 'Right', {(2, 2)})
for i, line in enumerate(wisp_at):
    parent = WISPS[i][3]
    flesh(line, (.017, .012, .008, .002), wet(.5), along((parent, line[0] - (line[1] - line[0]) * .4, line[0]), *chain_of(f'Wisp{i + 1}', line, WISP_BONES)), n=5, sub=2, groove=0, cap=False)
m.soften('body')
m.soften('hard', 50)


# ---------------------------------------------------------------- movement
def frame(way, pole):
    way = way / np.linalg.norm(way)
    n = pole - way * (pole @ way)
    n /= np.linalg.norm(n)
    return np.column_stack((way, n, np.cross(way, n)))


def limb(r, offset, upper, lower, end, target, pole, turn, rest_pole):
    """Two bones reach for a point. pole: where the joint between them points to. turn: how the hand or foot lies in the room."""
    pose = sk.pose(r, offset)
    root, parent = pose[sk.index[upper]][1], pose[sk.parent[sk.index[upper]]][0]
    a, b, c = at_rest(upper), at_rest(lower), at_rest(end)
    l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
    to = np.asarray(target, float) - root
    d = np.linalg.norm(to)
    miss = max(0, d - (l1 + l2) * .998)
    way = to / d
    d = np.clip(d, abs(l1 - l2) * 1.02 + .02, (l1 + l2) * .998)
    n = np.asarray(pole, float) - way * (np.asarray(pole, float) @ way)
    n /= np.linalg.norm(n)
    k = (l1 * l1 + d * d - l2 * l2) / (2 * d)
    joint = way * k + n * math.sqrt(max(0, l1 * l1 - k * k))
    w1 = frame(joint, n) @ frame(b - a, V(*rest_pole)).T
    w2 = frame(way * d - joint, n) @ frame(c - b, V(*rest_pole)).T
    r[upper] = parent.T @ w1
    r[lower] = w1.T @ w2
    r[end] = w2.T @ turn
    return miss


def body(hips, pitch, bend, look, roll=0., yaw=0., jaw=8., tilt=0.):
    """pitch: degrees the hips lean forward. bend: how much farther the back does. look: degrees the head is lifted against that."""
    r = {'Hips': euler(x=pitch, z=roll, y=yaw)}
    for name, share in (('Spine', .3), ('Chest', .35), ('UpperChest', .35)):
        r[name] = euler(x=bend * share, z=-roll * share * 1.2, y=-yaw * share * 1.6)
    r['Neck'] = euler(x=-look * .5, y=yaw * .3)
    r['Head'] = euler(x=-look * .5, y=yaw * .3, z=tilt)
    r['Jaw'] = euler(x=jaw)
    return r, V(*hips) - at_rest('Hips')


def pace(speed, cycle, stance, front, lift):
    """phase -> (forward, up) of a hand or foot. On the ground it moves back at exactly the speed, so it does not slide."""
    travel = speed * cycle * stance

    def at(p):
        p %= 1
        if p <= stance:
            return front - travel * p / stance, 0.
        u = (p - stance) / (1 - stance)
        v = -speed * cycle * (1 - stance) * .5
        return ((2 * u ** 3 - 3 * u * u + 1) * (front - travel) + (u ** 3 - 2 * u * u + u) * v + (3 * u * u - 2 * u ** 3) * front + (u ** 3 - u * u) * v), lift * math.sin(math.pi * u) ** 1.3
    return at


ANKLE, WRIST = .10, .075
S = lambda x: math.sin(math.tau * x)
PALM = euler(y=-18) @ euler(x=-93)                                      # the snares lie ahead on the ground
FOLDED = euler(y=26) @ euler(x=98)                                      # the blade lies back along the ground, out of the way


def snares(r, spread, curl, p=0., wave=0.):
    for i in range(SNARES):
        for j in range(SNARE_BONES):
            r[f'Snare{i + 1}{j + 1}'] = euler(x=curl * (1 if j else .3) + wave * S(p + i / 3 - j * .13), z=(i - 1) * (spread if j == 0 else -spread * .28) + wave * .6 * S(p * 1 + i * .4 - j * .1))


def crawling(speed, cycle, stance, hips, pitch, bend, look, front, back, wide, narrow, lift, order, bob=.012, sway=5., jaw=8., flex=0., frames=24):
    """order: when each hand and foot lands, as a part of the cycle: left hand, right hand, left foot, right foot."""
    out, worst = [], 0
    fore, rear = pace(speed, cycle, stance, front, lift), pace(speed, cycle, stance, back, lift * .8)
    for i in range(frames + 1):
        p = i / frames
        f = flex * S(p + .1)
        r, offset = body((.02 * S(p), hips + bob * S(2 * p + .1), -.62), pitch + f * .4, bend - f, look + f * .6, roll=sway * S(p + .05), yaw=sway * .8 * S(p + .3), jaw=jaw + 4 * S(p * 2), tilt=0)
        for side, s, a, b in (('Left', 1, order[0], order[2]), ('Right', -1, order[1], order[3])):
            z, y = fore(p + a)
            worst = max(worst, limb(r, offset, side + 'UpperArm', side + 'LowerArm', side + 'Hand', (s * wide, WRIST + y, z), (s * .75, 1, -.1), FOLDED if s > 0 else PALM, (s * .3, 0, -1)))
            z, y = rear(p + b)
            worst = max(worst, limb(r, offset, side + 'UpperLeg', side + 'LowerLeg', side + 'Foot', (s * narrow, ANKLE + y, z), (s * .8, 1, .15), euler(y=s * 32) @ euler(x=y * 150), (s * .15, 0, 1)))
        snares(r, 13, 0, p, 7)
        out.append((r, offset))
    return cycle, out, worst


def lashing(chase, beats=4):
    """It runs on as in the chase, on three limbs. The right arm goes back, throws the snares after 0.45 s and holds them."""
    cycle, run, worst = chase
    seconds = cycle * beats
    keys = ((0, (-.52, .30, .50, -60)), (.26, (-.66, 1.02, .02, 30)), (.45, (-.34, .92, 1.02, -88)), (.60, (-.38, .82, .92, -84)), (1.50, (-.38, .82, .92, -84)), (seconds, (-.52, .30, .50, -80)))
    out = []
    for i in range(len(run) * beats - beats + 1):
        r, offset = run[i % (len(run) - 1)]
        r, s = dict(r), i / (len(run) - 1) * cycle
        for (a, x), (b, y) in zip(keys, keys[1:]):
            if a <= s <= b + 1e-9:
                k = smooth((s - a) / (b - a))
                hand = [u + (v - u) * k for u, v in zip(x, y)]
        worst = max(worst, limb(r, offset, 'RightUpperArm', 'RightLowerArm', 'RightHand', hand[:3], (-.75, 1, -.1), euler(y=-10) @ euler(x=hand[3]), (-.3, 0, -1)))
        out.append((r, offset))
    return seconds, out, worst


def clinging(seconds=4., frames=40):
    """Flat on the ground or on the ceiling, breathing, the head going from side to side."""
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        r, offset = body((0, .40 + .012 * S(p), -.62), 82, -8, 78, jaw=6 + 5 * S(p), tilt=9 * S(p), yaw=3 * S(p + .2))
        for side, s, z, back in (('Left', 1, .48, -.70), ('Right', -1, .66, -.52)):
            worst = max(worst, limb(r, offset, side + 'UpperArm', side + 'LowerArm', side + 'Hand', (s * .60, WRIST, z), (s * .75, 1, -.1), FOLDED if s > 0 else PALM, (s * .3, 0, -1)))
            worst = max(worst, limb(r, offset, side + 'UpperLeg', side + 'LowerLeg', side + 'Foot', (s * .52, ANKLE, back), (s * .8, 1, .15), euler(y=s * 32), (s * .15, 0, 1)))
        snares(r, 15, 0, p, 9)
        out.append((r, offset))
    return seconds, out, worst


def striking(seconds=.95, frames=28):
    """From all fours it rears up, the blade goes back over the shoulder and comes down ahead, the snares reach out."""
    def at(p, *keys):
        for (a, x), (b, y) in zip(keys, keys[1:]):
            if p <= b:
                k = smooth((p - a) / (b - a))
                return [u + (v - u) * k for u, v in zip(x, y)]
        return list(keys[-1][1])
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        hips, back, pitch, look, jaw = at(p, (0, (.44, -.60, 78, 74, 14)), (.34, (.78, -.46, 38, 36, 30)), (.56, (.66, -.30, 56, 58, 34)), (.70, (.62, -.32, 60, 60, 24)), (1, (.44, -.60, 78, 74, 14)))
        r, offset = body((0, hips, back), pitch, -4, look, yaw=at(p, (0, (0,)), (.34, (16,)), (.56, (-14,)), (1, (0,)))[0], jaw=jaw)
        blade = at(p, (0, (.54, WRIST, .40, 98)), (.34, (.62, 1.62, -.02, 170)), (.56, (.22, .80, .74, 272)), (.70, (.10, .55, .62, 290)), (.86, (.40, .40, .50, 300)), (1, (.54, WRIST, .40, 458)))
        worst = max(worst, limb(r, offset, 'LeftUpperArm', 'LeftLowerArm', 'LeftHand', blade[:3], (.75, .6, -.3), euler(y=26 * (1 - min(1, p * 3))) @ euler(x=blade[3]), (.3, 0, -1)))
        reach = at(p, (0, (-.54, WRIST, .40, -93)), (.34, (-.50, .95, .30, -60)), (.56, (-.36, .90, .82, -84)), (1, (-.54, WRIST, .40, -93)))
        worst = max(worst, limb(r, offset, 'RightUpperArm', 'RightLowerArm', 'RightHand', reach[:3], (-.75, 1, -.1), euler(y=-18) @ euler(x=reach[3]), (-.3, 0, -1)))
        for side, s, z in (('Left', 1, -.42), ('Right', -1, -.10)):
            worst = max(worst, limb(r, offset, side + 'UpperLeg', side + 'LowerLeg', side + 'Foot', (s * .46, ANKLE, z), (s * .8, 1, .3), euler(y=s * 32), (s * .15, 0, 1)))
        snares(r, 12, -10 * S(p * .5), p, 8)
        out.append((r, offset))
    return seconds, out, worst


def standing(seconds=5., frames=50):
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        r, offset = body((.012 * S(p), .925 + .010 * S(2 * p), -.05), 7 + 1.5 * S(2 * p), 5 + 3 * S(2 * p + .1), 10 + 3 * S(p), roll=1.2 * S(p), jaw=5 + 7 * max(0, S(p)), tilt=8 * S(p + .3), yaw=2 * S(p))
        for side, s in SIDES:
            worst = max(worst, limb(r, offset, side + 'UpperLeg', side + 'LowerLeg', side + 'Foot', (s * .31, ANKLE, -.02 + s * .10), (s * .25, 0, 1), euler(y=s * 14), (s * .15, 0, 1)))
            r[side + 'UpperArm'] = euler(x=-15 + 3 * S(p + .1 * s), z=s * (6 + 2 * S(2 * p)))
            r[side + 'LowerArm'] = euler(x=-14 - 3 * S(p))
        r['LeftHand'] = euler(x=14)
        snares(r, 3, 0, p, 8)
        out.append((r, offset))
    return seconds, out, worst


def walking(speed=1.3, cycle=1.04, stance=.60, frames=30):
    """Upright and heavy, the blade dragging behind."""
    out, worst, at = [], 0, pace(speed, cycle, stance, .40, .10)
    for i in range(frames + 1):
        p = i / frames
        r, offset = body((.035 * S(p), .905 + .018 * S(2 * p + .1), -.05), 9, 7 + 3 * S(2 * p), 18, roll=-3.5 * S(p), yaw=7 * S(p + .25), jaw=8 + 5 * S(p), tilt=5 * S(p))
        for side, s, a in (('Left', 1, 0), ('Right', -1, .5)):
            z, y = at(p + a)
            heel = 26 * smooth((((p + a) % 1) - stance * .72) / (stance * .28)) * (((p + a) % 1) < stance) + 26 * (((p + a) % 1) >= stance) * (1 - smooth(((p + a) % 1 - stance) / (1 - stance) * 1.4))
            worst = max(worst, limb(r, offset, side + 'UpperLeg', side + 'LowerLeg', side + 'Foot', (s * .22, ANKLE + y + .13 * math.sin(math.radians(heel)), z + .05 * (1 - math.cos(math.radians(heel)))), (s * .2, 0, 1), euler(y=s * 10) @ euler(x=heel), (s * .15, 0, 1)))
            r[side + 'Toes'] = euler(x=-heel)
            r[side + 'UpperArm'] = euler(x=-14 - 13 * S(p + a + .27), z=s * 5)
            r[side + 'LowerArm'] = euler(x=-16)
        r['LeftHand'] = euler(x=34)
        snares(r, 4, 2, p, 9)
        out.append((r, offset))
    return cycle, out, worst


takes = {
    'Idle': standing(),
    'Walk': walking(),
    'Cling': clinging(),
    'Crawl': crawling(3.0, .50, .56, .42, 82, -8, 80, .80, -.22, .56, .50, .13, (0, .5, .56, .06)),
    'Chase': crawling(4.85, .46, .42, .47, 80, -10, 84, .78, -.16, .48, .44, .20, (0, .16, .52, .66), bob=.035, sway=4, jaw=22, flex=13),
    'Strike': striking(),
}
takes['Lash'] = lashing(takes['Chase'])
animations = {}
print(f'{m.count} triangles, {len(sk.names)} bones', {k: len(v) for k, v in m.tris.items()})
rest = skin(m, sk, {}, (0, 0, 0))
print(f'rest: height {rest[:, 1].max():.3f}  x {rest[:, 0].min():.3f} to {rest[:, 0].max():.3f}  lowest {rest[:, 1].min():.3f}')
for title, (seconds, frames, worst) in takes.items():
    animations[title] = (seconds, frames)
    v = [skin(m, sk, r, o) for r, o in frames[::max(1, len(frames) // 4)]]
    print(f'{title:6} top {max(q[:, 1].max() for q in v):.2f}  lowest {min(q[:, 1].min() for q in v):+.3f}  wide {max(np.ptp(q[:, 0]) for q in v):.2f}  from {min(q[:, 2].min() for q in v):.2f} to {max(q[:, 2].max() for q in v):.2f}  out of reach {worst * 1000:.0f} mm')

os.makedirs(os.path.dirname(OUT), exist_ok=True)
plain = lambda name: {'name': name, 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}
write_glb(OUT, 'Stalker', m, sk, animations, {k: plain(k.capitalize()) for k in ('body', 'glow', 'hard', 'blade')},
          free=[b[0] for b in bones if b[0].startswith(('Wisp', 'Tongue'))])
print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
