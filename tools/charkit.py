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

    def spike(self, base, tip, color, weights, material='body'):
        """A tuft: triangle base points and a tip."""
        b = [np.asarray(p, float) for p in base]
        mid = (sum(b) + np.asarray(tip, float)) / 4
        for i in range(3):
            self.tri((b[i], b[(i + 1) % 3], tip), color, weights, out_from=mid, material=material)

    def ribbon(self, points, width, color, weights, outward, lift=.006, material='body'):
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
            self.quad((a[0], a[1], b[1], b[0]), color, weights, out_dir=a[2] + b[2], material=material)

    def tube(self, points, radius, color, weights, n=5, sub=3, material='body'):
        """A round cord through points, thinner at both ends."""
        p = [np.asarray(q, float) for q in points]
        p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
        line = []
        for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
            for i in range(sub):
                u = i / sub
                line.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
        line.append(p[-2])
        side, loops = np.array([1., 0, 0]), []
        for i, q in enumerate(line):
            along = line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]
            along /= np.linalg.norm(along)
            side = side - along * (side @ along)
            if np.linalg.norm(side) < 1e-3:
                side = np.cross(along, (0, 0, 1.))
            side /= np.linalg.norm(side)
            up = np.cross(along, side)
            r = radius * (.55 + .45 * min(1, 3 * i / len(line), 3 * (len(line) - 1 - i) / len(line)))
            loops.append([q + r * (side * math.cos(math.tau * k / n) + up * math.sin(math.tau * k / n)) for k in range(n)])
        for j in range(len(line) - 1):
            for i in range(n):
                k = (i + 1) % n
                self.quad((loops[j][i], loops[j][k], loops[j + 1][k], loops[j + 1][i]), color, weights,
                          out_from=(line[j] + line[j + 1]) / 2, material=material)

    def plate(self, outline, thick, place, color, weights, material='body'):
        """A flat piece with a convex outline of (u, v) points. place(u, v, w) gives the 3D point."""
        front, back = ([np.asarray(place(u, v, w), float) for u, v in outline] for w in (thick / 2, -thick / 2))
        mid = sum(front + back) / (2 * len(front))
        for side in (front, back):
            state = self.random.getstate()
            for i in range(1, len(side) - 1):
                self.random.setstate(state)
                self.tri((side[0], side[i], side[i + 1]), color, weights, out_from=mid, material=material)
        for i in range(len(front)):
            k = (i + 1) % len(front)
            self.quad((front[i], front[k], back[k], back[i]), color, weights, out_from=mid, material=material)

    def soften(self, material, sharp=70.):
        """Wet skin: corners at the same place share the light, except over edges sharper than this, in degrees."""
        faces, at = self.tris[material], {}
        for p, n, _, _ in faces:
            size = np.linalg.norm(np.cross(p[1] - p[0], p[2] - p[0]))
            for q in p:
                at.setdefault(tuple(np.round(q, 4)), []).append((n, size))
        limit = math.cos(math.radians(sharp))
        for i, (p, n, c, w) in enumerate(faces):
            out = []
            for q in p:
                total = sum(m * size for m, size in at[tuple(np.round(q, 4))] if m @ n > limit)
                out.append(total / np.linalg.norm(total))
            faces[i] = (p, np.array(out), c, w)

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


def blend(a, b, t):
    """Mixes two sets of bone weights."""
    out = {k: v * (1 - t) for k, v in a.items()}
    for k, v in b.items():
        out[k] = out.get(k, 0) + v * t
    return out


def turn2(v, deg):
    a = math.radians(deg)
    return np.array([v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a)])


