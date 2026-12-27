"""Builds assets/characters/nurse/nurse.glb, the night nurse as sheets 01b, 01d and 08b draw it: a white cap over a head
without a face, a dark dress to the shins, an apron and long gray hands.

    python3 tools/build_nurse.py        (needs numpy)

This overwrites the .glb. Stop using it once the model is edited by hand in Blender.
"""
import math
import os

import numpy as np

from charkit import Legs, Mesh, Skeleton, blend, euler, shade, skin, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'nurse', 'nurse.glb')
STAIN, CAP, BAND, VOID, WATCH = '#4c3a30', '#d5dcda', '#6d1f1f', '#050607', '#a9aeb0'

bones = [('Hips', None, (0, .98, 0)), ('Spine', 'Hips', (0, 1.08, 0)), ('Chest', 'Spine', (0, 1.20, -.005)), ('UpperChest', 'Chest', (0, 1.33, -.01)),
         ('Neck', 'UpperChest', (0, 1.47, -.01)), ('HeadTurn', 'Neck', (0, 1.55, 0)), ('Head', 'HeadTurn', (0, 1.58, .01))]
for side, s in (('Left', 1), ('Right', -1)):
    bones += [(side + 'Shoulder', 'UpperChest', (s * .04, 1.43, -.01)), (side + 'UpperArm', side + 'Shoulder', (s * .165, 1.42, -.015)),
              (side + 'LowerArm', side + 'UpperArm', (s * .20, 1.12, -.02)), (side + 'Hand', side + 'LowerArm', (s * .215, .84, .01))]
for side, s in (('Left', 1), ('Right', -1)):
    bones += [(side + 'UpperLeg', 'Hips', (s * .085, .95, 0)), (side + 'LowerLeg', side + 'UpperLeg', (s * .085, .51, 0)),
              (side + 'Foot', side + 'LowerLeg', (s * .08, .09, -.02)), (side + 'Toes', side + 'Foot', (s * .08, .03, .08))]
sk = Skeleton(bones)
only = lambda b: {b: 1.}
UC, HD = only('UpperChest'), only('Head')


# ---------------------------------------------------------------- weights
def trunk(p):
    w = {'Hips': 1.}
    for name, y in (('Spine', 1.08), ('Chest', 1.20), ('UpperChest', 1.33)):
        w = blend(w, {name: 1.}, smooth((p[1] - y) / .10 + .5))
    return w


def cloth(p):
    """The skirt hangs from the hips and follows both legs, more the lower it is."""
    left = smooth(p[0] / .26 + .5)
    w = blend(trunk(p), {'LeftUpperLeg': left, 'RightUpperLeg': 1 - left}, .8 * smooth((.98 - p[1]) / .34))
    return blend(w, {'LeftLowerLeg': left, 'RightLowerLeg': 1 - left}, .55 * smooth((.56 - p[1]) / .24))


def arm(side):
    elbow, wrist = (sk.pivot[sk.index[side + n]] for n in ('LowerArm', 'Hand'))

    def f(p):
        w = blend({'UpperChest': .4, side + 'Shoulder': .6}, {side + 'UpperArm': 1.}, smooth((abs(p[0]) - .12) / .06))
        w = blend(w, {side + 'LowerArm': 1.}, smooth((elbow[1] - p[1]) / .08 + .5))
        return blend(w, {side + 'Hand': 1.}, smooth((wrist[1] - p[1]) / .04 + .5))
    return f


def limb(side):
    return lambda p: blend(blend({side + 'UpperLeg': 1.}, {side + 'LowerLeg': 1.}, smooth((.51 - p[1]) / .10 + .5)), {side + 'Foot': 1.}, smooth((.11 - p[1]) / .05 + .5))


def foot(side):
    return lambda p: blend(only(side + 'Foot'), only(side + 'Toes'), smooth((p[2] - .08) / .05 + .5))


