"""Small kit for low-poly skinned characters: lofts, boxes, leg IK and a .glb writer.

Model space: metres, +Y up, the character faces +Z, his left is +X. Every bone
rests with no rotation, so a pose is only one rotation per bone.
"""
import json
import math
import random
import struct

import numpy as np


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def shade(h, t):
    """Lighter for t > 0, darker for t < 0."""
    c = rgb(h) if isinstance(h, str) else h
    return c + ((1 - c) * t if t > 0 else c * t)


def linear(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def smooth(t):
    t = min(1, max(0, t))
    return t * t * (3 - 2 * t)


def rot(axis, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]],
                     'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis], float)


def euler(x=0, y=0, z=0):
    return rot('y', y) @ rot('x', x) @ rot('z', z)


def quat(m):
    w = math.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    x = math.copysign(math.sqrt(max(0, 1 + m[0, 0] - m[1, 1] - m[2, 2])) / 2, m[2, 1] - m[1, 2])
    y = math.copysign(math.sqrt(max(0, 1 - m[0, 0] + m[1, 1] - m[2, 2])) / 2, m[0, 2] - m[2, 0])
    z = math.copysign(math.sqrt(max(0, 1 - m[0, 0] - m[1, 1] + m[2, 2])) / 2, m[1, 0] - m[0, 1])
    return [x, y, z, w]


class Skeleton:
    def __init__(self, bones):
        """bones: list of (name, parent or None, pivot)."""
        self.names = [b[0] for b in bones]
        self.index = {n: i for i, n in enumerate(self.names)}
        self.parent = [self.index[b[1]] if b[1] else -1 for b in bones]
        self.pivot = np.array([b[2] for b in bones], float)

    def pose(self, rotations, root_offset=(0, 0, 0)):
        """World matrix (rotation, position) of each bone."""
        out = []
        for i, n in enumerate(self.names):
            r = rotations.get(n, np.eye(3))
            if self.parent[i] < 0:
                out.append((r, self.pivot[i] + root_offset))
            else:
                pr, pp = out[self.parent[i]]
                out.append((pr @ r, pp + pr @ (self.pivot[i] - self.pivot[self.parent[i]])))
        return out


