"""Builds the people of the October 1988 clip, assets/characters/october/*.glb: Dr. Jose in his white coat and at the
operating table, the night nurse with her face, the four patients in clean gowns, and case 14. The same bodies as in the
game, with takes that are as long as their shots, see scripts/october_clip.gd.

    python3 tools/build_october.py        (needs numpy)

This overwrites the .glb files.
"""
import math
import os
import sys

import numpy as np

import build_nurse
import build_patient
import build_surgeon
import human
from charkit import Mesh, euler, shade, smooth, write_glb

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'october')
FPS = 24


def unit(v):
    return v / np.linalg.norm(v)


# ---------------------------------------------------------------- what the people of the game do not have
def vein(m, points, thick, start, end, weights, sides=5, sub=4):
    """A black vein through these points. Its color is not a color: red is how far along the whole growth it lies, 0 to 1,
    and green how thick it is, 1 for 2 cm. assets/shaders/black_vein.gdshader lets it creep on."""
    p = [np.asarray(q, float) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    line = [.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3)
            for a, b, c, d in zip(p, p[1:], p[2:], p[3:]) for u in (i / sub for i in range(sub))] + [p[-2]]
    side, rings, tris = np.array([1., 0, 0]), [], m.tris.setdefault('vein', [])
    for i, q in enumerate(line):
        along = unit(line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)])
        side = side - along * (side @ along)
        side = unit(side) if np.linalg.norm(side) > 1e-3 else unit(np.cross(along, (0, 0, 1.)))
        r = thick * (1 - .72 * i / (len(line) - 1))
        rings.append([q + r * (side * math.cos(math.tau * k / sides) + np.cross(along, side) * math.sin(math.tau * k / sides)) for k in range(sides)])
    for j in range(len(line) - 1):
        part = j / (len(line) - 1)
        mark = np.array([start + (end - start) * part, thick * (1 - .72 * part) / .02, 0.])
        for k in range(sides):
            # Each corner knows its own way out from the middle, so that the shader can make the vein thinner.
            a, b, c, d = [(rings[i][n], unit(rings[i][n] - line[i])) for i, n in ((j, k), (j, (k + 1) % sides), (j + 1, (k + 1) % sides), (j + 1, k))]
            for t in ((a, b, c), (a, c, d)):
                n = np.cross(t[1][0] - t[0][0], t[2][0] - t[0][0])
                if np.linalg.norm(n) < 1e-12:
                    continue
                if n @ sum(way for _, way in t) < 0:
                    t = (t[0], t[2], t[1])
                tris.append(([q for q, _ in t], np.array([way for _, way in t]), mark, [weights(q) if callable(weights) else weights for q, _ in t]))


