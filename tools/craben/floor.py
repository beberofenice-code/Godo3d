#!/usr/bin/env python3
"""Builds a floor of Craben Hospital in 3D from plan.py and dress.py: every room with its walls, floor, ceiling, furniture, doors
and signs, what is solid, what hides what is behind it, and the light of its lamps, worked out beforehand by light.c.
Writes build/1F.bin, which build_floor.gd turns into scenes/craben/1f.scn, and assets/craben/1f_light.png.

    python3 floor.py 1F [rays]       about a minute with 48 rays; needs numpy, Pillow and gcc
"""
import ctypes, json, math, os, subprocess, sys, tempfile, time
import numpy as np
from PIL import Image
import check
from plan import *
from plan import windows as windows_of
from dress import *
import draw, models
from shapes import *
from plan import THINGS as THINGS_OF_PLAN

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', '..', 'assets', 'craben')
PER_METER = 8; LIGHT_WIDTH = 1024
DOOR, WINDOW_FROM, WINDOW_TO = 2.2, 1.0, 2.4
# The light picture holds the root of the light, up to this much.
BRIGHTEST = 4.0
TUBE_POWER, SHADE_POWER = 7.0, 7.5
MOON = [.62, .60, .50, 1.1, 1.5, 2.1] + [.10, .14, .21] + [.26, .37, .56]
SOLID = {'bed': .8, 'fine': .8, 'gurney': .95, 'exam': .8, 'optable': .9, 'desk': .78, 'bench': .5, 'sofa': .65, 'round': .76, 'counter': .92, 'reception': 1.1, 'panel': 1.8, 'cabinet': 1.95, 'locker': 1.9, 'basin': .85, 'cold': 1.9, 'plant': .5, 'safe': 1.1, 'monitor': 1.2,
         'cart': .9, 'xray': .85, 'stand': 1.75, 'hoist': 2.3, 'chute': 3.4, 'phone': 1.6, 'tree': .45, 'shelf': 2.0,
         'gas': 1.4, 'crate': .8, 'stove': .95, 'boiler': 2.3, 'pipe': .9, 'engine': 1.6, 'tank': 2.3, 'bier': .85, 'cross': .9, 'drawer': 2.0, 'slab': .85, 'scale': 1.6, 'hearse': 1.5, 'coffin': .5, 'washer': 1.6, 'linen': .45, 'swing': 1.9, 'cot': .95, 'crib': 1.0, 'coffee': .92, 'bunk': 1.7, 'steamer': 1.9,
         'table': .76, 'piano': 1.0, 'bathtub': .6, 'pew': .9, 'altar': 1.0, 'confess': 2.3, 'mattress': .2, 'glass': 2.1, 'toys': .35, 'house': 1.5, 'horse': .8}
SKIP = {'stairs'}


