"""What the kettle, the orderly, Doc and Bella of Craben have in common: legs, arms and a head on the bones of tools/human.py,
things that lie on a round body, and takes made of a few poses. tools/build_craben_foes.py builds them with it."""
import math

import numpy as np

import human
from charkit import Mesh, Skeleton, blend, euler, shade, skin, smooth

SKIN, AMBER, CORE, HOLE, COFFEE, DARK = '#a39788', '#ff9a2e', '#ffd890', '#2a160b', '#4c2f1a', '#160d08'
only = lambda b: {b: 1.}


class Body:
    def __init__(self, seed, moved=None, more=None):
        """moved: {bone: pivot}, for arms that are longer or sit elsewhere. more: bones he has besides."""
        self.bones = [(n, p, tuple((moved or {}).get(n, at))) for n, p, at in human.bones()] + (more or [])
        self.sk, self.m = Skeleton(self.bones), Mesh(seed=seed)
        self.feet = human.legs()
        self.moves = human.Moves(self.feet, .92)

    def at(self, bone): return self.sk.pivot[self.sk.index[bone]]

    # ------------------------------------------------------------ body
    def legs(self, cloth, shoe, thick=1., stripes=None, sole='#0f0e0e', toes=None):
        """toes: their color, if he has no shoes."""
        m = self.m
        for side, s in (('Left', 1), ('Right', -1)):
            L, F = human.limb(side), human.foot(side)
            rings = [((s * .092, .93, 0), .084, .096, .112), ((s * .098, .84, 0), .086, .095, .110), ((s * .106, .69, 0), .073, .084, .090), ((s * .115, .545, 0), .060, .070, .067), ((s * .118, .485, .002), .060, .073, .063),
                     ((s * .120, .425, 0), .058, .066, .072), ((s * .123, .33, -.004), .061, .062, .082), ((s * .127, .20, -.006), .066, .066, .076), ((s * .127, .10, -.006), .073, .074, .084)]
            tone = lambda j, a: shade(stripes if stripes and int(a / 40) % 2 else cloth, (.10 if (a < 30 or a > 330) else .02 if a < 90 or a > 270 else -.10) - (.08 if j > 6 else 0))
            m.loft([(c, w * thick, f * thick, b * thick) for c, w, f, b in rings], tone, L, n=9, caps=(False, True))
            k = 1 + (thick - 1) * .6
            m.loft([((s * .129, .050, -.083), .044 * k, .046, .030), ((s * .129, .055, -.04), .055 * k, .058, .035), ((s * .130, .050, .04), .060 * k, .046, .030), ((s * .132, .046, .10), .062 * k, .030, .025),
                    ((s * .133, .040, .155), .054 * k, .020, .020), ((s * .133, .036, .190), .032 * k, .010, .015)], lambda j, a: shade(shoe, .18 if j > 2 and (a < 40 or a > 320) else 0), F, n=8, axis='z')
            if toes:
                for i in range(4): m.box((s * (.098 + i * .023), .022, .195 - .008 * i), (.019, .024, .05), shade(toes, -.1), F); m.box((s * (.098 + i * .023), .030, .221 - .008 * i), (.013, .010, .010), DARK, F)
            else:
                m.loft([((s * .129, .010, -.090), .046 * k, .012, .010), ((s * .129, .010, -.03), .058 * k, .012, .010), ((s * .131, .010, .06), .064 * k, .012, .010), ((s * .133, .010, .195), .036 * k, .012, .010)], sole, F, n=8, power=6, axis='z')

    def arm(self, side, sleeve, flesh=SKIN, thick=1., bare=.0, claws=False):
        """bare: how much of the forearm the sleeve leaves free, 0 to 1. Goes along its bones, wherever they are."""
        m, s = self.m, 1 if side == 'Left' else -1
        a, b, c, d = (self.at(side + n) for n in ('UpperArm', 'LowerArm', 'Hand', 'MiddleProximal'))
        U, L, H, G = (only(side + n) for n in ('UpperArm', 'LowerArm', 'Hand', 'MiddleProximal'))
        w = lambda p: blend(blend({'UpperChest': .6, side + 'Shoulder': .4}, U, smooth((abs(p[0]) - abs(a[0]) + .05) / .06)), L, smooth((b[1] - p[1]) / .08 + .5))
        lo = lambda p: blend(L, H, smooth((c[1] + .01 - p[1]) / .03 + .5))
        mix = lambda p, q, t: p + (q - p) * t
        ring = lambda p, r: (tuple(p), r * .92, r * 1.08, r * 1.12)
        end = 1 - bare
        rows = [ring(a + (-s * .055, .028, -.004), .046 * thick), ring(a + (-s * .008, .010, 0), .058 * thick), ring(mix(a, b, .18), .060 * thick), ring(mix(a, b, .5), .053 * thick), ring(mix(a, b, .9), .049 * thick), ring(b, .049 * thick)]
        if end > .02: rows += [ring(mix(b, c, end * .5), .048 * thick), ring(mix(b, c, end), .047 * thick)]
        m.loft(rows, lambda j, g: shade(sleeve, (.06 if j < 2 else 0) - (.12 if 100 < g < 260 else 0) - (.05 if j == 4 else 0)), lambda p: blend(w(p), lo(p), smooth((b[1] - p[1]) / .08 + .5)), n=9)
        if bare > 0: m.loft([ring(mix(b, c, max(0, end - .1)), .034 * thick), ring(mix(b, c, .5 + end * .5), .031 * thick), ring(c, .024 * thick)], lambda j, g: shade(flesh, -.10 - .06 * (int(g / 45) % 2)), lambda p: blend(w(p), lo(p), smooth((b[1] - p[1]) / .08 + .5)), n=8)
        self.hand(side, c, d, flesh, thick, claws)
        return a, b, c, d

    def hand(self, side, c, d, flesh, thick, claws):
        m, s, H, G = self.m, 1 if side == 'Left' else -1, only(side + 'Hand'), only(side + 'MiddleProximal')
        k = thick; z0 = c[2]
        m.loft([((c[0], c[1] + .01, z0), .020 * k, .026 * k, .026 * k), ((c[0], c[1] - .035 * k, z0 + .003), .023 * k, .040 * k, .036 * k), (tuple(d + (0, .012, 0)), .019 * k, .040 * k, .038 * k), (tuple(d - (0, .012 * k, 0)), .016 * k, .037 * k, .035 * k)], shade(flesh, -.10), H, n=8)
        for i, l in enumerate((.072, .084, .080, .064)):
            z = d[2] + (.030 - .020 * i) * k; l = l * k * (1.25 if claws else 1)
            m.loft([((d[0], d[1], z), .0092 * k, .0092 * k, .0092 * k), ((d[0] + s * .003, d[1] - l * .5, z), .0094 * k, .0094 * k, .0094 * k), ((d[0] - s * .012 * k, d[1] - l, z), .0058 * k, .0058 * k, .0058 * k)], shade(flesh, -.14), G, n=5)
            if claws: m.spike([(d[0] - s * .012 * k + x * .006 * k, d[1] - l, z + q * .006 * k) for x, q in ((-1, -1), (1, -1), (0, 1))], (d[0] - s * .022 * k, d[1] - l - .034 * k, z), '#2b2018', G)
        m.loft([((d[0] - s * .010 * k, d[1] + .070 * k, z0 + .030 * k), .0100 * k, .0100 * k, .0100 * k), ((d[0] - s * .020 * k, d[1], z0 + .058 * k), .0066 * k, .0066 * k, .0066 * k)], shade(flesh, -.12), H, n=5)

    # ------------------------------------------------------------ on a round body
    @staticmethod
    def on(rings, x, y, lift=0., back=False, power=2.3):
        """The point of a loft at this x and y, before him or behind."""
        ys = [r[0][1] for r in rings]; get = lambda f: float(np.interp(y, ys, [f(r) for r in rings]))
        w, d, z = get(lambda r: r[1]), get(lambda r: r[3] if back else r[2]), get(lambda r: r[0][2]); k = max(0., 1 - min(1., abs(x) / max(w, 1e-6)) ** power) ** (1 / power)
        return np.array([x, y, z + (-1 if back else 1) * (d * k + lift)])

    def round(self, rings, x, y, r, wobble, lift, n=14, high=1.12, back=False):
        return [self.on(rings, x + r * (1 + wobble * math.sin(i * 2.4 + 1)) * math.sin(math.tau * i / n), y + high * r * (1 + wobble * math.cos(i * 3.1)) * math.cos(math.tau * i / n), lift, back) for i in range(n)]

    def between(self, a, b, color, weights, material='body', back=False):
        for i in range(len(a)):
            k = (i + 1) % len(a)
            self.m.quad((a[i], a[k], b[k], b[i]), color(i) if callable(color) else color, weights, out_dir=(0, 0, -1 if back else 1), material=material)

    def fill(self, a, color, weights, material='body', back=False):
        for i in range(1, len(a) - 1): self.m.tri((a[0], a[i], a[i + 1]), color, weights, out_dir=(0, 0, -1 if back else 1), material=material)

    def light(self, rings, x, y, r, weights, cloth, flesh=SKIN, back=False, n=14):
        """The hole in the cloth, the raw edge, and the light in it."""
        g = lambda k, lift, wob: self.round(rings, x, y, r * k, wob, lift, n, back=back)
        a, b, c, d, e = g(2.2, .004, .10), g(1.85, .008, .12), g(1.18, .011, .10), g(1., .013, .08), g(.48, .016, 0)
        self.between(a, b, shade(cloth, -.35), weights, back=back); self.between(b, c, lambda i: shade(flesh, -.26 - .10 * (i % 2)), weights, back=back); self.between(c, d, HOLE, weights, back=back)
        self.between(d, e, AMBER, weights, 'glow', back); self.fill(e, CORE, weights, 'glow', back)

    def vein(self, rings, points, wide, weights, color=AMBER, material='glow', back=False, lift=.007):
        for i, (p, q) in enumerate(zip(points, points[1:])):
            p, q = np.array(p, float), np.array(q, float); d = q - p; side = np.array([-d[1], d[0]]) / max(1e-6, np.hypot(*d)); w0, w1 = (wide * (1 - (i + k) / len(points)) for k in (0, 1))
            f = lambda v: self.on(rings, v[0], v[1], lift, back)
            self.m.quad((f(p - side * w0), f(p + side * w0), f(q + side * w1), f(q - side * w1)), color, weights, out_dir=(0, 0, -1 if back else 1), material=material)

    def patch(self, rings, x, y, w, h, color, weights, lift=.004, back=False):
        f = lambda u, v: self.on(rings, x + u * w, y + v * h, lift, back)
        self.m.quad((f(-.5, .5), f(.55, .4), f(.4, -.5), f(-.6, -.35)), color, weights, out_dir=(0, 0, -1 if back else 1))

    # ------------------------------------------------------------ a head: the skull and what is on it
    SKULL = [((0, 1.525, .040), .026, .028, .026), ((0, 1.548, .024), .042, .060, .038), ((0, 1.590, .004), .056, .078, .056), ((0, 1.640, 0), .068, .080, .084), ((0, 1.692, 0), .074, .080, .095), ((0, 1.742, 0), .069, .070, .091), ((0, 1.772, -.005), .043, .042, .058)]

    def neck(self, flesh=SKIN, thick=1.):
        self.m.loft([((0, 1.42, -.012), .058 * thick, .052 * thick, .062 * thick), ((0, 1.49, -.010), .046 * thick, .044 * thick, .052 * thick), ((0, 1.60, -.002), .044 * thick, .042 * thick, .052 * thick)], lambda j, a: shade(flesh, -.2 - .08 * (int(a / 40) % 2)),
                    lambda p: blend(blend(only('UpperChest'), only('Neck'), smooth((p[1] - 1.45) / .06)), only('Head'), smooth((p[1] - 1.555) / .05 + .5)), n=9, caps=(False, False))

    def head(self, flesh=SKIN, where=(0, 0, 0), size=1., weights=None, eyes='open', mouth=True, brow=None):
        """where: moved so far, seen from its place on the neck. eyes: open, wide, shut, frown, black."""
        m, o, W = self.m, np.array(where, float), weights or only('Head'); c = np.array([0, 1.65, 0])
        P = lambda p: c + (np.asarray(p, float) - c) * size + o
        m.loft([(tuple(P(q)), w * size, f * size, b * size) for q, w, f, b in self.SKULL], lambda j, a: shade(flesh, (-.22 if j in (1, 2) and (30 < a < 80 or 280 < a < 330) else 0) - (.12 if 60 < a < 300 else 0)), W, n=14 if size > .8 else 9, power=2.4)
        face = lambda x, y, z=0.: P((x, y, .0870 - 3.6 * x * x - .4 * abs(y - 1.655) + z))
        def spot(x, y, w, h, z, color, material='body', n=10 if size > .8 else 7):
            pts = [face(x + w * math.sin(math.tau * i / n), y + h * math.cos(math.tau * i / n), z) for i in range(n)]
            for i in range(1, n - 1): m.tri((pts[0], pts[i], pts[i + 1]), color, W, out_dir=(0, 0, 1), material=material)
        m.tri((P((-.013, 1.618, .078)), P((.013, 1.618, .078)), P((0, 1.622, .103))), shade(flesh, -.26), W, out_dir=(0, -1, .3))
        for s in (-1, 1):
            m.tri((P((s * .013, 1.618, .078)), P((0, 1.622, .103)), P((0, 1.676, .082))), shade(flesh, -.14 if s > 0 else .02), W, out_dir=(s, 0, .6)); x, y = s * .034, 1.664
            if eyes == 'black':
                # Of Bagakay: black from lid to lid, and wet.
                spot(x, y, .030, .027, .0020, shade(flesh, -.55)); spot(x, y, .0225, .0215, .0045, '#050406'); m.box(face(x + s * .006, y + .008, .0075), (.005 * size, .004 * size, .002 * size), '#8e8a94', W)
            elif eyes == 'shut':
                spot(x, y, .024, .018, .0025, shade(flesh, -.45)); m.box(face(x, y - .004, .006), (.036 * size, .005 * size, .005 * size), AMBER, W, euler(y=s * 14, z=s * 6), material='glow')
            else:
                k = 1.2 if eyes == 'wide' else 1.; spot(x, y, .026 * k, .025 * k, .0020, shade(flesh, -.62)); spot(x, y, .0195 * k, .0195 * k, .0045, AMBER, 'glow'); spot(x, y, .0042, .0046, .0075, DARK)
            tilt = 24 if eyes == 'frown' else -12
            m.box(face(x, y + (.030 if eyes == 'frown' else .044), .007), (.052 * size, .009 * size, .012 * size), brow or '#3a332c', W, euler(y=s * 14, z=s * tilt))
            m.loft([(tuple(P((s * .073, 1.636, -.010))), .006, .008 * size, .010 * size), (tuple(P((s * .079, 1.654, -.012))), .009 * size, .014 * size, .016 * size), (tuple(P((s * .080, 1.676, -.012))), .008 * size, .012 * size, .016 * size)], shade(flesh, -.12), W, n=5)
        if mouth: spot(0, 1.572, .026, .026, .030, '#1a0c06'); spot(.001, 1.570, .016, .016, .0325, AMBER, 'glow')
        return P, face, spot

    # ------------------------------------------------------------ poses
    def moving(self, *args, wear, **k):
        """As in tools/human.py. wear(r, p) changes the pose, p from 0 to 1."""
        seconds, out, worst = self.moves.moving(*args, **k)
        for i, (r, _) in enumerate(out): wear(r, i / (len(out) - 1))
        return seconds, out, worst

    def still(self, seconds, hip, lean, wear, frames=36, apart=.05):
        seconds, out, worst = self.moves.still(seconds, hip - .92, lean, 10, 0, {'Left': self.feet.flat(apart), 'Right': self.feet.flat(-apart)}, 0, frames=frames)
        for i, (r, _) in enumerate(out): wear(r, i / (len(out) - 1))
        return seconds, out, worst

    @staticmethod
    def stand(bend, pose):
        """Feet on the floor, bend: degrees in the knees. Returns the pose and how high the hips are."""
        a = math.radians(bend); hip = .10 + .385 * math.cos(a * .55) + .435 * math.cos(a * .45) + .03; out = dict(pose)
        for side, f in (('Left', 1.), ('Right', .85)): out[side + 'UpperLeg'] = (-bend * .45 * f, 0, 0); out[side + 'LowerLeg'] = (bend * f, 0, 0); out[side + 'Foot'] = (-bend * .55 * f, 0, 0)
        return out, hip

    @staticmethod
    def keyed(seconds, keys, frames):
        """keys: [(part of the time, {bone: (x, y, z)}, hip height, hip forward)]. Bones not named go to 0."""
        names, out = sorted({b for k in keys for b in k[1]}), []
        for i in range(frames + 1):
            p = i / frames; j = max(k for k in range(len(keys)) if keys[k][0] <= p); a, b = keys[j], keys[min(j + 1, len(keys) - 1)]; t = smooth((p - a[0]) / max(1e-6, b[0] - a[0])) if b is not a else 0
            get = lambda q, n: np.array(q[1].get(n, (0, 0, 0)), float)
            out.append(({n: euler(*(get(a, n) * (1 - t) + get(b, n) * t)) for n in names}, np.array([0., a[2] + (b[2] - a[2]) * t - .95, a[3] + (b[3] - a[3]) * t])))
        return seconds, out, 0

    def fall(self, seconds, start, arms, back=.135, more=None):
        """His knees give way, and he goes down on his back. Nothing of him goes through the floor."""
        a, h0 = self.stand(12, start); b, h1 = self.stand(18, {**start, 'Spine': (-10, 0, 0), 'Chest': (-10, 0, 0), 'Head': (-10, 0, 0)}); c, h2 = self.stand(70, {**arms, 'Spine': (-8, 0, 0), 'Chest': (-8, 0, 0)}); c['Hips'] = (-18, 0, 0)
        lying = {'Hips': (-88, 0, 4), 'Neck': (6, 14, 0), 'Head': (6, 18, 0), 'LeftUpperLeg': (-26, 0, 4), 'LeftLowerLeg': (52, 0, 0), 'LeftFoot': (24, 0, 0), 'RightUpperLeg': (1, 0, -9), 'RightLowerLeg': (3, 0, 0), 'RightFoot': (28, 0, 0), **arms, **(more or {})}
        up = {**lying, 'Hips': (-84, 0, 4)}
        s, out, worst = self.keyed(seconds, [(0, a, h0, 0), (.18, b, h1, -.04), (.34, b, h1 - .01, -.05), (.52, c, h2, -.14), (.72, lying, back, -.46), (.80, up, back + .03, -.46), (.90, lying, back, -.46), (1., lying, back, -.46)], 45)
        for i, (r, offset) in enumerate(out): out[i] = r, offset + (0, max(0., -skin(self.m, self.sk, r, offset)[:, 1].min()), 0)
        return s, out, worst