class Legs:
    """Feet that stay put on the floor. Every point is (y, z) in the side plane.

    hip: thigh pivot. l1, l2: thigh and shin. ball, heel: the ankle seen from the ball of the foot and
    from the heel. shin_tilt: degrees the ankle sits behind the knee at rest.
    """

    def __init__(self, hip, l1, l2, ball, heel, shin_tilt, ball_height=.035):
        self.hip, self.l1, self.l2, self.shin_tilt, self.ball_height = hip, l1, l2, shin_tilt, ball_height
        self.ball, self.heel = np.array(ball), np.array(heel)

    def flat(self, z, pitch=0.):
        """A planted foot, for standing. pitch lifts the heel."""
        return turn2(self.ball, pitch) + (self.ball_height, z - self.ball[1]), pitch, -pitch

    def gait(self, speed, cycle, stance, front_reach, lift, strike, push):
        """One leg over a cycle: phase -> ankle (y, z), foot pitch, toe pitch. While the foot is down it moves
        back at exactly the walking speed, so it does not slide."""
        travel = speed * cycle * stance

        def down(u):
            base = front_reach - travel * u                    # where a flat ankle would be
            if u < .15:
                pitch = strike * (1 - u / .15)
                return turn2(self.heel, pitch) + (0, base - self.heel[1]), pitch, 0.
            rise = push * smooth((u - .5) / .5) if u > .5 else 0.
            return turn2(self.ball, rise) + (self.ball_height, base - self.ball[1]), rise, -rise

        def at(p):
            p %= 1
            if p <= stance:
                return down(p / stance)
            u = (p - stance) / (1 - stance)
            (a, pa, ta), (b, pb, tb) = down(1.), down(0.)
            v = -speed * cycle * (1 - stance) * .6
            h = lambda x0, x1: (2 * u ** 3 - 3 * u * u + 1) * x0 + (u ** 3 - 2 * u * u + u) * v + (3 * u * u - 2 * u ** 3) * x1 + (u ** 3 - u * u) * v
            e = smooth(u)
            return np.array([a[0] + (b[0] - a[0]) * e + lift * math.sin(math.pi * u) ** 1.2, h(a[1], b[1])]), pa * (1 - smooth(u * 1.5)) + pb * smooth(u * 1.5 - .5), ta * (1 - smooth(u * 2))
        return at

    def solve(self, rotations, offset, targets, hip_pitch):
        """Turns the leg bones so the feet land on targets. Returns how far out of reach they were."""
        worst = 0
        for side, (ankle, pitch, toe) in targets.items():
            thigh, knee, miss = leg((self.hip[0] + offset[1], self.hip[1] + offset[2]), ankle, self.l1, self.l2)
            knee -= self.shin_tilt
            worst = max(worst, miss)
            rotations[side + 'UpperLeg'] = euler(x=thigh - hip_pitch)
            rotations[side + 'LowerLeg'] = euler(x=knee)
            rotations[side + 'Foot'] = euler(x=pitch - thigh - knee)
            rotations[side + 'Toes'] = euler(x=toe)
        return worst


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


def write_glb(path, name, mesh, skeleton, animations, materials, free=()):
    """animations: {name: (seconds, [(rotations, root offset), ...])}, first frame = last frame for loops.
    mesh: a Mesh, or {node name: Mesh} for parts that can be hidden on their own.
    free: bones the animations leave alone, so a script can turn them."""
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

    def build(part):
        primitives = []
        for mi, mat in enumerate(materials):
            if mat not in part.tris:
                continue
            tris = part.tris[mat]
            # Corners that match in every way are shared, so the file stays small.
            seen, index, pos, nor, col, joi, wei = {}, [], [], [], [], [], []
            for p, face, c, w in tris:
                # One direction for the whole face, or one for each corner of a smooth skin.
                for q, ws, n in zip(p, w, face if np.ndim(face) == 2 else [face] * 3):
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
        return primitives

    parts = mesh if isinstance(mesh, dict) else {name: mesh}
    meshes = [{'name': n, 'primitives': build(part)} for n, part in parts.items()]

    nodes = []
    for i, n in enumerate(skeleton.names):
        par = skeleton.parent[i]
        t = skeleton.pivot[i] - (skeleton.pivot[par] if par >= 0 else 0)
        kids = [j for j, q in enumerate(skeleton.parent) if q == i]
        nodes.append({'name': n, 'translation': np.round(t, 6).tolist(), **({'children': kids} if kids else {})})
    roots = [i for i, q in enumerate(skeleton.parent) if q < 0]
    own = len(nodes)
    nodes += [{'name': n, 'mesh': i, 'skin': 0} for i, n in enumerate(parts)]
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
            if n in free:
                continue
            q = [quat(r.get(n, np.eye(3))) for r, _ in frames]
            for j in range(1, len(q)):
                if np.dot(q[j], q[j - 1]) < 0:
                    q[j] = [-v for v in q[j]]
            track(i, 'rotation', q, 'VEC4')
        track(roots[0], 'translation', [skeleton.pivot[roots[0]] + o for _, o in frames], 'VEC3')
        anims.append({'name': title, 'samplers': samplers, 'channels': channels})

    doc = {'asset': {'version': '2.0', 'generator': 'tools/charkit.py'}, 'scene': 0,
           'scenes': [{'name': name, 'nodes': roots + list(range(own, len(nodes)))}], 'nodes': nodes,
           'meshes': meshes, 'skins': skins, 'animations': anims,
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