def neck(p):
    return blend(blend(UC, only('Neck'), smooth((p[1] - 1.45) / .05)), HD, smooth((p[1] - 1.58) / .05 + .5))


def face(m, flesh, hair):
    """She had one, before."""
    m.loft([((0, 1.553, .040), .022, .028, .026), ((0, 1.572, .026), .039, .056, .040), ((0, 1.612, .010), .056, .073, .060), ((0, 1.655, .008), .067, .075, .080), ((0, 1.705, .006), .071, .076, .090),
            ((0, 1.752, .004), .068, .070, .088), ((0, 1.800, 0), .046, .044, .058)],
           lambda j, a: shade(flesh, -.10 if 60 < a < 300 else 0), HD, n=14, power=2.3)
    m.tri(((-.012, 1.624, .080), (.012, 1.624, .080), (0, 1.629, .104)), shade(flesh, -.22), HD, out_dir=(0, -1, .3))
    for s in (-1, 1):
        m.tri(((s * .012, 1.624, .080), (0, 1.629, .104), (0, 1.684, .084)), shade(flesh, -.10 if s > 0 else .06), HD, out_dir=(s, 0, .6))
        m.quad(((s * .014, 1.683, .0825), (s * .055, 1.684, .0690), (s * .051, 1.652, .0705), (s * .017, 1.652, .0845)), shade(flesh, -.26), HD, out_dir=(0, 0, 1))
        m.quad(((s * .019, 1.6770, .0850), (s * .049, 1.6765, .0755), (s * .046, 1.6610, .0765), (s * .021, 1.6605, .0862)), '#ece8de', HD, out_dir=(0, 0, 1))
        m.quad(((s * .029, 1.6760, .0835), (s * .040, 1.6760, .0800), (s * .040, 1.6620, .0805), (s * .029, 1.6620, .0842)), '#3a2a1c', HD, out_dir=(0, 0, 1))
        m.box((s * .035, 1.6935, .0790), (.040, .006, .008), hair, HD, euler(y=s * 17, z=s * 4))
        m.box((s * .0145, 1.6005, .0815), (.013, .005, .006), '#8a3f3a', HD, euler(z=s * 24, y=s * 12))      # a small smile
        m.loft([((s * .072, 1.648, -.004), .006, .008, .010), ((s * .076, 1.664, -.006), .008, .013, .014), ((s * .077, 1.684, -.006), .007, .011, .014)], shade(flesh, -.08), HD, n=6)
    m.box((0, 1.5980, .0835), (.020, .006, .006), '#8a3f3a', HD)
    m.loft([((0, 1.716, .004), .0745, .074, .080), ((0, 1.758, .002), .0755, .077, .082), ((0, 1.790, 0), .060, .058, .066)], shade(hair, .06), HD, n=14, power=2.1, caps=(False, True))