def good_hand(m, flesh, H, G):
    """The left hand of whoever tells the story, for the last picture: with joints, knuckles and nails. Its back is +x,
    the thumb is in front."""
    m.loft([((.309, .905, .043), .020, .024, .024), ((.311, .885, .045), .0185, .026, .026), ((.314, .862, .047), .0180, .033, .031), ((.316, .835, .049), .0175, .040, .037), ((.318, .808, .050), .0160, .042, .040), ((.319, .786, .050), .0125, .040, .038)],
           lambda j, a: shade(flesh, (-.02 if a < 180 else -.12) - .04 * (int(a / 30) % 2)), H, n=14, power=2.7)
    for z, long, wide, lean in ((.081, .072, 1., .010), (.060, .081, 1.04, .002), (.039, .074, 1., -.006), (.020, .058, .88, -.014)):
        m.loft([((.330, .806, z), .0045, .0045, .0045), ((.3335, .793, z), .0062, .0092, .0085), ((.331, .779, z), .0040, .0050, .0050)], shade(flesh, .05), H, n=7)   # the knuckle
        rings = []
        for part, r in ((-.10, .0092), (.10, .0090), (.34, .0082), (.44, .0091), (.54, .0083), (.72, .0072), (.80, .0077), (.88, .0070), (.97, .0060), (1.0, .0034)):
            bend = .020 * max(0., part) ** 1.8                                                                     # curved a little, toward the palm
            rings.append(((.3215 - bend, .790 - long * part, z + lean * part), r * wide * .94, r * wide, r * wide))
        m.loft(rings, lambda j, a: shade(flesh, -.03 - (.07 if j in (3, 6) else 0) - (.09 if 180 < a < 360 else 0)), G, n=8)
        c, _, _, _ = rings[7]
        w = .0052 * wide
        m.quad([(c[0] + .0072 * wide, c[1] + .0075, c[2] - w), (c[0] + .0072 * wide, c[1] + .0075, c[2] + w), (c[0] + .0050 * wide, c[1] - .0085, c[2] + w * .8), (c[0] + .0050 * wide, c[1] - .0085, c[2] - w * .8)],
               '#e3c6b0', G, out_dir=(1, 0, 0))
        m.tube([(.3305, .803, z), (.3335, .845, .050 + (z - .050) * .62), (.3310, .880, .046 + (z - .050) * .30)], .0032, shade(flesh, .03), H, n=5, sub=2)                 # the tendon to it
    m.loft([((.309, .872, .066), .0110, .0115, .0140), ((.306, .846, .081), .0118, .0120, .0125), ((.302, .815, .096), .0095, .0100, .0098), ((.300, .800, .102), .0098, .0102, .0100), ((.297, .778, .108), .0084, .0088, .0086), ((.295, .762, .110), .0046, .0050, .0050)],
           lambda j, a: shade(flesh, -.05 - (.06 if j == 2 else 0)), H, n=8)
    m.quad([(.3065, .790, .1035), (.3055, .789, .1125), (.3015, .771, .1140), (.3025, .772, .1055)], '#e3c6b0', H, out_dir=(1, 0, .4))


def hand_veins(m, bare):
    """From under the bandage over the back of the hand to two fingers. They lie on the skin of good_hand(). bare: there is
    no bandage any more, so they come from under the sleeve."""
    A, H, G = human.arm('Left'), {'LeftHand': 1.}, {'LeftMiddleProximal': 1.}
    both = lambda p: A(p) if p[1] > .905 else H
    if bare:
        vein(m, [(.2800, 1.200, -.004), (.2925, 1.115, 0), (.3015, 1.060, .008), (.3150, .980, .027)], .0046, 0., .01, both)
    vein(m, [(.3145, .985, .026), (.3190, .960, .031), (.3228, .936, .035), (.3290, .914, .0395), (.3325, .901, .042), (.3338, .884, .0445), (.3352, .862, .047)], .0032, 0., .34, both)
    vein(m, [(.3352, .862, .047), (.3368, .844, .0535), (.3352, .822, .063), (.3360, .804, .0715)], .0026, .33, .62, H)
    vein(m, [(.3360, .804, .0715), (.3392, .793, .0752), (.3365, .782, .0785), (.3300, .7655, .0815), (.3240, .750, .083), (.3185, .738, .084)], .0020, .62, .92, G)
    vein(m, [(.3352, .864, .047), (.3362, .838, .050), (.3358, .812, .053)], .0023, .35, .66, H)
    vein(m, [(.3358, .812, .053), (.3400, .794, .0563), (.3372, .782, .0585), (.3290, .763, .0605), (.3240, .746, .061), (.3185, .732, .0605)], .0018, .66, 1., G)
    vein(m, [(.3348, .868, .046), (.3352, .846, .0385), (.3345, .822, .034), (.3335, .802, .0335)], .0020, .38, .80, H)
    vein(m, [(.3366, .840, .0555), (.3345, .828, .069), (.3285, .820, .080)], .0015, .50, .74, H)
    vein(m, [(.3350, .840, .037), (.3310, .826, .024), (.3240, .818, .013)], .0013, .56, .82, H)
    vein(m, [(.3245, .930, .037), (.3235, .905, .056), (.3190, .885, .068)], .0015, .20, .46, both)


def lids(m, flesh):
    """Shut eyes, in front of the open ones."""
    for s in (-1, 1):
        m.quad(((s * .013, 1.6745, .0900), (s * .057, 1.6740, .0770), (s * .054, 1.6480, .0785), (s * .016, 1.6470, .0915)), shade(flesh, -.12), build_patient.HD, out_dir=(0, 0, 1))
        m.quad(((s * .017, 1.6505, .0925), (s * .053, 1.6510, .0800), (s * .052, 1.6470, .0803), (s * .018, 1.6462, .0925)), shade(flesh, -.62), build_patient.HD, out_dir=(0, 0, 1))
        m.quad(((s * .013, 1.6470, .0915), (s * .057, 1.6480, .0785), (s * .057, 1.6380, .0690), (s * .013, 1.6380, .0830)), shade(flesh, -.40), build_patient.HD, out_dir=(0, -.4, 1))


