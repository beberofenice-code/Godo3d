#!/usr/bin/env python3
"""Draws the sheets of Craben Hospital from plan.py into docs/sketches/craben. Run check.py first."""
import math, os, sys
from html import escape
from plan import *
import check

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../docs/sketches/craben')
FILL = {'way': '#2b3235', 'stairs': '#454d55', 'public': '#2b4458', 'emergency': '#5a2a2a', 'private': '#5b4a1e', 'mother': '#563452', 'surgery': '#1f5250',
        'free': '#44532a', 'staff': '#363d5e', 'service': '#4a3b2c', 'dead': '#27405f', 'hidden': '#3d1236', 'yard': '#1b3a26'}
MEANS = {'way': 'Corridors, 4 m', 'stairs': 'Stairs + lifts', 'public': 'For everybody', 'emergency': 'Emergency', 'private': 'Private, the rich', 'mother': 'Mothers + babies',
         'surgery': 'Surgery', 'free': 'Free wards, the poor', 'staff': 'Staff', 'service': 'Service', 'dead': 'The dead', 'hidden': 'Hidden', 'yard': 'Courtyard'}
INK, SOFTINK, WALL, OUTWALL = '#e4ecf3', '#8fb2d1', '#a9b6c0', '#d3dde5'
WIDE, NARROW, WEAKC, HIDEC, PIN = '#ffc46b', '#7fd4ff', '#ff4a3d', '#62e0a0', '#ffe14d'
FONT = "'DejaVu Sans Mono',Menlo,Consolas,monospace"
TITLE = {'B1': 'BASEMENT', '1F': 'FIRST FLOOR', '2F': 'SECOND FLOOR', '3F': 'THIRD FLOOR'}
FILE = {'B1': '01_basement', '1F': '02_first_floor', '2F': '03_second_floor', '3F': '04_third_floor'}


PEOPLE = [('Fiona', 'Aliebel\'s mother. Poor and alone,', 'so nobody helped her in time.'), ('Aliebel', 'Her son. He nearly drowned, and', 'died waiting in this hospital.'),
          ('Harry', 'Pulled him out of the water.'), ('"Dr. Clara"', 'Fiona with a new face. She comes', 'back as a doctor, for revenge.'), ('Doc, Brian, Doctor Bella', 'The doctors and staff who ignored', 'Fiona when her son was dying.'),
          ('The infected', 'Whoever drank the coffee. They turn', 'into different monsters.')]