def body(before=False):
    """before: with a face and clean, for the clip of October 1988. Her neck is as long as anybody's there."""
    m = Mesh(seed=208, jitter=.04)
    DRESS, APRON, SKIN, SHOE, STOCKING, HAIR = ('#7d9bb0', '#eceee8', '#b98764', '#dedbd0', '#d3bfa9', '#3b281e') if before else ('#1d242b', '#7f8883', '#8b9594', '#15171a', '#3c4347', '#20262b')
    # ---------------------------------------------------------------- legs and laced shoes
    for side, s in (('Left', 1), ('Right', -1)):
        L, F = limb(side), foot(side)
        m.loft([((s * .085, .60, 0), .055, .06, .06), ((s * .085, .50, 0), .046, .050, .050), ((s * .084, .38, -.012), .044, .042, .056), ((s * .082, .20, -.018), .030, .032, .036), ((s * .08, .10, -.02), .032, .036, .040)],
               lambda j, a: shade(STOCKING, .1 if a < 60 or a > 300 else -.1), L, n=8)
        m.loft([((s * .08, .045, -.075), .032, .042, .043), ((s * .08, .060, -.02), .038, .055, .058), ((s * .08, .045, .05), .044, .036, .043), ((s * .08, .034, .12), .044, .026, .032), ((s * .08, .026, .165), .030, .016, .024)],
               lambda j, a: shade(SHOE, .15 if a < 60 or a > 300 else 0), F, n=8, axis='z')
        m.box((s * .08, .014, -.055), (.056, .028, .05), shade(SHOE, -.3), F)

    # ---------------------------------------------------------------- dress
    GR = [((0, .31, 0), .245, .205, .205), ((0, .55, 0), .218, .180, .185), ((0, .80, -.003), .182, .145, .155), ((0, .97, -.005), .152, .115, .125), ((0, 1.08, -.005), .118, .092, .095),
          ((0, 1.20, -.005), .134, .108, .098), ((0, 1.32, -.008), .150, .122, .100), ((0, 1.41, -.012), .140, .092, .088), ((0, 1.465, -.012), .070, .055, .058)]
    m.loft(GR, lambda j, a: shade(DRESS, (.10 if j >= 5 else 0) - .22 * (int(a / 20) % 2 if j < 4 else 0)), cloth, n=18, caps=(False, False), power=2.1)


    def on_dress(angle, y, out=0.):
        for (c0, w0, f0, b0), (c1, w1, f1, b1) in zip(GR, GR[1:]):
            if y <= c1[1] or c1 is GR[-1][0]:
                t = max(0, (y - c0[1]) / (c1[1] - c0[1]))
                mix = lambda p, q: p + (q - p) * t
                s, k = math.sin(math.radians(angle)), math.cos(math.radians(angle))
                u, v = math.copysign(abs(s) ** (2 / 2.1), s), math.copysign(abs(k) ** (2 / 2.1), k)
                return np.array([u * (mix(w0, w1) + out), y, mix(c0[2], c1[2]) + v * ((mix(f0, f1) if k > 0 else mix(b0, b1)) + out)])


    # ---------------------------------------------------------------- apron, bib and straps
    n = 6
    rows = [(1.36, 34), (1.32, 35), (1.20, 41), (1.08, 52), (.97, 56), (.80, 54), (.55, 53), (.40, 52)]
    grid = [[on_dress(-h + 2 * h * i / n, y, .010 + .034 * smooth((1.0 - y) / .5)) for i in range(n + 1)] for y, h in rows]
    for j, (a, b) in enumerate(zip(grid, grid[1:])):
        for i in range(n):
            m.quad((a[i], a[i + 1], b[i + 1], b[i]), shade(APRON, -.10 * (i % 2) - .05 * j), cloth, out_dir=(a[i] + b[i + 1]) * (1, 0, 1) + (0, 0, .1))
    for a, y, w, h in () if before else ((10, .70, 20, .16), (-24, .58, 15, .13), (22, .50, 12, .08), (-8, 1.16, 14, .07)):                        # old stains
        up = .016 + .036 * smooth((1.0 - y) / .5)
        m.quad([on_dress(a - w / 2, y - h / 2, up), on_dress(a + w / 2, y - h * .3, up), on_dress(a + w * .35, y + h / 2, up), on_dress(a - w * .4, y + h * .4, up)], STAIN, cloth, out_dir=(math.sin(math.radians(a)), 0, 1))
    m.loft([((0, 1.065, -.005), .130, .104, .106), ((0, 1.100, -.005), .129, .103, .105)], shade(APRON, .08), trunk, n=18, caps=(False, False), power=2.1)
    for s in (-1, 1):
        m.ribbon([on_dress(s * 32, 1.355, .012), on_dress(s * 38, 1.41, .012), np.array([s * .085, 1.458, -.02]), on_dress(180 - s * 40, 1.40, .012), on_dress(180 - s * 14, 1.10, .012)], .034, APRON, trunk, lambda p: (p[0], .25, p[2] + .01), .004)
        m.quad(((s * .012, 1.462, .052), (s * .070, 1.470, .030), (s * .092, 1.415, .070), (s * .030, 1.400, .092)), CAP, UC, out_dir=(0, .3, 1))   # collar
    m.box((.075, 1.30, .118), (.026, .030, .010), WATCH, UC)                                                                     # a watch, pinned on upside down
    m.box((.075, 1.325, .114), (.006, .030, .006), WATCH, UC)

    # ---------------------------------------------------------------- a head without a face
    m.loft([((0, 1.44, -.010), .046, .042, .046), ((0, 1.52, -.004), .038, .036, .040), ((0, 1.61, .008), .040, .038, .044)], shade(SKIN, -.14 if before else -.45), neck, n=9, caps=(False, False))
    if before:
        face(m, SKIN, HAIR)
    else:
        m.loft([((0, 1.560, .030), .030, .040, .030), ((0, 1.590, .018), .052, .066, .056), ((0, 1.650, .012), .066, .078, .082), ((0, 1.710, .008), .071, .078, .090), ((0, 1.765, .004), .068, .070, .086), ((0, 1.805, 0), .046, .046, .058)],
               VOID, HD, n=14, power=2.1, material='void')
    m.loft([((0, 1.60, -.030), .050, .010, .050), ((0, 1.66, -.040), .066, .020, .062), ((0, 1.73, -.030), .075, .040, .072), ((0, 1.79, -.012), .070, .056, .078), ((0, 1.818, -.006), .040, .036, .050)],
           lambda j, a: shade(HAIR, -.2 * (int(a / 26) % 2)), HD, n=14, power=2.1)                                          # hair, pinned back
    m.loft([((0, 1.640, -.105), .030, .02, .026), ((0, 1.672, -.112), .040, .02, .034), ((0, 1.705, -.105), .028, .02, .026)], HAIR, HD, n=8)
    # The cap stands up like a folded sheet, wider at the top.
    low, top = [], []
    for a in (-80, -52, -26, 0, 26, 52, 80):
        s, k = math.sin(math.radians(a)), math.cos(math.radians(a))
        low.append(np.array([.074 * s, 1.772 + .012 * abs(s), .004 + .076 * k]))
        top.append(np.array([.112 * s, 1.895 - .022 * abs(s) ** 2, -.004 + .088 * k]))
    side_ = lambda i, u: low[i] + (top[i] - low[i]) * u
    for i in range(6):
        out = (low[i] + low[i + 1]) * (1, 0, 1)
        for u0, u1, c in ((0, .30, CAP), (.30, .46, BAND), (.46, 1, CAP)):
            m.quad((side_(i, u0), side_(i + 1, u0), side_(i + 1, u1), side_(i, u1)), shade(c, -.08 * (i % 2)), HD, out_dir=out)
        m.tri((top[i], top[i + 1], (0, 1.850, -.055)), shade(CAP, -.12), HD, out_dir=(0, 1, 0))
        m.tri((low[i], low[i + 1], (0, 1.800, -.050)), shade(CAP, -.3), HD, out_dir=(0, -1, 0))

    # ---------------------------------------------------------------- arms: puffed cuffs, long gray hands
    for side, s in (('Left', 1), ('Right', -1)):
        A, H = arm(side), only(side + 'Hand')
        m.loft([((s * .110, 1.420, -.012), .040, .046, .050), ((s * .162, 1.415, -.015), .050, .058, .058), ((s * .184, 1.33, -.016), .046, .054, .054), ((s * .196, 1.20, -.018), .038, .043, .043), ((s * .200, 1.12, -.02), .036, .040, .040),
                ((s * .206, 1.00, -.008), .033, .036, .036), ((s * .211, .905, .004), .029, .032, .032)], lambda j, a: shade(DRESS, .10 if j < 2 else -.12 if 90 < a < 270 else 0), A, n=9)
        m.loft([((s * .211, .885, .004), .036, .040, .040), ((s * .211, .925, .003), .036, .040, .040)], CAP, A, n=9)
        m.loft([((s * .213, .900, .005), .020, .026, .025), ((s * .215, .84, .010), .018, .028, .026), ((s * .217, .78, .014), .017, .040, .036), ((s * .218, .745, .016), .015, .040, .036)], lambda j, a: shade(SKIN, -.1 if a > 180 else .05), A, n=8)
        for i, (z, end) in enumerate(((.046, .565), (.024, .545), (.001, .555), (-.019, .60))):                                  # fingers a joint too long
            if before:                                                                                      # fingers like anybody's
                m.tube([(s * .218, .755, z), (s * .220, .715, z + .002), (s * .214, .665 + .010 * (i in (0, 3)), z)], .0095, shade(SKIN, -.06 * (i % 2)), H, n=5, sub=1)
                continue
            m.tube([(s * .218, .755, z), (s * .222, .69, z + .003), (s * .218, .63, z + .004), (s * .208, end, z)], .0095, shade(SKIN, -.06 * (i % 2)), H, n=5, sub=1)
        m.tube([(s * .213, .80, .046), (s * .206, .745, .070), (s * .200, .68, .074)], .010, SKIN, H, n=5, sub=1)
    if before:
        # Neighboring faces share their corners.
        for corner in {id(q): q for faces in m.tris.values() for corners, _, _, _ in faces for q in corners}.values():
            corner[1] -= .045 * smooth((corner[1] - 1.44) / .10)
    return m