def taken_veins(m):
    """They come up both arms of Dr. Jose, first the right one, and over his neck to his eyes."""
    dice = np.random.default_rng(14)
    # From the finger tips to the shoulder: the middle of the arm, half its width and half its depth, as in build_surgeon.py.
    spine = [((.318, .770, .050), .020, .041), ((.314, .845, .048), .026, .042), ((.311, .893, .044), .028, .033), ((.290, .985, .024), .034, .039), ((.264, 1.110, 0), .037, .042), ((.252, 1.185, -.004), .046, .053),
             ((.243, 1.225, -.004), .062, .072), ((.236, 1.290, -.005), .057, .067), ((.222, 1.378, -.006), .050, .067), ((.188, 1.430, -.008), .042, .062), ((.140, 1.456, -.010), .032, .049)]
    lengths = np.cumsum([0.] + [np.linalg.norm(np.subtract(a[0], b[0])) for a, b in zip(spine, spine[1:])])

    def on_arm(s, part, turn, off=.002):
        far = part * lengths[-1]
        j = min(len(spine) - 2, max(0, int(np.searchsorted(lengths, far)) - 1))
        u = (far - lengths[j]) / (lengths[j + 1] - lengths[j])
        (a, wa, da), (b, wb, db) = spine[j], spine[j + 1]
        along = unit(np.subtract(b, a))
        x = unit(np.cross(along, (0, 0, 1.)))
        q = np.array(a) + (np.array(b) - a) * u + x * (wa + (wb - wa) * u + off) * math.cos(turn) + np.cross(along, x) * (da + (db - da) * u + off) * math.sin(turn)
        return q * (s, 1, 1)
    for s, begins, ends in ((-1, 0., .55), (1, .42, .92)):
        side = 'Left' if s > 0 else 'Right'
        W = build_surgeon.arm(side)
        weights = lambda p, W=W, side=side: W(p) if p[1] > .800 else {side + 'Hand': 1.}
        for i in range(6):
            first, turns = i * math.tau / 6, dice.uniform(.45, 1.0) * (1 if i % 2 else -1)
            until = dice.uniform(.80, 1.)
            pts = [on_arm(s, until * k / 11, first + turns * math.tau * .55 * k / 11 + .18 * math.sin(k * 1.9 + i)) for k in range(12)]
            vein(m, pts, .0085 - .0006 * i, begins, begins + (ends - begins) * until, weights, sub=2)
            for k in (3, 6, 8):
                at = pts[k]
                part = until * k / 11
                vein(m, [at] + [on_arm(s, min(1., part + .035 * q), first + turns * math.tau * .55 * k / 11 + (.30 + .30 * q) * (-1 if i % 2 else 1)) for q in (1, 2, 3)], .0042,
                     begins + (ends - begins) * part, begins + (ends - begins) * min(1., part + .16), weights, sub=2)
    # Up his neck and round the mask.
    neck = lambda p: build_surgeon.HD if p[1] > 1.565 else {'Neck': 1.} if p[1] > 1.485 else {'UpperChest': 1.}
    for s, start in ((-1, .50), (1, .62)):
        for i, (z, x) in enumerate(((.046, .040), (.020, .058), (-.012, .060))):
            pts = [(s * (x + .060), 1.462, z * .4 + .010), (s * (x + .016), 1.492, z * .8), (s * x, 1.525, z), (s * (x + .006), 1.560, z + .004), (s * (x + .024), 1.605, z + .008), (s * (.083 - .012 * (i == 0)), 1.645, z + .012), (s * (.079 - .016 * (i == 0)), 1.682, z + .022)]
            vein(m, pts, .0060, start + .03 * i, start + .34 + .03 * i, neck, sub=3)


