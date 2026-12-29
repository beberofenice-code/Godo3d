#!/usr/bin/env python3
"""Where Harry can hide in Craben: under beds that stand there anyway, and in steel lockers against a wall. Looks for the
free spot nearest to each wish, away from doors, furniture and the ways of the monsters, and writes
scripts/craben/hiding_places.gd. Then bake the ways again and draw the maps:

    python3 hiding.py; python3 map.py 1F     (and B1, 2F, 3F)
    godot --headless --path . -s tools/craben/bake_navigation.gd
"""
import math, os
import check, draw
from plan import *

HERE = os.path.dirname(os.path.abspath(__file__))
WIDE, DEEP, BEFORE, FROM_DOOR = .94, .54, 1.9, 1.75
# Floor and the middle of the bed. He gets under it from the foot, under the fine ones from the side: +1 or -1.
BEDS = [('1F', 28.8, -11.35, 0), ('1F', -28.6, -17.2, 1),
        ('2F', -12.0, -8.65, 0), ('2F', -28.65, -15.2, 0), ('2F', -8.7, -34.6, 0), ('2F', 11.8, -38.65, 0), ('2F', 24.0, -32.65, 0),
        ('3F', -12.0, -1.4, -1), ('3F', 12.0, -1.4, -1), ('3F', -12.4, -38.65, 0), ('3F', 28.65, -34.6, 0), ('3F', 14.8, -38.65, 0)]
# Floor, and about where a locker would help him.
LOCKERS = [('B1', -21.5, -10.4), ('B1', 15.0, -8), ('B1', -18, -33), ('B1', -29.5, -28), ('B1', 28, -21), ('B1', 0, -10.4), ('B1', 18, -30),
           ('1F', 25.1, -9.6), ('1F', -4.9, -9.6), ('1F', -29, -33), ('1F', -3, -29.6), ('1F', 17, -30), ('1F', -18, -25),
           ('2F', 13, -9.5), ('2F', -29.5, -31.5), ('2F', 29, -1), ('2F', 2, -29.6), ('2F', 16.4, -25),
           ('3F', -29, -29), ('3F', -1.5, -10.4), ('3F', 19.6, -24), ('3F', 11, -26.4), ('3F', -16.4, -22)]


def under(floor, x, z, side):
    kind, w, d, turn = next((t[1], t[4], t[5], t[6]) for t in THINGS if t[0] == floor and t[1] in ('bed', 'fine', 'bunk') and abs(t[2] - x) < .02 and abs(t[3] - z) < .02)
    foot = {0: (0, 1), 1: (-1, 0), 2: (0, -1), 3: (1, 0)}[turn]
    out = foot if not side else (abs(foot[1]) * side, abs(foot[0]) * side)
    half = (w if out[0] else d) / 2
    return dict(floor=floor, kind='bunk' if kind == 'bunk' else 'bed', x=x, z=z, w=w, d=d, out=out, ox=x + out[0] * (half + .62), oz=z + out[1] * (half + .62))


def spots(floor):
    grid = check.owners(floor); m = []
    for along, line, lo, hi, outer in draw.walls(floor, grid):
        t = .2 if outer else .12; m.append((along, line, lo, hi, t))
    walls = [(lo - t, line - t, hi + t, line + t) if a == 'x' else (line - t, lo - t, line + t, hi + t) for a, line, lo, hi, t in m]
    things = [(t[2] - t[4] / 2, t[3] - t[5] / 2, t[2] + t[4] / 2, t[3] + t[5] / 2) for t in THINGS if t[0] == floor]
    doors = [q for q in DOORS if q.floor == floor] + [None]
    glass = windows(floor)
    hit = lambda a, b: a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]
    for along, line, lo, hi, t in m:
        for s in (-1, 1):
            p = lo + .12 + WIDE / 2 + .05
            while p < hi - .12 - WIDE / 2 - .05:
                mid = line + s * (t + .03 + DEEP / 2); face = line + s * (t + .03 + DEEP)
                far = face + s * BEFORE
                a, b = sorted((line + s * (t + .02), face)); c, e = sorted((face, far))
                body = (p - WIDE / 2, a, p + WIDE / 2, b); front = (p - WIDE / 2, c, p + WIDE / 2, e)
                x, z, out = p, mid, (0, s)
                if along == 'z': body, front = [(q[1], q[0], q[3], q[2]) for q in (body, front)]; x, z, out = mid, p, (s, 0)
                if not any(q[0] == along and abs(q[2 if along == 'x' else 1] - line) < .3 and abs(q[1 if along == 'x' else 2] - p) < .75 + WIDE / 2 for q in glass) \
                        and not any(hit(body, q) or hit(front, q) for q in walls) and not any(hit((body[0] - .06, body[1] - .06, body[2] + .06, body[3] + .06), q) or hit(front, q) for q in things) \
                        and all(q is None or math.hypot(q.x - x, q.z - z) > FROM_DOOR + (q.width - 1.2) / 2 for q in doors) and any(r.floor == floor and r.kind not in ('stairs', 'yard', 'hidden') and r.name != 'Air shaft' and r.x0 < x < r.x1 and r.z0 < z < r.z1 for r in ROOMS):
                    yield x, z, out
                p += .1


def places():
    all_ = [under(*b) for b in BEDS]; free = {f: list(spots(f)) for f in {q[0] for q in LOCKERS}}
    for f, x, z in LOCKERS:
        a, b, out = min(free[f], key=lambda q: math.hypot(q[0] - x, q[1] - z))
        all_.append(dict(floor=f, kind='locker', x=round(a, 2), z=round(b, 2), w=WIDE, d=DEEP, out=out, ox=a + out[0] * .95, oz=b + out[1] * .95, off=math.hypot(a - x, b - z)))
    return all_


if __name__ == '__main__':
    high = {'B1': -4, '1F': 0, '2F': 4, '3F': 8}; rows = []
    for p in places():
        r = min((r for r in ROOMS if r.floor == p['floor'] and r.x0 <= p['x'] <= r.x1 and r.z0 <= p['z'] <= r.z1), key=lambda r: (r.x1 - r.x0) * (r.z1 - r.z0))
        print(p['floor'], p['kind'], p['x'], p['z'], p['out'], r.name, f"{p.get('off', 0):.1f} m off")
        v = lambda x, z: f"Vector3({x:.2f}, {high[p['floor']]}, {z:.2f})"
        rows.append(f"\t[\"{p['kind']}\", {v(p['x'], p['z'])}, Vector2({p['w']}, {p['d']}), {v(p['ox'], p['oz'])}],")
    open(os.path.join(HERE, '../../scripts/craben/hiding_places.gd'), 'w').write('class_name HidingPlaces\n## Written by tools/craben/hiding.py. Do not change it here.\n\n## Kind, its middle on the floor, how large it is along X and Z, and where he gets in and out.\nconst ALL: Array[Array] = [\n' + '\n'.join(rows) + '\n]\n')