# ---------------------------------------------------------------- movement
legs = Legs((.95, 0), .44, math.hypot(.42, .02), (.06, -.10), (.09, .055), math.degrees(math.atan2(.02, .42)), ball_height=.03)


def upper(r, lean, twist, reach, elbow, look, tilt, spread=3., p=0., grip=0.):
    """reach: degrees both arms are forward. look: degrees the head is up. tilt: degrees it hangs to the side."""
    for name, share in (('Spine', .35), ('Chest', .35), ('UpperChest', .30)):
        r[name] = euler(x=lean * share, y=twist * share)
    r['Neck'] = euler(x=-look * .5, y=-twist * .5, z=tilt * .4)
    r['Head'] = euler(x=-look * .5, y=-twist * .5, z=tilt * .6)
    for side, s, lag in (('Left', 1, 0), ('Right', -1, 1)):
        r[side + 'UpperArm'] = euler(x=-reach - lean * .8 + 3 * math.sin(math.tau * p + lag), z=s * spread)
        r[side + 'LowerArm'] = euler(x=-elbow)
        r[side + 'Hand'] = euler(x=-grip, z=-s * 3)


def moving(speed, cycle, stance, reach, hip, bob, lift, strike, push, lean, arms, elbow, swing, tilt, frames=24):
    at, out, worst = legs.gait(speed, cycle, stance, reach, lift, strike, push), [], 0
    for i in range(frames + 1):
        p = i / frames
        roll = -1.4 * math.sin(math.tau * p)
        offset = np.array([-.95 * math.sin(math.radians(roll)), hip - .95 + bob * math.cos(2 * math.tau * (p - .12)), 0.])
        r = {'Hips': euler(z=roll)}
        worst = max(worst, legs.solve(r, offset, {'Left': at(p), 'Right': at(p + .5)}, 0))
        upper(r, lean, swing * math.cos(math.tau * p), arms, elbow, lean * .9, tilt, p=p, grip=arms * .25)
        out.append((r, offset))
    return cycle, out, worst


