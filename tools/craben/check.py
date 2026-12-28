#!/usr/bin/env python3
"""Proves that Craben Hospital, plan.py, can be built and played. Prints what is wrong, and a summary. Needs numpy.

The house: every square meter belongs to exactly one room, every door is on a wall between two rooms and clear of corners,
stairs, lifts, chute and pipes stand above each other, every room for patients has a window, nobody is far from the stairs.
The game: a player gets into every room and to every hiding place, and there is a way round on every floor. The monster is
wider: it gets round every floor too, and the rooms with narrow doors keep it out until it breaks in.
"""
import json, sys
from heapq import heappop, heappush
import numpy as np
from plan import *

STEP = 0.1                      # m per cell of the walk map
PLAYER, MONSTER = 0.40, 0.95    # half as wide as they are, in m
INNER, OUTER = 0.2, 0.4         # thickness of the walls
SOFT = {'swing', 'curtain', 'ritual', 'nest', 'grate', 'lamp', 'toys', 'mattress', 'linen'}
FAR = 45.0                      # m to the next stairs
wrong = []


def bad(*a): wrong.append(' '.join(str(x) for x in a))


def owners(f):
    """Which room each square meter belongs to."""
    grid = np.full((SOUTH - NORTH, EAST - WEST), -1)
    for carved in (False, True):
        for i, r in enumerate(ROOMS):
            if r.floor != f or r.carved != carved: continue
            part = grid[r.z0 - NORTH:r.z1 - NORTH, r.x0 - WEST:r.x1 - WEST]
            if not carved and (part != -1).any(): bad(r.key, r.name, 'overlaps', {ROOMS[k].name for k in part.flat if k >= 0})
            part[:] = i
    if (grid == -1).any(): bad(f, 'has', int((grid == -1).sum()), 'm2 that belong to no room')
    return grid


def at(grid, x, z):
    ix, iz = int(np.floor(x)) - WEST, int(np.floor(z)) - NORTH
    return grid[iz, ix] if 0 <= iz < grid.shape[0] and 0 <= ix < grid.shape[1] else -1


def is_way(i): return i >= 0 and ROOMS[i].kind == 'way'


def sides(grid, d):
    return (at(grid, d.x, d.z - .5), at(grid, d.x, d.z + .5)) if d.along == 'x' else (at(grid, d.x - .5, d.z), at(grid, d.x + .5, d.z))


def rect(f, x0, z0, x1, z1):
    return slice(max(0, round((z0 - NORTH) / STEP)), max(0, round((z1 - NORTH) / STEP))), slice(max(0, round((x0 - WEST) / STEP)), max(0, round((x1 - WEST) / STEP)))


def solid(f, grid, narrow_open=True, hidden=True):
    """The walk map: True where something stands."""
    h, w = round((SOUTH - NORTH) / STEP), round((EAST - WEST) / STEP)
    m = np.zeros((h, w), bool)
    for iz in range(grid.shape[0] + 1):
        for ix in range(grid.shape[1] + 1):
            x, z = ix + WEST, iz + NORTH
            for along, a, b in (('x', at(grid, x + .5, z - .5), at(grid, x + .5, z + .5)), ('z', at(grid, x - .5, z + .5), at(grid, x + .5, z + .5))):
                if a == b or is_way(a) and is_way(b): continue
                t = (OUTER if -1 in (a, b) else INNER) / 2
                m[rect(f, x - t, z - t, x + 1 + t, z + t) if along == 'x' else rect(f, x - t, z - t, x + t, z + 1 + t)] = True
    for d in DOORS:
        if d.floor != f or d.kind in ('hatch', 'crawl', 'bricked') or d.kind == 'hidden' and not hidden or not narrow_open and d.width < 2: continue
        g = d.width / 2
        m[rect(f, d.x - g, d.z - .3, d.x + g, d.z + .3) if d.along == 'x' else rect(f, d.x - .3, d.z - g, d.x + .3, d.z + g)] = False
    for _, kind, x, z, dx, dz, _ in (t for t in THINGS if t[0] == f):
        if kind not in SOFT: m[rect(f, x - dx / 2, z - dz / 2, x + dx / 2, z + dz / 2)] = True
    m[0], m[-1], m[:, 0], m[:, -1] = True, True, True, True
    return m