class Actor:
    """Poses from a few numbers, so that a take is only a list of them. Hands and feet are put where they belong."""
    REST = dict(x=0., y=0., z=0., pitch=0., yaw=0., roll=0., lean=0., twist=0., side=0., up=0., turn=0., tilt=0.,
                lx=.33, ly=.88, lz=.10, rx=-.33, ry=.88, rz=.10, lout=.35, rout=.35, lh=0., rh=0., lt=0., rt=0., curl=18.,
                lf=.04, rf=-.05, lp=0., rp=0., breath=1.)

    def __init__(self, sk, legs, hip, fingers):
        self.sk, self.legs, self.hip, self.fingers, self.worst = sk, legs, hip, fingers, 0.

    def pose(self, t, **k):
        k = {**self.REST, **k}
        b = math.sin(math.tau * t / 3.4) * k['breath']
        offset = np.array([k['x'], k['y'] - .012 + .002 * b, k['z']])
        r = {'Hips': euler(x=k['pitch'], y=k['yaw'], z=k['roll'])}
        miss = self.legs.solve(r, offset, {'Left': self.legs.flat(k['lf'], k['lp']), 'Right': self.legs.flat(k['rf'], k['rp'])}, k['pitch'])
        self.worst = max(self.worst, miss)
        for name, share in (('Spine', .35), ('Chest', .35), ('UpperChest', .30)):
            r[name] = euler(x=(k['lean'] + b) * share, y=k['twist'] * share, z=k['side'] * share)
        r['Neck'] = euler(x=-k['up'] * .4, y=k['turn'] * .4, z=k['tilt'] * .4)
        r['Head'] = euler(x=-k['up'] * .6, y=k['turn'] * .6, z=k['tilt'] * .6)
        for side, s, c in (('Left', 1, 'l'), ('Right', -1, 'r')):
            self.reach(r, offset, side, np.array([k[c + 'x'], k[c + 'y'], k[c + 'z']]), np.array([s * k[c + 'out'], -1., -.35]))
            r[side + 'Hand'] = euler(x=-k[c + 'h'], y=s * k[c + 't'])
            if self.fingers:
                r[side + 'MiddleProximal'] = euler(z=-s * k['curl'])
        return r, offset

    def reach(self, r, offset, side, to, pole):
        """Puts the wrist there, with the elbow toward pole."""
        sk = self.sk
        a, b, c = (sk.pivot[sk.index[side + n]] for n in ('UpperArm', 'LowerArm', 'Hand'))
        r.pop(side + 'UpperArm', None)
        held, _ = sk.pose(r, offset)[sk.index[side + 'Shoulder']]
        shoulder = sk.pose(r, offset)[sk.index[side + 'UpperArm']][1]
        l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
        way = to - shoulder
        far = min(max(np.linalg.norm(way), abs(l1 - l2) + .01), (l1 + l2) * .998)
        n = unit(way)
        bend = math.acos((l1 * l1 + far * far - l2 * l2) / (2 * l1 * far))
        out = unit(pole - n * (pole @ n))
        elbow = shoulder + l1 * (n * math.cos(bend) + out * math.sin(bend))
        u1, v1 = unit(elbow - shoulder), unit(shoulder + n * far - elbow)
        hinge = unit(np.cross(u1, v1))

        def frame(along, axis):
            axis = unit(axis - along * (axis @ along))
            return np.column_stack((along, axis, np.cross(along, axis)))
        upper = frame(u1, hinge) @ frame(unit(b - a), np.array([-1., 0, 0])).T
        lower = frame(v1, hinge) @ frame(unit(c - b), np.array([-1., 0, 0])).T
        r[side + 'UpperArm'] = held.T @ upper
        r[side + 'LowerArm'] = upper.T @ lower

    def take(self, seconds, keys, more=None, frames=None):
        """keys: (when, {what changes}). Everything else stays as it was. more(t, k) adds what never stands still."""
        full, now = [], dict(self.REST)
        for when, change in keys:
            now = {**now, **change}
            full.append((when, now))
        out, n = [], frames or round(seconds * FPS)
        for i in range(n + 1):
            t = seconds * i / n
            j = max(0, sum(1 for when, _ in full if when <= t) - 1)
            (t0, a), (t1, b) = full[j], full[min(j + 1, len(full) - 1)]
            u = smooth((t - t0) / (t1 - t0)) if t1 > t0 else 0.
            k = {key: a[key] + (b[key] - a[key]) * u for key in a}
            if more:
                more(t, k)
            out.append(self.pose(t, **k))
        return seconds, out

    def run(self, speed, cycle, hold, frames=16, lean=12., hip=-.075, stance=.36, reach=.33, twist=8.):
        """On the spot, at this speed. hold(p): what the arms do."""
        at, out = self.legs.gait(speed, cycle, stance, reach, .16, -6, 42), []
        for i in range(frames + 1):
            p = i / frames
            c = math.cos(math.tau * p)
            k = {**self.REST, 'lean': lean, 'twist': twist * c, 'up': lean * .7, 'turn': -twist * c, **hold(p)}
            offset = np.array([.010 * math.sin(math.tau * p) + k['x'], hip - .022 * math.cos(2 * math.tau * (p - .10)), 0.])
            r = {'Hips': euler(x=4, z=1.5 * math.sin(math.tau * p))}
            self.worst = max(self.worst, self.legs.solve(r, offset, {'Left': at(p), 'Right': at(p + .5)}, 4))
            for name, share in (('Spine', .35), ('Chest', .35), ('UpperChest', .30)):
                r[name] = euler(x=k['lean'] * share, y=k['twist'] * share)
            r['Neck'], r['Head'] = euler(x=-k['up'] * .4, y=k['turn'] * .4), euler(x=-k['up'] * .6, y=k['turn'] * .6)
            for side, s, c in (('Left', 1, 'l'), ('Right', -1, 'r')):
                self.reach(r, offset, side, np.array([k[c + 'x'], k[c + 'y'], k[c + 'z']]), np.array([s * k[c + 'out'], -1., -.35]))
                r[side + 'Hand'] = euler(x=-k[c + 'h'], y=s * k[c + 't'])
                if self.fingers:
                    r[side + 'MiddleProximal'] = euler(z=-s * k['curl'])
            out.append((r, offset))
        return cycle, out


