#!/usr/bin/env python3
"""Draws docs/sketches/craben/05_monsters.svg: Doc, Brian and Doctor Bella after the coffee, in meters, light from the upper left."""
import math, random
from draw import Sheet, INK, SOFTINK, WIDE, NARROW, WEAKC, HIDEC

SKIN, SKIN2, VEIN, AMBER, DARK = '#a4988b', '#8d8076', '#4a2614', '#ffb03a', '#0d0f12'
COAT, COATSHADE, STAIN = '#d6d2c4', '#8f8c82', '#6a4022'


def mix(a, b, t):
    p, q = ([int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in (a, b))
    return '#' + ''.join(f'{round(x + (y - x) * t):02x}' for x, y in zip(p, q))


def spline(pts, n=10, closed=False):
    """Catmull-Rom through points of any size."""
    k, out = len(pts), []
    get = (lambda i: pts[i % k]) if closed else (lambda i: pts[max(0, min(k - 1, i))])
    for i in range(k if closed else k - 1):
        a, b, c, d = get(i - 1), get(i), get(i + 1), get(i + 2)
        for s in range(n):
            t = s / n
            out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - u) * t * t + (3 * q - p - 3 * r + u) * t ** 3) for p, q, r, u in zip(a, b, c, d)))
    if not closed: out.append(tuple(pts[-1]))
    return out