def grown(m, radius):
    out, n = m.copy(), int(radius / STEP)
    for dz in range(-n, n + 1):
        for dx in range(-n, n + 1):
            if dx * dx + dz * dz > (radius / STEP) ** 2 or not (dx or dz): continue
            a = (slice(max(0, dz), m.shape[0] + min(0, dz)), slice(max(0, dx), m.shape[1] + min(0, dx)))
            b = (slice(max(0, -dz), m.shape[0] + min(0, -dz)), slice(max(0, -dx), m.shape[1] + min(0, -dx)))
            out[a] |= m[b]
    return out


def flood(free, starts):
    """Steps from the nearest start, -1 where nobody gets."""
    far = np.full(free.shape, -1, np.int32)
    q = [(0, z, x) for z, x in starts if free[z, x]]
    while q:
        d, z, x = heappop(q)
        if far[z, x] >= 0: continue
        far[z, x] = round(d)
        for a in (z - 1, z, z + 1):
            for b in (x - 1, x, x + 1):
                if free[a, b] and far[a, b] < 0: heappush(q, (d + (1.414 if a != z and b != x else 1), a, b))
    return far


def cell(x, z): return int((z - NORTH) / STEP), int((x - WEST) / STEP)


def goes_round(free, x0, x1, z0, z1):
    """Whether one can walk all the way round the block x0..x1, z0..z1: cut the way in one place, and get from one side of the cut to the other."""
    cz = slice(*sorted((cell(0, z1)[0], cell(0, z1 + 4)[0])))
    cx = cell((x0 + x1) / 2, 0)[1]
    cut = free.copy(); cut[cz, cx] = False
    left = [(z, cx - 1) for z in range(cz.start, cz.stop) if cut[z, cx - 1]]
    reach = flood(cut, left)
    return any(reach[z, cx + 1] >= 0 for z in range(cz.start, cz.stop))