jose = lambda: Actor(build_surgeon.sk, human.legs(), .92, True)
patient = lambda: Actor(build_patient.sk, human.legs(), .92, True)
nurse = lambda: Actor(build_nurse.sk, build_nurse.legs, .95, False)
wave = lambda t, seconds, phase=0.: math.sin(math.tau * (t / seconds + phase))


# ---------------------------------------------------------------- the ward, a warm afternoon
# He sits on a stool, 0.92 m in front of whoever sits on the bed, whose left forearm lies out toward him. In his space:
ARM = np.array([[-.12, .90, .62], [-.10, .86, .36]])                                                                  # from the elbow to the wrist


def bandaging(who):
    """10.5 s. He winds it on until 6 s, then he looks up at the nurse and nods."""
    def more(t, k):
        busy = smooth(t / .4) * smooth((6.1 - t) / .5)
        turn = math.tau * t / 1.15
        k['rx'] += busy * .085 * math.sin(turn)
        k['ry'] += busy * .080 * math.cos(turn)
        k['rz'] += busy * (.05 - .025 * t)
        k['turn'] += 3 * wave(t, 5.)
        k['up'] -= 5 * max(0., math.sin(math.pi * min(1., max(0., (t - 7.6) / .55)))) + 4 * max(0., math.sin(math.pi * min(1., max(0., (t - 8.2) / .5))))
    sit = dict(y=.50 - .95, pitch=2, lean=20, up=-14, lf=.40, rf=.33, lx=.02, ly=.80, lz=.40, rx=-.13, ry=.92, rz=.52, lout=.7, rout=1.1, lt=60, rt=-10, rh=10, lh=-10, curl=34)
    return who.take(10.5, [(0, sit), (5.9, {}), (6.8, dict(lean=12, up=12, turn=-34, tilt=-4, rx=-.17, ry=.86, rz=.40, rh=0)), (9.4, {}), (10.4, dict(turn=4, up=2, lean=14))], more)


