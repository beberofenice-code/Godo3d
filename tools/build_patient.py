"""Builds the four patients of the midnight run, assets/characters/patient/*.glb: thin people in hospital gowns, on bare
feet. One body for all, with their own skin, hair, gown and bandages.

    python3 tools/build_patient.py        (needs numpy)

This overwrites the .glb files.
"""
import math
import os

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb
from human import arm, foot, limb, trunk

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'patient')
BAND, STAIN, DARK, NAIL = '#d9d2bf', '#6b2a24', '#1b1a19', '#cdb7a0'
# gown, skin, hair, how the hair is worn, what is bandaged, sleeves over the hands
PEOPLE = {
    'santos': ('#5f8784', '#96694a', '#25201d', 'short', 'head', False),
    'cruz': ('#727f9e', '#a87f5f', '#3a2a20', 'long', 'arm', False),
    'vidal': ('#998f72', '#9c7457', '#4a4038', 'wild', 'none', True),
    'ocampo': ('#6d8567', '#7f8780', '#8d8983', 'thin', 'leg', False),
}
WALK = 3.0
only = lambda b: {b: 1.}
UC, HD, HIPS = only('UpperChest'), only('Head'), only('Hips')


def cloth(p):
    """The gown hangs down to the knees and goes with both legs."""
    side = max(-1., min(1., p[0] / .10))
    low = .85 * smooth((.95 - p[1]) / .22)
    return blend(blend(trunk(p), only('LeftUpperLeg'), low * (1 + side) / 2), only('RightUpperLeg'), low * (1 - side) / 2 / max(.15, 1 - low * (1 + side) / 2))


def stains(m, gown):
    for x, y, w, h in ((-.06, 1.02, .09, .10), (.05, .70, .12, .09), (.10, 1.22, .05, .07)):
        z = .122 if y > 1.1 else .118 if y > .9 else .150
        m.quad(((x - w / 2, y - h * .4, z), (x + w * .4, y - h / 2, z), (x + w / 2, y + h * .3, z), (x - w * .3, y + h / 2, z)), shade(STAIN, -.05) if x < 0 else shade(gown, -.30), cloth, out_dir=(0, 0, 1))


def arm_bandage(m, A):
    m.loft([((.262, 1.115, 0), .038, .042, .043), ((.275, 1.04, .012), .038, .043, .043), ((.296, .95, .032), .032, .037, .037)], lambda j, a: shade(BAND, -.10 * (int(a / 45) % 2)), A, n=8, caps=(False, False))


def head_bandage(m):
    m.loft([((0, 1.695, -.002), .083, .087, .106), ((0, 1.735, -.004), .083, .083, .106)], lambda j, a: shade(BAND, -.08 * (int(a / 36) % 2)), HD, n=14, caps=(False, False), power=2.4)
    m.box((.052, 1.716, .068), (.034, .026, .010), STAIN, HD, euler(y=38))


def arm_stain(m, A):
    m.box((.300, 1.03, .018), (.012, .06, .04), STAIN, A)