class Sheet:
    def __init__(self, w, h, title, sub, about):
        self.w, self.h, self.o = w, h, []
        self.o.append(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" font-family="{FONT}" role="img" aria-labelledby="t d">\n<title id="t">{escape(title)}</title>\n<desc id="d">{escape(about)}</desc>')
        self.rect(0, 0, w, h, '#0d1114')
        self.text(20, 32, title, 21, INK, bold=True)
        self.text(20 + len(title) * 12.7 + 24, 32, sub, 13, SOFTINK)
        self.text(w - 20, 32, 'GODOT 4.8 / 1 UNIT = 1 m / NORTH UP', 13, SOFTINK, 'end')

    def rect(self, x, y, w, h, fill='none', stroke='none', sw=1, extra=''): self.o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" {extra}/>')
    def line(self, x0, y0, x1, y1, c, sw=1, extra=''): self.o.append(f'<path d="M{x0:.1f} {y0:.1f}L{x1:.1f} {y1:.1f}" stroke="{c}" stroke-width="{sw}" fill="none" {extra}/>')
    def path(self, d, fill='none', stroke='none', sw=1, extra=''): self.o.append(f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" {extra}/>')
    def circle(self, x, y, r, fill='none', stroke='none', sw=1, extra=''): self.o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" {extra}/>')
    def text(self, x, y, s, size=12, fill=INK, anchor='start', bold=False, halo=None):
        h = f' stroke="{halo}" stroke-width="{size * .3:.1f}" stroke-linejoin="round" paint-order="stroke"' if halo else ''
        self.o.append(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" fill="{fill}" text-anchor="{anchor}"{" font-weight=" + chr(34) + "bold" + chr(34) if bold else ""}{h}>{escape(str(s))}</text>')
    def panel(self, x, y, w, h, head='', sub=''):
        self.rect(x, y, w, h, '#161b20', '#59646d')
        if head: self.text(x + 12, y + 21, head, 14.5, INK, bold=True)
        if sub: self.text(x + 12 + len(head) * 8.8 + 14, y + 21, sub, 12, SOFTINK)
    def pin(self, x, y, n, sure=True, r=11):
        self.circle(x, y, r, '#11151a', '#11151a', 4)
        self.circle(x, y, r, PIN if sure else '#11151a', PIN, 2, '' if sure else 'stroke-dasharray="4 2.4"')
        self.text(x, y + r * .4, n, r * 1.2, '#11151a' if sure else PIN, 'middle', True)
    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, name + '.svg'), 'w') as out: out.write('\n'.join(self.o) + '\n</svg>\n')


def walls(f, grid):
    """Pieces of wall between the doors: along, line, from, to, outer."""
    cells = {}
    for iz in range(grid.shape[0] + 1):
        for ix in range(grid.shape[1] + 1):
            x, z = ix + WEST, iz + NORTH
            for along, a, b in (('x', check.at(grid, x + .5, z - .5), check.at(grid, x + .5, z + .5)), ('z', check.at(grid, x - .5, z + .5), check.at(grid, x + .5, z + .5))):
                if a == b or check.is_way(a) and check.is_way(b): continue
                key = (along, z if along == 'x' else x, -1 in (a, b))
                cells.setdefault(key, []).append(x if along == 'x' else z)
    out = []
    for (along, line, outer), at in cells.items():
        at.sort(); start = last = at[0]
        for p in at[1:] + [None]:
            if p is not None and p == last + 1: last = p; continue
            lo, hi = start, last + 1
            for d in sorted((d for d in DOORS if d.floor == f and d.along == along and (d.z if along == 'x' else d.x) == line and d.kind not in ('bricked', 'crawl')), key=lambda d: d.x if along == 'x' else d.z):
                m = d.x if along == 'x' else d.z
                if lo < m < hi:
                    out.append((along, line, lo, m - d.width / 2, outer)); lo = m + d.width / 2
            out.append((along, line, lo, hi, outer))
            start = last = p
    return out


def item(s, X, Z, k, t):
    """One thing, as seen from above."""
    _, kind, x, z, w, d, turn = t
    px, py, pw, ph = X(x - w / 2), Z(z - d / 2), w * k, d * k
    cx, cy = X(x), Z(z)
    line, body = '#c6d2da', '#0d1114'
    op = 'fill-opacity=".55"'
    def box(fill=body, stroke=line, extra=op, r=1.5): s.rect(px, py, pw, ph, fill, stroke, .9, extra + f' rx="{r}"')
    if kind in ('bed', 'fine', 'crib', 'cot', 'bunk', 'gurney'):
        cloth = {'fine': '#d8bf7a', 'cot': '#f0c9e4', 'crib': '#cfe0a0', 'gurney': '#9fb3bd', 'bunk': '#aab3da'}.get(kind, '#cfd9d6')
        s.rect(px, py, pw, ph, cloth, '#eef4f7', .8, 'fill-opacity=".62" rx="2"')
        a, b = min(.38 * k, ph * .3), min(.38 * k, pw * .3)
        q = {0: (px + 1.5, py + 1.5, pw - 3, a), 2: (px + 1.5, py + ph - a - 1.5, pw - 3, a), 3: (px + 1.5, py + 1.5, b, ph - 3), 1: (px + pw - b - 1.5, py + 1.5, b, ph - 3)}[turn]
        s.rect(*q, '#ffffff', 'none', 0, 'fill-opacity=".85" rx="2"')
    elif kind in ('round', 'plant', 'tank', 'boiler', 'lamp', 'tree', 'nest', 'ritual', 'grate', 'scale'):
        r = pw / 2
        if kind == 'tree':
            for i in range(9):
                a = i * 2.4; s.line(cx, cy, cx + math.cos(a) * r * 1.5, cy + math.sin(a) * r * 1.5, '#8d9a7c', 1.6)
            s.circle(cx, cy, r * .3, '#5a4a35', '#8d9a7c')
        elif kind == 'nest':
            for i in range(5): s.circle(cx + math.cos(i * 2.2) * r * .16, cy + math.sin(i * 2.2) * r * .16, r * (1 - i * .18), '#16070f', '#b0324d', 1.3, 'fill-opacity=".45" stroke-dasharray="7 4"')
        elif kind == 'ritual':
            s.circle(cx, cy, r, 'none', '#ff5a7a', 1.4); s.circle(cx, cy, r * .72, 'none', '#ff5a7a', 1)
            s.path('M' + 'L'.join(f'{cx + math.sin(i * math.tau * 3 / 7) * r * .72:.1f} {cy - math.cos(i * math.tau * 3 / 7) * r * .72:.1f}' for i in range(7)) + 'Z', 'none', '#ff5a7a', .9)
        elif kind == 'lamp': s.circle(cx, cy, r, 'none', '#d9f4ff', .9, 'stroke-dasharray="2 2"')
        elif kind == 'grate':
            box()
            for i in range(1, 5): s.line(px + pw * i / 5, py, px + pw * i / 5, py + ph, WEAKC, 1)
        else:
            s.circle(cx, cy, r, {'plant': '#2f5a34', 'boiler': '#5a2b1c'}.get(kind, body), line, 1, op)
            if kind in ('tank', 'boiler'): s.circle(cx, cy, r * .55, 'none', line, .8)
            if kind == 'round':
                for i in range(4): s.circle(cx + math.cos(i * math.pi / 2 + .8) * r * 1.35, cy + math.sin(i * math.pi / 2 + .8) * r * 1.35, .2 * k, body, line, .7)
    elif kind == 'curtain': s.line(*((px, cy, px + pw, cy) if pw > ph else (cx, py, cx, py + ph)), '#8fc7b0', 2, 'stroke-dasharray="3 1.6"')
    elif kind in ('shelf', 'cabinet', 'locker', 'drawer', 'pipe', 'swing'):
        box('#59646d' if kind != 'drawer' else '#7fa6cc')
        n = max(1, round(max(w, d) / .9))
        for i in range(1, n): s.line(*((px + pw * i / n, py, px + pw * i / n, py + ph) if w > d else (px, py + ph * i / n, px + pw, py + ph * i / n)), line, .6)
    elif kind in ('sofa', 'bench', 'pew'):
        box('#7a4b3a' if kind == 'sofa' else '#6b5a3a', r=3)
    elif kind in ('optable', 'slab', 'exam', 'bier', 'xray', 'stand'):
        box('#6fc3bd' if kind in ('optable', 'xray', 'stand') else '#9ab2c4', r=4); s.line(cx, py + 3, cx, py + ph - 3, line, .7)
    elif kind == 'hearse': box('#0b0d10', '#dbe4ea', '', 7); s.rect(px + 5, py + ph * .2, pw - 10, ph * .16, '#6f93ad'); s.rect(px + 5, py + ph * .5, pw - 10, ph * .4, '#2a3138', '#8796a1')
    elif kind == 'coffin': box('#5b3a22', '#c49a6c', '', 4)
    elif kind == 'altar': box('#6a1f3f' if x < -20 and z > -20 else '#6b5a3a')
    elif kind == 'piano': box('#15181c', line, '', 9); s.rect(px + 2, py + ph - 6, pw - 4, 4, '#ffffff')
    elif kind == 'wc': box(); s.circle(cx, cy, .22 * k, '#dfe8ec')
    elif kind in ('basin', 'bathtub'): box('#dfe8ec', line, 'fill-opacity=".45"', 4)
    elif kind == 'table':
        box('#6b5a3a')
        for i in range(5): s.circle(px - 5, py + ph * (i + .5) / 5, 3.4, body, line, .7); s.circle(px + pw + 5, py + ph * (i + .5) / 5, 3.4, body, line, .7)
    elif kind == 'coffee': box('#7a5230', '#ffd9a0', ''); s.circle(cx - 14, cy, 3.4, '#2a1608', '#ffd9a0'); s.circle(cx, cy, 3.4, '#2a1608', '#ffd9a0'); s.circle(cx + 14, cy, 3.4, '#2a1608', '#ffd9a0')
    elif kind in ('desk', 'counter', 'reception'): box('#6b5a3a')
    elif kind == 'chute': box('#d9b23a', line, ''); s.line(px, py, px + pw, py + ph, body, 1.4); s.line(px + pw, py, px, py + ph, body, 1.4)
    elif kind == 'glass': s.rect(px, py, max(pw, 2), ph, '#a9dbe8')
    elif kind == 'cross': s.line(cx, cy - 6, cx, cy + 5, line, 2); s.line(cx - 4, cy - 2, cx + 4, cy - 2, line, 2)
    elif kind in ('linen', 'toys', 'mattress'): box({'linen': '#d8d2bd', 'toys': '#d98a5a', 'mattress': '#8b8a6b'}[kind], line, 'fill-opacity=".6"', 5)
    else:
        box({'stove': '#7a3a2a', 'engine': '#7a6a2a', 'panel': '#2f6a55', 'washer': '#7f97a5', 'cold': '#5f8fb5', 'gas': '#4b7f63', 'monitor': '#2f8a5a', 'cart': '#a03b3b', 'house': '#b9703f'}.get(kind, '#59646d'))
        if kind == 'washer': s.circle(cx, cy, min(pw, ph) * .3, 'none', line)


def swing(s, X, Z, k, grid, d):
    """A door: gap, leaves, and the way they open."""
    a, b = check.sides(grid, d)
    c = WIDE if d.width >= 2 else NARROW
    g = d.width / 2
    def P(u, v): return (X(d.x + u), Z(d.z + v)) if d.along == 'x' else (X(d.x + v), Z(d.z + u))
    if d.kind == 'hatch':
        s.line(*P(-g, 0), *P(g, 0), '#a9dbe8', 3); return
    if d.kind == 'crawl':
        s.line(*P(-g, 0), *P(g, 0), WEAKC, 5); s.line(*P(-g, 0), *P(g, 0), '#11151a', 3, 'stroke-dasharray="2 2"'); return
    if d.kind == 'bricked':
        s.line(*P(-g, 0), *P(g, 0), '#a0553f', 6, 'stroke-dasharray="7 1.6"'); return
    if d.kind == 'open':
        s.line(*P(-g, 0), *P(g, 0), WIDE, 1.2, 'stroke-dasharray="4 4"'); return
    if d.kind in ('lift', 'bedlift'):
        s.line(*P(-g, 0), *P(g, 0), c, 3.4); s.line(*P(0, -.2), *P(0, .2), '#11151a', 1.6); return
    # Into the room, and out of the house.
    into = 1 if a >= 0 and (ROOMS[a].kind == 'way' or b == -1) else -1
    if a == -1: into = -1
    two = d.width >= 2
    leaf = g if two else d.width
    for side in ((-1, 1) if two else (-1,)):
        h, e, m = P(side * g, 0), P(side * g, into * leaf), P(side * g - side * leaf, 0)
        s.line(*h, *e, c, 2.2 if d.kind != 'hidden' else 1.6)
        turn = (e[0] - h[0]) * (m[1] - h[1]) - (e[1] - h[1]) * (m[0] - h[0]) > 0
        s.path(f'M{e[0]:.1f} {e[1]:.1f}A{leaf * k:.1f} {leaf * k:.1f} 0 0 {int(turn)} {m[0]:.1f} {m[1]:.1f}', 'none', c, .8, 'stroke-opacity=".75"')


def wrap(name, width):
    lines = ['']
    for word in name.split():
        if lines[-1] and len(lines[-1]) + 1 + len(word) > width: lines.append('')
        lines[-1] = (lines[-1] + ' ' + word).strip()
    return lines


def label(s, X, Z, k, f, grid, i, taken):
    """The number and the name, where they hide the least."""
    r = ROOMS[i]
    if r.kind == 'way' or r.number in ('L1', 'L2', 'L3', 'D', 'A', 'B', 'C') or r.name == 'Bath': return
    size = 11.5
    lines = wrap(r.name.upper(), max(9, int((r.x1 - r.x0) * k / (size * .62)) - 1))
    w, h = max(len(l) for l in lines) * size * .62 + 6, (len(lines) + 1) * 12.6 + 2
    best = None
    x = r.x0 + w / 2 / k + .15
    while x <= r.x1 - w / 2 / k - .1:
        z = r.z0 + h / 2 / k + .15
        while z <= r.z1 - h / 2 / k - .1:
            box = (x - w / 2 / k, z - h / 2 / k, x + w / 2 / k, z + h / 2 / k)
            cost = math.hypot(x - (r.x0 + r.x1) / 2, z - (r.z0 + r.z1) / 2) * .05
            for b, weight in taken:
                cost += weight * max(0, min(box[2], b[2]) - max(box[0], b[0])) * max(0, min(box[3], b[3]) - max(box[1], b[1]))
            if any(check.at(grid, *p) != i for p in ((box[0], box[1]), (box[2], box[1]), (box[0], box[3]), (box[2], box[3]))): cost += 50
            if best is None or cost < best[0]: best = (cost, x, z)
            z += .25
        x += .25
    if best is None: best = (0, (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2)
    _, x, z = best
    y = Z(z) - h / 2 + 10.5
    s.text(X(x), y, r.number if r.number != 'Y' else '', 11, PIN if r.kind == 'hidden' else SOFTINK, 'middle', True, FILL[r.kind])
    for l in lines:
        y += 12.6; s.text(X(x), y, l, size, INK, 'middle', True, FILL[r.kind])


def stairs(s, X, Z, r):
    x0, y0, x1, y1 = X(r.x0) + 4, Z(r.z0) + 4, X(r.x1) - 4, Z(r.z1) - 4
    up = r.number != 'B'
    n = 12
    for i in range(n):
        y = y0 + (y1 - y0) * (.22 + .56 * i / (n - 1)); s.line(x0, y, x1, y, '#aeb9c2', .9)
    s.line((x0 + x1) / 2, y0 + (y1 - y0) * .22, (x0 + x1) / 2, y0 + (y1 - y0) * .78, '#e8eef2', 2.6)


def floor_sheet(f, facts):
    W, H = 1860, 1180
    grid = check.owners(f)
    s = Sheet(W, H, f'CRABEN HOSPITAL / {TITLE[f]}', f'{f} / 60 x 40 m / FLOOR AT {LEVEL[f]:+.1f} m / {CLEAR[f]} m CLEAR', f'Floor plan of the {TITLE[f].lower()} of Craben Hospital with rooms, doors, furniture, hiding places and the way of the monster.')
    px, py, pw, ph = 14, 46, 1300, 956
    s.panel(px, py, pw, ph, 'A FLOOR PLAN', '20 px = 1 m / numbers at the edge are X and Z in Godot / the front doors are at (0, 0)')
    k = 20
    ox, oz = px + 48 + 30 * k, py + 92 + 40 * k
    X, Z = (lambda x: ox + x * k), (lambda z: oz + z * k)
    # Around the house.
    if f == '1F':
        s.rect(X(-4), Z(0), 8 * k, 44, '#1c2428', '#59646d', 1, 'stroke-dasharray="5 4"'); s.text(X(0), Z(0) + 39, 'FRONT DOORS', 11, WIDE, 'middle', True)
        s.rect(X(-20.5), Z(0), 5 * k, 44, '#3a3013', '#d9b23a', 1, 'stroke-dasharray="5 4"'); s.text(X(-18), Z(0) + 39, 'PRIVATE DOOR', 11, WIDE, 'middle', True)
        s.rect(X(30), Z(-19), 46, 8 * k, '#3a1a1a', WEAKC, 1, 'stroke-dasharray="5 4"')
        s.o.append(f'<text transform="translate({X(30) + 32:.0f} {Z(-15):.0f}) rotate(90)" font-size="11" fill="{WIDE}" text-anchor="middle" font-weight="bold">AMBULANCE</text>')
        s.o.append(f'<text transform="translate({X(30) + 32:.0f} {Z(-4):.0f}) rotate(90)" font-size="11" fill="{WIDE}" text-anchor="middle" font-weight="bold">WALK-IN</text>')
        s.rect(X(-10), Z(-40) - 34, 30 * k, 32, '#191f22', '#59646d', 1, 'stroke-dasharray="5 4"'); s.text(X(5), Z(-40) - 14, 'RAMP DOWN TO THE BASEMENT, 1 : 6', 11, SOFTINK, 'middle')
        s.text(X(-18), Z(-40) - 28, 'FIRE EXIT', 11, WIDE, 'middle', True); s.text(X(18), Z(0) + 39, 'FIRE EXIT', 11, WIDE, 'middle', True)
    if f == 'B1':
        s.rect(X(-10), Z(-40) - 34, 30 * k, 32, '#191f22', '#59646d', 1); s.text(X(3), Z(-40) - 14, 'RAMP UP TO THE NORTH GATE, 1 : 6  <----', 11, WIDE, 'middle', True)
    for i, r in enumerate(ROOMS):
        if r.floor != f: continue
        s.rect(X(r.x0), Z(r.z0), (r.x1 - r.x0) * k, (r.z1 - r.z0) * k, FILL[r.kind] if not (r.kind == 'yard' and f != '1F') else '#0a0d0f')
        if r.kind == 'yard' and f != '1F': s.line(X(r.x0), Z(r.z0), X(r.x1), Z(r.z1), '#2c363c'); s.line(X(r.x1), Z(r.z0), X(r.x0), Z(r.z1), '#2c363c')
    for x in range(-30, 31, 2):
        s.line(X(x), Z(-40), X(x), Z(0), '#ffffff', .5, 'stroke-opacity=".07"')
        if x % 10 == 0: s.text(X(x), Z(-40) - 42, x, 12, SOFTINK, 'middle')
    for z in range(-40, 1, 2):
        s.line(X(-30), Z(z), X(30), Z(z), '#ffffff', .5, 'stroke-opacity=".07"')
        if z % 10 == 0: s.text(X(-30) - 11, Z(z) + 4, z, 12, SOFTINK, 'end')
    taken = []
    for r in ROOMS:
        if r.floor == f and r.kind == 'stairs':
            if r.number[0] == 'L':
                s.line(X(r.x0), Z(r.z0), X(r.x1), Z(r.z1), '#8796a1'); s.line(X(r.x1), Z(r.z0), X(r.x0), Z(r.z1), '#8796a1')
            else: stairs(s, X, Z, r)
        if r.floor == f and r.carved: taken.append(((r.x0, r.z0, r.x1, r.z1), 20))
    for t in THINGS:
        if t[0] != f: continue
        item(s, X, Z, k, t); taken.append(((t[2] - t[4] / 2, t[3] - t[5] / 2, t[2] + t[4] / 2, t[3] + t[5] / 2), .4 if t[1] in ('ritual', 'nest', 'curtain', 'tree') else 1))
    for along, line, lo, hi, outer in walls(f, grid):
        if hi - lo < .01: continue
        t = (.4 if outer else .2) * k
        s.rect(*((X(lo), Z(line) - t / 2, (hi - lo) * k, t) if along == 'x' else (X(line) - t / 2, Z(lo), t, (hi - lo) * k)), OUTWALL if outer else WALL)
    for sx in (-30, 30):
        for sz in (-40, 0): s.rect(X(sx) - 4, Z(sz) - 4, 8, 8, OUTWALL)
    for along, x, z in windows(f):
        a, b = (X(x) - .7 * k, Z(z)), (X(x) + .7 * k, Z(z))
        if along == 'z': a, b = (X(x), Z(z) - .7 * k), (X(x), Z(z) + .7 * k)
        s.line(*a, *b, '#0d1114', 5); s.line(*a, *b, '#8fd0ea', 3)
    # The monster's round.
    s.path(f'M{X(-18)} {Z(-12)}H{X(18)}V{Z(-28)}H{X(-18)}Z', 'none', WEAKC, 2, 'stroke-dasharray="2 9" stroke-linecap="round" stroke-opacity=".9"')
    s.path(f'M{X(9)} {Z(-12)}V{Z(-28)}', 'none', WEAKC, 2, 'stroke-dasharray="2 9" stroke-linecap="round" stroke-opacity=".9"')
    for along, x, z in (w[1:] for w in WEAK if w[0] == f):
        q = [(-1 + i * .25, .2 * (-1) ** i) for i in range(9)]
        s.path('M' + 'L'.join(f'{X(x + u):.1f} {Z(z + v):.1f}' if along == 'x' else f'{X(x + v):.1f} {Z(z + u):.1f}' for u, v in q), 'none', '#11151a', 6)
        s.path('M' + 'L'.join(f'{X(x + u):.1f} {Z(z + v):.1f}' if along == 'x' else f'{X(x + v):.1f} {Z(z + u):.1f}' for u, v in q), 'none', WEAKC, 2.6)
    for d in DOORS:
        if d.floor == f:
            swing(s, X, Z, k, grid, d)
            taken.append(((d.x - d.width / 2, d.z - 1, d.x + d.width / 2, d.z + 1) if d.along == 'x' else (d.x - 1, d.z - d.width / 2, d.x + 1, d.z + d.width / 2), .8))
    for n, ff, x, z, *_ in STORY:
        if ff == f: taken.append(((x - .7, z - .7, x + .7, z + .7), 30))
    for ff, x, z, what in HIDES:
        if ff == f: taken.append(((x - .5, z - .5, x + .5, z + .5), 12))
    for i, r in enumerate(ROOMS):
        if r.floor == f: label(s, X, Z, k, f, grid, i, taken)
    for r in ROOMS:
        if r.floor == f and r.number in ('A', 'B', 'C'): s.text(X((r.x0 + r.x1) / 2), Z(r.z1 if r.number != 'B' else r.z0) + (-8 if r.number != 'B' else 17), 'STAIRS ' + r.number, 10.5, INK, 'middle', True, FILL['stairs'])
        if r.floor == f and r.number == 'L3': s.text(X(14), Z(-16) + 4, 'BED LIFT', 10.5, INK, 'middle', True, FILL['stairs'])
        if r.floor == f and r.number == 'D': s.text(X(-8), Z(-18.2), 'AIR', 10.5, INK, 'middle', True, FILL['service']); s.text(X(-8), Z(-17.5), 'SHAFT', 10.5, INK, 'middle', True, FILL['service'])
    for ff, x, z, what in HIDES:
        if ff == f:
            s.rect(X(x) - 8, Z(z) - 8, 16, 16, '#0f2a1d', HIDEC, 1.6, 'rx="4"'); s.text(X(x), Z(z) + 4.2, 'H', 11.5, HIDEC, 'middle', True)
    for n, ff, x, z, _, _, sure in STORY:
        if ff == f: s.pin(X(x), Z(z), n, sure)
    s.line(X(-30), Z(0) + 56, X(30), Z(0) + 56, SOFTINK); s.text(X(-25), Z(0) + 52, '60 m', 12, SOFTINK, 'middle')
    for x in (-30, 30): s.line(X(x), Z(0) + 51, X(x), Z(0) + 61, SOFTINK)

    # Rooms.
    rx, rw = px + pw + 10, W - 14 - (px + pw + 10)
    rows = [r for r in ROOMS if r.floor == f and r.kind not in ('way', 'stairs', 'yard') and r.number != 'D']
    merged = {}
    for r in rows: merged.setdefault('Baths, 4' if r.name == 'Bath' else r.name, []).append(r)
    s.panel(rx, py, rw, 716, 'B ROOMS')
    s.text(rx + rw - 128, py + 21, 'SIZE m', 11.5, SOFTINK, 'end'); s.text(rx + rw - 62, py + 21, 'AREA', 11.5, SOFTINK, 'end'); s.text(rx + rw - 12, py + 21, 'DOORS', 11.5, SOFTINK, 'end')
    y, step = py + 46, min(28, 660 / len(merged))
    for name, rs in merged.items():
        r = rs[0]
        s.rect(rx + 12, y - 11, 14, 14, FILL[r.kind], '#8796a1', .8)
        s.text(rx + 34, y, r.number.rstrip('b') if name != 'Baths, 4' else '', 12.5, SOFTINK); s.text(rx + 70, y, name + (', 2' if name == 'Toilets' else ''), 13.5, INK)
        s.text(rx + rw - 128, y, f'{r.x1 - r.x0} x {r.z1 - r.z0}', 12, SOFTINK, 'end'); s.text(rx + rw - 62, y, f'{sum(q.area for q in rs):.0f} m2', 12, SOFTINK, 'end')
        s.circle(rx + rw - 30, y - 4, 5, WEAKC if r.number == '014' else NARROW if r.narrow else WIDE)
        y += step
    # Story.
    mine = [t for t in STORY if t[1] == f]
    sy = py + 726
    s.panel(rx, sy, rw, H - 14 - sy, 'C THE STORY HERE', '')
    y = sy + 62
    for n, _, _, _, where, what, sure in mine:
        s.pin(rx + 26, y - 4, n, sure); s.text(rx + 48, y - 8, where, 13.5, INK, bold=True); s.text(rx + 48, y + 9, what, 13, SOFTINK); y += 46
    if not mine:
        for l in facts['story']: s.text(rx + 16, y, l, 13, SOFTINK); y += 20
    y = H - 14 - 58
    s.pin(rx + 26, y, '1', True, 9); s.text(rx + 44, y + 4, 'from your story', 12, SOFTINK); s.pin(rx + 226, y, '1', False, 9); s.text(rx + 244, y + 4, 'my proposal', 12, SOFTINK)
    s.text(rx + 16, y + 34, 'All 11 places: sheet 00', 12, SOFTINK)

    # Key.
    ky, kh = py + ph + 10, H - 14 - (py + ph + 10)
    s.panel(px, ky, pw, kh, 'KEY')
    y = ky + 46
    def key(x, y, draw, a, b=''):
        draw(x, y); s.text(x + 44, y + 4, a, 12.5, INK); s.text(x + 44, y + 20, b, 11.5, SOFTINK) if b else None
    key(px + 16, y, lambda x, y: (s.line(x, y, x + 32, y, WIDE, 4)), 'Door 2.2 m or wider', 'the monster fits through')
    key(px + 16, y + 46, lambda x, y: (s.line(x, y, x + 32, y, NARROW, 4)), 'Door 1.2 m', 'too narrow for it')
    key(px + 278, y, lambda x, y: s.path(f'M{x} {y - 4}l4 8 4 -8 4 8 4 -8 4 8 4 -8 4 8', 'none', WEAKC, 2.6), 'Weak wall, 2 m', 'it can burst through')
    key(px + 278, y + 46, lambda x, y: s.line(x, y, x + 32, y, WEAKC, 3, 'stroke-dasharray="2 8" stroke-linecap="round"'), 'Its round', 'one big, one small')
    key(px + 508, y, lambda x, y: (s.rect(x + 8, y - 9, 18, 18, '#0f2a1d', HIDEC, 1.6, 'rx="4"'), s.text(x + 17, y + 4.4, 'H', 12, HIDEC, 'middle', True)), 'Hiding place', f"{facts['hides']} on this floor")
    key(px + 508, y + 46, lambda x, y: (s.line(x, y, x + 32, y, WEAKC, 6), s.line(x, y, x + 32, y, '#11151a', 3, 'stroke-dasharray="3 3"')), 'Vent or grating', 'only to crawl')
    kx = px + 740
    kinds = [q for q in KINDS if any(r.floor == f and r.kind == q for r in ROOMS)]
    for i, q in enumerate(kinds):
        x, yy = kx + (i % 3) * 188, y - 14 + (i // 3) * 25
        s.rect(x, yy - 9, 16, 14, FILL[q], '#8796a1', .8); s.text(x + 23, yy + 3, MEANS[q], 11.5, INK)
    s.save(FILE[f])


def overview(report):
    W, H = 1860, 1240
    total = sum(v['rooms'] for v in report.values())
    s = Sheet(W, H, 'CRABEN HOSPITAL / WHERE IT BEGAN', 'MAP 2 / THE ORIGIN OF THE MONSTERS IN WAIPU / OCTOBER 1988', 'The four floors of Craben Hospital above each other, the places of its story and how it leads to Waipu Hospital.')
    s.panel(14, 46, 1010, H - 60, 'A THE FOUR FLOORS', f'60 x 40 m each / {total} rooms / 3 stairs, 3 lifts / open courtyard in the middle')
    k, flat = 9.0, .305
    def P(x, z, h, n): return 14 + 505 + 92 + (x - z) * .866 * k - 170, 322 + (3 - n) * 271 + (x + z) * flat * k - h * k * .8
    def poly(pts, fill, stroke='none', sw=1, extra=''): s.path('M' + 'L'.join(f'{a:.1f} {b:.1f}' for a, b in pts) + 'Z', fill, stroke, sw, extra)
    pins = []
    def lift(c, f): return '#' + ''.join(f'{min(255, int(int(c[i:i + 2], 16) * f)):02x}' for i in (1, 3, 5))
    for n, f in enumerate(FLOORS):
        grid = check.owners(f)
        poly([P(-31, -41, -.9, n), P(31, -41, -.9, n), P(31, 1, -.9, n), P(-31, 1, -.9, n)], '#0a0d10', '#39434a', 1, 'fill-opacity=".92"')
        for r in ROOMS:
            if r.floor != f: continue
            hole = r.kind == 'yard' and f != '1F'
            poly([P(r.x0, r.z0, 0, n), P(r.x1, r.z0, 0, n), P(r.x1, r.z1, 0, n), P(r.x0, r.z1, 0, n)], '#050708' if hole else lift(FILL[r.kind], 1.25))
        pieces = []
        for along, line, lo, hi, outer in walls(f, grid):
            p = lo
            while p < hi - .01:
                q = min(hi, p + 2); pieces.append((along, line, p, q, outer)); p = q
        pieces.sort(key=lambda w: (w[1] + (w[2] + w[3]) / 2))
        for along, line, lo, hi, outer in pieces:
            a, b = ((lo, line), (hi, line)) if along == 'x' else ((line, lo), (line, hi))
            front = outer and line in (EAST, SOUTH)
            h = .5 if front else 1.7
            poly([P(*a, 0, n), P(*b, 0, n), P(*b, h, n), P(*a, h, n)], '#8d9aa4' if along == 'x' else '#64707a', 'none', 0, f'fill-opacity="{.95 if outer else .8}"')
            s.line(*P(*a, h, n), *P(*b, h, n), '#e3ebf1', 1.2 if outer else .8)
        x, y = P(-31, 1, -.9, n)
        s.text(x - 14, y - 42, f, 30, INK, 'end', True); s.text(x - 14, y - 22, TITLE[f].title(), 12.5, SOFTINK, 'end')
        for q in STORY:
            if q[1] == f: pins.append((*P(q[2], q[3], 2.0, n), q[0], q[6]))
    for x, y, n, sure in pins: s.pin(x, y, n, sure, 12)
    a, b = P(0, -20, 0, 0), P(0, -20, 0, 3)
    s.line(a[0], a[1], b[0], b[1], WEAKC, 2.4, 'stroke-dasharray="3 9" stroke-linecap="round"')
    s.circle(b[0], b[1], 4, WEAKC); s.circle(a[0], a[1], 4, WEAKC)
    s.text(34, 96, 'The red line: from its nest', 12.5, WEAKC); s.text(34, 113, 'under the courtyard it can', 12.5, WEAKC); s.text(34, 130, 'climb to every floor.', 12.5, WEAKC)

    x0, w = 1034, W - 14 - 1034
    s.panel(x0, 46, w, 566, 'B THE STORY, PLACE BY PLACE')
    y = 96
    for n, f, _, _, where, what, sure in STORY:
        s.pin(x0 + 28, y - 1, n, sure, 12); s.text(x0 + 52, y - 5, where, 14.5, INK, bold=True); s.text(x0 + 52 + len(where) * 8.8 + 12, y - 5, f, 12.5, SOFTINK)
        s.text(x0 + 52, y + 13, what, 13.5, '#b8cbdc'); y += 45.5
    s.pin(x0 + 470, 78, '1', True, 9); s.text(x0 + 486, 82, 'from your story', 12, SOFTINK); s.pin(x0 + 626, 78, '1', False, 9); s.text(x0 + 642, 82, 'my proposal', 12, SOFTINK)

    px, y = x0 + 440, 112
    s.rect(px, y, w - 454, 482, '#11161a', '#39434a'); s.text(px + 14, y + 24, 'THE PEOPLE', 13.5, INK, bold=True); y += 52
    for name, *about in PEOPLE:
        s.text(px + 14, y, name, 13.5, WIDE, bold=True)
        for l in about: y += 18; s.text(px + 14, y, l, 12.5, '#b8cbdc')
        y += 29

    y = 622
    s.panel(x0, y, w, 262, 'C HOW IT LEADS TO WAIPU', 'dates are a proposal, they fit the clip in map 1')
    steps = [('TUE 11 OCT', '"Dr. Clara" has her first day at Craben.'), ('WED 12 OCT', 'A newborn is gone. At night she serves the coffee.'), ('THU 13 OCT', 'The doctors change. It spreads through the hospital.'),
             ('FRI 14 OCT', 'Somebody leaves an infected patient at Waipu. No name.'), ('', 'There they write down: case 14. That is where map 1 begins:'), ('', 'Dr. Jose operates, and what comes out grows into the stalker.')]
    yy = y + 56
    s.line(x0 + 148, yy - 6, x0 + 148, yy + 5 * 34 - 4, WEAKC, 2)
    for i, (day, what) in enumerate(steps):
        if day: s.circle(x0 + 148, yy - 5, 6, WEAKC if i == 3 else '#161b20', WEAKC, 2)
        s.text(x0 + 130, yy, day, 13.5, WIDE, 'end', True); s.text(x0 + 168, yy, what, 13.5, INK if day else '#b8cbdc'); yy += 34

    y = 894
    s.panel(x0, y, 372, H - 14 - y, 'D AROUND THE HOUSE', '')
    m = 3.3
    sx, sz = x0 + 186, y + 238
    X, Z = (lambda v: sx + v * m), (lambda v: sz + v * m)
    s.rect(X(-46), Z(-58), 92 * m, 80 * m, '#14201a', '#8796a1', 2)
    s.path(f'M{X(-3)} {Z(22)}V{Z(8)}H{X(-21)}V{Z(0)}M{X(-3)} {Z(8)}H{X(38)}V{Z(-15)}H{X(30)}M{X(38)} {Z(-15)}V{Z(-49)}H{X(-14)}', 'none', '#39434a', 5.5 * m * .8)
    s.rect(X(-30), Z(-40), 60 * m, 40 * m, '#59646d', OUTWALL, 1.5); s.rect(X(-6), Z(-26), 12 * m, 12 * m, '#1b3a26', '#8d9a7c')
    s.rect(X(-10), Z(-45), 30 * m, 4 * m, '#0a0d10', '#8796a1')
    for x, z, t, an in ((0, 5.5, 'FRONT', 'middle'), (-25, 5.5, 'PRIVATE', 'middle'), (32, -20, 'AMBU-', 'start'), (32, -16, 'LANCE', 'start'), (5, -46.5, 'RAMP', 'middle'), (-3, 20.6, 'GATE', 'middle'), (0, -33, 'CRABEN', 'middle'), (0, -5, '60 x 40 m', 'middle')):
        s.text(X(x), Z(z), t, 10.5, INK, an, True, '#11151a')
    gx = x0 + 382
    s.panel(gx, y, w - 382, H - 14 - y, 'E CHECKED BY COMPUTER')
    r = report
    tot = lambda key: sum(v[key] for v in r.values())
    lines = [f'{total} rooms, no gap, no overlap', f"{tot('doors')} doors, none blocked or cut", f"{tot('things')} pieces of furniture, none in", 'a wall or in each other', 'Every room can be entered,', 'the old cistern only by a grating', f"{tot('hides')} hiding places, all reached",
             f"At most {max(v['farthest from stairs, m'][0] for v in r.values()):.0f} m to the next way out", 'Stairs, lifts, chute and pipes', 'stand above each other', 'A way round on every floor, for', 'the player and for a monster', 'up to 1.9 m wide']
    yy = y + 52
    for i, l in enumerate(lines):
        if i not in (3, 5, 9, 11, 12): s.path(f'M{gx + 16} {yy - 5}l4 5 8 -10', 'none', HIDEC, 2.4)
        s.text(gx + 38, yy, l, 13, INK); yy += 22.5
    s.save('00_overview')


if __name__ == '__main__':
    report = check.main()
    if check.wrong: sys.exit('\n'.join(check.wrong))
    for f in FLOORS: floor_sheet(f, {'hides': report[f]['hides'], 'story': ['The rich lie in suites of their own,', 'with a bath and a piano next door.', 'The poor share two wards, some of', 'them on a mattress on the floor.']})
    overview(report)
    print('Nothing wrong. Five sheets in', os.path.normpath(OUT))