class Floor:
    def __init__(self, f):
        self.f, self.high = f, CLEAR[f]; self.grid = check.owners(f); self.level = LEVEL[f]
        # Up here the courtyard is only a hole: its windows look into the night.
        if self.level > 0: self.grid[np.isin(self.grid, [i for i, r in enumerate(ROOMS) if r.kind == 'yard'])] = -1
        self.atlas = Atlas(PER_METER); self.rooms = {}; self.solid, self.hides, self.doors, self.lamps, self.fails = [], [], [], [], []
        for i, r in enumerate(ROOMS):
            if r.floor == f and r.kind not in SKIP and r.name != 'Air shaft' and not (r.kind == 'yard' and self.level > 0): self.rooms[i] = (r, Shell(self.atlas), Things(), Marks())

    def at(self, x, z): return check.at(self.grid, x, z)
    def same(self, a, b): return a == b or check.is_way(a) and check.is_way(b)
    def things(self, i): return self.rooms[i][2]

    # ------------------------------------------------------------ walls
    def openings(self, along, line):
        """from, to, bottom, top, what: every hole in this wall."""
        out = []
        for d in DOORS:
            if d.floor == self.f and d.along == along and (d.z if along == 'x' else d.x) == line and d.kind != 'crawl':
                m, g = (d.x if along == 'x' else d.z), d.width / 2; out.append((m - g, m + g, *{'hatch': (1.05, 2.05), 'open': (0, 2.75)}.get(d.kind, (0, DOOR)), d))
        for a, x, z in windows_of(self.f):
            if a == along and (z if a == 'x' else x) == line: m = x if a == 'x' else z; out.append((m - .7, m + .7, WINDOW_FROM, WINDOW_TO, 'window'))
        return sorted(out, key=lambda o: o[0])

    def edges(self):
        """Every straight piece of wall as one room sees it: room, along, line, from, to, side (+1: the room is on the side of +z or +x), outer."""
        runs = {}
        for i in self.rooms:
            r = self.rooms[i][0]
            for iz in range(r.z0, r.z1):
                for ix in range(r.x0, r.x1):
                    if self.at(ix + .5, iz + .5) != i: continue
                    for along, line, p, side, b in (('x', iz, ix, 1, self.at(ix + .5, iz - .5)), ('x', iz + 1, ix, -1, self.at(ix + .5, iz + 1.5)), ('z', ix, iz, 1, self.at(ix - .5, iz + .5)), ('z', ix + 1, iz, -1, self.at(ix + 1.5, iz + .5))):
                        if not self.same(i, b): runs.setdefault((i, along, line, side, b == -1), []).append(p)
        for (i, along, line, side, outer), ps in runs.items():
            ps.sort(); a = b = ps[0]
            for p in ps[1:] + [None]:
                if p is not None and p == b + 1: b = p; continue
                yield i, along, line, a, b + 1, side, outer
                a = b = p

    def end(self, along, line, at, step, side):
        """How far the visible wall goes beyond its end on the grid: less in a corner, more round one."""
        def cell(p, s): return self.at(p, line + s * .5) if along == 'x' else self.at(line + s * .5, p)
        here, there, over, behind = cell(at - step * .5, side), cell(at + step * .5, side), cell(at + step * .5, -side), cell(at - step * .5, -side)
        if not self.same(here, there): return -(.2 if -1 in (here, there) else .1)
        if self.same(here, over): return .2 if -1 in (behind, over) else .1
        return 0

    def shell(self):
        H = self.high
        for i, (r, shell, things, marks) in self.rooms.items():
            wall, floor, ceiling = self.style(r); carve = [q for q, *_ in self.rooms.values() if q.carved and q is not r and r.x0 <= q.x0 and q.x1 <= r.x1 and r.z0 <= q.z0 and q.z1 <= r.z1]
            parts = [(r.x0, r.z0, r.x1, r.z1)]
            for q in carve:
                parts = [p for x0, z0, x1, z1 in parts for p in ((x0, z0, x1, q.z0), (x0, q.z1, x1, z1), (x0, max(z0, q.z0), q.x0, min(z1, q.z1)), (q.x1, max(z0, q.z0), x1, min(z1, q.z1))) if p[2] - p[0] > .01 and p[3] - p[1] > .01]
            for x0, z0, x1, z1 in parts:
                self.flat(shell, (x0, 0, z1), (1, 0, 0), (0, 0, -1), x1 - x0, z1 - z0, (0, 1, 0), floor)
                if ceiling: self.flat(shell, (x0, H, z0), (1, 0, 0), (0, 0, 1), x1 - x0, z1 - z0, (0, -1, 0), ceiling)
        for i, along, line, lo, hi, side, outer in self.edges():
            r, shell, things, marks = self.rooms[i]; t = .2 if outer else .1; H = self.high if r.kind != 'yard' else 12.0
            a, b = lo - self.end(along, line, lo, -1, side), hi + self.end(along, line, hi, 1, side)
            face = line + side * t; n = (0, 0, side) if along == 'x' else (side, 0, 0)
            # Seen from the room, to the right.
            right = {('x', 1): (1, 0, 0), ('x', -1): (-1, 0, 0), ('z', 1): (0, 0, -1), ('z', -1): (0, 0, 1)}[(along, side)]; forward = right[0] + right[2] > 0
            at = lambda s, y: (s, y, face) if along == 'x' else (face, y, s)
            chart = self.atlas.chart(at(a if forward else b, 0), right, (0, 1, 0), b - a, H, n, self.style(r)[0]); surface = self.style(r)[0]; w = WIDE[surface]
            holes = [o for o in self.openings(along, line) if lo < (o[0] + o[1]) / 2 < hi]; cuts = [a] + [c for o in holes for c in o[:2]] + [b]
            for k, (s, e) in enumerate(zip(cuts, cuts[1:])):
                if e - s < .001: continue
                hole = holes[k // 2] if k % 2 else None; ys = [(0, H)] if hole is None else [(0, hole[2]), (hole[3], H)]
                for y0, y1 in ys:
                    if y1 - y0 < .001: continue
                    p, q = (s, e) if forward else (e, s); u = lambda c: (c - a) if forward else (b - c)
                    # Above the first floor the yard has the same wall again.
                    shell.add([at(p, y0), at(q, y0), at(q, y1), at(p, y1)], n, [((c if forward else -c) / w, -y / w) for c, y in ((p, y0), (q, y0), (q, y1), (p, y1))], [(chart, u(p), y0, 0), (chart, u(q), y0, 0), (chart, u(q), y1, 0), (chart, u(p), y1, 0)], (LAYER[surface], 0, 0, 0))
            look = (0, side) if along == 'x' else (side, 0); yaw = {(0, 1): 0, (0, -1): math.pi, (1, 0): math.pi / 2, (-1, 0): -math.pi / 2}[look]
            put = lambda s, d=0.0: Piece(things, *((s, face + side * d) if along == 'x' else (face + side * d, s)), yaw)
            for o in holes: self.trim(r, things, marks, put, o, t, along, line, side, look, face)
            if r.kind == 'way': (self.pipes if self.f == 'B1' else self.rail)(put, *((a, b) if self.f == 'B1' else (holes, a, b)))
            if r.kind == 'yard': self.dead_windows(put, a, b, along, line)

    def flat(self, shell, origin, u, v, w, h, n, surface):
        c = self.atlas.chart(origin, u, v, w, h, n, surface); o, u, v = (np.array(q, float) for q in (origin, u, v)); t = WIDE[surface]
        q = [o, o + u * w, o + u * w + v * h, o + v * h]
        shell.add(q, n, [(p[0] / t, p[2] / t) for p in q], [(c, 0, 0, 0), (c, w, 0, 0), (c, w, h, 0), (c, 0, h, 0)], (LAYER[surface], 0, 0, 0))

    def style(self, r): return OWN.get(r.number) or STYLE_OF.get(self.f, {}).get(r.kind) or STYLE[r.kind]

    # ------------------------------------------------------------ round doors and windows, one half on each side
    def trim(self, r, things, marks, put, o, t, along, line, side, look, face):
        lo, hi, y0, y1, d = o; w, m = hi - lo, (lo + hi) / 2; p = put(m); wood = r.kind == 'private' or r.number == '101'; stuff = 'concrete' if d != 'window' and d.kind == 'bricked' else 'wood_dark' if wood else 'green' if r.kind in ('way', 'emergency') else 'cream' if r.kind != 'yard' else 'white'
        if d == 'window':
            for x in (-1, 1): p.box(x * (w / 2 - .02), y0, -t / 2, .04, y1 - y0, t + .02, stuff, 'tb'); p.box(x * (w / 2 + .035), y0 - .06, .01, .07, y1 - y0 + .13, .02, stuff, 'k')
            p.box(0, y1 - .04, -t / 2, w, .04, t + .02, stuff, 't'); p.box(0, y1, .01, w + .14, .07, .02, stuff, 'k'); p.box(0, y0 - .05, .02 - t / 2, w + .2, .05, t + .10, stuff)
            for x in (0,): p.box(x, y0, -t + .04, .045, y1 - y0, .04, stuff, 'tb')
            p.box(0, y0 + (y1 - y0) * .62, -t + .04, w, .045, .04, stuff, 'lr')
            other = self.at(*((m, line - side * .5) if along == 'x' else (line - side * .5, m)))
            if other == -1:
                p.quad(((-w / 2, y0, -t + .02), (w / 2, y0, -t + .02), (w / 2, y1, -t + .02), (-w / 2, y1, -t + .02)), 'night', whole=True)
                if r.kind != 'yard': models_radiator(put(m, .0), w)
                seed = int(abs(m * 7 + line * 3)) % 5
                if seed in (1, 3) and r.kind != 'way':       # blinds, one of them torn down on one side
                    q = p.part(-w / 2 + .05, y1 - .05, -t + .1, rolled(-.0 if seed == 1 else -.22)); q.box((w - .1) / 2, -.04, 0, w - .1, .04, .04, 'cream')
                    for k in range(9 if seed == 1 else 6): q.part((w - .1) / 2, -.09 - k * .07, 0, pitched(.6)).box(0, 0, 0, w - .12, .004, .05, 'laminate', 'lr')
            return
        lining = {'single': .05}.get(d.kind, .012); top = y1
        for x in (-1, 1): p.box(x * (w / 2 - lining / 2), y0, -t / 2, lining, top - y0, t + .03, stuff, 'tb'); p.box(x * (w / 2 + .045), y0, .0125, .09, top - y0 + .09, .025, stuff, 'kb')
        p.box(0, top - .012, -t / 2, w, .012, t + .03, stuff, 't'); p.box(0, top, .0125, w, .09, .025, stuff, 'kb')
        if d.kind == 'hatch':
            p.box(0, y0 - .05, -t / 2 + .05, w + .1, .05, t + .22, 'wood_light'); drop = .62 if d.note == 'cashier' else .3; p.box(0, y1 - drop, -t + .02, w - .02, drop, .02, 'slats'); p.box(0, y1 - drop - .03, -t + .02, w - .02, .04, .035, 'steel'); p.box(0, y1, .09, w + .1, .24, .18, 'steel')
            if r.kind != 'staff' and r.number in ('101',): marks.on_wall('sign Cashier' if d.note == 'cashier' else 'sign Dispensary', *self.spot(along, m, face, side, .19, y1 + .12), .5, look)
            return
        if d.kind in ('open', 'bricked'): return
        # Its name, for those who come along the corridor.
        other = self.at(*((m, line - side * .5) if along == 'x' else (line - side * .5, m)))
        if other >= 0 and ROOMS[other].kind not in ('way', 'yard') and (r.kind == 'way' or r.number == '101'): marks.on_wall('sign ' + sign_of(ROOMS[other]), *self.spot(along, m, face, side, .012, 2.46), .84, look, layers=1); p.box(0, 2.34, .006, .88, .24, .012, 'rubber', 'k')
        if other == -1: p.box(0, 2.36, .04, .5, .22, .08, 'rubber', front='exit')

    def spot(self, along, m, face, side, off, y): return (m, y, face + side * off) if along == 'x' else (face + side * off, y, m)

    def rail(self, put, holes, a, b):
        cuts = [a] + [c for o in holes if o[4] != 'window' for c in (o[0] - .12, o[1] + .12)] + [b]
        for s, e in zip(cuts[::2], cuts[1::2]):
            if e - s < .7: continue
            m, w = (s + e) / 2, e - s - .1; p = put(m); p.box(0, .84, .06, w, .13, .035, 'wood_light'); p.box(0, .24, .012, w, .16, .024, 'steel', 'k')
            for k in range(max(2, round(w / 1.6))): x = -w / 2 + .15 + k * (w - .3) / max(1, max(2, round(w / 1.6)) - 1); p.box(x, .87, .025, .05, .06, .05, 'steel', 'k')

    def pipes(self, put, a, b):
        """Along the ceiling of the basement."""
        m, w = (a + b) / 2, b - a - .02; p = put(m)
        for y, d, r, stuff in ((2.86, .10, .06, 'cream'), (2.72, .08, .035, 'steel')): p.tube((-w / 2, y, d), (w / 2, y, d), r, stuff, 6, '')
        for k in range(max(1, round(w / 3))): p.box(-w / 2 + (k + .5) * w / max(1, round(w / 3)), 2.66, .085, .05, .28, .17, 'steel', 'k')

    def dead_windows(self, put, a, b, along, line):
        """The floors above, seen from the yard. Somebody is up there."""
        for level in (4, 8):
            for k in range(round((b - a - 1) / 2)):
                x = a + 1.1 + k * 2; p = put(x); lit = (level, along, line, k) == (8, 'x', -26, 3); p.box(0, level + .9, .0, 1.2, 1.5, .03, 'rubber', 'k'); p.quad(((-.55, level + .95, .02), (.55, level + .95, .02), (.55, level + 2.35, .02), (-.55, level + 2.35, .02)), 'lamp' if lit else 'glass_dark'); p.box(0, level + .82, .05, 1.4, .08, .14, 'concrete'); p.box(0, level + .95, .03, .05, 1.4, .03, 'white', 'ktb'); p.box(0, level + 1.8, .03, 1.1, .05, .03, 'white', 'k')
                if lit: p.box(.1, level + .95, .024, .26, .75, .004, 'rubber', 'k'); p.part(.1, level + 1.82, .026).ball(0, 0, 0, .11, 'rubber', 8, 1.2)

    # ------------------------------------------------------------ furniture
    def furnish(self):
        for f, kind, x, z, w, d, turn in THINGS_OF_PLAN:
            if f != self.f or kind == 'swing': continue          # the last locker is a door, scripts/craben/sealed_room.gd
            i = self.at(x, z)
            if i not in self.rooms: continue
            r, _, things, _ = self.rooms[i]; long, deep = max(w, d), min(w, d); side_on = w >= d
            if kind in ('bed', 'fine', 'gurney', 'bunk', 'cot', 'crib', 'exam', 'optable', 'mattress', 'horse'):
                yaw = {'N': 0, 'S': math.pi, 'W': math.pi / 2, 'E': -math.pi / 2}['NESW'[turn]] if kind in ('bed', 'fine') else 0 if d >= w else math.pi / 2; a, b = deep, long
            else:
                front = FRONT.get((f, kind, r.number)); options = {'S': r.z0 - (z - d / 2), 'N': (z + d / 2) - r.z1, 'E': r.x0 - (x - w / 2), 'W': (x + w / 2) - r.x1}
                if r.kind == 'way' and kind == 'bench': options = {'S': -10 if self.at(x, z - 1) != i else -99, 'N': -10 if self.at(x, z + 1) != i else -99}
                if not front:
                    fit = [k for k in options if (k in 'NS') == side_on or abs(w - d) < .12]; front = max(fit, key=lambda k: options[k])
                yaw = {'S': 0, 'N': math.pi, 'E': math.pi / 2, 'W': -math.pi / 2}[front]; a, b = (w, d) if front in 'NS' else (d, w)
                if r.number == '101' and kind == 'bench': yaw = math.pi if z < -2.5 else 0; a, b = w, d
                if kind == 'reception': yaw = 0 if r.number == '101' else math.pi if False else yaw
            if kind == 'boiler' and r.number == '217': kind = 'steamer'
            p = Piece(things, x, z, yaw); build = models.KIND[kind]
            if kind == 'shelf' and r.number == '001' and d > .55:
                models.files(p, a, b); letters = LETTERS[2 * [-7.6, -5.8, -4.0, -2.2].index(round(z, 1)) + (0 if x > 9 else 1)]; p.box(0, 2.0, 0, 1.0, .27, .03, 'wood_dark')
                for s in (1, -1): self.rooms[self.at(x, z)][3].on_wall('sign ' + letters, x, 2.135, z + s * .015, .94, (0, s))
                for s in (1, -1): self.rooms[self.at(x, z)][3].on_wall('sign ' + letters, x + s * (a / 2 + .006), 1.72, z, .5, (s, 0))
            elif kind == 'shelf': models.shelf(p, a, b, {'104': 'medicine', '108': 'files', '102': 'files', '118': 'medicine', '211': 'medicine', '217': 'medicine', '001': 'files', '002': 'medicine', '012': 'medicine', '306': 'files', '313': 'toys'}.get(r.number), both=r.number in ('104', '002'))
            elif kind == 'cold' and r.number == '114': models.vending(p, a, b); self.lamp(p.P((0, 1.5, b / 2 + .12)), None, (1.0, .55, .35), .8); self.rooms[i][3].on_wall('sign Hot coffee', *p.P((0, 1.56, b / 2 + .014)), a - .16, (p.turn @ np.array([0, 0, 1.0]))[[0, 2]], glow=.8)
            elif kind == 'cold' and r.number == '006':
                models.freezer(p, a, b); t, g = models.FREEZER_WALL, models.FREEZER_DOOR; self.lamp(p.P((-.4, 2.24, 0)), p.P((.4, 2.24, 0)), BLUE, 4.0); wall = (a - g) / 2
                for x0, z0, w0, d0 in ((-a / 2 + t / 2, 0, t, b), (a / 2 - t / 2, 0, t, b), (0, -b / 2 + t / 2, a, t), (-g / 2 - wall / 2, b / 2 - t / 2, wall, t), (g / 2 + wall / 2, b / 2 - t / 2, wall, t), (-a / 2 + .5, -b / 2 + .5, .6, .5), (a / 2 - .5, -b / 2 + .5, .6, .5)): c = p.P((x0, 0, z0)); self.block(c[0], c[2], w0, d0, 2.4)
                continue
            elif kind == 'counter' and r.number in ('102', '104', '114'): models.counter(p, a, b, 'wood_light')
            else: build(p, a, b)
            if kind == 'cold' and r.number != '114': self.lamp(p.P((0, 1.55, b / 2 + .15)), None, BLUE, .9)
            if kind == 'panel': self.lamp(p.P((0, 1.45, -b / 2 + .35)), None, GREEN, .5)
            if kind == 'monitor' and p.at[0] > 26: self.lamp(p.P((0, 1.05, .35)), None, GREEN, .4)
            if kind == 'slab': self.lamp(p.P((0, 2.18, 0)), None, (.9, 1.0, .95), 5.0 if x < 26 else 0, up=.02)
            if kind == 'optable': self.lamp(p.P((.42, 2.28, 0)), None, (1.0,  .97, .86), 9.0, up=.02)
            if kind == 'ritual':
                for q in range(5): self.lamp(p.P((1.75 * math.sin(q * 1.2566), .42, 1.75 * math.cos(q * 1.2566))), None, (.45, .72, 1.0), 1.7)
            if kind == 'nest': self.lamp(p.P((0, .9, 0)), None, (1.0, .52, .16), 6.0); self.lamp(p.P((-3, 1.4, 3)), None, (1.0, .52, .16), 2.5); self.lamp(p.P((2.4, 1.6, -3.4)), None, (1.0, .52, .16), 2.0)
            if kind == 'wc':
                for x1 in (-1, 1): c = p.P((x1 * (a / 2 + .02), 1.05, .14)); self.block(c[0], c[2], .06, b + .25, 2.0)
                c = p.P((0, 0, -.2)); self.block(c[0], c[2], .4, .7, .8)
            elif kind in SOLID: self.block(x, z, w, d, SOLID[kind])
        for kind, x, y, z, turn in SMALL[self.f]:
            i = self.at(x, z); models.SMALL[kind](Piece(self.things(i), x, z, math.radians(turn), y))
            if kind in ('wheelchair', 'wheelchair_over'): self.block(x, z, .6, .6, .7)
        for name, x, z, size, turn in FLOOR_MARKS[self.f]: self.rooms[self.at(x, z)][3].on_floor(name, x, z, size, turn, layers=1 if 'form' in name else 0)
        for name, along, line, m, y, w, side in WALL_MARKS[self.f]:
            if w <= 0: continue
            i = self.at(*((m, line + side * .5) if along == 'x' else (line + side * .5, m))); outer = self.at(*((m, line - side * .5) if along == 'x' else (line - side * .5, m))) == -1; t = .2 if outer else .1
            face = line + side * t; look = (0, side) if along == 'x' else (side, 0); flat = not name.split()[0] in ('poster', 'board', 'chart', 'clock')
            self.rooms[i][3].on_wall(name, *self.spot(along, m, face, side, 0 if flat else .014, y), w, look)
            if not flat and name != 'clock': h = w * SPOT['spots'][name][3] / SPOT['spots'][name][2]; Piece(self.things(i), *((m, face) if along == 'x' else (face, m)), {(0, 1): 0, (0, -1): math.pi, (1, 0): math.pi / 2, (-1, 0): -math.pi / 2}[look]).box(0, y - h / 2 - .015, .007, w + .03, h + .03, .014, 'wood_light', 'k')

    def block(self, x, z, w, d, h, y=0.0): self.solid.append((x, y + h / 2, z, w, h, d))

    # ------------------------------------------------------------ lamps
    def lamp(self, a, b, color, power, up=.35):
        b = a if b is None else b; self.lamps.append([*a, *b, *(c * power for c in color), up])

    def light(self):
        H = self.high; r = np.random.default_rng(4)
        for x, z, along, state in TUBES[self.f]:
            i = self.at(x, z); t = self.things(i); p = Piece(t, x, z, 0 if along == 'x' else math.pi / 2, H)
            color = COLD if ROOMS[i].number in ('111', '112', '104', '118', '011', '012', '211', '212', '213', '214', '215', '217') else WHITE; t.tint = color
            if state == 'fails': self.fails.append((x, z, along)); models.tube_lamp(p, 'off', t, H)
            else: models.tube_lamp(p, state, t, H)
            t.tint = None
            if state == 'on': self.lamp(p.P((-.55, -.13, 0)), p.P((.55, -.13, 0)), color, TUBE_POWER * r.uniform(.8, 1.1))
        for x, z, on in SHADES[self.f]:
            t = self.things(self.at(x, z)); t.tint = WARM; models.shade(Piece(t, x, z, 0, H), on, t); t.tint = None
            if on: self.lamp((x, H - .72, z), None, WARM, SHADE_POWER, .5)
        for x, z, across, one, two in HANGING[self.f]:
            i = self.at(x, z); p = Piece(self.things(i), x, z, 0 if across == 'x' else math.pi / 2); p.box(0, 2.62, 0, 1.3, .34, .05, 'rubber')
            for e in (-.5, .5): p.tube((e, 2.96, 0), (e, H, 0), .008, 'steel', 5, '')
            for k, t in ((1, one), (-1, two)): look = (0, k) if across == 'x' else (k, 0); self.rooms[i][3].on_wall('sign ' + t, x + look[0] * .026, 2.79, z + look[1] * .026, 1.22, look)

    # ------------------------------------------------------------ doors
    def hang_doors(self):
        for d in DOORS:
            if d.floor != self.f or d.kind in ('open', 'hatch', 'bricked'): continue
            line, m = (d.z, d.x) if d.along == 'x' else (d.x, d.z)
            sides = [self.at(*((m, line + s * .5) if d.along == 'x' else (line + s * .5, m))) for s in (1, -1)]; here = [i for i in sides if i in self.rooms]
            if not here: continue
            kinds = {ROOMS[i].kind for i in sides if i >= 0}; numbers = {ROOMS[i].number for i in sides if i >= 0}
            if d.kind == 'crawl': continue
            outer = -1 in sides; look = 'lift' if 'lift' in d.kind else 'wood' if 'private' in kinds or numbers & {'113', '108'} else 'plain' if d.kind == 'single' else 'steel' if 'service' in kinds or 'stairs' in kinds else 'cream'
            if self.f == 'B1' and look != 'lift': look = 'plain' if d.kind == 'single' else 'steel'
            if outer: look = 'out'
            shut = SHUT.get((self.f, d.along, d.x, d.z)); yaw = 0 if d.along == 'x' else -math.pi / 2; leaves = []
            for s in ((-1, 1) if d.kind != 'single' else (-1,)):
                w = 1.1 if d.kind == 'single' else d.width / 2 - .02; pivot = s * (.55 if d.kind == 'single' else d.width / 2); t = Things()
                p = Piece(t, d.x, d.z, yaw).part(pivot, .01, 0); leaf(p, -s, w, 2.17, look); leaves.append((s, pivot, t))
            self.doors.append(dict(name='%s %s' % (d.along, f'{d.x:g} {d.z:g}'), x=d.x, z=d.z, yaw=yaw, width=1.1 if d.kind == 'single' else d.width, single=d.kind == 'single', message=shut or '', shut=bool(shut), hair=HAIR.get((self.f, d.along, d.x, d.z), 0), leaves=leaves, lined=not outer))
            if d.note in ('front doors', 'fire exit', 'hearse ramp') and outer:
                s = 1 if sides[0] in self.rooms else -1; p = Piece(self.things(here[0]), d.x, d.z, yaw)
                for k in range(9): a = np.array([-.42 + k * .1, 1.08 - .10 * math.sin(k * math.pi / 9) + (.02 if k % 2 else -.02), s * .10]); p.tube(a, a + (.085, -.02, .012 if k % 2 else -.012), .014, 'steel', 5, '')

    # ------------------------------------------------------------ solid, and what cannot be seen through
    def walls_and_blocks(self):
        H = self.high
        for along, line, lo, hi, outer in self.without_broken(draw.walls(self.f, self.grid)):
            if hi - lo < .01: continue
            t = .4 if outer else .2; e0 = 0 if any(abs(lo - o[1]) < .01 for o in self.openings(along, line)) else t / 2; e1 = 0 if any(abs(hi - o[0]) < .01 for o in self.openings(along, line)) else t / 2; m, w = (lo - e0 + hi + e1) / 2, hi - lo + e0 + e1
            self.solid.append((m, H / 2, line, w, H, t) if along == 'x' else (line, H / 2, m, t, H, w))
            holes = [o for o in self.openings(along, line) if o[4] == 'window' and lo < (o[0] + o[1]) / 2 < hi and self.see_through(along, line, (o[0] + o[1]) / 2)]; at = lo
            for o in holes + [None]:
                e = o[0] if o else hi
                if e - at > .3: self.hide(along, line, at, e, 0, H)
                if o: self.hide(along, line, o[0], o[1], 0, o[2]); self.hide(along, line, o[0], o[1], o[3], H); at = o[1]
        seen = set()
        for d in DOORS:
            if d.floor != self.f or d.kind == 'crawl': continue
            line, m, g = (d.z, d.x, d.width / 2) if d.along == 'x' else (d.x, d.z, d.width / 2); top = {'hatch': 2.05, 'open': 2.75}.get(d.kind, DOOR); outer = -1 in (self.at(d.x, d.z - .5) if d.along == 'x' else self.at(d.x - .5, d.z), self.at(d.x, d.z + .5) if d.along == 'x' else self.at(d.x + .5, d.z)); t = .4 if outer else .2
            def wall(y0, y1): self.solid.append((m, (y0 + y1) / 2, line, 2 * g, y1 - y0, t) if d.along == 'x' else (line, (y0 + y1) / 2, m, t, y1 - y0, 2 * g))
            wall(top, H); self.hide(d.along, line, m - g, m + g, top, H)
            if d.kind == 'hatch': wall(0, 1.05); wall(1.05, 2.05); self.hide(d.along, line, m - g, m + g, 0, 1.05)
            if d.kind == 'single':
                for s in (-1, 1): c = m + s * (g - .025); self.solid.append((c, DOOR / 2, line, .05, DOOR, t) if d.along == 'x' else (line, DOOR / 2, c, t, DOOR, .05))

    def without_broken(self, walls):
        """The bricks of these doorways come out in the game, scripts/craben/bricks.gd."""
        for along, line, lo, hi, outer in walls:
            for d in DOORS:
                m = d.x if along == 'x' else d.z
                if d.floor == self.f and d.kind == 'bricked' and d.along == along and (d.z if along == 'x' else d.x) == line and lo < m < hi: yield along, line, lo, m - d.width / 2, outer; lo = m + d.width / 2
            yield along, line, lo, hi, outer

    def see_through(self, along, line, m): return -1 not in ((self.at(m, line - .5), self.at(m, line + .5)) if along == 'x' else (self.at(line - .5, m), self.at(line + .5, m)))

    def hide(self, along, line, lo, hi, y0, y1):
        for s in (-.07, .07): self.hides.append([(p, y, line + s) if along == 'x' else (line + s, y, p) for p, y in ((lo, y0), (hi, y0), (hi, y1), (lo, y1))])


def models_radiator(p, w):
    n = int((w - .2) / .09)
    for k in range(n): p.box(-w / 2 + .1 + (k + .5) * (w - .2) / n, .16, .10, (w - .2) / n - .02, .58, .11, 'cream', 'k')
    p.path([(w / 2 - .1, .22, .1), (w / 2 + .02, .22, .1), (w / 2 + .02, .0, .1)], .014, 'cream'); p.box(0, .74, .1, w - .2, .02, .12, 'cream')


def leaf(p, s, w, h, look):
    """A door leaf that starts at its hinge and goes w m to the side of s."""
    c = s * w / 2; d = .045; stuff = {'wood': 'wood_dark', 'plain': 'wood_light', 'steel': 'steel', 'cream': 'cream', 'lift': 'steel', 'out': 'green'}[look]
    if look == 'lift':
        p.box(c, 0, 0, w, h, d, stuff)
        for z in (-1, 1): p.box(c, .1, z * (d / 2 + .002), w - .2, h - .2, .004, 'chrome', 'f' if z < 0 else 'k')
        return
    # The hole for its window: from, to, bottom, top. Beside the handle.
    far = lambda q: s * (w - q); x0, x1, y0, y1 = {'wood': (.32, .78, 1.45, 1.95), 'plain': (.36, .74, 1.42, 1.86), 'steel': (.16, .40, 1.1, 1.85), 'cream': (.16, .40, 1.0, 1.85), 'out': (.16, w - .16, .95, 2.0)}[look]
    a, b = sorted((far(x0), far(x1))); lo, hi = sorted((0, s * w)); p.box(c, 0, 0, w, y0, d, stuff); p.box(c, y1, 0, w, h - y1, d, stuff); p.box((lo + a) / 2, y0, 0, a - lo, y1 - y0, d, stuff, 'tb'); p.box((b + hi) / 2, y0, 0, hi - b, y1 - y0, d, stuff, 'tb')
    glass = 'night' if look == 'out' else 'frosted'; m = (a + b) / 2
    p.box(m, y0, 0, b - a, y1 - y0, .012, glass, 'lrtb')
    for z in (-1, 1):
        f = 'f' if z < 0 else 'k'; e = z * (d / 2 + .006)
        for q in (a, b): p.box(q, y0 - .02, e, .03, y1 - y0 + .04, .012, 'rubber' if look != 'wood' else 'brass', f)
        for q in (y0, y1): p.box(m, q - .015, e, b - a, .03, .012, 'rubber' if look != 'wood' else 'brass', f)
        if look in ('steel', 'cream', 'out'): p.box(c, .04, e, w - .06, .34, .008, 'chrome', f); p.box(far(.09), .98, e, .09, .34, .008, 'chrome', f)
        if look in ('wood', 'plain'):
            p.box(far(.07), .92, e, .05, .2, .01, 'brass', f); p.tube((far(.07), 1.04, z * d / 2), (far(.07), 1.04, z * (d / 2 + .05)), .011, 'brass', 6, ''); p.tube((far(.07), 1.04, z * (d / 2 + .05)), (far(.2), 1.04, z * (d / 2 + .05)), .011, 'brass', 6)
            if look == 'wood':
                for y in ((.18, .8),): p.box(c, y[0], z * (d / 2 + .004), w - .3, y[1] - y[0], .008, 'wood_light' if False else 'wood_dark', f)
        elif look != 'cream': p.path([(far(.09), .95, z * d / 2), (far(.09), .95, z * (d / 2 + .05)), (far(.09), 1.35, z * (d / 2 + .05)), (far(.09), 1.35, z * d / 2)], .012, 'chrome')


# ---------------------------------------------------------------- the light
def average_colors():
    s = Image.open(os.path.join(OUT, 'surfaces.png')).convert('RGB').resize((16, 16), Image.BOX); t = Image.open(os.path.join(OUT, 'things.png')).convert('RGB'); t = t.resize((8, t.height // 256), Image.BOX)
    lin = lambda im: (np.asarray(im, float) / 255) ** 2.2
    a = lin(s).reshape(4, 4, 4, 4, 3).mean((1, 3)).reshape(-1, 3); return a, lin(t).reshape(-1, 3)


def reckon(tris, albedo, lamps, points, normals, rays, bounces=3):
    lib = os.path.join(tempfile.gettempdir(), 'craben_light_%d.so' % os.getpid())
    subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-fopenmp', '-shared', '-fPIC', os.path.join(HERE, 'light.c'), '-o', lib, '-lm'], check=True); f = ctypes.CDLL(lib); os.remove(lib)
    c = lambda a: np.ascontiguousarray(a, np.float32); tris, albedo, lamps, night, points, normals = map(c, (tris, albedo, lamps, MOON, points, normals)); out = np.zeros((len(points), 3), np.float32); ptr = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
    f.light_up(ptr(tris), ptr(albedo), len(tris), ptr(lamps), len(lamps), ptr(night), ptr(points), ptr(normals), len(points), rays, bounces, ptr(out)); return out


def main():
    f = sys.argv[1]; rays = int(sys.argv[2]) if len(sys.argv) > 2 else 48; begun = time.time()
    b = Floor(f); b.shell(); b.furnish(); b.light(); b.hang_doors(); b.walls_and_blocks()
    size = b.atlas.pack(LIGHT_WIDTH); surfaces, stuffs = average_colors()
    meshes = []          # name, kind, arrays
    for i, (r, shell, things, marks) in b.rooms.items():
        for kind, q in (('shell', shell), ('things', things), ('marks', marks)):
            if len(q): meshes.append([r.number, kind, q, None])
    for k, d in enumerate(b.doors):
        for s, pivot, t in d['leaves']: meshes.append(['door %d %d' % (k, s), 'leaf', t, None])
    # Everything light meets: glass lets it through.
    pass_through = {STUFF['frosted'], STUFF['night'], STUFF['lamp'], STUFF['lamp_off']}; tri, col, where = [], [], []
    for m in meshes:
        pos, nor, uv, uv2, extra = m[2].arrays(); m[3] = [pos, nor, uv, uv2, extra]
        if m[1] == 'marks': continue
        q = pos.reshape(-1, 4, 3); layer = extra[::4, 0 if m[1] == 'shell' else 2].astype(int); keep = np.ones(len(q), bool) if m[1] == 'shell' else ~np.isin(layer, list(pass_through)); q, layer = q[keep], layer[keep]
        tri.append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]).reshape(-1, 9)); c = (surfaces if m[1] == 'shell' else stuffs)[layer]; col.append(np.concatenate([c, c]))
    tri, col = np.concatenate(tri), np.concatenate(col)
    # Where it is measured: each texel of the light picture, and each corner of the things.
    points, normals, pieces = [], [], []
    for c in b.atlas.charts:
        a, h = np.meshgrid(np.clip(np.arange(c['tw']) / (c['tw'] - 1), .004, .996) * c['w'], np.clip(np.arange(c['th']) / (c['th'] - 1), .004, .996) * c['h']); q = c['o'] + a[..., None] * c['u'] + h[..., None] * c['v'] + c['n'] * .006
        points.append(q.reshape(-1, 3)); normals.append(np.broadcast_to(c['n'], q.shape).reshape(-1, 3))
    texels = sum(map(len, points))
    for m in meshes:
        if m[1] == 'shell': continue
        pos, nor, *_ = m[3]; mid = np.repeat(pos.reshape(-1, 4, 3).mean(1), 4, 0); q = pos + (mid - pos) * .14 + nor * .012; pieces.append((m, len(q))); points.append(q); normals.append(nor)
    # Light that comes through frosted glass from behind.
    glass = [(m, np.where(m[3][4][:, 2] == STUFF['frosted'])[0]) for m in meshes if m[1] == 'leaf']
    for m, at in glass: points.append(m[3][0][at] - m[3][1][at] * .03); normals.append(-m[3][1][at])
    points, normals = np.concatenate(points), np.concatenate(normals)
    print(f'{len(tri)} triangles, {len(b.lamps)} lamps, light picture {size[0]} x {size[1]}, {len(points)} points', flush=True)
    lit = reckon(tri, col, b.lamps, points, normals, rays)
    # The picture. Texels between the pieces take over the nearest light.
    im = np.zeros((size[1], size[0], 3), np.float32); have = np.zeros(size[::-1], bool); at = 0
    for c in b.atlas.charts:
        n = c['tw'] * c['th']; q = lit[at:at + n].reshape(c['th'], c['tw'], 3); at += n; pad = np.pad(q, ((1, 1), (1, 1), (0, 0)), 'edge'); k = np.array([.25, .5, .25])
        q = sum(k[y] * k[x] * pad[y:y + c['th'], x:x + c['tw']] for y in range(3) for x in range(3)); g = b.atlas.GAP; y, x = c['y'] - g, c['x'] - g; im[y:y + c['th'] + 2 * g, x:x + c['tw'] + 2 * g] = np.pad(q, ((g, g), (g, g), (0, 0)), 'edge')
    enc = lambda a: np.clip(np.sqrt(np.clip(a, 0, None) / BRIGHTEST), 0, 1); noise = np.random.default_rng(1).random(im.shape) - .5
    Image.fromarray(np.clip(enc(im) * 255 + .5 + noise * .9, 0, 255).astype(np.uint8)).save(os.path.join(OUT, f.lower() + '_light.png'))
    back = at + sum(n for _, n in pieces)
    for m, n in pieces: m.append(lit[at:at + n]); at += n
    for m, w in glass: m[4][w] = np.maximum(m[4][w], lit[back:back + len(w)] * .8); back += len(w)
    write(b, meshes, size)
    print(f'{f} built in {time.time() - begun:.0f} s: {sum(len(m[3][0]) for m in meshes) // 2} triangles, brightest {lit.max():.1f}, middle {np.median(lit[:texels]):.3f}')