class Figure:
    """Draws in meters, y up, at a place and scale of the sheet."""
    count = 0

    def __init__(self, sheet, x, y, scale, flip=1, seed=1):
        self.s, self.x, self.y, self.k, self.flip, self.r = sheet, x, y, scale, flip, random.Random(seed)

    def P(self, p): return self.x + self.flip * p[0] * self.k, self.y - p[1] * self.k
    def d(self, pts, close=True): return 'M' + 'L'.join('%.1f %.1f' % self.P(p) for p in pts) + ('Z' if close else '')
    def raw(self, t): self.s.o.append(t)

    def fill(self, pts, color, line=DARK, w=.012, op=1): self.raw(f'<path d="{self.d(pts)}" fill="{color}" fill-opacity="{op}" stroke="{line}" stroke-width="{w * self.k:.2f}" stroke-linejoin="round"/>')
    def stroke(self, pts, color, w, op=1, cap='round', dash=''): self.raw(f'<path d="{self.d(pts, False)}" fill="none" stroke="{color}" stroke-opacity="{op}" stroke-width="{w * self.k:.2f}" stroke-linecap="{cap}" stroke-linejoin="round"{dash and chr(32) + "stroke-dasharray=" + chr(34) + dash + chr(34)}/>')
    def oval(self, p, rx, ry, color, turn=0, op=1, line='none', w=.008, soft=False):
        x, y = self.P(p)
        self.raw(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx * self.k:.1f}" ry="{ry * self.k:.1f}" transform="rotate({-turn * self.flip} {x:.1f} {y:.1f})" fill="{color}" fill-opacity="{op}" stroke="{line}" stroke-width="{w * self.k:.2f}"{" filter=" + chr(34) + "url(#soft)" + chr(34) if soft else ""}/>')
    def glow(self, p, r, op=.8, color='amber'):
        x, y = self.P(p); self.raw(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * self.k:.1f}" fill="url(#{color})" fill-opacity="{op}"/>')

    def inside(self, pts):
        Figure.count += 1
        self.raw(f'<clipPath id="c{Figure.count}"><path d="{self.d(pts)}"/></clipPath><g clip-path="url(#c{Figure.count})">')
    def out(self): self.raw('</g>')

    def form(self, pts, color, shades=(), smooth=True, line=.014):
        """A closed shape with soft light and shadow in it: (x, y, rx, ry, turn, color, opacity)."""
        q = spline([tuple(p) for p in pts], 8, True) if smooth else pts
        self.fill(q, color, w=line); self.inside(q)
        xs, ys = [p[0] for p in q], [p[1] for p in q]
        cx, w, h = (min(xs) + max(xs)) / 2, max(xs) - min(xs), max(ys) - min(ys)
        self.oval((max(xs), min(ys) + h * .35), w * .38, h * .62, mix(color, '#07090c', .72), 0, .62, soft=True)
        self.oval((cx - w * .28, max(ys) - h * .22), w * .2, h * .24, mix(color, '#ffffff', .5), 0, .5, soft=True)
        for x, y, rx, ry, t, c, o in shades: self.oval((x, y), rx, ry, c, t, o, soft=True)
        return q

    def limb(self, pts, color, veins=0, line=.012, grain=True, ends=True):
        """Tapered along points (x, y, half width)."""
        q = spline([tuple(p) for p in pts], 9)
        left, right, mid = [], [], []
        for i, (x, y, w) in enumerate(q):
            a, b = q[max(0, i - 1)], q[min(len(q) - 1, i + 1)]
            dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1
            nx, ny = -dy / l, dx / l
            left.append((x + nx * w, y + ny * w)); right.append((x - nx * w, y - ny * w)); mid.append((x, y, w, nx, ny))
        def cap(i, sign):
            x, y, w, nx, ny = mid[i]; a0 = math.atan2(ny, nx)
            return [(x + math.cos(a0 - sign * math.pi * k / 16) * w, y + math.sin(a0 - sign * math.pi * k / 16) * w) for k in range(1, 16)]
        shape = left + cap(-1, 1) + right[::-1] + [(2 * mid[0][0] - p[0], 2 * mid[0][1] - p[1]) for p in cap(0, 1)]
        if ends: self.fill(shape, color, w=line)
        else: self.fill(shape, color, 'none'); self.stroke(left, DARK, line); self.stroke(right, DARK, line)
        self.inside(shape)
        solid = mid
        ends_ = lambda i, k: (lambda x, y, w, nx, ny: (x + ny * w * 1.1 * k, y - nx * w * 1.1 * k, w, nx, ny))(*mid[i])      # on into the round ends
        if ends: mid = [ends_(0, -1)] + mid + [ends_(-1, 1)]
        # Which side the light is on.
        n = len(mid) // 2; lit = 1 if (-mid[n][3] * .8 + mid[n][4] * .6) > 0 else -1
        band = lambda a, b: [(x + nx * w * a * lit, y + ny * w * a * lit) for x, y, w, nx, ny in mid] + [(x + nx * w * b * lit, y + ny * w * b * lit) for x, y, w, nx, ny in mid[::-1]]
        self.fill(band(-.05, -.97), mix(color, '#07090c', .45), 'none', op=.55); self.fill(band(-.5, -.97), mix(color, '#07090c', .7), 'none', op=.6)
        self.fill(band(.45, .8), mix(color, '#ffffff', .45), 'none', op=.4)
        if grain:
            for _ in range(int(3 + len(mid) / 9)):
                o, a = self.r.uniform(-.8, .8), self.r.randrange(0, max(1, len(mid) - 8)); b = min(len(mid), a + self.r.randrange(6, 16))
                self.stroke([(x + nx * w * o, y + ny * w * o) for x, y, w, nx, ny in mid[a:b]], mix(color, '#07090c', .6), .004, .6)
        mid = solid
        if veins:
            for _ in range(veins):
                i = self.r.randrange(len(mid) * 2 // 3); x, y, w, nx, ny = mid[i]; j = min(len(mid) - 1, i + 3)
                self.vein((x + nx * w * self.r.uniform(-.6, .6), y + ny * w * self.r.uniform(-.6, .6)), math.atan2(mid[j][1] - y, mid[j][0] - x), w * 2.6, max(.007, w * .085))
        self.out()
        return mid

    def vein(self, p, turn, length, w, depth=0, lit=False):
        pts, a = [p], turn
        for i in range(7):
            a += self.r.uniform(-.45, .45); p = (p[0] + math.cos(a) * length / 7, p[1] + math.sin(a) * length / 7); pts.append(p)
            if depth < 2 and i > 0 and self.r.random() < .42: self.vein(p, a + self.r.choice((-1, 1)) * self.r.uniform(.5, 1), length * .5, w * .6, depth + 1, lit)
        self.stroke(spline(pts, 4), VEIN, w, .95)
        if lit and depth < 2: self.stroke(spline(pts, 4), AMBER, w * .36, .95)

    def rags(self, pts, color, teeth, drop, line=.01):
        """A torn hem between two points."""
        (x0, y0), (x1, y1) = pts
        q = [(x0, y0)]
        for i in range(teeth):
            t, u = (i + .5) / teeth, (i + 1) / teeth
            q.append((x0 + (x1 - x0) * t + self.r.uniform(-.01, .01), y0 + (y1 - y0) * t - drop * self.r.uniform(.4, 1.1))); q.append((x0 + (x1 - x0) * u, y0 + (y1 - y0) * u))
        return q


def shade_floor(f, w): f.oval((0, -.01), w, .055, '#000000', 0, .6, soft=True)


# ------------------------------------------------------------------------------------------------ Doc
def doc(f):
    shade_floor(f, .95)
    TROUSER = '#39424d'
    for s in (1, -1):
        f.limb([(s * .27, 1.05, .25), (s * .36, .62, .215), (s * .33, .26, .165), (s * .34, .16, .15)], TROUSER)
        f.fill(f.rags([(s * .34 - .165, .22), (s * .34 + .165, .22)], TROUSER, 6, .11) + [(s * .34 + .15, .32), (s * .34 - .15, .32)], TROUSER, 'none')
        f.form([(s * .34 - .17, .02), (s * .34 - .18, .11), (s * .34 - .08, .2), (s * .34 + .08, .2), (s * .34 + .18, .11), (s * .34 + .17, .02)], SKIN2); f.out()
        for i in range(5): f.oval((s * .34 - .13 + i * .065, .035), .034, .034, SKIN, 0, 1, DARK, .008); f.oval((s * .34 - .13 + i * .065, .035), .013, .011, '#4d4038')
    f.stroke([(.17, .13), (.51, .13)], '#17191d', .05); f.stroke([(.2, .16), (.48, .16)], '#3b3f46', .012)       # what is left of a shoe
    # The great back and chest.
    body = f.form([(-.40, .92), (-.52, 1.25), (-.68, 1.6), (-.80, 1.98), (-.70, 2.35), (-.40, 2.6), (0, 2.7), (.38, 2.58), (.64, 2.32), (.72, 1.98), (.62, 1.6), (.50, 1.25), (.42, .92), (0, .84)], SKIN,
                  [(0, 1.05, .4, .16, 0, '#2a1a12', .55), (0, 2.02, .3, .3, 0, '#1c1410', .75), (-.3, 2.45, .28, .13, 25, '#d8cdbf', .4), (.12, 1.5, .1, .3, 5, '#4a3a30', .5)])
    for x, y, a in ((-.05, 1.72, -1.9), (.12, 1.72, -1.3), (-.5, 2.2, 1.9), (.45, 2.2, 1.2), (-.2, 2.42, 1.7), (.2, 2.45, 1.4), (-.3, 1.5, -2.2), (.34, 1.55, -1.1), (0, 1.35, -1.6)): f.vein((x, y), a, .5, .026, 0, y < 1.8)
    for y, w in ((1.62, .2), (1.45, .22), (1.28, .21), (1.12, .18)):                                                       # folds of a belly pulled tight
        f.stroke(spline([(-w, y + .02), (0, y - .03), (w, y + .02)]), '#3f332b', .012, .7)
    f.out()
    # Lumps on the back: others who drank.
    for x, y, r, t in ((-.44, 2.5, .15, 28), (.42, 2.47, .13, -30), (.02, 2.65, .13, 0)):
        f.form([(x + math.cos(a) * r * 1.05, y + math.sin(a) * r * .8) for a in [i * math.tau / 9 for i in range(9)]], SKIN2); f.out()
        f.oval((x - r * .33, y - .01), r * .2, r * .09, '#1d130e', t); f.oval((x + r * .33, y - .01), r * .2, r * .09, '#1d130e', t); f.oval((x, y - r * .42), r * .17, r * .24, '#1d130e', t)
        f.glow((x, y - r * .42), r * .3, .55)
    # The white coat, burst down the middle.
    left = spline([(-.16, 2.28), (-.44, 2.44), (-.70, 2.26), (-.80, 1.98), (-.70, 1.6), (-.60, 1.2), (-.62, .8), (-.60, .6)], 6)
    f.fill(left + f.rags([(-.60, .6), (-.26, .56)], COAT, 7, .15) + spline([(-.26, .56), (-.24, .95), (-.32, 1.35), (-.40, 1.72), (-.30, 2.02), (-.16, 2.28)], 6), COAT, w=.014)
    right = spline([(.16, 2.28), (.40, 2.42), (.62, 2.28), (.72, 1.98), (.63, 1.6), (.56, 1.2), (.60, .8), (.58, .62)], 6)
    f.fill(right + f.rags([(.58, .62), (.30, .54)], COAT, 6, .15) + spline([(.30, .54), (.25, .95), (.34, 1.35), (.42, 1.72), (.30, 2.02), (.16, 2.28)], 6), mix(COAT, '#0b0e12', .28), w=.014)
    for a, b, c in (((-.66, 1.9), (-.5, 1.5), (-.52, .75)), ((-.52, 2.05), (-.44, 1.45), (-.40, .72)), ((-.33, 1.4), (-.34, 1.1), (-.31, .68)), ((.60, 1.9), (.52, 1.5), (.52, .78)), ((.48, 1.85), (.42, 1.4), (.40, .75))): f.stroke(spline([a, b, c]), '#55524a', .012, .65)
    f.fill([(-.18, 2.26), (-.40, 2.12), (-.36, 1.86), (-.47, 1.80), (-.30, 1.62), (-.28, 1.98)], '#e9e6da', w=.012); f.fill([(.18, 2.26), (.40, 2.12), (.36, 1.86), (.47, 1.80), (.31, 1.62), (.28, 1.98)], '#aaa79c', w=.012)
    for x, y, r in ((-.47, 1.25, .1), (-.42, 1.02, .07), (-.52, .9, .05), (.44, 1.1, .08), (.48, .88, .05)): f.oval((x, y), r, r * 1.35, STAIN, 12, .6); f.oval((x, y), r * .8, r * 1.1, mix(COAT, STAIN, .45), 12, .8)      # coffee
    f.fill([(-.60, 1.62), (-.44, 1.58), (-.43, 1.41), (-.59, 1.45)], '#c4c0b3', w=.008); f.fill([(-.575, 1.60), (-.47, 1.575), (-.468, 1.51), (-.572, 1.535)], '#f2efe6', w=.006); f.stroke([(-.555, 1.57), (-.49, 1.555)], '#a5342b', .012)
    f.stroke([(.38, 1.3), (.33, 1.2)], '#77736a', .008); f.oval((.33, 1.19), .018, .018, '#efece2', 0, 1, DARK, .005)                                               # the last button
    # Tie and small head, low between the shoulders.
    f.fill(spline([(-.035, 1.80), (-.06, 1.5), (-.02, 1.22), (.035, 1.16), (.07, 1.24), (.05, 1.5), (.04, 1.80)], 6), '#6e2f2a', w=.01); f.stroke([(-.03, 1.55), (.05, 1.62)], '#a55a4c', .014, .7); f.stroke([(-.03, 1.38), (.05, 1.45)], '#a55a4c', .014, .7)
    f.limb([(.0, 2.0, .085), (.0, 1.84, .10)], mix(SKIN, '#20150f', .5))
    f.fill([(-.07, 1.83), (.07, 1.84), (.05, 1.74), (-.05, 1.74)], '#7d3731', w=.01)
    f.form([(-.125, 2.06), (-.13, 2.2), (-.07, 2.3), (.03, 2.31), (.115, 2.23), (.125, 2.08), (.085, 1.93), (.01, 1.86), (-.07, 1.91)], mix(SKIN, '#e8d8c4', .3), [(0, 1.93, .1, .07, 0, '#2a1a12', .5)])
    f.vein((-.09, 2.27), -.9, .2, .014); f.vein((.1, 2.24), -2.2, .2, .014); f.out()
    f.fill(spline([(-.13, 2.15), (-.12, 2.29), (-.02, 2.34), (.09, 2.30), (.13, 2.17), (.09, 2.24), (.01, 2.275), (-.07, 2.25)], 6, True), '#5a5148', w=.008)
    mouth = spline([(-.045, 2.005), (.005, 2.02), (.05, 2.0), (.045, 1.92), (.0, 1.875), (-.04, 1.925)], 6, True)
    f.fill(mouth, '#1a0c05', w=.01); f.inside(mouth); f.glow((0, 1.93), .07, 1); f.out()
    for x in (-.026, -.004, .018, .036): f.fill([(x - .009, 2.012), (x + .009, 2.012), (x, 1.99)], '#d9cdb2', 'none')
    for x in (-.058, .058):                                                                                                 # his glasses, grown in
        f.oval((x, 2.115), .047, .043, '#26160b', 0, 1, '#d2c9b8', .010); f.oval((x, 2.115), .036, .032, AMBER, 0, .85); f.glow((x, 2.115), .09, .55)
    f.stroke([(-.013, 2.12), (.013, 2.12)], '#d2c9b8', .01); f.stroke([(-.09, 2.09), (-.05, 2.12), (-.06, 2.145), (-.03, 2.15)], '#1a0c05', .005); f.stroke([(-.105, 2.125), (-.13, 2.15)], '#d2c9b8', .01); f.stroke([(.105, 2.125), (.13, 2.15)], '#d2c9b8', .01)
    # The thin arm. The stethoscope has grown from his ears into it: it ends in his palm.
    tube = spline([(.125, 2.08), (.24, 1.98), (.25, 1.78), (.42, 1.66), (.66, 1.75), (.82, 1.62)], 10)
    f.stroke(tube, '#0b0c0f', .034); f.stroke(tube, '#4a4f58', .010)
    tube = spline([(-.125, 2.08), (-.24, 1.95), (-.2, 1.72), (.05, 1.60), (.42, 1.66)], 10); f.stroke(tube, '#0b0c0f', .03); f.stroke(tube, '#4a4f58', .009)
    f.limb([(.62, 2.12, .19), (.80, 1.80, .145), (.87, 1.52, .11)], mix(COAT, '#0b0e12', .22)); f.fill(f.rags([(.78, 1.50), (.97, 1.52)], COAT, 5, .1) + [(.96, 1.62), (.78, 1.62)], mix(COAT, '#0b0e12', .25), 'none')
    f.limb([(.87, 1.54, .075), (.84, 1.32, .062), (.70, 1.16, .05), (.58, 1.10, .048)], SKIN, 3)
    f.stroke(spline([(.82, 1.62), (.83, 1.38), (.72, 1.2), (.56, 1.09)], 8), '#0b0c0f', .024); f.stroke(spline([(.82, 1.62), (.83, 1.38), (.72, 1.2), (.56, 1.09)], 8), '#4a4f58', .008)
    c = (.47, 1.06)
    for a, l in ((2.55, .27), (3.0, .30), (3.45, .29), (3.95, .25), (1.7, .2)):
        x, y = c[0] + math.cos(a) * .07, c[1] + math.sin(a) * .07
        f.limb([(x, y, .026), (c[0] + math.cos(a) * l * .62, c[1] + math.sin(a) * l * .62 + .015, .022), (c[0] + math.cos(a) * l, c[1] + math.sin(a) * l, .013)], SKIN, grain=False)
    f.form([(c[0] + math.cos(a) * .1, c[1] + math.sin(a) * .095) for a in [i * math.tau / 8 for i in range(8)]], SKIN); f.out()
    f.oval(c, .072, .070, '#c7ccd2', 0, 1, DARK, .01); f.oval(c, .056, .054, '#5b626b'); f.oval(c, .042, .040, '#1a0c05'); f.oval(c, .026, .025, AMBER); f.glow(c, .16, .8)
    # The great arm: three arms wound into one.
    mid = spline([(-.62, 2.12, .2), (-.76, 1.72, .19), (-.80, 1.25, .165), (-.77, .85, .16), (-.72, .5, .15)], 9)
    f.oval((-.66, 2.12), .27, .27, mix(SKIN, '#0b0e12', .2), 0, 1, DARK, .014)
    strands = []
    for n, col in enumerate((SKIN, mix(SKIN, '#7a5a40', .45), mix(SKIN, '#d9cdbd', .35))):
        pts = [(x + math.sin(i * .19 + n * 2.09) * w * .55, y, .118 * (1 + .12 * math.cos(i * .5 + n)), math.cos(i * .19 + n * 2.09)) for i, (x, y, w) in enumerate(mid)]
        for a in range(0, len(pts) - 1, 6): strands.append((pts[min(len(pts) - 1, a + 3)][3], a, [p[:3] for p in pts[a:a + 8]][::3] + [pts[min(len(pts) - 1, a + 7)][:3]], col))
    for depth, a, pts, col in sorted(strands, key=lambda q: q[0]): f.limb(pts, mix(col, '#0b0e12', .22 if depth < 0 else 0), 1 if depth > 0 else 0, ends=False)
    f.fill(spline([(-.42, 2.36), (-.72, 2.42), (-.93, 2.2), (-.94, 1.95)], 6) + f.rags([(-.95, 1.93), (-.47, 1.9)], COAT, 7, .16) + [(-.40, 2.1)], COAT, w=.014)
    for p in (((-.8, 2.25), (-.84, 2.05), (-.82, 1.92)), ((-.62, 2.3), (-.66, 2.1), (-.63, 1.9))): f.stroke(spline(p), '#55524a', .012, .65)
    f.oval((-.60, 2.12), .06, .08, STAIN, 0, .5)
    f.stroke(spline([(-.95, 1.10), (-.80, 1.04), (-.64, 1.09)]), '#e8e4d8', .052); f.stroke(spline([(-.90, 1.075), (-.80, 1.04), (-.72, 1.06)]), '#a5342b', .012); f.stroke(spline([(-.91, .76), (-.76, .70), (-.61, .75)]), '#33251b', .05); f.oval((-.76, .705), .042, .042, '#d8c98d', 0, 1, DARK, .008)
    f.form([(-.97, .33), (-.93, .5), (-.76, .57), (-.56, .50), (-.48, .32), (-.54, .12), (-.74, .05), (-.92, .13)], SKIN2, [(-.72, .15, .2, .08, 0, '#2a1a12', .6)]); f.vein((-.8, .5), -1.4, .35, .02, 0, True); f.out()
    for x, y, a, l in ((-.92, .42, -1.9, .24), (-.83, .46, -1.75, .30), (-.73, .47, -1.6, .33), (-.63, .45, -1.45, .31), (-.54, .40, -1.25, .25), (-.88, .25, -1.3, .2), (-.78, .24, -1.6, .2), (-.67, .24, -1.65, .2), (-.57, .22, -1.9, .18)):
        f.limb([(x, y, .05), (x + math.cos(a) * l * .55, y + math.sin(a) * l * .55, .047), (x + math.cos(a + .5) * l, y + math.sin(a + .1) * l, .034)], mix(SKIN, '#d9cdbd', f.r.uniform(0, .3)), grain=False)
        f.stroke([(x - .025, y - l * .3), (x + .025, y - l * .3)], '#3f332b', .008, .7)


# ------------------------------------------------------------------------------------------------ Brian
def brian(f):
    shade_floor(f, 1.0)
    SHIRT, PANTS = '#6f9a97', '#53787a'
    far = lambda c: mix(c, '#0b0e12', .5)
    def hand(x, y, s=1, c=SKIN):
        for i, a in enumerate((.35, .1, -.12, -.35, 2.8)): f.limb([(x, y, .026), (x + math.cos(a) * .10 * s, y + math.sin(a) * .03 + .012, .019), (x + math.cos(a) * .20 * s, y - .02 + i * .002, .010)], c, grain=False)
    # The far arm and leg.
    f.limb([(.30, .92, .07), (.16, .66, .055), (.27, .38, .045), (.12, .06, .035)], far(SKIN)); hand(.12, .045, 1, far(SKIN))
    f.limb([(-.34, .86, .115), (-.56, 1.16, .085), (-.66, .72, .068)], far(PANTS)); f.limb([(-.66, .72, .055), (-.56, .38, .045), (-.60, .08, .038)], far(SKIN))
    f.form([(-.68, .015), (-.70, .09), (-.58, .11), (-.44, .055), (-.40, .015)], far('#d8d5cb')); f.out()
    # Belly up.
    q = f.form([(-.46, .84), (-.42, 1.0), (-.2, 1.13), (.08, 1.2), (.34, 1.14), (.50, 1.0), (.48, .84), (.30, .78), (.02, .84), (-.24, .78)], SHIRT, [(0, .82, .5, .09, 0, '#0d1719', .7)])
    for a in (((-.28, 1.09), (-.3, .95), (-.22, .8)), ((-.05, 1.17), (-.1, 1.0), (-.03, .84)), ((.18, 1.18), (.14, 1.0), (.2, .82)), ((.36, 1.12), (.34, .98), (.4, .82))): f.stroke(spline(a), '#2c4543', .012, .8)
    f.oval((.1, 1.12), .07, .035, STAIN, 5, .7); f.oval((-.12, 1.08), .04, .03, STAIN, 5, .6)
    f.out()
    f.fill(spline([(-.14, 1.145), (-.05, 1.10), (.06, 1.13), (.10, 1.19), (0, 1.19)], 5, True), SKIN2, w=.01)                                                     # the shirt has slipped
    f.stroke(spline([(-.09, 1.14), (-.03, 1.135), (.02, 1.155), (.06, 1.15)]), VEIN, .011); f.stroke([(-.03, 1.135), (-.01, 1.12)], VEIN, .008)
    f.fill([(.15, 1.11), (.29, 1.08), (.27, .98), (.13, 1.01)], '#f0ede2', w=.008); f.stroke([(.155, 1.095), (.275, 1.068)], '#2f6fa8', .02)
    x, y = f.P((.205, 1.022)); f.raw(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{.046 * f.k:.1f}" font-weight="bold" fill="#1b1f24" text-anchor="middle" transform="rotate(12 {x:.1f} {y:.1f})">BRIAN</text>')
    f.stroke([(-.45, .98), (-.38, .8)], '#1b1f24', .04)
    # The near leg, a knee too many in it.
    f.limb([(-.38, .90, .135), (-.66, 1.26, .10), (-.80, .84, .078)], PANTS); f.fill(f.rags([(-.885, .84), (-.715, .80)], PANTS, 5, .09) + [(-.71, .9), (-.88, .93)], PANTS, 'none')
    f.limb([(-.80, .82, .06), (-.68, .52, .055), (-.84, .28, .045), (-.80, .09, .04)], SKIN, 4)
    f.form([(-.90, .015), (-.91, .10), (-.79, .13), (-.62, .065), (-.56, .015)], '#e2dfd4'); f.out(); f.stroke([(-.89, .03), (-.57, .025)], '#6b6f70', .02)
    # Neck and head, the wrong way up.
    f.limb([(.46, .98, .085), (.62, 1.04, .062), (.76, .98, .056)], SKIN, 3)
    for t in (.58, .64, .70): f.stroke(spline([(t - .012, 1.09), (t + .012, 1.03), (t, .96)]), '#3f332b', .009, .7)
    f.form([(.73, 1.02), (.80, 1.09), (.90, 1.08), (.985, 1.0), (1.0, .87), (.965, .76), (.87, .72), (.77, .77), (.72, .89)], mix(SKIN, '#e8d8c4', .25), [(.86, 1.03, .1, .05, 0, '#3b2a20', .35)]); f.vein((.78, 1.05), -1.1, .24, .013); f.vein((.97, .98), -2.1, .2, .012); f.out()
    for i in range(13): x = .755 + i * .018; f.stroke(spline([(x, .775 - .03 * math.sin(i / 12 * math.pi)), (x + .008, .66), (x + f.r.uniform(-.03, .03), .55 + f.r.uniform(-.03, .05))]), '#2f2219', .022)
    f.fill(spline([(.735, .84), (.79, .77), (.87, .755), (.96, .79), (.975, .74), (.87, .69), (.77, .72)], 6, True), '#2f2219', w=.006)
    grin = spline([(.775, .985), (.84, 1.02), (.92, 1.01), (.965, .95), (.90, .965), (.83, .965)], 6, True)
    f.fill(grin, '#1a0c05', w=.009); f.inside(grin); f.glow((.87, .985), .1, .9)
    for i in range(9): x = .79 + i * .02; f.fill([(x - .008, 1.03), (x + .008, 1.03), (x, .995)], '#e0d5bb', 'none'); f.fill([(x - .008, .955), (x + .008, .955), (x, .985)], '#e0d5bb', 'none')
    f.out()
    f.fill([(.862, .955), (.888, .955), (.878, .90)], mix(SKIN, '#3b2a20', .3), w=.006)
    for x in (.822, .925): f.oval((x, .86), .034, .030, '#1d130e', 0, 1); f.oval((x, .86), .021, .021, '#f7ead0'); f.oval((x + .004, .862), .008, .010, '#1a0c05'); f.glow((x, .86), .07, .5)
    # The near arm, two elbows.
    f.limb([(.40, .98, .10), (.56, .74, .078)], SHIRT); f.fill(f.rags([(.49, .73), (.635, .77)], SHIRT, 5, .07) + [(.64, .84), (.5, .8)], SHIRT, 'none')
    f.limb([(.56, .76, .058), (.62, .58, .05), (.40, .36, .043), (.54, .06, .036)], SKIN, 4); hand(.54, .045)
    f.stroke([(.425, .185), (.505, .215)], '#1b1f24', .03)


# ------------------------------------------------------------------------------------------------ Doctor Bella
def bella(f):
    shade_floor(f, .42)
    STOCKING, SKIRT = '#4b3f46', '#4d3040'
    for s in (-1, 1):
        f.limb([(s * .07, .62, .05), (s * .075, .34, .043), (s * .06, .12, .028)], STOCKING)
        f.fill(spline([(s * .06 - .04, .12), (s * .06 + .04, .12), (s * .07 + .042, .04), (s * .075 + .03, 0), (s * .075 - .03, 0), (s * .06 - .04, .04)], 5, True), '#3c1f28', w=.009)
    f.fill([(-.17, .95), (.17, .95), (.16, .5)] + f.rags([(.16, .5), (-.16, .5)], SKIRT, 7, .08), SKIRT, w=.012)
    # Hair down her back.
    f.form([(-.06, 2.30), (.12, 2.28), (.20, 2.05), (.22, 1.7), (.17, 1.4), (.02, 1.36), (-.13, 1.42), (-.18, 1.7), (-.15, 2.05)], '#1f1712'); f.out()
    # Inside: the mouths.
    inner = f.form([(-.17, 1.72), (0, 1.77), (.17, 1.72), (.18, 1.4), (.13, 1.08), (0, 1.0), (-.13, 1.08), (-.18, 1.4)], '#3a1d14', [(0, 1.4, .1, .3, 0, '#7a3a1c', .6)])
    for x, y, w, t in ((-.055, 1.64, .05, 14), (.06, 1.57, .045, -16), (-.05, 1.46, .055, -8), (.055, 1.37, .05, 12), (-.03, 1.26, .046, 6), (.03, 1.15, .036, -10)):
        f.oval((x, y), w * 1.35, .046, '#8d5a4a', t, 1, '#1a0c05', .006); f.oval((x, y), w, .027, '#120703', t); f.glow((x, y), w * 1.1, .75)
        for i in (-2, -1, 0, 1, 2): f.fill([(x + i * w * .33 - .006, y + .022), (x + i * w * .33 + .006, y + .022), (x + i * w * .33, y + .006)], '#e0d5bb', 'none')
    f.out()
    # The coat, neat, and open like a curtain.
    for s in (-1, 1):
        col = COAT if s < 0 else mix(COAT, '#0b0e12', .25)
        edge = spline([(s * .055, 1.80), (s * .20, 1.76), (s * .235, 1.62), (s * .175, 1.25), (s * .165, 1.02), (s * .235, .7), (s * .28, .42)], 7)
        f.fill(edge + spline([(s * .28, .42), (s * .15, .385), (s * .035, .42)], 5) + spline([(s * .035, .42), (s * .025, .75), (s * .02, .99), (s * .10, 1.14), (s * .135, 1.4), (s * .10, 1.65), (s * .055, 1.80)], 7), col, w=.013)
        for a in (((s * .2, 1.6), (s * .15, 1.3), (s * .135, 1.02)), ((s * .13, .97), (s * .18, .7), (s * .22, .44)), ((s * .07, .97), (s * .09, .7), (s * .12, .41))): f.stroke(spline(a), '#55524a', .010, .65)
        f.fill([(s * .055, 1.80), (s * .125, 1.72), (s * .165, 1.56), (s * .185, 1.52), (s * .125, 1.36), (s * .135, 1.45), (s * .10, 1.65)], '#ebe8dc' if s < 0 else '#b3b0a4', w=.009)
    f.stroke([(-.16, 1.02), (.16, 1.02)], '#b7b3a6', .035, cap='butt'); f.oval((0, 1.02), .02, .02, '#77736a', 0, 1, DARK, .005)
    f.fill([(-.20, 1.32), (-.145, 1.33), (-.14, 1.24), (-.185, 1.23)], '#f0ede2', w=.006); f.stroke([(-.19, 1.305), (-.148, 1.312)], '#a5342b', .012)
    f.oval((.14, .74), .035, .05, STAIN, 0, .55)
    # Neck and the still face.
    f.limb([(0, 1.74, .062), (-.015, 1.88, .042), (.02, 2.0, .038), (.03, 2.08, .042)], mix(SKIN, '#e8d8c4', .4), 3)
    for y in (1.86, 1.92, 1.98): f.stroke([(-.035, y), (.04, y + .012)], '#5a493d', .006, .6)
    f.form([(-.058, 2.17), (-.052, 2.26), (.0, 2.315), (.07, 2.31), (.115, 2.25), (.118, 2.16), (.085, 2.06), (.035, 2.015), (-.02, 2.06)], mix(SKIN, '#f3e6d6', .55)); f.out()
    f.fill(spline([(-.062, 2.15), (-.075, 2.26), (-.01, 2.345), (.08, 2.34), (.135, 2.26), (.128, 2.13), (.108, 2.24), (.05, 2.285), (-.03, 2.24)], 6, True), '#1f1712', w=.007)
    f.oval((.05, 2.365), .062, .045, '#1f1712', 0, 1, DARK, .007); f.stroke([(-.02, 2.40), (.13, 2.34)], '#d2c9b8', .008)
    for x in (-.005, .075):
        f.stroke(spline([(x - .024, 2.202), (x, 2.194), (x + .024, 2.202)]), '#1f1712', .010); f.stroke(spline([(x - .024, 2.235), (x, 2.247), (x + .024, 2.237)]), '#1f1712', .007)      # closed eyes
        f.stroke(spline([(x, 2.19), (x + .004, 2.15), (x - .003, 2.10)]), AMBER, .008, .95); f.glow((x, 2.17), .05, .5)
    f.fill(spline([(-.052, 2.145), (.035, 2.165), (.112, 2.145), (.088, 2.055), (.035, 2.01), (-.018, 2.055)], 6, True), '#8fb0a8', w=.008)                          # the mask has grown on
    for y in (2.12, 2.09, 2.06): f.stroke(spline([(-.035, y), (.035, y - .008), (.098, y)]), '#4d6c66', .005, .8)
    f.stroke(spline([(-.01, 2.075), (.035, 2.062), (.08, 2.075)]), '#4a2614', .008)
    for i in range(6): f.stroke([(-.004 + i * .016, 2.082), (-.008 + i * .016, 2.058)], '#1a0c05', .005)
    # Arms, too long, one holds the bell.
    for s in (1, -1):
        col = COAT if s < 0 else mix(COAT, '#0b0e12', .25)
        f.limb([(s * .195, 1.68, .068), (s * .31, 1.36, .055), (s * .33, 1.08, .05)], col)
        f.limb([(s * .33, 1.09, .036), (s * .335, .88, .03), (s * .19, .74, .026)], mix(SKIN, '#e8d8c4', .3), 2); f.stroke([(s * .28, 1.07), (s * .38, 1.075)], '#77736a', .012)
    f.limb([(0, .78, .016), (0, .68, .018)], '#5a3a22', grain=False)
    f.fill(spline([(-.035, .69), (.035, .69), (.062, .60), (.10, .53), (-.10, .53), (-.062, .60)], 6, True), '#c99a3c', w=.010); f.stroke([(-.085, .55), (.085, .55)], '#f3d98a', .010); f.stroke([(-.04, .66), (-.055, .59)], '#f3d98a', .010, .8)
    f.oval((0, .505), .021, .021, '#7a5a1c', 0, 1, DARK, .006)
    for s, cx in ((-1, -.16), (1, .16)):
        for i in range(4):
            a = (0, .22, -.2, .42)[i]; f.limb([(cx, .745, .017), (cx - s * .09 * math.cos(a), .745 + .09 * math.sin(a), .013), (cx - s * .19 * math.cos(a), .735 + .16 * math.sin(a), .007)], mix(SKIN, '#e8d8c4', .3), grain=False)


def lukas(f):
    c = '#3e5568'
    for s in (-1, 1): f.limb([(s * .09, .92, .085), (s * .1, .5, .07), (s * .1, .06, .05)], c, grain=False); f.fill([(s * .1 - .06, 0), (s * .1 + .07, 0), (s * .1 + .06, .08), (s * .1 - .05, .08)], c)
    f.form([(-.17, .92), (-.22, 1.35), (-.17, 1.5), (0, 1.54), (.17, 1.5), (.22, 1.35), (.17, .92)], c); f.out()
    f.limb([(-.21, 1.42, .055), (-.27, 1.18, .045), (-.29, .92, .038)], c, grain=False); f.limb([(.21, 1.42, .055), (.27, 1.18, .045), (.30, .92, .038)], c, grain=False)
    f.oval((0, 1.665), .095, .12, c, 0, 1, DARK, .012)


def sheet():
    W, H = 1980, 1282
    s = Sheet(W, H, 'CRABEN HOSPITAL / THE THREE WHO IGNORED HER', 'DOC, BRIAN AND DOCTOR BELLA AFTER THE COFFEE', 'Design sheet of the three monsters of Craben Hospital with their sizes, faces, powers and weaknesses.')
    s.o.append('''<defs><filter id="soft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="9"/></filter>
<radialGradient id="amber"><stop offset="0" stop-color="#ffe2a0"/><stop offset=".25" stop-color="#ffb03a" stop-opacity=".75"/><stop offset="1" stop-color="#ff8a1a" stop-opacity="0"/></radialGradient>
<radialGradient id="lamp" cx=".36" cy=".3" r=".8"><stop offset="0" stop-color="#7f8d86"/><stop offset=".5" stop-color="#434f50"/><stop offset="1" stop-color="#161c20"/></radialGradient>
<clipPath id="stage"><rect x="26" y="78" width="1358" height="776"/></clipPath></defs>''')
    s.o[:] = [o.replace(' / NORTH UP', '') for o in s.o]
    s.panel(14, 46, 1382, 820, 'A SIDE BY SIDE', 'lines every 0.5 m / the ceiling of the basement is at 3.0 m')
    k, ground = 242, 822
    s.o.append('<g clip-path="url(#stage)">')
    s.rect(26, 78, 1358, 776, 'url(#lamp)')
    s.rect(26, ground - 1.25 * k, 1358, 1.25 * k, '#22403c', 'none', 0, 'fill-opacity=".55"')
    for i in range(29): s.line(26 + i * 48, ground - 1.25 * k, 26 + i * 48, ground, '#0d1719', 1.4, 'stroke-opacity=".6"')
    for i in range(1, 7): s.line(26, ground - i * 48, 1384, ground - i * 48, '#0d1719', 1.4, 'stroke-opacity=".6"')
    s.rect(26, ground - 1.27 * k, 1358, 7, '#6d7f78', 'none', 0, 'fill-opacity=".7"')
    s.rect(26, ground, 1358, 40, '#171c1e'); s.rect(26, 78, 1358, ground - 3 * k - 78, '#0d1114')
    r = random.Random(4)
    for x, w in ((330, 1.1), (840, .8), (1120, .5)):
        s.o.append(f'<ellipse cx="{x}" cy="{ground + 15}" rx="{w * 120}" ry="9" fill="#3a2012"/><ellipse cx="{x - 20}" cy="{ground + 12}" rx="{w * 60}" ry="3" fill="#8a5a34" fill-opacity=".6"/>')
    for m in range(1, 7):
        y = ground - m * .5 * k
        s.line(70, y, 1384, y, '#dfe8ec', 1, 'stroke-opacity=".17"'); s.text(34, y + (5 if m < 6 else 17), f'{m * .5:.1f}', 13, INK)
    s.line(26, ground - 3 * k, 1384, ground - 3 * k, WIDE, 3)
    s.o.append('</g>')
    at = {'doc': 312, 'brian': 782, 'bella': 1124, 'lukas': 1303}
    lukas(Figure(s, at['lukas'], ground, k, 1, 9)); doc(Figure(s, at['doc'], ground, k, 1, 5)); brian(Figure(s, at['brian'], ground, k, 1, 6)); bella(Figure(s, at['bella'], ground, k, 1, 7))
    for x, a, b in ((at['doc'], 'DOC', '2.7 m tall, 1.9 m wide'), (at['brian'], 'BRIAN', '1.3 m high, 1.9 m long'), (at['bella'], 'DOCTOR BELLA', '2.4 m tall, 0.75 m wide'), (at['lukas'], 'YOU', '1.8 m')):
        s.text(x, 850, b, 12.5, INK, 'middle', halo='#0d1114')
        y = 142 if a == 'DOC' else {'BRIAN': 470, 'DOCTOR BELLA': 196, 'YOU': 350}[a]
        s.text(x, y - (4 if a == 'DOC' else 0), a, 19 if a != 'YOU' else 14, WIDE if a != 'YOU' else SOFTINK, 'middle', True, '#11151a')

    # Faces and powers.
    rx, rw = 1406, W - 14 - 1406
    cards = [('DOC', 'He did not listen.', 'NOW HE HEARS YOUR HEART', 'doc', (.10, 1.98), 300,
              ['He lays his palm on the wall and', 'listens. The faster your heart', 'beats, the farther he hears it.', 'Bursts through weak walls.'], 'Stand still, calm down. Throw a', 'bottle: the noise draws him off.'),
             ('BRIAN', 'He looked away.', 'NOW HE RUNS BACKWARDS', 'brian', (.86, .885), 480,
              ['The fast one. Fits through every', 'narrow door that stops Doc.', 'He sees only what is on the side', 'of his head.'], 'Stay on the side of his feet:', 'there he is blind. Shut doors.'),
             ('DOCTOR BELLA', '"Please wait," she said.', 'NOW SHE CALLS YOU TO HER', 'bella', (.03, 1.97), 262,
              ['Hardly moves. The mouths in her', 'chest cry for help like a patient.', 'Sees you: she rings her bell, and', 'the other two come.'], 'A real patient never rings. Listen', 'for the bell, and do not go near.')]
    y = 46
    for n, (name, guilt, power, who, face, zoom, text, e1, e2) in enumerate(cards):
        s.panel(rx, y, rw, 266)
        s.o.append(f'<clipPath id="face{n}"><rect x="{rx + 12}" y="{y + 12}" width="196" height="242"/></clipPath><g clip-path="url(#face{n})">'); s.rect(rx + 12, y + 12, 196, 242, 'url(#lamp)')
        f = Figure(s, rx + 110 - face[0] * zoom, y + 133 + face[1] * zoom, zoom, 1, {'doc': 5, 'brian': 6, 'bella': 7}[who]); {'doc': doc, 'brian': brian, 'bella': bella}[who](f)
        s.o.append('</g>'); s.rect(rx + 12, y + 12, 196, 242, 'none', '#8796a1')
        tx = rx + 224
        s.text(tx, y + 32, name, 18, WIDE, bold=True); s.text(tx, y + 53, guilt, 13.5, SOFTINK); s.text(tx, y + 80, power, 13.5, WEAKC, bold=True)
        for i, l in enumerate(text): s.text(tx, y + 102 + i * 19, l, 12.8, INK)
        s.text(tx, y + 198, 'HOW TO SURVIVE', 12.5, HIDEC, bold=True); s.text(tx, y + 217, e1, 12.8, INK); s.text(tx, y + 235, e2, 12.8, INK)
        y += 277

    # Together.
    y, h = 877, H - 14 - 877
    s.panel(14, y, 880, h, 'B HOW THEY HUNT TOGETHER', 'seen from above')
    def room(x, w, name): s.rect(x, y + 72, w, 186, '#20282c', '#a9b6c0', 5); s.text(x, y + 60, name, 13, SOFTINK, bold=True)
    room(34, 236, '1 SHE CALLS'); room(296, 278, '2 BRIAN COMES'); room(600, 274, '3 DOC BREAKS IN')
    def dot(x, yy, t, c): s.circle(x, yy, 13, '#11151a', c, 2.5); s.text(x, yy + 4.5, t, 13, c, 'middle', True)
    def you(x, yy): s.circle(x, yy, 10, NARROW, '#11151a', 2); s.text(x, yy + 27, 'YOU', 11.5, NARROW, 'middle', True)
    m = y + 142
    for r in (26, 42, 58): s.circle(104, m + 4, r, 'none', AMBER, 1.6, 'stroke-dasharray="4 5"')
    dot(104, m + 4, 'B', WIDE); s.text(60, y + 234, '"Help me..."', 13, AMBER); you(232, y + 196); s.path(f'M220 {y + 188}Q190 {y + 174} 164 {y + 164}', 'none', NARROW, 2, 'stroke-dasharray="5 4"')
    s.path(f'M502 {m}L374 {m - 48}L374 {m + 48}Z', AMBER, 'none', 0, 'fill-opacity=".2"')
    s.rect(411, m + 23, 6, y + 258 - m - 23, '#a9b6c0'); s.rect(411, y + 72, 6, m - 23 - y - 72, '#a9b6c0'); s.line(414, m - 23, 414, m + 23, NARROW, 4)
    dot(502, m, 'R', WIDE); s.path(f'M484 {m}H436', 'none', WEAKC, 3); s.path(f'M436 {m - 7}l-10 7 10 7z', WEAKC); you(334, m); s.text(544, m + 4, 'blind', 11.5, HIDEC, 'middle')
    s.text(428, y + 222, 'narrow door:', 12, INK); s.text(428, y + 240, 'stops only Doc', 12, INK)
    s.rect(724, y + 72, 6, 34, '#a9b6c0'); s.rect(724, y + 182, 6, 76, '#a9b6c0')
    for i in range(18): q = random.Random(i * 7 + 3); s.rect(q.uniform(684, 730), q.uniform(y + 106, y + 174), q.uniform(5, 13), q.uniform(5, 12), '#7f8a92', '#11151a', 1)
    s.path(f'M764 {m}H744', 'none', WEAKC, 4); s.path(f'M746 {m - 9}l-12 9 12 9z', WEAKC); s.circle(792, m, 24, '#11151a', WIDE, 3); s.text(792, m + 6, 'D', 18, WIDE, 'middle', True); you(642, m); s.text(742, y + 222, 'weak wall,', 12, INK); s.text(742, y + 240, 'red on the plan', 12, INK)
    s.text(34, y + 290, 'Only one at a time is after you. The other two just cut off the way.', 13.5, INK); s.text(34, y + 312, 'Each has a weak point of its own, so you always have to know who it is.', 13.5, INK)
    s.text(34, y + 344, 'For low-end phones: never all three in one picture, and none of them heavier than', 12.5, SOFTINK); s.text(34, y + 362, 'the monster of Waipu.', 12.5, SOFTINK)

    # Numbers.
    nx = 904
    s.panel(nx, y, 492, h, 'C NUMBERS', 'proposal, to be tried in the game')
    cols = (nx + 16, nx + 180, nx + 296, nx + 396)
    rows = [('', 'DOC', 'BRIAN', 'BELLA'), ('Walks, m/s', '1.6', '2.8', '0.9'), ('Hunts, m/s', '5.2 *', '4.7', 'no'), ('Hears you up to', '20 m', '8 m', '12 m'), ('Sees you up to', '6 m', '14 m', '16 m'),
            ('Door of 1.2 m', 'no', 'yes', 'yes'), ('Weak wall', 'yes', 'no', 'no'), ('Under a bed', 'no', 'finds you', 'no'), ('Where', 'all floors', '1F + 2F', '2F + 3F')]
    for i, row in enumerate(rows):
        yy = y + 52 + i * 30
        if i: s.line(nx + 14, yy - 19, nx + 478, yy - 19, '#39434a')
        for x, t in zip(cols, row): s.text(x, yy, t, 13.5 if i else 14, (WIDE if not i else HIDEC if t in ('no', '-') else INK) if x != cols[0] else SOFTINK, bold=not i)
    s.text(nx + 16, y + 332, '* Doc charges in a straight line and cannot turn:', 12.5, INK); s.text(nx + 16, y + 350, '  step aside, and he hits the wall. You sprint 5.4,', 12.5, INK); s.text(nx + 16, y + 368, '  for 8 seconds. After that you need a corner.', 12.5, INK)

    s.panel(rx, y, rw, 200, 'D COLORS', 'skin, coffee and amber')
    for i, (c, a) in enumerate(((SKIN, 'Skin'), (VEIN, 'Coffee veins'), (AMBER, 'Amber light'), (COAT, 'White coat'), ('#6f9a97', "Brian's shirt"), ('#8fb0a8', "Bella's mask"))):
        x, yy = rx + 16 + (i % 3) * 182, y + 42 + (i // 3) * 82
        s.rect(x, yy, 40, 50, c, '#8796a1', 1, 'rx="4"'); s.text(x + 50, yy + 20, a, 12.5, INK); s.text(x + 50, yy + 39, c, 12.5, SOFTINK, bold=True)
    s.panel(rx, y + 211, rw, h - 211, 'E NOT THE MONSTER OF WAIPU')
    for i, l in enumerate(('Waipu: black, wet, one thing without a name.', 'Craben: three people you can still recognize,', 'by the glasses, the name tag and the bell.', 'What joins them is the virus from the coffee.', 'All three are designs of our own.')): s.text(rx + 16, y + 262 + i * 21, l, 13.5, INK if i < 4 else SOFTINK)
    s.save('05_monsters')


if __name__ == '__main__':
    sheet()