def body(who, before=False, left_hand=None):
    """before: on the ward, before October, without what tools/build_october.py adds as parts of their own.
    left_hand(m, skin, hand, fingers): a better one, for the last picture."""
    gown, flesh, hair, style, hurt, long_sleeves = PEOPLE[who]
    if before:
        hurt, long_sleeves = 'none', False
    m = Mesh(seed=len(who) * 31)
    # legs and bare feet
    for side, s in (('Left', 1), ('Right', -1)):
        L, F = limb(side), foot(side)
        m.loft([((s * .094, .84, 0), .066, .076, .082), ((s * .104, .69, 0), .060, .068, .074), ((s * .115, .545, 0), .050, .058, .054), ((s * .118, .485, .004), .048, .058, .050),
                ((s * .120, .425, 0), .044, .048, .056), ((s * .123, .33, -.006), .045, .042, .064), ((s * .126, .20, -.010), .034, .036, .046), ((s * .128, .10, -.012), .034, .040, .044)],
               lambda j, a: shade(flesh, (.06 if (a < 50 or a > 310) and j in (2, 3) else 0) - (.12 if 90 < a < 270 else 0)), L, n=8, caps=(False, True))
        m.loft([((s * .129, .045, -.070), .030, .034, .030), ((s * .129, .058, -.03), .036, .044, .040), ((s * .131, .048, .04), .040, .038, .034), ((s * .133, .032, .10), .046, .022, .026), ((s * .133, .024, .150), .040, .014, .018)],
               lambda j, a: shade(flesh, -.10 if j > 2 else -.04), F, n=8, axis='z')
        for i in range(5):
            x = s * (.133 + (.030 - i * .015) * -1)
            m.box((x, .020, .160 - .004 * i), (.012, .016, .024), shade(flesh, -.12), F)
        if hurt == 'leg' and s < 0:
            m.loft([((s * .121, .40, -.002), .051, .054, .064), ((s * .123, .33, -.006), .051, .048, .070), ((s * .126, .22, -.010), .042, .042, .054)], lambda j, a: shade(BAND, -.10 * (int(a / 30) % 2)), L, n=8, caps=(False, False))
            m.box((s * .123 + .02, .33, .052), (.045, .07, .012), STAIN, L)
    # the gown, tied at the back, longer than a scrub top
    m.loft([((0, .52, .004), .215, .150, .160), ((0, .60, .002), .208, .142, .152), ((0, .72, 0), .200, .130, .142), ((0, .84, 0), .188, .116, .128), ((0, .98, 0), .172, .102, .112), ((0, 1.09, 0), .164, .098, .106),
            ((0, 1.19, 0), .170, .102, .108), ((0, 1.31, -.004), .184, .104, .116), ((0, 1.40, -.008), .186, .098, .116), ((0, 1.445, -.012), .142, .080, .100), ((0, 1.475, -.014), .074, .060, .072)],
           lambda j, a: shade(gown, (.06 if j >= 7 else -.10 if j == 0 else 0) - (.13 if int(a / 24) % 2 and j < 6 else 0) - (.08 if 80 < a < 280 else 0)), cloth, n=15, power=2.3, caps=(True, False))
    for y in (1.36, 1.12):
        m.box((0, y, -.128 if y > 1.2 else -.112), (.05, .012, .012), shade(gown, .20), trunk)                          # the ties
    if not before:
        stains(m, gown)
    # neck and head, hollow cheeks
    m.loft([((0, 1.42, -.012), .056, .050, .058), ((0, 1.50, -.010), .043, .042, .050), ((0, 1.58, -.004), .045, .042, .052)], shade(flesh, -.14),
           lambda p: blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .06)), HD, smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))
    m.loft([((0, 1.543, .040), .024, .028, .026), ((0, 1.565, .022), .041, .058, .038), ((0, 1.605, 0), .058, .078, .060), ((0, 1.645, 0), .070, .079, .085), ((0, 1.695, 0), .074, .080, .095),
            ((0, 1.742, 0), .069, .070, .091), ((0, 1.772, -.005), .043, .042, .058)],
           lambda j, a: shade(flesh, (-.16 if j in (1, 2) and (30 < a < 80 or 280 < a < 330) else 0) - (.10 if 60 < a < 300 else 0)), HD, n=14, power=2.4)
    m.tri(((-.014, 1.612, .076), (.014, 1.612, .076), (0, 1.617, .106)), shade(flesh, -.24), HD, out_dir=(0, -1, .3))
    for s in (-1, 1):
        m.tri(((s * .014, 1.612, .076), (0, 1.617, .106), (0, 1.674, .080)), shade(flesh, -.10 if s > 0 else .06), HD, out_dir=(s, 0, .6))
        m.quad(((s * .013, 1.674, .0800), (s * .058, 1.675, .0660), (s * .054, 1.638, .0675), (s * .016, 1.639, .0820)), shade(flesh, -.46), HD, out_dir=(0, 0, 1))
        m.quad(((s * .018, 1.6670, .0825), (s * .050, 1.6660, .0728), (s * .047, 1.6500, .0738), (s * .021, 1.6500, .0835)), '#e2ddd2', HD, out_dir=(0, 0, 1))
        m.quad(((s * .030, 1.6640, .0805), (s * .038, 1.6640, .0780), (s * .038, 1.6535, .0785), (s * .030, 1.6535, .0813)), DARK, HD, out_dir=(0, 0, 1))
        m.box((s * .036, 1.6830, .0780), (.046, .007, .010), hair, HD, euler(y=s * 17, z=-s * 12))                       # brows, up in the middle
        m.loft([((s * .075, 1.636, -.010), .006, .008, .010), ((s * .080, 1.654, -.012), .009, .014, .016), ((s * .081, 1.676, -.012), .008, .012, .016)], shade(flesh, -.08), HD, n=6)
    m.box((0, 1.5880, .0835), (.036, .008, .006), '#5d3a34', HD)
    m.box((0, 1.5800, .0805), (.024, .005, .008), shade(flesh, -.12), HD)
    if style != 'thin':
        m.loft([((0, 1.716, -.006), .080, .072, .100), ((0, 1.745, -.008), .079, .070, .100), ((0, 1.772, -.010), .061, .054, .078), ((0, 1.786, -.012), .030, .028, .040)], shade(hair, .06), HD, n=14)
    low = {'short': 1.640, 'long': 1.440, 'wild': 1.575, 'thin': 1.655}[style]
    out = {'short': 0, 'long': .010, 'wild': .014, 'thin': -.004}[style]
    m.loft([((0, low, -.016), .066 + out, .02, .084 + out), ((0, 1.665, -.008), .078 + out, .02, .098 + out), ((0, 1.716, -.006), .081, .03, .101)],
           lambda j, a: shade(hair, -.08 * (int(a / 20) % 2)), lambda p: blend(HD, UC, .5 * smooth((1.56 - p[1]) / .10)), n=11, arc=(88, 272))
    if style in ('wild', 'long'):
        for i in range(11):
            t = math.radians(-100 + i * 20 + (i * 37) % 11)
            d, e = np.array([math.sin(t), 0, math.cos(t)]), np.array([math.cos(t), 0, -math.sin(t)])
            c = np.array([0, 1.742, -.008])
            drop = -.02 - .05 * (i % 3) if style == 'wild' else -.09
            m.spike((c + d * .074 - e * .016, c + d * .074 + e * .016, c + d * .055 + (0, .03, 0)), c + d * (.112 if style == 'wild' else .090) + e * .02 + (0, drop, 0), shade(hair, .10), HD)
    if hurt == 'head':
        head_bandage(m)
    # arms
    for side, s in (('Left', 1), ('Right', -1)):
        A, H, G = arm(side), only(side + 'Hand'), only(side + 'MiddleProximal')
        m.loft([((s * .140, 1.445, -.010), .028, .040, .052), ((s * .186, 1.425, -.008), .040, .054, .062), ((s * .220, 1.37, -.006), .049, .058, .066), ((s * .238, 1.25, -.005), .060, .066, .072), ((s * .244, 1.18, -.004), .066, .070, .076)],
               lambda j, a: shade(gown, (.06 if j < 2 else 0) - .08 * (int(a / 40) % 2)), A, n=9)
        m.loft([((s * .238, 1.27, -.005), .030, .036, .038), ((s * .252, 1.17, -.004), .030, .036, .036), ((s * .262, 1.115, 0), .031, .035, .036), ((s * .270, 1.06, .008), .031, .036, .036), ((s * .288, .98, .025), .027, .032, .032), ((s * .310, .888, .045), .020, .025, .025)],
               lambda j, a: shade(flesh, -.03 if a < 90 or a > 270 else -.14), A, n=8)
        if long_sleeves:                                                                                                # the straps of the cell, torn
            m.loft([((s * .250, 1.19, -.004), .058, .060, .064), ((s * .270, 1.06, .008), .050, .054, .056), ((s * .300, .93, .036), .044, .050, .050), ((s * .318, .80, .050), .040, .056, .050), ((s * .320, .70, .050), .030, .048, .042)],
                   lambda j, a: shade(gown, -.04 - .08 * (int(a / 40) % 2)), A, n=8)
            m.box((s * .305, .905, .045), (.10, .035, .10), '#7a5a3a', A, euler(z=s * 12))
            continue
        if s > 0 and left_hand:
            left_hand(m, flesh, H, G)
            continue
        m.loft([((s * .310, .893, .044), .020, .026, .026), ((s * .314, .855, .048), .022, .038, .034), ((s * .318, .805, .050), .020, .040, .038), ((s * .319, .775, .050), .017, .038, .036)], shade(flesh, -.06), H, n=8)
        for z, end in ((.081, .706), (.061, .695), (.040, .700), (.020, .717)):
            m.loft([((s * .319, .790, z), .0088, .0088, .0088), ((s * .310, end, z), .0062, .0062, .0062)], shade(flesh, -.10), G, n=5)
        m.loft([((s * .309, .850, .076), .0100, .0100, .0100), ((s * .299, .775, .106), .0070, .0070, .0070)], shade(flesh, -.08), H, n=5)
        if hurt == 'arm' and s > 0:
            arm_bandage(m, A)
            arm_stain(m, A)
        if s < 0:
            m.loft([((s * .306, .905, .041), .025, .030, .030), ((s * .309, .892, .044), .025, .030, .030)], '#e8ebe6', A, n=8, caps=(False, False))   # the wristband
    return m