def treated(who):
    """The other side of it. The left arm is out, the head goes from the arm to him and to her."""
    # He sits 0.92 m away and looks the other way: x and z are turned round.
    elbow, wrist = (np.array([-p[0], p[1], .92 - p[2]]) for p in ARM)
    y = .60 - .95                                                                                                      # the bed is higher than the stool

    def more(t, k):
        k['ly'] += .004 * wave(t, 2.3)
        k['turn'] += 2 * wave(t, 4.1)
    sit = dict(y=y, pitch=-2, lean=9, up=-20, turn=12, lf=.34, rf=.27, lx=wrist[0], ly=wrist[1], lz=wrist[2], lout=.15, lh=4, rx=-.13, ry=.66, rz=.30, rout=.8, rh=20, curl=22)
    return who.take(10.5, [(0, sit), (2.2, {}), (3.0, dict(up=2, turn=0)), (4.6, {}), (5.4, dict(up=-18, turn=12)), (6.6, {}), (7.4, dict(up=6, turn=24, tilt=4)), (9.6, {}), (10.4, dict(turn=2))], more)


def at_the_bed(who):
    """She holds the tray, and looks from the arm to him."""
    def more(t, k):
        sway = wave(t, 5.2)
        k['x'] += .010 * sway
        k['roll'] -= .6 * sway
        nod = max(0., math.sin(math.pi * min(1., max(0., (t - 8.0) / .6))))
        k['up'] -= 7 * nod
    tray = dict(lean=4, up=-20, turn=18, lx=.17, ly=1.04, lz=.30, rx=-.17, ry=1.04, rz=.30, lout=.9, rout=.9, lh=62, rh=62)
    return who.take(10.5, [(0, tray), (3.4, {}), (4.2, dict(turn=-6, up=-16)), (5.6, {}), (6.6, dict(turn=30, up=-13, tilt=5)), (9.6, {}), (10.4, dict(turn=20))], more)


# ---------------------------------------------------------------- the hallway, at a run beside the gurney
PACE, STEP = 3.6, .62


def pushing(who):
    """Both hands on the bar at the head end, 0.94 m high and 0.50 m in front of him."""
    return who.run(PACE, STEP, lambda p: dict(lx=.24, ly=.95, lz=.46, rx=-.24, ry=.95, rz=.46, lout=.8, rout=.8, lh=44, rh=44, curl=52, lean=17, up=16))


def running_beside(who):
    """Her right hand on the rail, her left one swings."""
    def hold(p):
        c = math.cos(math.tau * p)
        return dict(lx=.24, ly=1.02 + .05 * c, lz=.20 + .20 * c, lout=.3, rx=-.36, ry=.96, rz=.26, rout=.7, rh=30, lean=13, up=12, turn=-26 - 6 * c)
    return who.run(PACE, STEP, hold)