class Mesh:
    """Flat-shaded triangles with a colour each and up to four bones per corner."""

    def __init__(self, seed=1, jitter=.035):
        self.tris = {}
        self.random = random.Random(seed)
        self.jitter = jitter

    def tri(self, points, color, weights, out_from=None, out_dir=None, material='body'):
        p = [np.asarray(q, float) for q in points]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(n) < 1e-9:
            return
        away = np.asarray(out_dir, float) if out_dir is not None else sum(p) / 3 - np.asarray(out_from, float)
        w = [f(q) if callable(f) else f for f, q in zip([weights] * 3, p)]
        if n @ away < 0:
            p, w, n = [p[0], p[2], p[1]], [w[0], w[2], w[1]], -n
        c = rgb(color) if isinstance(color, str) else np.asarray(color)
        c = c * (1 + self.random.uniform(-self.jitter, self.jitter))
        self.tris.setdefault(material, []).append((p, n / np.linalg.norm(n), linear(c), w))

    def quad(self, q, color, weights, **k):
        r = self.random.getstate()
        self.tri((q[0], q[1], q[2]), color, weights, **k)
        self.random.setstate(r)
        self.tri((q[0], q[2], q[3]), color, weights, **k)

    def loft(self, rings, color, weights, n=8, power=2.3, arc=None, caps=(True, True), axis='y', material='body'):
        """Joins rings into a tube.

        ring: (centre, half width, front, back) with front and back measured from the
        centre. axis 'y' lays rings flat; axis 'z' stands them up, front = up, back = down.
        color: hex, or f(band, angle in degrees from the front, 0 to 360).
        arc: (start, end) in degrees leaves the tube open.
        """
        a0, a1 = arc or (0, 360)
        steps = n if arc else n
        angles = [math.radians(a0 + (a1 - a0) * (i + (0 if arc else .5)) / (steps - 1 if arc else steps)) for i in range(steps)]
        loops = []
        for c, w, f, b in rings:
            loop = []
            for a in angles:
                s, k = math.sin(a), math.cos(a)
                u = math.copysign(abs(s) ** (2 / power), s) * w
                v = math.copysign(abs(k) ** (2 / power), k) * (f if k > 0 else b)
                loop.append(np.array([c[0] + u, c[1], c[2] + v]) if axis == 'y' else np.array([c[0] + u, c[1] + v, c[2]]))
            loops.append(loop)
        cs = [np.array(r[0], float) for r in rings]
        pick = color if callable(color) else lambda band, a: color
        for j in range(len(rings) - 1):
            for i in range(steps - 1 if arc else steps):
                i2 = (i + 1) % steps
                mid = math.degrees((angles[i] + (angles[i2] if i2 else angles[i] * 2 - angles[i - 1])) / 2) % 360
                self.quad((loops[j][i], loops[j][i2], loops[j + 1][i2], loops[j + 1][i]), pick(j, mid), weights,
                          out_from=(cs[j] + cs[j + 1]) / 2, material=material)
        if not arc:
            for end, j, nxt in ((0, 0, 1), (1, -1, -2)):
                if caps[end]:
                    c = sum(loops[j]) / steps
                    for i in range(steps):
                        self.tri((c, loops[j][i], loops[j][(i + 1) % steps]), pick(0 if end == 0 else len(rings) - 2, 0), weights,
                                 out_dir=cs[j] - cs[nxt], material=material)

    def box(self, centre, size, color, weights, turn=None, taper=1., material='body'):
        """taper scales the bottom face."""
        r = np.eye(3) if turn is None else turn
        c = np.asarray(centre, float)
        x, y, z = (s / 2 for s in size)
        v = {(i, j, k): c + r @ np.array([i * x * (taper if j < 0 else 1), j * y, k * z * (taper if j < 0 else 1)])
             for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)}
        corners = ((-1, -1), (-1, 1), (1, 1), (1, -1))
        for s in (-1, 1):
            for face in ([(s, a, b) for a, b in corners], [(a, s, b) for a, b in corners], [(a, b, s) for a, b in corners]):
                self.quad([v[k] for k in face], color, weights, out_from=c, material=material)

    def spike(self, base, tip, color, weights):
        """A tuft: triangle base points and a tip."""
        b = [np.asarray(p, float) for p in base]
        mid = (sum(b) + np.asarray(tip, float)) / 4
        for i in range(3):
            self.tri((b[i], b[(i + 1) % 3], tip), color, weights, out_from=mid)

    def ribbon(self, points, width, color, weights, outward, lift=.006):
        """A strap along points. outward(point) gives the surface direction."""
        pts = [np.asarray(p, float) for p in points]
        rows = []
        for i, p in enumerate(pts):
            along = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            o = np.asarray(outward(p), float)
            o /= np.linalg.norm(o)
            side = np.cross(along, o)
            side *= width / 2 / np.linalg.norm(side)
            rows.append((p - side + o * lift, p + side + o * lift, o))
        for a, b in zip(rows, rows[1:]):
            self.quad((a[0], a[1], b[1], b[0]), color, weights, out_dir=a[2] + b[2])

    @property
    def count(self):
        return sum(len(t) for t in self.tris.values())


def skin(mesh, skeleton, rotations, offset):
    """Posed corner positions, to check a pose without an engine."""
    pose = skeleton.pose(rotations, np.asarray(offset, float))
    out = []
    for tris in mesh.tris.values():
        for p, _, _, w in tris:
            for q, ws in zip(p, w):
                out.append(sum(v * (pose[skeleton.index[b]][0] @ (q - skeleton.pivot[skeleton.index[b]]) + pose[skeleton.index[b]][1])
                               for b, v in ws.items()))
    return np.array(out)


def leg(hip, ankle, l1, l2):
    """Knee-forward leg in the side plane. Points are (y, z). Returns thigh and knee turns about X in
    degrees, and how far out of reach the ankle was."""
    dy, dz = hip[0] - ankle[0], ankle[1] - hip[1]
    d = math.hypot(dy, dz)
    miss = max(0, d - (l1 + l2 - .0005))
    d = min(d, l1 + l2 - .0005)
    lean = math.atan2(dz, dy)
    alpha = math.acos(max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))))
    knee = math.pi - math.acos(max(-1, min(1, (l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2))))
    return -math.degrees(lean + alpha), math.degrees(knee), miss