legs, moves = human.legs(), human.Moves(human.legs(), .92, stoop=9)


def hug(r, tight=1.):
    """Arms round himself."""
    for side, s in (('Left', 1), ('Right', -1)):
        r[side + 'UpperArm'] = euler(x=-30 * tight, z=-s * 4)
        r[side + 'LowerArm'] = euler(x=-78 * tight, y=-s * 62 * tight)
        r[side + 'MiddleProximal'] = euler(z=-s * 24)


def stand():
    seconds, out, worst = moves.still(3.2, .900 - .92, 8, 30, 0, {'Left': legs.flat(.05), 'Right': legs.flat(-.05)}, 0, look=14)
    for i, (r, _) in enumerate(out):
        hug(r, 1 + .03 * math.sin(math.tau * 3 * i / (len(out) - 1)))
    return seconds, out, worst


def walk():
    seconds, out, worst = moves.moving(WALK, .56, .52, .32, .856 - .92, .016, .05, -10, 34, 12, 14, 34, 9, phase=.13)
    for i, (r, _) in enumerate(out):
        s = math.sin(math.tau * i / (len(out) - 1))
        r['LeftUpperArm'], r['LeftLowerArm'] = euler(x=-28, z=-6), euler(x=-80, y=-58)                                   # one arm across his belly
        r['Chest'] = r['Chest'] @ euler(z=3 * s)
    return seconds, out, worst