# ---------------------------------------------------------------- the theatre
def at_the_table(who):
    """16 s, the whole operation. He works until 5, it comes out at 5.4, at 9 he is back at the table and presses on the
    patient's chest, at 13 it has his arm, at 14.6 he is on his knees."""
    def more(t, k):
        busy = smooth((5.2 - t) / .4)
        k['rx'] += busy * (.020 * wave(t, 1.7) + .008 * wave(t, .61))
        k['rz'] += busy * .016 * wave(t, 1.3, .3)
        k['ry'] += busy * .012 * wave(t, .9)
        k['lx'] += busy * .012 * wave(t, 2.3)
        press = smooth((t - 9.3) / .3) * smooth((12.5 - t) / .3)
        down = max(0., wave(t, .62)) * press
        for name in ('ly', 'ry'):
            k[name] -= .045 * down
        k['lean'] += 3.5 * down
        k['y'] -= .012 * down
        fight = smooth((t - 12.7) / .3) * smooth((15.2 - t) / .8)
        k['twist'] += fight * 5 * wave(t, .37)
        k['tilt'] += fight * 6 * wave(t, .29)
    work = dict(lean=22, up=-26, pitch=4, lx=.13, ly=1.09, lz=.44, rx=-.06, ry=1.13, rz=.45, lout=.9, rout=1.2, lh=30, rh=34, lf=.10, rf=-.08, curl=40)
    chest = dict(lean=26, up=-12, pitch=6, z=0., x=0., lx=.05, ly=1.10, lz=.44, rx=-.03, ry=1.13, rz=.44, lh=66, rh=66, lout=.5, rout=.5, lf=.08, rf=-.18, rp=14, turn=0, tilt=0, curl=12)
    return who.take(16., [
        (0, work), (4.6, dict(up=-24)), (5.2, dict(up=-30, lean=24)),
        (5.75, dict(lean=-9, up=10, z=-.16, lx=.27, ly=1.44, lz=.16, rx=-.25, ry=1.50, rz=.12, lout=.35, rout=.35, lf=-.02, rf=-.34, rp=20, lh=-12, rh=-16, lt=30, rt=30, curl=6, pitch=-2)),
        (7.2, dict(up=6, lean=-4)), (8.1, dict(up=-16, turn=-12, ly=1.26, ry=1.30, lz=.30, rz=.26, lean=6, lt=0, rt=0)),
        (9.1, chest), (12.4, dict(up=4)),
        # it has his right arm and pulls it down over the table
        (12.9, dict(rx=-.20, ry=1.02, rz=.52, lx=.26, ly=1.30, lz=.36, lean=30, up=-10, turn=-22, lh=-10, rh=10)),
        (13.7, dict(rx=-.26, ry=.90, rz=.50, lx=-.12, ly=1.02, lz=.44, lean=16, up=22, turn=-8, tilt=8, y=-.05, lp=6)),
        (14.6, dict(y=-.46, z=-.02, pitch=2, lean=-10, up=34, turn=0, tilt=0, lf=-.40, rf=-.46, lp=78, rp=78, rx=-.30, ry=.92, rz=.40, lx=.30, ly=.62, lz=.18, lh=0)),
        (16.0, dict(lean=26, up=-38, side=-8, ly=.42, lz=.22, ry=.86))], more)


def assisting(who):
    """10 s at the other side of the table. She hands him things, and at 5.4 she steps back with her hands before her mouth."""
    def more(t, k):
        busy = smooth((5.2 - t) / .4)
        k['rx'] += busy * .014 * wave(t, 1.9)
        k['x'] += .006 * wave(t, 4.4)
    work = dict(lean=16, up=-22, turn=8, lx=.18, ly=1.08, lz=.34, rx=-.10, ry=1.12, rz=.40, lout=.8, rout=.8, lh=40, rh=36, lf=.06, rf=-.05)
    give = dict(rx=.02, ry=1.20, rz=.48, up=-14)
    return who.take(10., [
        (0, work), (1.4, {}), (2.1, give), (2.7, {}), (3.4, dict(rx=-.10, ry=1.12, rz=.40, up=-22)), (5.2, {}),
        (5.8, dict(lean=-7, up=6, z=-.24, lf=-.10, rf=-.40, rp=16, lx=.10, ly=1.40, lz=.18, rx=-.09, ry=1.44, rz=.17, lout=.6, rout=.6, lh=70, rh=74)), (7.6, dict(up=-6, turn=-10)),
        (8.6, dict(z=-.34, turn=-34, lz=.08, rz=.07)), (10., {})], more)


# ---------------------------------------------------------------- the ambulance in the morning
def asleep(who):
    """6 s, over and over. On the bench, the head sunk to one side, the hands on the knees, the left one with its back up."""
    def more(t, k):
        k['up'] -= .8 * wave(t, 6.)
        k['side'] += .5 * wave(t, 6.)
    return who.take(6., [(0, dict(y=.50 - .95, pitch=-6, lean=12, up=-30, turn=10, tilt=-16, lf=.42, rf=.36, breath=0, lx=.140, ly=.645, lz=.290, lout=1.0, lh=26, lt=-42, curl=12,
                                  rx=-.15, ry=.620, rz=.270, rout=.8, rh=28, rt=-60)), (6., {})], more)