def still(seconds, lean, arms, elbow, look, tilt, sway, busy=0., frames=48):
    out, worst = [], 0
    for i in range(frames + 1):
        p = i / frames
        roll = sway * math.sin(math.tau * p)
        offset = np.array([-.95 * math.sin(math.radians(roll)), -.022, 0.])
        r = {'Hips': euler(z=roll)}
        worst = max(worst, legs.solve(r, offset, {'Left': legs.flat(.03), 'Right': legs.flat(-.04)}, 0))
        upper(r, lean + busy * .3 * math.sin(2 * math.tau * p), 0, arms + busy * math.sin(math.tau * p), elbow, look, tilt, p=p)
        if busy:                                                                                                             # smoothing the sheet, hand after hand
            for side, s in (('Left', 1), ('Right', -1)):
                r[side + 'UpperArm'] = euler(x=-arms - s * busy * math.sin(2 * math.tau * p), z=s * (2 + busy * .5 * math.sin(2 * math.tau * p)))
        out.append((r, offset))
    return seconds, out, worst


def at_bars(seconds=6., frames=48):
    """One long hand round a bar of the gate, half a metre ahead."""
    _, out, worst = still(seconds, 5, 3, 10, 0, 10, .4, frames=frames)
    for r, _ in out:
        r['RightUpperArm'] = euler(x=-62, z=-6)
        r['RightLowerArm'] = euler(x=-38)
        r['RightHand'] = euler(x=16, y=0)
    return seconds, out, worst


