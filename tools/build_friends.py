"""Builds assets/characters/erol/erol.glb and assets/characters/kent/kent.glb: two survivors who belong to no story. The
player dresses them: hair, top, trousers and shoes are parts of their own in plain gray, and scripts/looks.gd colors them.
A cap and glasses are there too, and hidden until they are chosen. Both hold a flashlight in the left hand, like Harry.

    python3 tools/build_friends.py        (needs numpy)

This overwrites both .glb files.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb
from human import arm, foot, limb, trunk

PLAIN = '#c4c4c4'                                    # what the player colors. assets/characters/dyed.gdshader makes it full.
WHITE, BLACK, SOLE, METAL, STEEL = '#e9e6dc', '#1d2124', '#d9d5c9', '#8b979c', '#c3cacc'
only = lambda b: {b: 1.}
UC, HD = only('UpperChest'), only('Head')

ONES = {
    'erol': dict(seed=511, skin='#92603f', eye='#2a1d16', brow='#17130f', lips='#7d443b', wide=1., loose=.0, collar=True, smile=False),
    'kent': dict(seed=1104, skin='#a87350', eye='#2b1e17', brow='#1a1512', lips='#8f5142', wide=.95, loose=1., collar=False, smile=True),
}


def build(name, look):
    sk, m = Skeleton(human.bones()), Mesh(seed=look['seed'])
    SKIN, wide, loose = look['skin'], look['wide'], look['loose']

    # ------------------------------------------------------------ trousers: straight for Erol, wide jeans for Kent
    hips = lambda p: blend({'Hips': 1.}, {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .4 * smooth((.88 - p[1]) / .09))
    m.loft([((0, .98, 0), .152 * wide, .094, .106), ((0, .90, 0), .168 * wide, .098, .116), ((0, .83, 0), .164 * wide, .088, .104), ((0, .79, 0), .10, .05, .06)], PLAIN, hips, n=12, material='legs')
    for side, s in (('Left', 1), ('Right', -1)):
        L, F = limb(side), foot(side)
        w = lambda y: 1 + loose * (.10 + .24 * smooth((.70 - y) / .45))
        rings = [((s * .090, .93, 0), .083, .096, .112), ((s * .097, .84, 0), .088, .097, .112), ((s * .106, .69, 0), .076, .087, .093),
                 ((s * .115, .545, 0), .063, .073, .070), ((s * .118, .485, .002), .062, .075, .066), ((s * .120, .425, 0), .060, .069, .075),
                 ((s * .123, .33, -.004), .061, .064, .080), ((s * .127, .20, -.006), .060, .062, .070), ((s * .127, .105, -.006), .062, .066, .072)]
        rings = [(c, a * w(c[1]), b * w(c[1]), d * w(c[1])) for c, a, b, d in rings]
        cloth = lambda j, a: shade(PLAIN, (.28 if j in (2, 3) and loose else .12 if j in (3, 4) else .06) if (a < 45 or a > 315) else .02 if a < 90 or a > 270 else -.12)
        m.loft(rings, cloth, L, n=10, caps=(False, True), material='legs')
        for c, a, b, d in rings[-1:]:                                                                   # the hem
            m.loft([((c[0], c[1] - .004, c[2]), a + .003, b + .003, d + .003), ((c[0], c[1] + .020, c[2]), a + .003, b + .003, d + .003)], shade(PLAIN, -.16), L, n=10, caps=(False, False), material='legs')
        m.ribbon([(s * (.090 + .083 * w(.93)), .935, 0), (s * (.097 + .0885 * w(.84)), .84, 0), (s * (.106 + .0765 * w(.69)), .69, 0), (s * (.115 + .0635 * w(.55)), .55, 0)],
                 .010, shade(PLAIN, -.22), L, lambda p, s=s: (s, 0, 0), .003, material='legs')
        # shoes: sneakers with a pale sole
        m.loft([((s * .127, .15, -.008), .046, .048, .054), ((s * .128, .10, -.010), .052, .056, .064), ((s * .129, .06, -.012), .056, .070, .072)], shade(PLAIN, -.10), only(side + 'Foot'), n=9, material='shoes')
        m.loft([((s * .129, .060, -.088), .046, .046, .030), ((s * .129, .064, -.04), .057, .060, .035), ((s * .130, .058, .04), .063, .056, .030),
                ((s * .132, .053, .10), .068, .040, .027), ((s * .133, .048, .150), .062, .030, .024), ((s * .133, .042, .182), .040, .016, .018)],
               lambda j, a: shade(PLAIN, .24 if j >= 3 and (a < 80 or a > 280) else .06 if a < 60 or a > 300 else -.05), F, n=9, axis='z', material='shoes')
        m.loft([((s * .129, .014, -.098), .048, .018, .014), ((s * .129, .014, -.03), .062, .018, .014), ((s * .131, .014, .05), .070, .018, .014),
                ((s * .133, .014, .12), .073, .018, .014), ((s * .133, .014, .190), .046, .018, .012)], SOLE, F, n=9, power=6, axis='z')
        for y, z in ((.094, .058), (.100, .036), (.106, .014)):
            m.box((s * .130, y, z + .012), (.046, .007, .010), WHITE, F, euler(x=-18))

    # ------------------------------------------------------------ the top
    T = [((0, .885, 0), .196, .118, .130), ((0, .95, 0), .190, .118, .128), ((0, 1.05, 0), .180, .114, .118), ((0, 1.17, 0), .184, .117, .118),
         ((0, 1.31, -.004), .196, .120, .124), ((0, 1.385, -.008), .190, .110, .122), ((0, 1.440, -.012), .150, .088, .106), ((0, 1.478, -.014), .078, .066, .078)]
    T = [(c, w_ * wide, f, b) for c, w_, f, b in T]
    jacket = lambda p: blend(trunk(p), {('Left' if p[0] > 0 else 'Right') + 'UpperLeg': 1.}, .35 * smooth((.96 - p[1]) / .10) * min(1, abs(p[0]) / .08))
    dye = lambda j, a: shade(PLAIN, (.10 if j >= 4 else .04) - (.12 if 70 < a < 110 or 250 < a < 290 else 0) - (.06 if 110 < a < 250 else 0))

    def surface(x, y, extra=.0):
        """A point on the front of the top at x, y."""
        ys = [r[0][1] for r in T]
        w_, f, cz = (float(np.interp(y, ys, v)) for v in ([r[1] for r in T], [r[2] for r in T], [r[0][2] for r in T]))
        return np.array([x, y, cz + f * max(0, 1 - min(1, abs(x) / w_) ** 2.4) ** (1 / 2.4) + extra])

    m.loft(T[:6], dye, jacket, n=18, power=2.4, caps=(False, False), material='top')
    m.loft([((0, .876, 0), .194 * wide, .116, .128), ((0, .900, 0), .1975 * wide, .1195, .1315)], shade(PLAIN, -.10), jacket, n=18, power=2.4, caps=(False, False), material='top')
    if look['collar']:
        # A plain shirt, two buttons open.
        m.loft(T[5:], lambda j, a: dye(j + 5, a), trunk, n=18, power=2.4, arc=(20, 340), caps=(False, False), material='top')
        m.quad((surface(-.066, 1.385), surface(.066, 1.385), (.050, 1.478, .046), (-.050, 1.478, .046)), shade(SKIN, -.10), trunk, out_dir=(0, .2, 1))
        for s in (-1, 1):
            m.quad((surface(s * .062, 1.392, .002), surface(s * .006, 1.290, .002), surface(s * .030, 1.300, .004), surface(s * .086, 1.400, .004)), shade(PLAIN, .22), trunk, out_dir=(0, .1, 1), material='top')
            m.quad(((s * .040, 1.512, .044), (s * .086, 1.472, .050), surface(s * .098, 1.395, .014), surface(s * .046, 1.374, .012)), shade(PLAIN, .30), trunk, out_dir=(0, .3, 1), material='top')
        m.quad((surface(-.030, 1.300, .003), surface(.030, 1.300, .003), surface(.012, 1.270, .003), surface(-.012, 1.270, .003)), shade(PLAIN, .16), trunk, out_dir=(0, 0, 1), material='top')
        m.loft([((0, 1.440, -.012), .092, .072, .092), ((0, 1.482, -.016), .080, .068, .084), ((0, 1.516, -.022), .076, .062, .078)], shade(PLAIN, .16),
               lambda p: blend(UC, only('Neck'), .35 * smooth((p[1] - 1.46) / .05)), n=13, arc=(40, 320), material='top')
        m.ribbon([surface(0, y) for y in (.880, .95, 1.05, 1.17, 1.285)], .030, shade(PLAIN, .14), jacket, lambda p: (0, 0, 1), .003, material='top')
        for y in (.93, 1.03, 1.13, 1.23):
            m.box(surface(0, y, .006), (.010, .010, .005), STEEL, jacket)
        x, y = .085, 1.270                                                                                  # the pocket
        m.quad((surface(x - .042, y + .045, .004), surface(x + .042, y + .045, .004), surface(x + .040, y - .048, .004), surface(x - .040, y - .048, .004)), shade(PLAIN, .10), trunk, out_dir=(0, 0, 1), material='top')
        m.quad((surface(x - .043, y + .048, .006), surface(x + .043, y + .048, .006), surface(x + .043, y + .034, .006), surface(x - .043, y + .034, .006)), shade(PLAIN, -.10), trunk, out_dir=(0, 0, 1), material='top')
    else:
        m.loft(T[5:], lambda j, a: dye(j + 5, a), trunk, n=18, power=2.4, caps=(False, False), material='top')
        m.loft([((0, 1.462, -.013), .092, .076, .090), ((0, 1.488, -.014), .074, .060, .074)], shade(PLAIN, -.14), trunk, n=14, caps=(False, False), material='top')
        # A print of its own: a moon over dark hills.
        P = lambda u, v, up=.003: surface(u, 1.225 + v, up)
        for i in range(6):
            a, b = -.105 + .035 * i, -.07 + .035 * i
            m.quad((P(a, .085), P(b, .085), P(b, -.075), P(a, -.075)), '#22364a', trunk, out_dir=(0, 0, 1))
            h = (-.030, .000, -.022, .018, -.008, -.036, -.018)
            m.quad((P(a, h[i], .005), P(b, h[i + 1], .005), P(b, -.075, .005), P(a, -.075, .005)), '#121e2a', trunk, out_dir=(0, 0, 1))
        disc = [P(.045 + .024 * math.cos(k * math.tau / 8), .046 + .024 * math.sin(k * math.tau / 8), .006) for k in range(8)]
        for i in range(1, 7):
            m.tri((disc[0], disc[i], disc[i + 1]), '#e3c98a', trunk, out_dir=(0, 0, 1))
        for u, v in ((-.075, .060), (-.040, .035), (-.012, .066)):
            m.box(P(u, v, .005), (.006, .006, .002), '#dfe6ea', trunk)
        # a thin chain
        chain = [np.array([.070 * math.sin(t), 1.470 - .105 * (.5 + .5 * math.cos(t)) ** 1.5, 0]) for t in np.linspace(-2.2, 2.2, 13)]
        for q in chain: q[2] = max(surface(q[0], min(q[1], 1.47), .004)[2], .046)
        m.tube(chain, .0032, STEEL, trunk, n=4, sub=1)
        m.box(chain[6] + (0, -.012, .002), (.011, .018, .004), STEEL, trunk)

    # neck
    m.loft([((0, 1.43, -.012), .060, .052, .060), ((0, 1.50, -.010), .053, .049, .055), ((0, 1.58, -.004), .053, .047, .058)], shade(SKIN, -.17),
           lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))

    # ------------------------------------------------------------ head
    m.loft([((0, 1.536, .046), .026, .030, .030), ((0, 1.556, .026), .049, .056, .044), ((0, 1.598, .002), .069, .080, .062), ((0, 1.640, 0), .0755, .080, .086),
            ((0, 1.690, 0), .077, .079, .095), ((0, 1.738, 0), .072, .070, .091), ((0, 1.768, -.005), .046, .044, .060)],
           lambda j, a: shade(SKIN, -.09 if 60 < a < 300 else .03 if j == 3 else 0), HD, n=14, power=2.45)
    m.tri(((-.0165, 1.611, .079), (.0165, 1.611, .079), (0, 1.617, .105)), shade(SKIN, -.24), HD, out_dir=(0, -1, .3))
    y = 1.5830
    if look['smile']:
        m.quad(((-.024, y + .004, .0800), (.024, y + .004, .0800), (.016, y - .004, .0812), (-.016, y - .004, .0812)), '#efe9de', HD, out_dir=(0, 0, 1))
        m.box((0, y - .0068, .0790), (.034, .0055, .008), look['lips'], HD)
        m.box((0, y + .0062, .0785), (.050, .0040, .008), look['lips'], HD)
        for s in (-1, 1): m.box((s * .029, y + .0072, .0755), (.014, .0040, .008), look['lips'], HD, euler(y=s * 20, z=s * 24))
    else:
        m.box((0, y + .0045, .0785), (.044, .0062, .010), look['lips'], HD)
        m.box((0, y - .0040, .0785), (.036, .0080, .011), shade(look['lips'], .14), HD)
        m.box((0, y + .0005, .0835), (.046, .0018, .003), shade(look['lips'], -.45), HD)
    for s in (-1, 1):
        m.tri(((s * .0165, 1.611, .079), (0, 1.617, .105), (0, 1.668, .0815)), shade(SKIN, -.10 if s > 0 else .06), HD, out_dir=(s, 0, .6))
        m.quad(((s * .013, 1.669, .0800), (s * .057, 1.670, .0675), (s * .053, 1.643, .0690), (s * .017, 1.644, .0820)), shade(SKIN, -.26), HD, out_dir=(0, 0, 1))
        lid = .0018 if look['smile'] else 0
        m.quad(((s * .018, 1.6620 - lid, .0828), (s * .050, 1.6630 - lid, .0735), (s * .047, 1.6500, .0746), (s * .021, 1.6490, .0840)), '#ece8de', HD, out_dir=(0, 0, 1))
        m.quad(((s * .0275, 1.6625 - lid, .0813), (s * .0405, 1.6628 - lid, .0778), (s * .0405, 1.6497, .0782), (s * .0275, 1.6494, .0820)), look['eye'], HD, out_dir=(0, 0, 1))
        m.box((s * .036, 1.6790, .0782), (.052, .0095, .011), look['brow'], HD, euler(y=s * 17, z=s * (3 if look['smile'] else 7)))
        m.box((s * .034, 1.6655 - lid, .0797), (.036, .0045, .008), shade(SKIN, -.55), HD, euler(y=s * 17))
        m.loft([((s * .079, 1.630, -.010), .006, .008, .010), ((s * .0855, 1.648, -.012), .009, .014, .016), ((s * .0870, 1.671, -.012), .008, .012, .016)], shade(SKIN, -.06), HD, n=6)

    # ------------------------------------------------------------ hair: what stays under a cap is 'hair', the rest is 'crown'
    lock = lambda j, a: shade(PLAIN, .16 if int(a / 24) % 2 else -.04)
    m.loft([((0, 1.606, -.012), .062, .02, .078), ((0, 1.650, -.006), .0805, .02, .097), ((0, 1.712, -.004), .083, .03, .101)], shade(PLAIN, -.08), HD, n=10, arc=(88, 272), material='hair')
    for s in (-1, 1):
        m.quad(((s * .0795, 1.712, .034), (s * .0815, 1.712, -.010), (s * .0800, 1.628, -.004), (s * .0785, 1.640, .024)), shade(PLAIN, -.02), HD, out_dir=(s, 0, 0), material='hair')
    m.loft([((0, 1.706, -.004), .083, .080, .101), ((0, 1.738, -.006), .083, .080, .101), ((0, 1.766, -.008), .070, .066, .084), ((0, 1.786, -.010), .042, .040, .050), ((0, 1.793, -.010), .016, .015, .019)], lock, HD, n=15, material='crown')

    def tuft(a, r, y, long, down, wide_=.026, side=0., tone=.10):
        """A lock of hair: where it grows, how long it is and how far it falls."""
        t = math.radians(a)
        d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
        c = np.array([0, y, -.008]) + d * r
        m.spike((c - e * wide_, c + e * wide_, c - d * .034 + (0, .016, 0)), c + d * long + e * side + (0, -down, 0), shade(PLAIN, tone), HD, material='crown')

    if name == 'erol':                                                                                      # full on top, a fringe that falls to one side
        for i, a in enumerate((-66, -52, -38, -24, -10, 4, 18, 32, 46, 60)):
            tuft(a, .070, 1.768 - .003 * (i % 2), .034 - .003 * (i % 2), (.056, .064, .074, .084, .088, .084, .074, .064, .056, .050)[i], .026, .026, (.02, .16)[i % 2])
        for i, a in enumerate((78, 104, 130, 156, 182, 208, 234, 260, 286)):
            tuft(a, .066, 1.772, .034, .044 + .010 * (i % 2), .030, .014, (.10, -.02)[i % 2])
        for a, y in ((-70, 1.784), (-20, 1.788), (30, 1.790), (80, 1.786), (130, 1.788), (180, 1.788), (235, 1.786)):
            tuft(a, .034, y, .050, .012, .030, .018, .18)
    else:                                                                                                   # short, brushed up in front
        for i, a in enumerate((-50, -34, -18, -2, 14, 30, 46)):
            tuft(a, .064, 1.752 + .003 * (i % 2), .016, -.034 - .006 * (i % 2), .020, .006, (.06, .20)[i % 2])
        for i, a in enumerate((70, 110, 150, 190, 230, 280, 300)):
            tuft(a, .056, 1.766, .014, -.020, .022, .004, (.14, .0)[i % 2])

    # ------------------------------------------------------------ cap and glasses, to choose
    m.loft([((0, 1.698, -.006), .0885, .0880, .1065), ((0, 1.722, -.007), .0890, .0885, .1070), ((0, 1.762, -.009), .0815, .0790, .0970), ((0, 1.792, -.011), .058, .055, .070), ((0, 1.806, -.012), .022, .021, .028)],
           lambda j, a: shade(PLAIN, -.16 if j == 0 else .10 if int((a + 30) / 60) % 2 else .02), HD, n=18, caps=(False, True), material='cap')
    m.box((0, 1.809, -.012), (.014, .008, .014), shade(PLAIN, -.1), HD, material='cap')
    for i in range(6):                                                                                      # the peak
        a0, a1 = (math.radians(-60 + 20 * k) for k in (i, i + 1))
        inner = lambda a: np.array([.086 * math.sin(a), 1.706, -.006 + .087 * math.cos(a)])
        outer = lambda a: np.array([.092 * math.sin(a), 1.692 - .006 * abs(math.sin(a)), .052 + .108 * math.cos(a)])
        for lift, tone, way in ((.004, .12, 1), (-.003, -.30, -1)):
            m.quad([q + (0, lift, 0) for q in (inner(a0), inner(a1), outer(a1), outer(a0))], shade(PLAIN, tone), HD, out_dir=(0, way, 0), material='cap')
        m.quad((outer(a0) + (0, .004, 0), outer(a1) + (0, .004, 0), outer(a1) + (0, -.003, 0), outer(a0) + (0, -.003, 0)), shade(PLAIN, .2), HD, out_dir=(0, 0, 1), material='cap')
    for s in (-1, 1):
        turn = euler(y=s * 12)
        c = np.array([s * .0345, 1.6555, .0890])
        for at, size in (((0, .0165, 0), (.046, .0035, .004)), ((0, -.0165, 0), (.044, .0035, .004)), ((.0225, 0, 0), (.0035, .034, .004)), ((-.0225, 0, 0), (.0035, .034, .004))):
            m.box(c + turn @ np.array(at), size, shade(PLAIN, .05), HD, turn, material='glasses')
        m.box((s * .0720, 1.662, .040), (.0035, .0050, .092), shade(PLAIN, -.05), HD, euler(y=s * 14), material='glasses')
    m.box((0, 1.660, .0935), (.018, .0035, .004), shade(PLAIN, .05), HD, material='glasses')

    # ------------------------------------------------------------ arms: short sleeves
    for side, s in (('Left', 1), ('Right', -1)):
        A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
        k = .985 if wide < 1 else 1.
        m.loft([((s * .140 * k, 1.450, -.010), .032, .048, .056), ((s * .188 * k, 1.430, -.008), .044, .060, .067), ((s * .222 * k, 1.375, -.006), .050, .063, .069),
                ((s * .238, 1.28, -.005), .053, .062, .067), ((s * .247, 1.205, -.004), .055, .064, .068)],
               lambda j, a: shade(PLAIN, (.10 if j < 2 else .03) - (.10 if 100 < a < 260 else 0)), A, n=10, material='top')
        m.loft([((s * .2475, 1.200, -.004), .0565, .0655, .0695), ((s * .2455, 1.222, -.004), .0560, .0650, .0690)], shade(PLAIN, -.12), A, n=10, caps=(False, False), material='top')
        m.loft([((s * .244, 1.235, -.004), .042, .050, .053), ((s * .254, 1.17, -.003), .040, .048, .051), ((s * .262, 1.115, 0), .038, .045, .047), ((s * .274, 1.04, .012), .037, .043, .045),
                ((s * .292, .965, .028), .031, .036, .037), ((s * .306, .905, .042), .025, .029, .030)], lambda j, a: shade(SKIN, -.10 if 100 < a < 260 else -.02), A, n=9)
        m.loft([((s * .308, .908, .043), .025, .030, .030), ((s * .314, .855, .048), .025, .041, .038), ((s * .318, .805, .050), .023, .043, .041), ((s * .319, .775, .050), .019, .041, .038)], shade(SKIN, -.03), H, n=8)
        for z, end in ((.081, .706), (.060, .696), (.039, .700), (.019, .716)):
            x = s * .319
            m.loft([((x, .790, z), .0100, .0100, .0100), ((x - s * .004, .750, z), .0095, .0095, .0095), ((x - s * .010, end, z), .0070, .0070, .0070)], shade(SKIN, -.05), G, n=6)
        m.loft([((s * .309, .850, .076), .0118, .0118, .0118), ((s * .303, .812, .098), .0105, .0105, .0105), ((s * .299, .773, .107), .0076, .0076, .0076)], shade(SKIN, -.04), H, n=6)
    if look['collar']:                                                                                      # Erol: a watch. Kent: a bracelet.
        m.loft([((-.3015, .925, .038), .031, .036, .036), ((-.3040, .908, .041), .029, .033, .034)], BLACK, arm('Right'), n=9, caps=(False, False))
        m.box((-.336, .917, .040), (.007, .024, .026), METAL, arm('Right'), euler(z=-9))
    else:
        m.loft([((-.3040, .912, .041), .029, .033, .034), ((-.3050, .905, .042), .029, .033, .034)], STEEL, arm('Right'), n=9, caps=(False, False))

    # ------------------------------------------------------------ flashlight, in the left fist
    LH, tx, tz = only('LeftHand'), .284, .056
    m.loft([((tx, .865, tz), .020, .020, .020), ((tx, .690, tz), .020, .020, .020)], BLACK, LH, n=10, power=2)
    for y in (.86, .70):
        m.loft([((tx, y - .005, tz), .0215, .0215, .0215), ((tx, y + .005, tz), .0215, .0215, .0215)], METAL, LH, n=10, power=2, caps=(False, False))
    m.loft([((tx, .692, tz), .022, .022, .022), ((tx, .650, tz), .036, .036, .036), ((tx, .628, tz), .037, .037, .037)], METAL, LH, n=12, power=2)
    m.loft([((tx, .6275, tz), .032, .032, .032), ((tx, .6255, tz), .030, .030, .030)], '#fff1cf', LH, n=12, power=2, material='lamp')

    def wear(r, p, lean):
        """The left hand keeps the flashlight level and ahead, whatever the rest of him does."""
        bent = math.degrees(math.asin(r['Hips'][2, 1]))
        r['LeftUpperArm'] = euler(x=-6 - lean * .6 + 3 * math.sin(math.tau * p), z=6)
        r['LeftLowerArm'] = euler(x=-81 - lean * .4 - bent + 2.5 * math.sin(math.tau * (2 * p + .1)), y=-8)
        r['LeftHand'] = euler(x=0)
        r['LeftMiddleProximal'] = euler(z=-74)
        r['RightMiddleProximal'] = euler(z=20)

    print(f'--- {name}: {m.count} triangles')
    print('lamp_at', np.round(np.array([tx, .624, tz]) - sk.pivot[sk.index['LeftHand']], 3))
    animations = human.report(human.Moves(human.legs(), .92, 1. if look['collar'] else 0., wear).takes(), m, sk)
    out = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', name, name + '.glb')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    plain = lambda title: {'name': title, 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}}
    write_glb(out, name.capitalize(), m, sk, animations, {
        'body': plain('Body'), 'hair': plain('Hair'), 'crown': plain('Crown'), 'top': plain('Top'), 'legs': plain('Legs'), 'shoes': plain('Shoes'), 'cap': plain('Cap'), 'glasses': plain('Glasses'),
        'lamp': {'name': 'Lamp', 'emissiveFactor': [1, .88, .62], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}})
    print(f'{os.path.getsize(out) / 1024:.0f} KB')


for one in ONES.items():
    build(*one)