# ---------------------------------------------------------------- the ward at night
def alone(who):
    """11 s. A lantern in her right hand. The lights go out behind her, one by one, and she looks round."""
    def more(t, k):
        k['x'] += .008 * wave(t, 4.8)
        k['ry'] += .006 * wave(t, 2.1)
        k['breath'] = 1 + 1.4 * smooth((t - 5) / 3)
    hold = dict(lean=2, up=2, lx=.10, ly=1.10, lz=.20, lout=.7, lh=30, rx=-.27, ry=1.12, rz=.34, rout=.5, rh=-20, lf=.05, rf=-.04)
    return who.take(11., [
        (0, hold), (1.6, {}), (2.2, dict(turn=30, twist=8)), (3.2, {}), (3.9, dict(turn=-38, twist=-12)), (5.0, {}),
        (5.6, dict(turn=6, twist=0, up=4)), (6.6, dict(ry=1.24, rz=.36)), (8.0, dict(up=-8, lean=-3)), (11., {})], more)


# ---------------------------------------------------------------- case 14
def lying(who):
    """3 s, over and over. Only the breath, and a hand that jerks."""
    def more(t, k):
        k['lean'] = 3 * max(0., wave(t, 1.5)) ** 2
        k['ry'] += .02 * max(0., wave(t, 3., .3)) ** 6
    return who.take(3., [(0, dict(lf=.02, rf=.0, lp=0, rp=0, lx=.30, ly=.90, lz=.03, rx=-.30, ry=.90, rz=.03, lout=.4, rout=.4, y=.010, breath=0, tilt=4, turn=6, up=6)), (3., {})], more)


def case_14():
    """Nobody knows him. Bald and gray, in a torn vest."""
    build_patient.PEOPLE['case14'] = ('#6f6a60', '#858b84', '#6b6f6a', 'thin', 'none', False)
    return build_patient.body('case14', before=True)


BODY = {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .85}}
SHINE = {'name': 'Lamp', 'emissiveFactor': [.86, .93, 1], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}
VEIN = {'name': 'Vein', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .3}}


def only(add, *more):
    """A part of its own, that a script can hide."""
    m = Mesh(seed=14)
    add(m, *more)
    return m


def operating():
    return {'Operating': build_surgeon.body(before=True, masked=True), 'Veins': only(taken_veins)}


def teller(who):
    """Whoever tells the story, on the ward with a fresh bandage and in the ambulance with the stains."""
    left = human.arm('Left')
    parts = {'Teller': build_patient.body(who, before=True, left_hand=good_hand), 'Bandage': only(build_patient.arm_bandage, left),
             'Stains': only(build_patient.stains, build_patient.PEOPLE[who][0]), 'Veins': only(hand_veins, build_patient.PEOPLE[who][4] != 'arm'), 'Lids': only(lids, build_patient.PEOPLE[who][1])}
    if build_patient.PEOPLE[who][4] == 'head':
        parts['Today'] = only(build_patient.head_bandage)
    else:
        parts['Today'] = only(build_patient.arm_stain, left)
    return parts


# With three of the four in the ambulance, one of these two is always there: scripts/october_clip.gd.
CAST = {
    'doctor': (lambda: {'Doctor': build_surgeon.body(before=True, coat=True)}, jose, {'Bandage': bandaging, 'Push': pushing}),
    'operating': (operating, jose, {'Table': at_the_table}),
    'nurse': (lambda: {'Nurse': build_nurse.body(before=True)}, nurse, {'Bed': at_the_bed, 'Push': running_beside, 'Table': assisting, 'Alone': alone}),
    'case14': (lambda: {'Case14': case_14()}, patient, {'Lie': lying}),
    'cruz': (lambda: teller('cruz'), patient, {'Treated': treated, 'Asleep': asleep}),
    'santos': (lambda: teller('santos'), patient, {'Treated': treated, 'Asleep': asleep}),
}

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for title in sys.argv[1:] or CAST:
        make, actor, takes = CAST[title]
        parts, one, animations = make(), actor(), {}
        for name, take in takes.items():
            one.worst = 0.
            animations[name] = take(one)
            print(f'{title:10} {name:8} {animations[name][0]:5.2f} s  leg stretch {one.worst * 1000:.0f} mm')
        path = os.path.join(OUT, title + '.glb')
        used = {k: v for k, v in {'body': BODY, 'lamp': SHINE, 'vein': VEIN}.items() if any(k in part.tris for part in parts.values())}
        write_glb(path, title.capitalize(), parts, one.sk, animations, used)
        print(f'{title:10} {" + ".join(f"{k} {part.count}" for k, part in parts.items())} triangles, {os.path.getsize(path) / 1024:.0f} KB')
