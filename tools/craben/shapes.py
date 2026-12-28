"""Builds meshes of quads for Craben Hospital: one with walls, floors and ceilings (Shell), one with everything that stands
in it (Things), one with signs and stains (Marks). In m, Y up. models.py uses it for the furniture."""
import json, math, os
import numpy as np
from textures import SURFACES, THINGS

LAYER = {k: i for i, (k, _) in enumerate(SURFACES)}
WIDE = {k: w for k, w in SURFACES}
STUFF = {k: i for i, k in enumerate(THINGS)}
SPOT = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'marks.json')))
# How many m one picture of a material covers.
TILE = {'medicine': .62, 'files': .62, 'curtain_green': .8, 'curtain_wine': .8, 'night': 0, 'screen': 0, 'film': 0, 'keys': 0, 'exit': 0, 'frosted': .7, 'slats': .5, 'paper': 0, 'wood_dark': 1.2, 'wood_light': 1.2}
# How bright it shines by itself.
GLOW = {'lamp': 1.0, 'lamp_red': .9, 'screen': .8, 'film': .8, 'exit': .55, 'night': .5}
SHINY = {'steel', 'chrome', 'porcelain', 'glass_dark', 'brass', 'coffee', 'frosted'}


def turned(yaw): c, s = math.cos(yaw), math.sin(yaw); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def pitched(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def rolled(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


class Quads:
    """Corners of quads, and per corner what a mesh needs. The corners go round to the left, seen from the front."""
    def __init__(self): self.pos, self.nor, self.uv, self.uv2, self.extra = [], [], [], [], []

    def add(self, corners, normals, uv, uv2, extra):
        self.pos.append(np.asarray(corners, np.float32)); n = np.asarray(normals, np.float32); self.nor.append(n if n.ndim == 2 else np.repeat(n[None], 4, 0))
        self.uv.append(np.asarray(uv, np.float32)); self.uv2.append(np.asarray(uv2, np.float32)); self.extra.append(np.asarray(extra, np.float32))

    def __len__(self): return len(self.pos)

    def arrays(self):
        if not self.pos: return None
        return [np.concatenate(a) for a in (self.pos, self.nor, self.uv, self.uv2)] + [np.repeat(np.stack(self.extra), 4, 0)]


class Things(Quads):
    """extra: width and height of the face for its worn edges, number of the material, glow (negative: it shines)."""
    tint = None             # the color of what glows from now on

    def add(self, *a): super().add(*a); self.tints.append(self.tint)

    def __init__(self): super().__init__(); self.tints = []

    LONGEST = 1.1           # lamplight is worked out at the corners, so no face may be larger

    def face(self, c, stuff, normals=None, size=None, whole=False):
        """c: four corners. whole: the picture once over all of it."""
        c = np.asarray(c, float); u, v = c[1] - c[0], c[3] - c[0]; w, h = np.linalg.norm(u), np.linalg.norm(v)
        if w < 1e-5 or h < 1e-5: return
        n = np.cross(u, v); n = n / (np.linalg.norm(n) or 1); normals = np.repeat(n[None], 4, 0) if normals is None else np.asarray(normals, float)
        t = TILE.get(stuff, 1.0); fit = whole or t == 0
        glow = GLOW.get(stuff, 0.0) or (-1.0 if stuff in SHINY else 0.0)
        a, b = max(1, math.ceil(w / self.LONGEST - .01)), max(1, math.ceil(h / self.LONGEST - .01)); ew, eh = size or (w, h)
        for i in range(a):
            for k in range(b):
                q, nn, uv, uf = [], [], [], []
                for s, r in ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)):
                    s, r = s / a, r / b; m = (1 - s) * (1 - r), s * (1 - r), s * r, (1 - s) * r
                    q.append(sum(p * f for p, f in zip(c, m))); e = sum(p * f for p, f in zip(normals, m)); nn.append(e / np.linalg.norm(e))
                    uv.append((s, 1 - r) if fit else (s * w / t, -r * h / t)); uf.append((s * ew, r * eh))
                self.add(q, nn, uv, uf, (ew, eh, STUFF[stuff], glow))


