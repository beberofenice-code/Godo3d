"""How the three survivors stand, walk, run and crouch: the same five takes for each, fitted to his own bones.
scripts/survivor_body.gd plays them, and expects the speeds below."""
import math

import numpy as np

from charkit import Legs, blend, euler, skin, smooth

WALK, RUN, CROUCH = 3.4, 5.4, 1.8


def bones():
    """Lukas and Jose, 1.78 m. Pedro has his own."""
    out = [('Hips', None, (0, .95, 0)), ('Spine', 'Hips', (0, 1.05, -.005)), ('Chest', 'Spine', (0, 1.17, -.01)),
            ('UpperChest', 'Chest', (0, 1.30, -.01)), ('Neck', 'UpperChest', (0, 1.48, -.012)), ('Head', 'Neck', (0, 1.56, -.005))]
    for side, s in (('Left', 1), ('Right', -1)):
        out += [(side + 'Shoulder', 'UpperChest', (s * .05, 1.44, -.005)), (side + 'UpperArm', side + 'Shoulder', (s * .2, 1.42, -.005)),
                (side + 'LowerArm', side + 'UpperArm', (s * .262, 1.115, -.004)), (side + 'Hand', side + 'LowerArm', (s * .312, .885, .046)),
                (side + 'MiddleProximal', side + 'Hand', (s * .318, .785, .05)),
                (side + 'UpperLeg', 'Hips', (s * .095, .92, 0)), (side + 'LowerLeg', side + 'UpperLeg', (s * .118, .485, 0)),
                (side + 'Foot', side + 'LowerLeg', (s * .128, .10, -.015)), (side + 'Toes', side + 'Foot', (s * .131, .035, .10))]
    return out


def legs():
    """For those bones. The ankle sits 15 mm behind the knee."""
    return Legs((.92, 0), .435, math.hypot(.385, .015), (.065, -.115), (.10, .07), math.degrees(math.atan2(.015, .385)))


# ---------------------------------------------------------------- which bones move a point of the skin
def trunk(p):
    w = {'Hips': 1.}
    for name, y in (('Spine', 1.05), ('Chest', 1.17), ('UpperChest', 1.30)):
        w = blend(w, {name: 1.}, smooth((p[1] - y) / .10 + .5))
    return w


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


class Moves:
    """legs: his Legs. hip: how high his thigh pivots are. stoop: degrees he always leans forward.
    wear(r, p, lean) changes the bones of a finished pose, p is how far the take is, 0 to 1."""

    def __init__(self, legs, hip, stoop=0., wear=None):
        self.legs, self.hip, self.stoop, self.wear = legs, hip, stoop, wear or (lambda r, p, lean: None)

    @staticmethod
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

    def bag(self, r, p, moving):
        """A bag at his hip is pushed up by the thigh under it."""
        flex = -math.degrees(math.asin(r['LeftUpperLeg'][2, 1]))
        if moving:
            return euler(x=-min(40, max(0., flex) * .55) + 3 * math.sin(2 * math.tau * p), z=3 * math.sin(math.tau * p))
        return euler(x=-max(0., flex) * .55)

    def moving(self, speed, cycle, stance, reach, hip, bob, lift, strike, push, lean, arms, elbow, twist, hip_pitch=0., frames=24, spread=0., head=0., phase=.0, curl=18.):
        at, out, worst = self.legs.gait(speed, cycle, stance, reach, lift, strike, push), [], 0
        lean += self.stoop
        for i in range(frames + 1):
            p = i / frames
            offset = np.array([.012 * math.sin(math.tau * p), hip * self.hip / .92 + bob * math.cos(2 * math.tau * (p - phase)), 0.])
            r = {'Hips': euler(x=hip_pitch, z=1.5 * math.sin(math.tau * p))}
            worst = max(worst, self.legs.solve(r, offset, {'Left': at(p), 'Right': at(p + .5)}, hip_pitch))
            c = math.cos(math.tau * p)
            self.upper(r, lean, twist * c, -arms * c, elbow, lean * .8 + hip_pitch * .8 + head, spread, curl)
            r['Satchel'] = self.bag(r, p, True)
            self.wear(r, p, lean)
            out.append((r, offset))
        return cycle, out, worst

    def still(self, seconds, hip, lean, elbow, hip_pitch, ankles, head, frames=36, spread=0., look=0.):
        out, worst = [], 0
        lean += self.stoop
        for i in range(frames + 1):
            p = i / frames
            b = math.sin(math.tau * p)
            offset = np.array([.006 * math.sin(math.tau * p + 1), hip * self.hip / .92 + .003 * b, 0.])
            r = {'Hips': euler(x=hip_pitch)}
            worst = max(worst, self.legs.solve(r, offset, ankles, hip_pitch))
            self.upper(r, lean + 1.2 * b, 0, 0, elbow, lean * .8 + hip_pitch * .8 + head, spread)
            r['Head'] = r['Head'] @ euler(y=look * math.sin(math.tau * p) ** 3)
            r['Satchel'] = self.bag(r, p, False)
            self.wear(r, p, lean)
            out.append((r, offset))
        return seconds, out, worst

    def takes(self):
        flat = self.legs.flat
        return {
            'Idle': self.still(4., .908 - .92, 4, 14, 0, {'Left': flat(.035), 'Right': flat(-.045)}, 0, look=9),
            'Walk': self.moving(WALK, .50, .48, .33, .862 - .92, .012, .06, -14, 38, 6, 24, 24, 9, phase=.13),
            'Run': self.moving(RUN, .50, .31, .34, .845 - .92, -.022, .20, -4, 46, 14, 40, 82, 14, phase=.10),
            'CrouchIdle': self.still(4., .365 - .92, 34, 48, 16, {'Left': flat(.17), 'Right': flat(-.13, 42)}, 4, spread=6),
            'CrouchWalk': self.moving(CROUCH, .48, .50, .31, .455 - .92, .008, .05, -4, 26, 50, 10, 58, 5, hip_pitch=18, spread=6, head=4),
        }


def report(takes, mesh, skeleton):
    """What to look at when a number has changed."""
    animations = {}
    for title, (seconds, frames, worst) in takes.items():
        animations[title] = (seconds, frames)
        v = [skin(mesh, skeleton, r, o) for r, o in frames[::3]]
        print(f'{title:11} top {max(q[:, 1].max() for q in v):.2f}  lowest {min(q[:, 1].min() for q in v):+.3f}  leg stretch {worst * 1000:.0f} mm')
    return animations