def folded(seconds, hip, back, thigh, knee, lean, head, rock, frames=36):
    """Sitting. hip: how high above the floor. thigh, knee: turns in degrees."""
    out = []
    for i in range(frames + 1):
        t = math.tau * i / frames
        r = {'Hips': euler(x=back + rock * math.sin(t)), 'Spine': euler(x=lean * .4), 'Chest': euler(x=lean * .35), 'UpperChest': euler(x=lean * .25),
             'Neck': euler(x=head * .5), 'Head': euler(x=head * .5, y=7 * math.sin(t) ** 3)}
        for side, s in (('Left', 1), ('Right', -1)):
            r[side + 'UpperLeg'] = euler(x=-thigh - back - s * 3, z=s * 3)
            r[side + 'LowerLeg'] = euler(x=knee + s * 3)
            r[side + 'Foot'] = euler(x=thigh - knee)
        hug(r)
        out.append((r, np.array([0., hip - .95 + .004 * math.sin(2 * t), 0.])))
    return seconds, out, 0


def cower():
    """On the floor, knees up, arms round them."""
    seconds, out, worst = folded(3.6, .118, -6, 146, 136, 30, 12, 2.)
    for r, _ in out:
        for side, s in (('Left', 1), ('Right', -1)):
            r[side + 'UpperArm'] = euler(x=-62, z=s * 6)
            r[side + 'LowerArm'] = euler(x=-46, y=-s * 60)
    return seconds, out, worst


takes = {'Idle': stand(), 'Walk': walk(), 'Cower': cower(), 'Sit': folded(4., .50, 0, 88, 86, 16, 6, 1.)}
sk = Skeleton(human.bones())
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for who in PEOPLE:
        m = body(who)
        rest = skin(m, sk, {}, (0, 0, 0))
        print(f'{who}: {m.count} triangles, height {rest[:, 1].max():.2f}')
        animations = human.report(takes, m, sk)
        path = os.path.join(OUT, who + '.glb')
        write_glb(path, 'Patient', m, sk, animations, {'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .9}}})
        print(f'  {os.path.getsize(path) / 1024:.0f} KB')