class Piece:
    """Something that is built standing at 0,0 and looking at +Z, and set down turned at its place."""
    def __init__(self, to, x=0.0, z=0.0, yaw=0.0, y=0.0, lean=None):
        self.to, self.at = to, np.array([x, y, z], float); self.turn = turned(yaw) @ (lean if lean is not None else np.eye(3))

    def P(self, p): return self.turn @ np.asarray(p, float) + self.at

    def part(self, x=0, y=0, z=0, turn=None):
        q = Piece(self.to); q.at = self.P((x, y, z)); q.turn = self.turn @ (turn if turn is not None else np.eye(3)); return q

    def quad(self, c, stuff, whole=False, both=False):
        c = [self.P(p) for p in c]; self.to.face(c, stuff, whole=whole)
        if both: self.to.face([c[1], c[0], c[3], c[2]], stuff, whole=whole)

    def box(self, x, y, z, w, h, d, stuff, skip='', front=None):
        """x and z of its middle, y of its bottom. skip: faces nobody sees, of 'bdlrfk' (bottom, down is never seen; top is t). front: another material there."""
        a, b, e, f, g, k = x - w / 2, x + w / 2, y, y + h, z - d / 2, z + d / 2
        for name, c in (('f', ((a, e, k), (b, e, k), (b, f, k), (a, f, k))), ('k', ((b, e, g), (a, e, g), (a, f, g), (b, f, g))), ('r', ((b, e, k), (b, e, g), (b, f, g), (b, f, k))), ('l', ((a, e, g), (a, e, k), (a, f, k), (a, f, g))),
                        ('t', ((a, f, k), (b, f, k), (b, f, g), (a, f, g))), ('b', ((a, e, g), (b, e, g), (b, e, k), (a, e, k)))):
            if name not in skip: self.quad(c, front if name == 'f' and front else stuff, whole=bool(name == 'f' and front and TILE.get(front, 1) == 0))

    def tube(self, a, b, r, stuff, n=8, caps='ab', r2=None):
        """A round bar from a to b."""
        a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; l = np.linalg.norm(d); d /= l; r2 = r if r2 is None else r2
        s = np.cross(d, (0, 1, 0) if abs(d[1]) < .9 else (1, 0, 0)); s /= np.linalg.norm(s); t = np.cross(d, s); ring = [math.cos(i * 2 * math.pi / n) * s + math.sin(i * 2 * math.pi / n) * t for i in range(n)]
        for i in range(n):
            p, q = ring[i], ring[(i + 1) % n]; c = [self.P(a + p * r), self.P(a + q * r), self.P(b + q * r2), self.P(b + p * r2)]; nn = [self.turn @ v for v in (p, q, q, p)]
            if np.dot(np.cross(c[1] - c[0], c[3] - c[0]), nn[0]) < 0: c, nn = [c[1], c[0], c[3], c[2]], [nn[1], nn[0], nn[3], nn[2]]
            self.to.face(c, stuff, normals=nn, size=(9, 9))
        for e, o, rr, name in ((a, -1, r, 'a'), (b, 1, r2, 'b')):
            if name not in caps or rr < .008: continue
            for i in range(1, n - 1, 2):
                c = [self.P(e + ring[k % n] * rr) for k in (0, i, i + 1, (i + 2) if i + 2 <= n else i + 1)]
                if np.dot(np.cross(c[1] - c[0], c[2] - c[0]), self.turn @ (d * o)) < 0: c = [c[0], c[3], c[2], c[1]]
                nn = np.repeat((self.turn @ (d * o))[None], 4, 0); self.to.face(c, stuff, normals=nn, size=(9, 9)) if np.linalg.norm(c[3] - c[0]) > 1e-5 else self.to.face([c[0], c[1], c[2], (c[0] + c[2]) / 2], stuff, normals=nn, size=(9, 9))

    def can(self, x, y, z, r, h, stuff, n=10, r2=None, caps='b'): self.tube((x, y, z), (x, y + h, z), r, stuff, n, caps, r2)

    def path(self, points, r, stuff, n=6):
        for a, b in zip(points, points[1:]): self.tube(a, b, r, stuff, n, '')

    def ball(self, x, y, z, r, stuff, n=8, flat=1.0):
        for k in range(n // 2):
            a, b = -math.pi / 2 + k * 2 * math.pi / n, -math.pi / 2 + (k + 1) * 2 * math.pi / n
            for i in range(n):
                u, v = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n; e = [np.array([math.cos(p) * math.cos(q), math.sin(p) * flat, -math.cos(p) * math.sin(q)]) for p, q in ((a, u), (a, v), (b, v), (b, u))]
                c = [self.P(p * r + (x, y, z)) for p in e]; nn = [self.turn @ p for p in e]
                if np.linalg.norm(c[1] - c[0]) < 1e-5: c[1], c[0] = c[0] * .999 + c[2] * .001, c[0]
                self.to.face(c, stuff, normals=nn, size=(9, 9))


class Marks(Quads):
    """uv: its place in marks.png. extra: glow."""
    LIFT = .004

    def put(self, name, corners, glow=0.0, layers=0):
        x, y, w, h = SPOT['spots'][name]; n, t = SPOT['size']; e = .5
        c = np.asarray(corners, float); m = np.cross(c[1] - c[0], c[3] - c[0]); m /= np.linalg.norm(m); c = c + m * (self.LIFT + layers * .002)
        self.add(c, m, [((x + e) / n, (y + h - e) / t), ((x + w - e) / n, (y + h - e) / t), ((x + w - e) / n, (y + e) / t), ((x + e) / n, (y + e) / t)], np.zeros((4, 2)), (glow, 0, 0, 0))

    def on_floor(self, name, x, z, size, turn, y=0.0, layers=0):
        t = turned(math.radians(turn)); w, h = SPOT['spots'][name][2:]; a, b = size / 2, size * h / w / 2
        self.put(name, [t @ np.array(p, float) + (x, y, z) for p in ((-a, 0, b), (a, 0, b), (a, 0, -b), (-a, 0, -b))], layers=layers)

    def on_wall(self, name, x, y, z, width, look, height=None, glow=0.0, layers=0):
        """look: the way it faces, as a unit vector (x, z)."""
        w, h = SPOT['spots'][name][2:]; b = (height or width * h / w) / 2; a = width / 2; r = np.array([look[1], 0, -look[0]], float); m = np.array([x, y, z], float); u = np.array([0, 1.0, 0])
        self.put(name, [m - r * a - u * b, m + r * a - u * b, m + r * a + u * b, m - r * a + u * b], glow, layers)


class Shell(Quads):
    """Walls, floors and ceilings. uv2: its place in the picture with the lamplight, in texels, turned into 0..1 at the end. extra: number of the surface."""
    def __init__(self, atlas): super().__init__(); self.atlas = atlas


class Atlas:
    """Where on the light picture each wall, floor and ceiling is."""
    GAP = 2

    def __init__(self, per_meter): self.per, self.charts = per_meter, []

    def chart(self, origin, u, v, w, h, normal, surface):
        """A flat piece that starts at origin and goes w m along u and h m along v."""
        self.charts.append(dict(o=np.asarray(origin, float), u=np.asarray(u, float), v=np.asarray(v, float), w=w, h=h, n=np.asarray(normal, float), s=surface, tw=max(2, math.ceil(w * self.per) + 1), th=max(2, math.ceil(h * self.per) + 1)))
        return len(self.charts) - 1

    def pack(self, width):
        x = y = tall = 0
        for i in sorted(range(len(self.charts)), key=lambda i: -self.charts[i]['th']):
            c = self.charts[i]; w, h = c['tw'] + 2 * self.GAP, c['th'] + 2 * self.GAP
            if x + w > width: x, y, tall = 0, y + tall, 0
            c['x'], c['y'] = x + self.GAP, y + self.GAP; x += w; tall = max(tall, h)
        self.size = (width, y + tall); return self.size

    def uv(self, i, a, b):
        """Of the point a m along u and b m along v: the middle of the first texel is 0 m, that of the last one w m."""
        c = self.charts[i]; return (c['x'] + .5 + a / c['w'] * (c['tw'] - 1)) / self.size[0], (c['y'] + .5 + b / c['h'] * (c['th'] - 1)) / self.size[1]