def write(b, meshes, size):
    """A line of JSON that says what comes, then the numbers."""
    head = dict(meshes=[], doors=[], solid=[], hides=0, fails=b.fails, high=b.high, rooms=[dict(number=r.number, name=r.name, kind=r.kind, label=SHORT.get(r.name, r.name).upper(), box=(r.x0, r.z0, r.x1, r.z1)) for r, *_ in b.rooms.values()], brightest=BRIGHTEST); blob = bytearray()
    def put(a, t=np.float32): at = len(blob); blob.extend(np.ascontiguousarray(a, t).tobytes()); return [at, len(blob) - at]
    for m in meshes:
        name, kind, q, (pos, nor, uv, uv2, extra) = m[:4]; n = len(pos); base = np.arange(0, n, 4)[:, None]; index = (base + np.array([0, 2, 1, 0, 3, 2])).reshape(-1)
        if kind == 'shell':
            w = [b.atlas.charts[int(c)] for c in uv2[:, 0]]; uv2 = np.array([b.atlas.uv(int(c), s, y) for c, s, y, _ in uv2]); color = np.ones((n, 4))
        else:
            color = np.ones((n, 4)); color[:, :3] = np.clip(np.sqrt(np.clip(m[4], 0, None) / BRIGHTEST), 0, 1)
            if kind != 'marks': tint = np.repeat(np.array([t or (1, 1, 1) for t in q.tints]), 4, 0); glows = extra[:, 3] > 0; color[glows, :3] = tint[glows]
        if kind == 'leaf':
            k, s = map(int, name.split()[1:]); d = b.doors[k]; pivot = next(p for side, p, _ in d['leaves'] if side == s); t = turned(d['yaw']); o = np.array([d['x'], .01, d['z']]) + t @ np.array([pivot, 0, 0]); pos, nor = (pos - o) @ t, nor @ t
        head['meshes'].append(dict(name=name, kind=kind, count=n, pos=put(pos), nor=put(nor), uv=put(uv), uv2=put(uv2), color=put(np.round(color * 255), np.uint8), extra=put(extra, np.float16), index=put(index, np.int32)))
    head['doors'] = [{k: v for k, v in d.items() if k != 'leaves'} | dict(leaves=[(s, p) for s, p, _ in d['leaves']]) for d in b.doors]
    head['solid'] = put(np.array(b.solid)); head['hides'] = put(np.array(b.hides)); os.makedirs(os.path.join(HERE, 'build'), exist_ok=True)
    line = json.dumps(head).encode()
    with open(os.path.join(HERE, 'build', b.f + '.bin'), 'wb') as out: out.write(len(line).to_bytes(4, 'little') + line + blob)


if __name__ == '__main__':
    main()