def main():
    report = {}
    PATIENTS = {'private', 'mother', 'free'}
    shafts = {}
    for f in FLOORS:
        grid = owners(f)
        mine = [d for d in DOORS if d.floor == f]
        for d in mine:
            a, b = sides(grid, d)
            if a == b: bad(f, 'door at', d.x, d.z, 'is not on a wall')
            g = d.width / 2 + .15
            for s in np.linspace(-g, g, 9):
                e = Door(f, d.along, d.x + (s if d.along == 'x' else 0), d.z + (s if d.along == 'z' else 0), d.kind)
                if sides(grid, e) != (a, b): bad(f, 'door at', d.x, d.z, 'is cut by a corner'); break
            for e in mine:
                if e is not d and e.along == d.along and (e.z == d.z if d.along == 'x' else e.x == d.x) and abs(e.x - d.x) + abs(e.z - d.z) < (e.width + d.width) / 2 + .15:
                    bad(f, 'doors too close at', d.x, d.z)
        for _, along, x, z in (w for w in WEAK if w[0] == f):
            a, b = sides(grid, Door(f, along, x, z, 'double'))
            if a == b or -1 in (a, b): bad(f, 'weak wall at', x, z, 'is not between two rooms')
            for d in mine:
                if d.kind != 'bricked' and d.along == along and (d.z == z if along == 'x' else d.x == x) and abs(d.x - x) + abs(d.z - z) < d.width / 2 + 1.1: bad(f, 'weak wall at', x, z, 'is on a door')
        things = [t for t in THINGS if t[0] == f]
        for t in things:
            _, kind, x, z, w, d, _ = t
            inside = {at(grid, x + sx * (w / 2 - .02), z + sz * (d / 2 - .02)) for sx in (-1, 1) for sz in (-1, 1)}
            if len(inside) > 1: bad(f, kind, 'at', x, z, 'stands in a wall'); continue
            for o in mine:
                if o.kind in ('hatch', 'crawl', 'bricked', 'hidden') or kind in SOFT: continue
                dx, dz = (o.width / 2, .9) if o.along == 'x' else (.9, o.width / 2)
                if abs(x - o.x) < w / 2 + dx - .02 and abs(z - o.z) < d / 2 + dz - .02: bad(f, kind, 'at', x, z, 'blocks the door at', o.x, o.z)
        for i, t in enumerate(things):
            for u in things[i + 1:]:
                if t[1] in SOFT or u[1] in SOFT: continue
                if abs(t[2] - u[2]) < (t[4] + u[4]) / 2 - .03 and abs(t[3] - u[3]) < (t[5] + u[5]) / 2 - .03: bad(f, t[1], t[2:4], 'and', u[1], u[2:4], 'overlap')

        m = solid(f, grid)
        free = ~grown(m, PLAYER)
        stairs = [cell(*p) for p in ((-13, -17), (-18, -37), (18, -3))]
        far = flood(free, stairs + ([cell(18, -39)] if f == 'B1' else []))       # the ramp leads out too
        one = flood(free, stairs[:1])
        for s in stairs:
            if one[s] < 0: bad(f, 'the stairs are not joined')
        longest = (0, '')
        for i, r in enumerate(ROOMS):
            if r.floor != f or r.kind == 'yard' and f != '1F' or r.number in ('D', 'L1', 'L2', 'L3', '014'): continue
            z, x = np.nonzero(np.kron(grid == i, np.ones((10, 10), bool)))
            got = far[z, x]
            if (got >= 0).sum() * STEP * STEP < 1.0: bad(r.key, r.name, 'cannot be entered'); continue
            if got.max() * STEP > longest[0]: longest = (round(float(got.max()) * STEP, 1), r.name)
            r.area = round(float((grid == i).sum()), 1)
            if r.kind in PATIENTS and not (r.x0 == WEST or r.x1 == EAST or r.z0 == NORTH or r.z1 == SOUTH): bad(r.key, r.name, 'has no window')
        if longest[0] > FAR: bad(f, longest, 'm from the stairs')
        for i, r in enumerate(ROOMS):
            if r.floor == f: r.area = float((grid == i).sum())
        for _, x, z, what in (h for h in HIDES if h[0] == f):
            c = cell(x, z)
            near = far[max(0, c[0] - 9):c[0] + 10, max(0, c[1] - 9):c[1] + 10]
            if (near < 0).all(): bad(f, 'nobody gets to the hiding place', what, x, z)
        for s in STORY:
            if s[1] == f and s[4] not in {ROOMS[at(grid, s[2], s[3])].name, 'Ambulance doors'}: bad('story', s[0], 'is in', ROOMS[at(grid, s[2], s[3])].name)

        wide = ~grown(solid(f, grid, narrow_open=False, hidden=False), MONSTER)
        its = flood(wide, [cell(0, -12), cell(0, -28)])
        for name, block in (('the big round', (-16, 16, -26, -14)), ('the small round', (12, 16, -26, -14))):
            if not goes_round(free, *block): bad(f, 'the player cannot walk', name)
            if not goes_round(wide, *block): bad(f, 'the monster cannot walk', name)
        safe = []
        for i, r in enumerate(ROOMS):
            if r.floor != f or r.kind in ('way', 'stairs', 'yard') or r.number in ('D', '014'): continue
            z, x = np.nonzero(np.kron(grid == i, np.ones((10, 10), bool)))
            if (its[z, x] >= 0).sum() * STEP * STEP < .5: safe.append(r.name)
            r.narrow = r.name in safe
        report[f] = {'rooms': sum(r.floor == f and r.kind not in ('way', 'stairs', 'yard') and r.number != 'D' for r in ROOMS), 'doors': len(mine),
                     'things': len(things), 'hides': sum(h[0] == f for h in HIDES), 'farthest from stairs, m': longest, 'too narrow for the monster': safe}
    for n in ('A', 'B', 'C', 'L1', 'L2', 'L3', 'D'):
        if len({(r.x0, r.z0, r.x1, r.z1) for r in ROOMS if r.number == n}) != 1: bad('shaft', n, 'does not stand above itself')
    return report


if __name__ == '__main__':
    result = main()
    print(json.dumps(result, indent=1))
    print('\n'.join(wrong) or 'Nothing wrong.')
    sys.exit(bool(wrong))