def write_glb(path, name, mesh, skeleton, animations, materials):
    """animations: {name: (seconds, [(rotations, root offset), ...])}, first frame = last frame for loops."""
    blob, views, accessors = bytearray(), [], []

    def add(data, kind, comp, target=None, bounds=False):
        a = np.asarray(data, {5126: np.float32, 5121: np.uint8, 5123: np.uint16}[comp])
        while len(blob) % 4:
            blob.append(0)
        views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': a.nbytes, **({'target': target} if target else {})})
        blob.extend(a.tobytes())
        acc = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': kind}
        if bounds:
            acc['min'], acc['max'] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
        accessors.append(acc)
        return len(accessors) - 1

    primitives = []
    for mi, mat in enumerate(materials):
        tris = mesh.tris[mat]
        # Corners that match in every way are shared, so the file stays small.
        seen, index, pos, nor, col, joi, wei = {}, [], [], [], [], [], []
        for p, n, c, w in tris:
            for q, ws in zip(p, w):
                top = sorted(((v, skeleton.index[b]) for b, v in ws.items() if v > .001), reverse=True)[:4]
                total = sum(v for v, _ in top)
                top += [(0, 0)] * (4 - len(top))
                key = (*np.round(q, 5), *np.round(n, 3), *np.round(c, 4), *[(round(v, 3), b) for v, b in top])
                if key not in seen:
                    seen[key] = len(pos)
                    pos.append(q); nor.append(n); col.append([*c, 1])
                    joi.append([b for _, b in top]); wei.append([v / total for v, _ in top])
                index.append(seen[key])
        primitives.append({'attributes': {
            'POSITION': add(pos, 'VEC3', 5126, 34962, True), 'NORMAL': add(nor, 'VEC3', 5126, 34962),
            'COLOR_0': add(col, 'VEC4', 5126, 34962), 'JOINTS_0': add(joi, 'VEC4', 5121, 34962),
            'WEIGHTS_0': add(wei, 'VEC4', 5126, 34962)}, 'indices': add(index, 'SCALAR', 5123, 34963), 'material': mi})

    nodes = []
    for i, n in enumerate(skeleton.names):
        par = skeleton.parent[i]
        t = skeleton.pivot[i] - (skeleton.pivot[par] if par >= 0 else 0)
        kids = [j for j, q in enumerate(skeleton.parent) if q == i]
        nodes.append({'name': n, 'translation': np.round(t, 6).tolist(), **({'children': kids} if kids else {})})
    roots = [i for i, q in enumerate(skeleton.parent) if q < 0]
    nodes.append({'name': name, 'mesh': 0, 'skin': 0})
    inverse = []
    for p in skeleton.pivot:
        m = np.eye(4)
        m[:3, 3] = -p
        inverse.append(m.T.flatten())
    skins = [{'name': name, 'joints': list(range(len(skeleton.names))), 'inverseBindMatrices': add(inverse, 'MAT4', 5126)}]

    anims = []
    for title, (seconds, frames) in animations.items():
        t = add([seconds * i / (len(frames) - 1) for i in range(len(frames))], 'SCALAR', 5126, bounds=True)
        samplers, channels = [], []

        def track(node, prop, values, kind):
            samplers.append({'input': t, 'output': add(values, kind, 5126), 'interpolation': 'LINEAR'})
            channels.append({'sampler': len(samplers) - 1, 'target': {'node': node, 'path': prop}})
        for i, n in enumerate(skeleton.names):
            q = [quat(r.get(n, np.eye(3))) for r, _ in frames]
            for j in range(1, len(q)):
                if np.dot(q[j], q[j - 1]) < 0:
                    q[j] = [-v for v in q[j]]
            track(i, 'rotation', q, 'VEC4')
        track(roots[0], 'translation', [skeleton.pivot[roots[0]] + o for _, o in frames], 'VEC3')
        anims.append({'name': title, 'samplers': samplers, 'channels': channels})

    doc = {'asset': {'version': '2.0', 'generator': 'tools/charkit.py'}, 'scene': 0,
           'scenes': [{'name': name, 'nodes': roots + [len(nodes) - 1]}], 'nodes': nodes,
           'meshes': [{'name': name, 'primitives': primitives}], 'skins': skins, 'animations': anims,
           'materials': list(materials.values()), 'accessors': accessors, 'bufferViews': views}
    while len(blob) % 4:
        blob.append(0)
    doc['buffers'] = [{'byteLength': len(blob)}]
    head = json.dumps(doc, separators=(',', ':')).encode()
    head += b' ' * (-len(head) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(head) + len(blob)))
        f.write(struct.pack('<II', len(head), 0x4E4F534A) + head)
        f.write(struct.pack('<II', len(blob), 0x004E4942) + blob)
