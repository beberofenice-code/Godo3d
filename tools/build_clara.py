"""Builds assets/characters/clara/clara.glb and fiona.glb: one woman, as on docs/sketches/craben/06_dr_clara.svg. Dr. Clara is
the pretty face, with bandaged fingers. Fiona is who stands in the mirrors, with an empty blanket in her arms.

    python3 tools/build_clara.py        (needs numpy)

This overwrites both. scripts/craben/clara.gd expects the takes by their names. Fiona is 1.63 m: her scene makes her smaller.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb
from human import arm, foot, limb, trunk

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'clara')
only = lambda b: {b: 1.}
UC, HD = only('UpperChest'), only('Head')
WOMAN = {
    'clara': dict(skin='#c2a088', hair='#17131a', top='#aeaa9f', skirt='#2c3a55', leg='#2b2832', shoe='#19161b', inner='#7f9ab3', lip='#9c3b3a', brow='#1b161c', eye='#2c1d18', under=-.06),
    'fiona': dict(skin='#b39a87', hair='#120f13', top='#5f4a55', skirt='#4a4537', leg='#a58d7b', shoe='#3d2a22', inner='#40333b', lip='#6d4a45', brow='#171216', eye='#8e1f1c', under=-.55),
}


def gown(p):
    """Below the hips it goes with the legs."""
    side = max(-1., min(1., p[0] / .10))
    low = .75 * smooth((.95 - p[1]) / .28)
    w = blend(trunk(p), only('LeftUpperLeg'), low * (1 + side) / 2)
    return blend(w, only('RightUpperLeg'), low * (1 - side) / 2 / max(.15, 1 - low * (1 + side) / 2))


def hair_weights(p):
    """Long hair hangs from her head and lies on her shoulders."""
    return blend(HD, UC, .85 * smooth((1.52 - p[1]) / .20))


def build(who, well=None, hurt=None, blanket=None):
    """well: neat, in a long coat, like Dr. Clara. hurt: with bandaged fingers. blanket: with the empty one in her arms. Without
    them it goes by who."""
    c, clara = WOMAN[who], who == 'clara' if well is None else well
    hurt, blanket = clara if hurt is None else hurt, not clara if blanket is None else blanket
    m = Mesh(seed=1012 if clara else 908)

    # ------------------------------------------------------------ legs, shoes, skirt
    for side, s in (('Left', 1), ('Right', -1)):
        L, F = limb(side), foot(side)
        m.loft([((s * .092, .80, 0), .078, .086, .096), ((s * .104, .69, 0), .066, .074, .080), ((s * .114, .545, 0), .051, .058, .056), ((s * .118, .485, .002), .049, .060, .053),
                ((s * .120, .42, 0), .047, .053, .061), ((s * .123, .33, -.004), .047, .048, .067), ((s * .127, .20, -.006), .038, .040, .046), ((s * .127, .10, -.008), .035, .040, .042)],
               lambda j, a: shade(c['leg'], .09 if a < 50 or a > 310 else -.10), L, n=9)
        m.loft([((s * .129, .052, -.072), .034, .040, .028), ((s * .129, .055, -.03), .042, .050, .030), ((s * .130, .046, .04), .046, .036, .026), ((s * .132, .036, .10), .048, .022, .020), ((s * .132, .030, .150), .030, .013, .014)],
               lambda j, a: shade(c['shoe'], .20 if a < 50 or a > 310 else 0), F, n=8, axis='z')
        m.box((s * .129, .018, -.062), (.044, .036, .040), shade(c['shoe'], -.3), F)
    low = .50 if clara else .39
    wide = .0 if clara else .035
    m.loft([((0, low, 0), .172 + wide, .118 + wide, .130 + wide), ((0, .62, 0), .176 + wide * .6, .118 + wide * .6, .132 + wide * .6), ((0, .78, 0), .180, .114, .130), ((0, .90, 0), .172, .104, .122), ((0, 1.02, 0), .138, .088, .096)],
           lambda j, a: shade(c['skirt'], -.12 * (int(a / 12) % 2) - (.10 if j == 0 else 0)), gown, n=30 if not clara else 16, caps=(False, False))
    if not clara:                                                                                           # her hem is worn away
        for i in range(24):
            a0, a1 = math.tau * i / 24, math.tau * (i + 1) / 24
            at = lambda a, y: np.array([(.172 + wide) * math.sin(a), y, (.122 + wide) * math.cos(a)])
            m.tri((at(a0, low + .002), at(a1, low + .002), at((a0 + a1) / 2, low - .022 - .018 * (i * 5 % 3))), shade(c['skirt'], -.22), gown, out_dir=at(a0, 0))

    # ------------------------------------------------------------ blouse and coat, or her cardigan
    m.loft([((0, 1.24, 0), .140, .100, .094), ((0, 1.32, -.004), .150, .098, .098), ((0, 1.41, -.01), .122, .078, .088), ((0, 1.475, -.012), .056, .050, .056)], lambda j, a: shade(c['inner'], -.1 if 60 < a < 300 else .04), trunk, n=12)
    body = ([((0, .575, 0), .200, .138, .150), ((0, .70, 0), .194, .128, .144)] if clara else []) + [((0, .84, 0), .186, .118, .134), ((0, .95, 0), .168, .104, .118), ((0, 1.05, 0), .144, .096, .100), ((0, 1.15, -.002), .150, .104, .100),
            ((0, 1.25, -.004), .164, .122, .108), ((0, 1.33, -.006), .168, .114, .112), ((0, 1.40, -.010), .162, .092, .108), ((0, 1.445, -.012), .124, .072, .092), ((0, 1.478, -.014), .070, .056, .068)]
    first = len(body) - 9
    dye = lambda j, a: shade(c['top'], (.05 if j - first >= 6 else 0) - (.09 if 70 < a < 110 or 250 < a < 290 else 0) - (.05 if 110 < a < 250 else 0) - (.05 * (int(a / 20) % 2) if j < first + 1 else 0))
    split = first + 5
    m.loft(body[:split + 1], dye, gown, n=20, power=2.4, caps=(False, False))
    m.loft(body[split:], lambda j, a: dye(j + split, a), trunk, n=18, power=2.4, arc=(20, 340))

    def surface(x, y, extra=.0, back=False):
        for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(body, body[1:]):
            if y <= c1[1] or c1 is body[-1][0]:
                t = min(1, max(0, (y - c0[1]) / (c1[1] - c0[1])))
                w, d, cz = w0 + (w1 - w0) * t, (b0 + (b1 - b0) * t if back else f0 + (f1 - f0) * t), c0[2] + (c1[2] - c0[2]) * t
                k = max(0, 1 - min(1, abs(x) / w) ** 2.4) ** (1 / 2.4)
                return np.array([x, y, cz + (-1 if back else 1) * (d * k + extra)])

    m.ribbon([surface(.0, y) for y in ((.575, .84) if clara else (.84,)) + (.95, 1.05, 1.15, 1.235)], .012, shade(c['top'], -.28), gown, lambda p: (0, 0, 1), .004)
    for y in (.80, .93, 1.05, 1.17):
        m.box(surface(.016, y, .006), (.014, .014, .006), '#d8d2c0' if clara else '#c0a57a', gown)
    for s in (-1, 1):                                                                                        # lapels
        m.quad([surface(s * .030, 1.455, .012), surface(s * .098, 1.405, .012), surface(s * .074, 1.300, .010), surface(s * .006, 1.225, .008)], shade(c['top'], .10 if clara else -.12), trunk, out_dir=(0, .2, 1))
    if clara:
        for s in (-1, 1):
            m.box(surface(s * .105, .80, .003), (.090, .100, .010), shade(c['top'], .05), gown, euler(y=s * 28))
        m.box(surface(-.105, .838, .010), (.052, .070, .008), '#efe9d6', gown, euler(y=-28, z=5))              # a pad and a pen in the pocket
        m.box(surface(-.125, .862, .012), (.008, .060, .008), '#2c4a78', gown, euler(y=-28, z=-4))
        m.box(surface(.080, 1.262, .006), (.054, .034, .006), '#f1ede0', trunk, euler(y=16))                  # her name plate
        m.box(surface(.080, 1.270, .010), (.044, .007, .004), '#9c3b3a', trunk, euler(y=16))
        m.tube([(.060, 1.468, -.050), (.082, 1.452, .010), surface(.074, 1.37, .018), surface(.052, 1.27, .016), surface(.030, 1.18, .016), surface(.034, 1.13, .016)], .0075, '#2a2d33', trunk, n=5, sub=2)
        m.tube([(-.060, 1.468, -.050), (-.082, 1.452, .010), surface(-.074, 1.37, .018), surface(-.050, 1.29, .016)], .0075, '#2a2d33', trunk, n=5, sub=2)
        m.box(surface(.034, 1.118, .014), (.032, .032, .012), '#a9b2b5', trunk)

    # ------------------------------------------------------------ neck and face
    S = c['skin']
    m.loft([((0, 1.44, -.012), .050, .046, .052), ((0, 1.50, -.010), .044, .041, .047), ((0, 1.58, -.004), .044, .042, .050)], shade(S, -.16),
           lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))
    thin = 0 if clara else -.004
    m.loft([((0, 1.532, .046), .020, .024, .024), ((0, 1.550, .028), .040, .053, .038), ((0, 1.585, .006), .058 + thin, .076, .056), ((0, 1.632, 0), .069 + thin, .078, .082),
            ((0, 1.688, 0), .072, .079, .094), ((0, 1.738, 0), .068, .070, .090), ((0, 1.768, -.005), .044, .044, .060)],
           lambda j, a: shade(S, (-.10 if 60 < a < 300 else 0) - (.12 if not clara and j in (1, 2) and (30 < a < 80 or 280 < a < 330) else 0)), HD, n=16, power=2.3)
    face = lambda x, y, z=.0: np.array([x, y, (.0775 if y > 1.60 else .0775 - .16 * (1.60 - y)) + .0035 - 5.0 * x * x + z])

    def patch(pts, color, z):
        q = [face(x, y, z) for x, y in pts]
        for i in range(1, len(q) - 1):
            m.tri((q[0], q[i], q[i + 1]), color, HD, out_dir=(0, 0, 1))

    m.tri(((-.0095, 1.616, .079), (.0095, 1.616, .079), (0, 1.622, .099)), shade(S, -.24), HD, out_dir=(0, -1, .3))
    for s in (-1, 1):
        m.tri(((s * .0095, 1.616, .079), (0, 1.622, .099), (0, 1.672, .0815)), shade(S, -.12 if s > 0 else .06), HD, out_dir=(s, 0, .6))
        x = s * .0315
        if not clara:
            patch([(x + s * a, y) for a, y in ((-.024, 1.664), (-.010, 1.676), (.014, 1.677), (.026, 1.664), (.020, 1.642), (.0, 1.632), (-.018, 1.642))], shade(S, c['under']), .0012)
        patch([(x + s * a, y) for a, y in ((-.0175, 1.6565), (-.007, 1.6665), (.008, 1.6675), (.0195, 1.6605), (.009, 1.6525), (-.006, 1.6515))], '#cfc8be' if clara else '#d8c4ba', .0024)
        patch([(x + .0072 * math.sin(math.tau * i / 8), 1.6595 + .0076 * math.cos(math.tau * i / 8)) for i in range(8)], c['eye'], .0036)
        patch([(x + .0034 * math.sin(math.tau * i / 6), 1.6595 + .0036 * math.cos(math.tau * i / 6)) for i in range(6)], '#0b0808', .0046)
        for a, b, w in ((((-.019, 1.6565), (-.007, 1.6675), .0024)), (((-.007, 1.6675), (.009, 1.6685), .0028)), (((.009, 1.6685), (.0225, 1.6620), .0026))):   # lashes
            patch([(x + s * a[0], a[1]), (x + s * b[0], b[1]), (x + s * b[0], b[1] + w), (x + s * a[0], a[1] + w)], '#120d10', .0042)
        rise = .004 if clara else -.010                                                                      # her brows: calm, or grief
        patch([(x + s * -.019, 1.684 - rise * .5), (x + s * .004, 1.691), (x + s * .023, 1.685), (x + s * .004, 1.6955), (x + s * -.018, 1.689 - rise * .5)], c['brow'], .0034)
        m.loft([((s * .070, 1.632, -.010), .005, .007, .009), ((s * .076, 1.650, -.012), .008, .012, .014), ((s * .077, 1.670, -.012), .007, .010, .014)], shade(S, -.08), HD, n=6)
        if not clara:                                                                                        # what her tears have left
            for dx, end in ((-.006, 1.585), (.008, 1.600)):
                patch([(x + s * dx - .0016, 1.650), (x + s * dx + .0016, 1.650), (x + s * (dx + .002) + .0012, end), (x + s * (dx + .002) - .0012, end)], '#e6dcd2', .0044)
    smile = .0025 if clara else -.0045
    patch([(-.0235, 1.5890 + smile), (-.007, 1.5955), (0, 1.5935), (.007, 1.5955), (.0235, 1.5890 + smile), (.009, 1.5885), (-.009, 1.5885)], shade(c['lip'], -.08), .0030)
    patch([(-.0225, 1.5885 + smile), (-.009, 1.5885), (.009, 1.5885), (.0225, 1.5885 + smile), (.010, 1.5790), (-.010, 1.5790)], shade(c['lip'], .08), .0032)

    # ------------------------------------------------------------ hair: parted in the middle and straight, or like wet rope
    H = c['hair']
    dyeh = lambda j, a: shade(H, .16 if int(a / 17) % 3 == 0 else .05 if int(a / 17) % 3 == 1 else 0)
    m.loft([((0, 1.690, -.012), .082, .070, .100), ((0, 1.735, -.012), .081, .083, .101), ((0, 1.772, -.010), .062, .062, .078), ((0, 1.790, -.010), .030, .030, .040)], dyeh, HD, n=18, arc=(38, 322))
    m.loft([((0, 1.728, -.012), .080, .084, .098), ((0, 1.772, -.010), .062, .064, .078), ((0, 1.7905, -.010), .030, .032, .040)], dyeh, HD, n=18)
    long = 1.10 if clara else 1.16
    m.loft([((0, long, -.105), .120, .02, .048), ((0, 1.25, -.105), .136, .02, .052), ((0, 1.40, -.072), .130, .03, .078), ((0, 1.50, -.040), .098, .04, .086), ((0, 1.60, -.018), .086, .03, .092), ((0, 1.70, -.010), .083, .03, .100)],
           dyeh, hair_weights, n=17, arc=(86, 274))
    for s in (-1, 1):                                                                                        # beside her face and down over her shoulders
        rows = [(s * .012, 1.782, .048, .020), (s * .052, 1.735, .066, .024), (s * .071, 1.680, .052, .028), (s * .077, 1.600, .040, .030), (s * .080, 1.520, .046, .032), (s * .084, 1.440, .078, .034), (s * .080, 1.340, .118, .034), (s * .076, 1.240, .132, .030), (s * .072, long + .08, .128, .016)]
        for (x0, y0, z0, w0), (x1, y1, z1, w1) in zip(rows, rows[1:]):
            out = np.array([s * .7, 0, .8])
            side = np.array([.75, 0, -.55 * s])
            p0, p1 = np.array([x0, y0, z0]), np.array([x1, y1, z1])
            for k, (a, b) in enumerate(((-1, -.3), (-.3, .4), (.4, 1))):
                bulge = lambda t: out * .010 * (1 - t * t)
                m.quad((p0 + side * w0 * a + bulge(a), p0 + side * w0 * b + bulge(b), p1 + side * w1 * b + bulge(b), p1 + side * w1 * a + bulge(a)), shade(H, (.18, .04, .10)[k]), hair_weights, out_dir=out)
    if not clara:
        for i in range(30):                                                                                  # nobody has combed it since September
            a = math.radians(-168 + i * 11.6)
            d = np.array([math.sin(a), 0, math.cos(a)])
            e = np.array([d[2], 0, -d[0]])
            y = 1.775 - .03 * (i % 3)
            base = np.array([0, y, -.010]) + d * (.050 + .012 * (i % 3))
            if abs(a) < math.radians(40):
                tip = base + d * .030 + e * .035 * (1 if i % 2 else -1) + (0, -.05 - .01 * (i % 4), 0)
                if abs(tip[0]) < .03:
                    tip[1] = 1.735
            else:
                tip = base + d * .058 + e * .04 * (1 if i % 2 else -1) + (0, -.12 - .035 * (i % 4), 0)
            m.spike((base - e * .022, base + e * .022, base - d * .02 + (0, .016, 0)), tip, shade(H, .05 * (i % 4)), HD)
        for i in range(14):
            x = -.13 + .02 * i
            m.spike(((x - .014, 1.20, -.150), (x + .014, 1.20, -.150), (x, 1.24, -.115)), (x + .012 * (1 if i % 2 else -1), 1.02 - .03 * (i % 3), -.135), shade(H, .05 * (i % 3)), hair_weights)

    # ------------------------------------------------------------ arms and hands
    for side, s in (('Left', 1), ('Right', -1)):
        A, HA, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
        m.loft([((s * .132, 1.446, -.010), .026, .038, .046), ((s * .176, 1.424, -.008), .036, .048, .054), ((s * .212, 1.370, -.006), .040, .050, .056), ((s * .232, 1.28, -.005), .040, .047, .052), ((s * .248, 1.18, -.004), .039, .045, .050),
                ((s * .260, 1.10, 0), .040, .046, .049), ((s * .272, 1.04, .010), .041, .046, .047), ((s * .290, .965, .028), .039, .043, .044), ((s * .303, .915, .039), .040, .044, .045)],
               lambda j, a: shade(c['top'], (.05 if j < 2 else 0) - (.11 if 100 < a < 260 else 0) - (.05 if j == 5 else 0)), A, n=9)
        m.loft([((s * .306, .905, .043), .019, .022, .022), ((s * .314, .855, .048), .019, .033, .030), ((s * .318, .805, .050), .017, .035, .033), ((s * .319, .775, .050), .015, .033, .031)], shade(S, -.05), HA, n=8)
        for k, (z, end) in enumerate(((.078, .706), (.060, .695), (.041, .700), (.023, .717))):
            wrapped = hurt and (k in (0, 1, 3) if s > 0 else k in (1, 2))
            m.loft([((s * .319, .790, z), .0080, .0080, .0080), ((s * .317, .748, z), .0086 if wrapped else .0074, .0086 if wrapped else .0074, .0086 if wrapped else .0074), ((s * .310, end, z), .0066 if wrapped else .0052, .0066 if wrapped else .0052, .0066 if wrapped else .0052)],
                   (lambda j, a: shade('#bdb5a2', -.10 * (int(a / 72) % 2))) if wrapped else shade(S, -.08), G, n=5)
        m.loft([((s * .309, .850, .074), .0090, .0090, .0090), ((s * .300, .777, .102), .0058, .0058, .0058)], shade(S, -.06), HA, n=5)
    if hurt:                                                                                                 # and round her left palm
        m.loft([((.3155, .845, .048), .0205, .036, .034), ((.3180, .812, .050), .0195, .0375, .0355)], lambda j, a: shade('#bdb5a2', -.07 * (int(a / 45) % 2)), only('LeftHand'), n=8, caps=(False, False))
    if blanket:                                                                                              # the blanket. It is flat: nobody is in it
        at = np.array([.02, 1.175, .235])
        turn = euler(z=62)
        blue = lambda j, a: '#e9eef0' if j in (2, 5) else shade('#5f94bd', -.14 if 90 < a < 270 else .04 * (int(a / 40) % 2))
        rings = [(-.215, .034, .028), (-.17, .066, .050), (-.10, .080, .062), (-.075, .081, .063), (.0, .084, .066), (.07, .082, .064), (.095, .080, .062), (.17, .070, .054), (.205, .040, .036)]
        n = 12
        loops = [[at + turn @ np.array([w * math.sin(math.tau * i / n), y, d * math.cos(math.tau * i / n)]) for i in range(n)] for y, w, d in rings]
        for j, (a, b) in enumerate(zip(loops, loops[1:])):
            for i in range(n):
                k = (i + 1) % n
                m.quad((a[i], a[k], b[k], b[i]), blue(j, 360 * (i + .5) / n), only('Chest'), out_from=at + turn @ np.array([0, (rings[j][0] + rings[j + 1][0]) / 2, 0]))
        for loop, out in ((loops[0], -1), (loops[-1], 1)):
            mid = sum(loop) / n - turn @ np.array([0, out * .030, 0])
            for i in range(n):
                m.tri((mid, loop[i], loop[(i + 1) % n]), '#1d2a36', only('Chest'), out_dir=turn @ np.array([0., out, 0.]))
    return m


legs = human.legs()
moves = human.Moves(legs, .92)


def arms(r, left, right, fingers=(-24, 24)):
    for side, (upper, lower, hand), curl in (('Left', left, fingers[0]), ('Right', right, fingers[1])):
        r[side + 'UpperArm'], r[side + 'LowerArm'], r[side + 'Hand'] = euler(*upper), euler(*lower), euler(*hand)
        r[side + 'MiddleProximal'] = euler(z=curl)


def mix(a, b, t):
    return tuple(tuple(x + (y - x) * t for x, y in zip(p, q)) for p, q in zip(a, b))


FOLD_L, FOLD_R = ((-8, 0, 3), (-66, -48, 0), (0, 0, 0)), ((-10, 0, -3), (-64, 50, 0), (0, 0, 0))              # one hand in the other, before her belly
OPEN_L, OPEN_R = ((-22, 0, 10), (-86, 4, 0), (-10, 0, 40)), ((-26, 0, -12), (-92, 2, 0), (-10, 0, -40))
NEAR_L, NEAR_R = ((-46, 0, 6), (-52, -24, 0), (0, 0, 20)), ((-42, 0, -4), (-58, 26, 0), (0, 0, -20))
GIVE_R = ((-60, 0, -2), (-26, 6, 0), (-4, 0, -70))


def stand(seconds, frames, pose):
    """pose(p) -> left, right, how far she leans, how her head is turned (x, y, z)."""
    _, out, worst = moves.still(seconds, .917 - .92, 1, 8, 0, {'Left': legs.flat(.012), 'Right': legs.flat(-.02)}, 0, frames=frames)
    for i, (r, _) in enumerate(out):
        p = i / (len(out) - 1)
        left, right, lean, head = pose(p)
        arms(r, left, right)
        r['Chest'] = r['Chest'] @ euler(x=lean)
        r['Head'] = euler(x=head[0] - lean * .6, y=head[1], z=head[2])
    return seconds, out, worst


w = lambda p, k=1, by=0.: math.sin(math.tau * (k * p + by))


def talk(p):
    open_it = .5 - .5 * math.cos(math.tau * p)
    return mix(FOLD_L, OPEN_L, open_it * .8), mix(FOLD_R, OPEN_R, smooth(open_it)), 2 + 2 * w(p), (4 + 2 * w(p, 3), 7 * w(p), 5 * w(p, 1, .2))


def tend(p):
    round_it = lambda by: ((6 * w(p, 2, by), 0, 5 * w(p, 2, by + .25)), (10 * w(p, 2, by + .25), 6 * w(p, 2, by), 0), (0, 0, 0))
    add = lambda a, b: tuple(tuple(x + y for x, y in zip(q, r)) for q, r in zip(a, b))
    return add(NEAR_L, round_it(0)), add(NEAR_R, round_it(.5)), 14, (16, 3 * w(p), 6)


CLARA = {
    'Idle': stand(4., 32, lambda p: (FOLD_L, FOLD_R, 0, (2 + 1.5 * w(p), 3 * w(p, 1, .3), 6 + 2 * w(p)))),
    'Talk': stand(3.4, 36, talk),
    'Tend': stand(2.2, 30, tend),
    'Give': stand(3., 24, lambda p: (FOLD_L, tuple(tuple(v + (1.5 * w(p) if i == 0 and k == 0 else 0) for i, v in enumerate(q)) for k, q in enumerate(GIVE_R)), 5, (6, 0, 4))),
}
HOLD_L, HOLD_R = ((-14, 0, 6), (-98, -62, 0), (0, 0, 0)), ((-24, 0, -6), (-74, 52, 0), (0, 0, 0))
FIONA = {'Idle': stand(4., 32, lambda p: (HOLD_L, HOLD_R, 6, (3, 0, 9 + 5 * w(p))))}

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for who, takes in (('clara', CLARA), ('fiona', FIONA)):
        m, sk = build(who), Skeleton(human.bones())
        rest = skin(m, sk, {}, (0, 0, 0))
        print(f'{who}: {m.count} triangles, height {rest[:, 1].max():.3f}, lowest {rest[:, 1].min():.3f}')
        path = os.path.join(OUT, who + '.glb')
        write_glb(path, who.capitalize(), m, sk, human.report(takes, m, sk), {'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}}})
        print(f'{os.path.getsize(path) / 1024:.0f} KB')