def grab(seconds=1.3, frames=39):
    """Both hands come up and close. They hold from 0.4 to 0.65 s."""
    keys = [(0, 8, 62, 18, 10, 0), (.28, -4, 96, 52, 14, 0), (.45, 20, 92, 6, 0, .12), (.70, 22, 84, 14, 0, .13), (1.3, 6, 10, 8, 0, 0)]
    out, worst = [], 0
    for i in range(frames + 1):
        t = seconds * i / frames
        a, b = next((a, b) for a, b in zip(keys, keys[1:]) if t <= b[0] + 1e-9)
        u = smooth((t - a[0]) / (b[0] - a[0]))
        lean, arms, elbow, tilt, step = (x + (y - x) * u for x, y in zip(a[1:], b[1:]))
        offset = np.array([0., -.030 - step / 4, step])
        r = {'Hips': euler()}
        worst = max(worst, legs.solve(r, offset, {'Left': legs.flat(.03 + step * 1.8), 'Right': legs.flat(-.04, 110 * step)}, 0))
        upper(r, lean, 0, arms, elbow, lean * .9, tilt, spread=-2, grip=20 * smooth(t / .5))
        out.append((r, offset))
    return seconds, out, worst


takes = {
    'Idle': still(6., 3, 4, 14, 2, 9, .5),
    'Tend': still(3., 34, 22, 14, -8, 4, .3, busy=9),
    'Walk': moving(.8, 1.2, .62, .29, .915, .006, .05, -8, 24, 3, 4, 12, 3, 9),
    'Hunt': moving(3.2, .60, .42, .37, .880, .012, .12, -8, 42, 13, 58, 22, 5, -14),
    'Grab': grab(),
    'Bars': at_bars(),
}

if __name__ == '__main__':
    m = body()
    animations = {}
    print(f'{m.count} triangles, {len(sk.names)} bones')
    rest = skin(m, sk, {}, (0, 0, 0))
    print(f'rest: height {rest[:, 1].max():.3f}  x {rest[:, 0].min():.3f} to {rest[:, 0].max():.3f}  lowest {rest[:, 1].min():.3f}')
    for title, (seconds, frames, worst) in takes.items():
        animations[title] = (seconds, frames)
        v = [skin(m, sk, r, o) for r, o in frames[::6]]
        print(f'{title:9} top {max(q[:, 1].max() for q in v):.2f}  lowest {min(q[:, 1].min() for q in v):+.3f}  front {max(q[:, 2].max() for q in v):.2f}  leg stretch {worst * 1000:.0f} mm')

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    plain = lambda name, rough: {'name': name, 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': rough}}
    write_glb(OUT, 'Nurse', m, sk, animations, {'body': plain('Body', .85), 'void': plain('Void', 1)}, free=('HeadTurn',))
    print(f'{os.path.getsize(OUT) / 1024:.0f} KB')
