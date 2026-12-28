#!/usr/bin/env python3
"""Draws docs/sketches/craben/06_dr_clara.svg: Fiona, Dr. Clara and the Mother, the last boss, and her fight in the sealed room."""
import math, random
from draw import Sheet, INK, SOFTINK, WIDE, NARROW, WEAKC, HIDEC
from monsters import Figure, spline, mix, lukas, shade_floor, AMBER, DARK

HAIR, FAIR, PALE, COAT, SOUL, RED, WOUND, BAND = '#1b161d', '#eed8c6', '#cdb9aa', '#ece9df', '#a8e4ff', '#c23238', '#8e2f2f', '#e6dcc6'


def lock(f, pts, w, col=HAIR, shine=True):
    """A strand of hair that ends in a point."""
    q = spline(pts, 8); n = len(q); a, b = [], []
    for i, (x, y) in enumerate(q):
        x0, y0 = q[max(0, i - 1)]; x1, y1 = q[min(n - 1, i + 1)]; l = math.hypot(x1 - x0, y1 - y0) or 1
        h = w * (1 - (i / (n - 1)) ** 1.6) + .002; a.append((x - (y1 - y0) / l * h, y + (x1 - x0) / l * h)); b.append((x + (y1 - y0) / l * h, y - (x1 - x0) / l * h))
    f.fill(a + b[::-1], col, '#08070a', .006)
    if shine: f.stroke([((p[0] * 2 + r[0]) / 3, (p[1] * 2 + r[1]) / 3) for p, r in list(zip(a, b))[2:int(n * .7)]], '#5a5363', max(.003, w * .16), .6)


def braid(f, pts, w0, w1):
    """Three strands wound into one, thick as a leg."""
    q = spline(pts, 40); path = [q[0]]; step = 0
    dist = [0]
    for a, b in zip(q, q[1:]): dist.append(dist[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    total, d, i, side, out = dist[-1], 0, 0, 1, []
    while d < total:
        while dist[i + 1] < d: i += 1
        t = d / total; w = w0 + (w1 - w0) * t; a = math.atan2(q[i + 1][1] - q[i][1], q[i + 1][0] - q[i][0]); out.append((q[i], a, w, side)); side = -side; d += w * .62
    for (x, y), a, w, s in out:
        cx, cy = x - math.sin(a) * w * .42 * s, y + math.cos(a) * w * .42 * s; turn = math.degrees(a) - s * 34
        f.oval((cx, cy), w * .92, w * .56, HAIR, turn, 1, '#08070a', .009)
        for k in (-.2, .12):
            r = math.radians(turn); ox, oy = -math.sin(r) * w * k, math.cos(r) * w * k
            f.stroke([(cx + ox - math.cos(r) * w * .6, cy + oy - math.sin(r) * w * .6), (cx + ox + math.cos(r) * w * .6, cy + oy + math.sin(r) * w * .6)], '#544d5e', w * .055, .8)
    return out


def tie(f, at, col=BAND):
    (x, y), a, w, _ = at
    p = lambda u, v: (x + math.cos(a) * u - math.sin(a) * v, y + math.sin(a) * u + math.cos(a) * v)
    for k in (-.5, 0, .5): f.stroke([p(k * w * .8 - .01, -w * .95), p(k * w * .8 + .012, w * .95)], col, w * .34); f.stroke([p(k * w * .8 + .01, -w * .9), p(k * w * .8 + .03, w * .9)], '#9a8f79', .004, .8)


def soul(f, p, r=.055):
    f.glow(p, r * 3.4, .8, 'soul'); f.oval(p, r, r * 1.12, '#dff5ff', 0, .95, '#7cc3e6', .006)
    for s in (-1, 1): f.stroke(spline([(p[0] + s * r * .4 - r * .2, p[1] + r * .06), (p[0] + s * r * .4, p[1] - r * .08), (p[0] + s * r * .4 + r * .2, p[1] + r * .06)]), '#3f7f9f', r * .11)     # asleep
    f.stroke(spline([(p[0] - r * .18, p[1] - r * .4), (p[0], p[1] - r * .5), (p[0] + r * .18, p[1] - r * .4)]), '#3f7f9f', r * .1)


def face(f, c, size, turn=0, who='clara', half=False):
    t = math.radians(turn)
    T = lambda x, y: (c[0] + (x * math.cos(t) - y * math.sin(t)) * size, c[1] + (x * math.sin(t) + y * math.cos(t)) * size)
    S = lambda pts, n=6, closed=True: spline([T(*p) for p in pts], n, closed)
    skin = {'clara': FAIR, 'fiona': PALE, 'mother': '#c4b2a6'}[who]; w = size * .035
    if half:                                                                                                                # the pretty face is only a shell
        q = [T(*p) for p in ((.03, .52), (-.05, .36), (.05, .24), (-.03, .10), (.06, -.02), (0, -.14), (.09, -.24), (.03, -.36), (.09, -.47))] + S([(.09, -.47), (.22, -.36), (.32, -.16), (.36, .12), (.27, .39), (.03, .52)], 6, False)
        f.fill(q, '#f6ebe1', '#4a3f3c', w * .8); f.inside(q); f.oval(T(.36, -.1), size * .12, size * .5, '#8f7d76', turn, .5, soft=True)
    else:
        jaw = .30 if who == 'clara' else .28
        q = S([(-.345, .12), (-.32, -.14), (-.21, -.37), (0, -.5), (.21, -.37), (.32, -.14), (.345, .12), (.27, .39), (0, .51), (-.27, .39)])
        f.fill(q, skin, w=w); f.inside(q); f.oval(T(.36, -.1), size * .16, size * .6, '#6d5247', turn, .5, soft=True)
        if who != 'clara':
            for s in (-1, 1): f.oval(T(s * .24, -.2), size * .07, size * .16, '#5b4038', turn - s * 20, .5, soft=True)          # hollow cheeks
    sides = (1,) if half else (-1, 1)
    for s in sides:
        x, y = s * .155, .03
        if who == 'clara' or half:
            e = S([(x - s * .085, y - .012), (x - s * .02, y + .04), (x + s * .05, y + .035), (x + s * .098, y + .018), (x + s * .04, y - .025), (x - s * .03, y - .03)]); f.fill(e, '#fbf7f2', 'none')
            f.oval(T(x + .005, y + .004), size * .034, size * .036, '#3a2419'); f.oval(T(x + .005, y + .004), size * .016, size * .018, '#0c0808'); f.oval(T(x - .008, y + .02), size * .009, size * .009, '#ffffff')
            f.stroke(S([(x - s * .09, y - .012), (x - s * .02, y + .044), (x + s * .05, y + .04), (x + s * .115, y + .035)], 6, False), '#1c1214', size * .022)
            f.stroke(S([(x - s * .09, y + .11), (x + s * .02, y + .145), (x + s * .125, y + .105)], 6, False), '#2a1c1c', size * .022)
            f.oval(T(s * .21, -.11), size * .07, size * .04, '#e39a8c', turn, .35, soft=True)
        else:
            h = .062 if who == 'mother' else .036
            f.oval(T(x, y - .03), size * .125, size * .11, '#6a4348', turn, .65)                                               # nights without sleep
            e = S([(x - .095, y), (x, y + h), (x + .095, y), (x, y - h)]); f.fill(e, '#f3cfc6', '#2a1517', size * .014); f.inside(e)
            for k in range(9):
                a = k * math.tau / 9 + .3; f.stroke([T(x + math.cos(a) * .1, y + math.sin(a) * .07), T(x + math.cos(a + .2) * .06, y + math.sin(a + .2) * .035), T(x + math.cos(a) * .035, y + math.sin(a) * .03)], RED, size * .009, .9)
            f.out(); r = .022 if who == 'mother' else .032
            f.oval(T(x, y + .004), size * r, size * r, '#1a0d0d')
            f.stroke(S([(x - s * .10, y + .13), (x, y + .12), (x + s * .11, y + .075)], 6, False), '#2a1c1c', size * .024)
            f.stroke(S([(x - s * .02, y - h), (x - s * .01, y - .17), (x + s * .02, y - .30)], 6, False), '#d9eef7', size * .02, .85)   # tears
    if not half: f.stroke(S([(.012, .02), (.03, -.09), (.045, -.125), (0, -.145), (-.035, -.128)], 6, False), mix(skin, '#4a2f28', .6), size * .016)
    if who == 'clara' and not half:
        f.fill(S([(-.10, -.262), (-.035, -.235), (0, -.245), (.035, -.235), (.10, -.262), (.04, -.315), (-.04, -.315)]), '#b5504f', w=size * .008); f.stroke(S([(-.115, -.255), (-.04, -.272), (.04, -.272), (.115, -.255)], 6, False), '#5d2224', size * .011)
    elif half:
        f.fill(S([(.03, -.24), (.07, -.24), (.135, -.262), (.075, -.315), (.04, -.315)]), '#b5504f', w=size * .008); f.stroke(S([(.03, -.272), (.08, -.27), (.15, -.25)], 6, False), '#5d2224', size * .011)
        for a in (((.02, .30), (.13, .27), (.19, .36)), ((.05, -.02), (.13, -.09), (.12, -.19), (.21, -.22)), ((.13, -.09), (.24, -.07))): f.stroke([T(*p) for p in a], '#4a3f3c', size * .009)
    elif who == 'fiona': f.stroke(S([(-.075, -.28), (0, -.268), (.075, -.285)], 6, False), '#6e3b38', size * .02)
    else:
        g = S([(-.27, -.13), (-.12, -.205), (.12, -.205), (.27, -.13), (.19, -.30), (0, -.385), (-.19, -.30)]); f.fill(g, '#2a0e12', w=size * .014); f.inside(g)
        for k in range(12): x = -.23 + k * .042; f.fill([T(x - .017, -.12), T(x + .017, -.12), T(x + .013, -.225 - .012 * math.sin(k)), T(x - .013, -.225)], '#e8dcc2', '#7a6a55', size * .005); f.fill([T(x - .015, -.40), T(x + .015, -.40), T(x + .011, -.30 - .035 * abs(k - 5.5) / 5.5 * -1), T(x - .011, -.30)], '#d8cbae', '#7a6a55', size * .005)
        f.out()
    f.out()
    return T


def hand(f, c, a0, size, col, out=1, wound=True):
    for i, (d, l) in enumerate(((-.42, .8), (-.14, 1.), (.12, 1.), (.38, .85))):
        a = a0 + d; f.limb([(c[0] + math.cos(a) * size * .3, c[1] + math.sin(a) * size * .3, size * .16), (c[0] + math.cos(a) * size * .75 * l, c[1] + math.sin(a) * size * .75 * l, size * .13), (c[0] + math.cos(a + .1 * out) * size * 1.3 * l, c[1] + math.sin(a + .1 * out) * size * 1.3 * l, size * .07)], col, grain=False, line=size * .07)
    f.oval(c, size * .42, size * .36, col, math.degrees(a0), 1, DARK, .007)
    if wound: f.stroke([(c[0] - size * .2, c[1] + size * .1), (c[0] + size * .22, c[1] - size * .06)], WOUND, size * .09); f.stroke([(c[0] - size * .1, c[1] - size * .16), (c[0] + size * .1, c[1] - size * .2)], WOUND, size * .06)


def fiona(f):
    shade_floor(f, .36)
    for s in (-1, 1):
        f.limb([(s * .075, .55, .055), (s * .075, .3, .046), (s * .07, .08, .032)], PALE, grain=False); f.fill(spline([(s * .07 - .05, .09), (s * .07 + .05, .09), (s * .09 + .055, .02), (s * .09 - .05, 0), (s * .07 - .055, .02)], 5, True), '#4a3b34', w=.009)
    for i in range(9): a = -.9 + i * .225; lock(f, [(a * .07, 1.58), (a * .2, 1.42), (a * .24 + f.r.uniform(-.03, .03), 1.2), (a * .28 + f.r.uniform(-.06, .06), 1.0 + f.r.uniform(-.06, .06))], .04)
    q = [(-.15, .98), (.15, .98), (.24, .40)] + f.rags([(.24, .40), (-.24, .40)], '', 9, .035) + [(-.24, .40)]; f.fill(q, '#5f5a4c', w=.012)                      # a skirt that was washed too often
    for x in (-.14, -.05, .05, .14): f.stroke([(x * .6, .95), (x * 1.35, .42)], '#3c382f', .01, .7)
    f.form([(-.17, .92), (-.165, 1.15), (-.205, 1.31), (-.09, 1.375), (.09, 1.375), (.205, 1.31), (.165, 1.15), (.17, .92), (0, .90)], '#7d6a72'); f.out()
    f.fill([(-.055, 1.38), (.055, 1.38), (0, 1.24)], PALE, w=.008); f.stroke([(0, 1.24), (0, .92)], '#4d4047', .01)
    for y in (1.18, 1.08, .98): f.oval((.015, y), .011, .011, '#cfc4b2', 0, 1, DARK, .004)
    f.fill([(.05, 1.02), (.135, 1.03), (.13, .94), (.055, .93)], '#93808a', w=.007); f.stroke([(.055, .985), (.13, 1.0)], '#cfc4b2', .006, 1, 'butt', '4 3')               # a patch
    f.limb([(0, 1.34, .043), (0, 1.44, .04)], mix(PALE, '#3b2a25', .3), grain=False)
    face(f, (0, 1.495), .235, 4, 'fiona')
    for x0, pts in ((-.0, ((0, 1.615), (-.085, 1.58), (-.105, 1.47), (-.10, 1.34), (-.15, 1.2))), (0, ((.0, 1.615), (.085, 1.59), (.11, 1.48), (.10, 1.35), (.16, 1.22))), (0, ((.02, 1.61), (-.05, 1.59), (-.06, 1.52), (-.085, 1.46)))): lock(f, list(pts), .036 if len(pts) > 4 else .014)
    f.fill(spline([(-.09, 1.52), (-.075, 1.605), (0, 1.635), (.075, 1.61), (.095, 1.53), (.06, 1.575), (0, 1.595), (-.055, 1.57)], 6, True), HAIR, w=.007)
    for i in range(9): a = .35 + i * .3; lock(f, [(math.cos(a) * .06, 1.56 + math.sin(a) * .055), (math.cos(a) * .105, 1.57 + math.sin(a) * .08), (math.cos(a) * .135, 1.55 + math.sin(a) * .085)], .011, shine=False)
    # Her son's shirt, held tight.
    for s in (-1, 1): f.limb([(s * .19, 1.27, .055), (s * .245, 1.07, .048), (s * .10, .985, .04)], '#7d6a72')
    f.fill(spline([(-.075, 1.12), (.07, 1.13), (.085, 1.0), (.065, .86), (-.05, .85), (-.085, .98)], 6, True), '#6fa3c4', w=.009); f.stroke([(-.07, 1.06), (.075, 1.07)], '#e8eef0', .015); f.stroke([(-.075, .99), (.078, 1.0)], '#e8eef0', .015); f.stroke([(-.065, .92), (.07, .93)], '#e8eef0', .015)
    hand(f, (.055, .985), math.pi - .1, .052, PALE); hand(f, (-.05, 1.03), .1, .052, PALE)


def clara(f):
    shade_floor(f, .36)
    q = [(-.115, 1.62), (.115, 1.62), (.19, 1.3), (.205, .98), (.12, .93), (0, .95), (-.12, .93), (-.205, .98), (-.19, 1.3)]; f.fill(spline(q, 6, True), HAIR, w=.01)
    for s in (-1, 1):
        f.limb([(s * .07, .58, .052), (s * .072, .34, .043), (s * .06, .10, .027)], '#3a3440', grain=False); f.fill(spline([(s * .06 - .036, .11), (s * .06 + .036, .11), (s * .07 + .04, .03), (s * .072, 0), (s * .07 - .04, .03)], 5, True), '#201b22', w=.008)
    f.fill([(-.15, .7), (.15, .7), (.14, .50), (-.14, .50)], '#3b4a5e', w=.01)
    coat = [(-.10, 1.49), (-.205, 1.44), (-.185, 1.25), (-.15, 1.08), (-.19, .85), (-.215, .58), (0, .565), (.215, .58), (.19, .85), (.15, 1.08), (.185, 1.25), (.205, 1.44), (.10, 1.49)]
    f.form(coat, COAT, smooth=False); f.out(); f.stroke([(.0, 1.28), (.0, .57)], '#8f8c82', .009)
    for y in (1.2, 1.08, .96, .84): f.oval((.022, y), .011, .011, '#c9c5b8', 0, 1, '#55524a', .004)
    f.fill([(-.075, 1.49), (.075, 1.49), (0, 1.29)], '#9db4c9', w=.008); f.fill([(-.04, 1.505), (.04, 1.505), (0, 1.42)], FAIR, w=.006)
    for s in (-1, 1): f.fill([(s * .06, 1.515), (s * .115, 1.46), (s * .10, 1.34), (s * .012, 1.27), (s * .055, 1.39)], '#faf8f1' if s < 0 else '#c9c6ba', w=.008)
    f.stroke(spline([(-.07, 1.50), (-.10, 1.36), (-.05, 1.25), (.02, 1.22)]), '#20242a', .015); f.stroke(spline([(.07, 1.50), (.10, 1.36), (.06, 1.27)]), '#20242a', .015); f.oval((.06, 1.255), .02, .02, '#c7ccd2', 0, 1, DARK, .006)
    f.fill([(-.155, 1.30), (-.085, 1.30), (-.085, 1.255), (-.155, 1.255)], '#f7f4ea', w=.006); f.stroke([(-.145, 1.288), (-.095, 1.288)], '#2f6fa8', .010); f.stroke([(-.145, 1.27), (-.105, 1.27)], '#55524a', .006)
    f.fill([(.08, .86), (.165, .87), (.175, .74), (.085, .73)], mix(COAT, '#8f8c82', .25), w=.007); f.stroke([(.12, .87), (.12, .92)], '#1d3b8a', .012)
    f.limb([(0, 1.47, .038), (0, 1.57, .036)], mix(FAIR, '#6d5247', .25), grain=False)
    face(f, (0, 1.645), .24, 0, 'clara')
    for s in (-1, 1): f.fill(spline([(0, 1.775), (s * .075, 1.755), (s * .108, 1.66), (s * .11, 1.5), (s * .145, 1.28), (s * .13, 1.12), (s * .095, 1.17), (s * .092, 1.4), (s * .083, 1.6), (s * .062, 1.70), (s * .01, 1.755)], 6, True), HAIR, w=.008); f.stroke(spline([(s * .04, 1.752), (s * .088, 1.70), (s * .1, 1.55), (s * .122, 1.3)]), '#6a6275', .010, .75); f.stroke(spline([(s * .105, 1.45), (s * .13, 1.28), (s * .118, 1.16)]), '#6a6275', .007, .6)
    # The coffee.
    f.limb([(.185, 1.40, .055), (.25, 1.18, .046), (.15, 1.06, .038)], mix(COAT, '#8f8c82', .25)); f.limb([(-.185, 1.40, .055), (-.255, 1.17, .046), (-.17, 1.09, .038)], COAT)
    f.fill([(-.26, 1.095), (.26, 1.095), (.24, 1.07), (-.24, 1.07)], '#aeb6bc', w=.008)
    for x in (-.17, -.055, .06, .175):
        f.fill([(x - .036, 1.165), (x + .036, 1.165), (x + .027, 1.097), (x - .027, 1.097)], '#f7f4ea', w=.007); f.oval((x, 1.165), .036, .010, '#4a2614', 0, 1, DARK, .006); f.stroke(spline([(x + .034, 1.15), (x + .058, 1.135), (x + .031, 1.112)]), '#f7f4ea', .010)
        f.stroke(spline([(x, 1.18), (x + .015, 1.215), (x - .01, 1.25), (x + .008, 1.29)]), AMBER if x == -.055 else '#ffffff', .010, .8 if x == -.055 else .45)
    f.glow((-.055, 1.17), .085, .9)
    for s in (-1, 1):                                                                                                       # bandaged fingers: she says she burned them
        for i in range(3): f.limb([(s * (.175 + i * .024), 1.075, .014), (s * (.172 + i * .024), 1.055 - .004, .013)], BAND if i != 1 else FAIR, grain=False)


def mother(f):
    f.oval((0, -.02), 1.75, .09, '#000000', 0, .6, soft=True)
    r = f.r
    # Hair up to the ceiling and along it.
    for i in range(46):
        a = math.pi * (-.12 + 1.24 * i / 45); l = r.uniform(.75, 1.25); x, y = math.cos(a), math.sin(a)
        ex, ey = x * l * 1.35, min(2.97, 2.32 + y * l * .75)
        lock(f, [(x * .09, 2.35 + y * .1), (x * l * .5, min(2.93, 2.38 + y * l * .48)), (ex * .8, min(2.96, ey + .05)), (ex + r.uniform(-.1, .1), ey - r.uniform(.05, .35))], r.uniform(.03, .055), mix(HAIR, '#000000', .25), i % 2 == 0)
    for i in range(22):
        s = -1 if i % 2 else 1; k = r.uniform(.12, .55); lock(f, [(s * .05, 2.4), (s * (k * .6 + .1), 2.1), (s * (k + .08), 1.6), (s * (k + .12), 1.1), (s * (k + r.uniform(-.1, .2)), r.uniform(.45, .9))], .045, mix(HAIR, '#000000', .15), i % 3 == 0)
    # Four braids carry her.
    back = [braid(f, [(s * .1, 1.35), (s * .55, 1.25), (s * .82, .75), (s * .72, .35), (s * .80, .05)], .12, .07) for s in (-1, 1)]
    for b in back: tie(f, b[-5])
    # Bare feet that do not reach the floor.
    for s in (-1, 1): f.limb([(s * .07, .62, .05), (s * .065, .42, .038), (s * .06, .30, .028)], '#b7a498', grain=False); f.fill(spline([(s * .06 - .03, .32), (s * .06 + .03, .32), (s * .055 + .03, .22), (s * .05 + .012, .13), (s * .05 - .015, .13), (s * .055 - .032, .22)], 5, True), '#b7a498', w=.008); f.stroke([(s * .05 - .012, .17), (s * .05 - .008, .14)], '#5b4038', .005); f.stroke([(s * .05 + .008, .17), (s * .05 + .006, .14)], '#5b4038', .005)
    # The coat has become a shroud.
    left, right = spline([(-.10, 2.06), (-.24, 1.98), (-.21, 1.68), (-.17, 1.38), (-.26, .95), (-.36, .55)], 7), spline([(.10, 2.06), (.24, 1.98), (.21, 1.68), (.17, 1.38), (.26, .95), (.36, .55)], 7)
    f.form(left + f.rags([(-.36, .55), (.36, .55)], '', 13, .15) + right[::-1], COAT, [(0, 1.45, .2, .2, 0, '#3a3440', .55), (.0, .5, .4, .12, 0, '#4a4038', .6)], smooth=False)
    for x0, x1 in ((-.12, -.28), (-.07, -.17), (-.02, -.06), (.04, .07), (.08, .18), (.12, .28)): f.stroke(spline([(x0, 1.33), ((x0 + x1) / 2, .95), (x1, .5)]), '#77736a', .012, .7)
    f.out()
    f.stroke([(0, 1.90), (0, 1.30)], '#8f8c82', .010)
    for y in (1.36, 1.27): f.oval((.02, y), .013, .013, '#c9c5b8', 0, 1, '#55524a', .004)
    for s in (-1, 1): f.fill([(s * .07, 2.09), (s * .14, 2.01), (s * .12, 1.86), (s * .015, 1.78), (s * .065, 1.93)], '#faf8f1' if s < 0 else '#b9b6aa', w=.009)
    front = [braid(f, [(s * .16, 1.42), (s * .85, 1.62), (s * 1.38, 1.15), (s * 1.30, .55), (s * 1.48, .06)], .135, .075) for s in (-1, 1)]
    for b in front: tie(f, b[-6]); tie(f, b[len(b) // 2], '#b9c9c4')
    # Arms of hair with fingers of scissors.
    for s in (-1, 1):
        arm = braid(f, [(s * .17, 1.96), (s * .60, 2.20), (s * 1.02, 2.02), (s * 1.32, 2.28)], .095, .055); tie(f, arm[-3])
        cx, cy = s * 1.33, 2.29
        for d in (-.75, -.3, .15, .6):
            a = (math.pi / 2 - s * .55) + d; e = (cx + math.cos(a) * .30, cy + math.sin(a) * .30); n = (-math.sin(a) * .016, math.cos(a) * .016)
            f.fill([(cx + n[0], cy + n[1]), (e[0], e[1]), (cx - n[0], cy - n[1])], '#c3ccd3', w=.007); f.stroke([(cx + n[0] * .3, cy + n[1] * .3), (cx + math.cos(a) * .24, cy + math.sin(a) * .24)], '#f4f8fa', .005)
        f.oval((cx, cy), .055, .055, HAIR, 0, 1, '#08070a', .009)
    # Neck and the two faces.
    f.limb([(0, 2.02, .062), (.01, 2.14, .045), (-.01, 2.26, .045)], mix('#c4b2a6', '#3b2a25', .25), grain=False)
    for y in (2.10, 2.15, 2.20): f.stroke([(-.04, y), (.045, y + .01)], '#6d5247', .006, .7)
    face(f, (-.01, 2.37), .32, 9, 'mother')
    for pts in (((-.02, 2.535), (-.12, 2.50), (-.165, 2.36), (-.15, 2.18), (-.21, 2.0)), ((-.03, 2.535), (-.08, 2.50), (-.10, 2.42), (-.13, 2.34)), ((.0, 2.54), (.12, 2.51), (.17, 2.38), (.17, 2.2), (.24, 2.02))): lock(f, list(pts), .05 if len(pts) > 4 else .016)
    f.fill(spline([(-.145, 2.38), (-.12, 2.51), (0, 2.57), (.10, 2.53), (.13, 2.42), (.07, 2.48), (-.02, 2.51), (-.10, 2.47)], 6, True), HAIR, w=.008)
    face(f, (.075, 2.335), .315, -17, 'clara', True)
    for x, y, t in ((.03, 2.12, .3), (.19, 2.09, 1.2), (.12, 2.02, 2.2)): f.fill([(x + math.cos(t + k * 2.1) * .022, y + math.sin(t + k * 2.1) * .02) for k in range(3)], '#f6ebe1', '#4a3f3c', .005)
    # The empty blanket.
    f.glow((-.02, 1.62), .42, .7, 'soul')
    f.limb([(.21, 1.92, .07), (.33, 1.62, .056), (.14, 1.47, .045)], mix(COAT, '#8f8c82', .3))
    f.fill(spline([(-.21, 1.66), (-.13, 1.76), (.0, 1.72), (.15, 1.60), (.185, 1.50), (.10, 1.44), (-.06, 1.46), (-.18, 1.54)], 7, True), '#7fb0cc', w=.011)
    for a in (((-.12, 1.52), (.0, 1.54), (.13, 1.47)), ((-.06, 1.72), (.04, 1.60), (.15, 1.56))): f.stroke(spline(a), '#e8eef0', .016, .9)
    f.fill(spline([(-.20, 1.655), (-.13, 1.745), (-.045, 1.70), (-.06, 1.60), (-.14, 1.57)], 6, True), '#0f1b26', w=.010); f.glow((-.125, 1.655), .10, .9, 'soul')
    f.limb([(-.21, 1.92, .07), (-.34, 1.62, .056), (-.18, 1.50, .045)], COAT)
    hand(f, (-.11, 1.49), .05, .085, '#c4b2a6'); hand(f, (.105, 1.455), math.pi - .15, .085, '#b09d91', -1)
    # Seven children.
    for x, y in ((-.62, 2.62), (.60, 2.66), (-1.02, 2.45), (1.0, 2.50), (-.52, 1.86), (.55, 1.86), (.30, 2.80)): f.stroke([(x, y + .13), (x, y + .05)], '#544d5e', .008); soul(f, (x, y))


def sheet():
    W, H = 1980, 1300
    s = Sheet(W, H, 'CRABEN HOSPITAL / DR. CLARA, THE LAST BOSS', 'FIONA, HER NEW FACE, AND WHAT IS BEHIND IT', 'Design sheet of Fiona, Dr. Clara and the Mother with the last fight in the sealed room.')
    s.o[:] = [o.replace(' / NORTH UP', '') for o in s.o]
    s.o.append('''<defs><filter id="soft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="9"/></filter>
<radialGradient id="amber"><stop offset="0" stop-color="#ffe2a0"/><stop offset=".25" stop-color="#ffb03a" stop-opacity=".75"/><stop offset="1" stop-color="#ff8a1a" stop-opacity="0"/></radialGradient>
<radialGradient id="soul"><stop offset="0" stop-color="#e9f9ff"/><stop offset=".3" stop-color="#a8e4ff" stop-opacity=".6"/><stop offset="1" stop-color="#4aa6d8" stop-opacity="0"/></radialGradient>
<radialGradient id="lamp" cx=".6" cy=".45" r=".75"><stop offset="0" stop-color="#7c7f92"/><stop offset=".5" stop-color="#454a5a"/><stop offset="1" stop-color="#171a22"/></radialGradient>
<clipPath id="stage"><rect x="26" y="78" width="1358" height="776"/></clipPath></defs>''')
    s.panel(14, 46, 1382, 820, 'A ONE WOMAN', 'lines every 0.5 m / the ceiling of the sealed room is at 3.0 m')
    k, ground = 242, 822
    s.o.append('<g clip-path="url(#stage)">'); s.rect(26, 78, 1358, 776, 'url(#lamp)')
    r = random.Random(3)
    for j in range(15):
        for i in range(-1, 15): s.rect(26 + i * 100 + (j % 2) * 50, ground - (j + 1) * 48.4, 98, 46.4, '#0d0f16', 'none', 0, f'fill-opacity="{r.uniform(.06, .22):.2f}"')
    s.rect(26, ground, 1358, 40, '#14161b'); s.rect(26, 78, 1358, ground - 3 * k - 78, '#0d1114')
    at = {'fiona': 162, 'clara': 372, 'mother': 846, 'lukas': 1300}
    s.o.append(f'<ellipse cx="{at["mother"]}" cy="{ground + 4}" rx="372" ry="13" fill="none" stroke="#ff5a78" stroke-width="3"/><ellipse cx="{at["mother"]}" cy="{ground + 4}" rx="330" ry="9" fill="none" stroke="#ff5a78" stroke-width="1.5"/>')
    for m in range(1, 7): s.line(70, ground - m * .5 * k, 1384, ground - m * .5 * k, '#dfe8ec', 1, 'stroke-opacity=".15"'); s.text(34, ground - m * .5 * k + (5 if m < 6 else 17), f'{m * .5:.1f}', 13, INK)
    s.line(26, ground - 3 * k, 1384, ground - 3 * k, WIDE, 3)
    lukas(Figure(s, at['lukas'], ground, k, 1, 9)); mother(Figure(s, at['mother'], ground, k, 1, 12)); fiona(Figure(s, at['fiona'], ground, k, 1, 3)); clara(Figure(s, at['clara'], ground, k, 1, 4))
    for x in (505, 1192):                                                                                                 # candles
        for d, h in ((0, 40), (17, 26), (-15, 20)): s.rect(x + d - 5, ground + 6 - h, 10, h, '#e6dcc6', '#0d0f12', 1.5); s.circle(x + d, ground - h, 26, 'url(#amber)'); s.path(f'M{x + d} {ground + 4 - h}q-6 -7 0 -16q6 9 0 16z', '#ffd77a')
    s.o.append('</g>')
    for x, y, a, b, c in ((at['fiona'], 384, 'FIONA', 'before', '1.63 m'), (at['clara'], 344, 'DR. CLARA', 'her new face', '1.77 m'), (at['mother'], 0, 'THE MOTHER', '', '2.6 m tall, 3.0 m wide, hair up to the ceiling'), (at['lukas'], 370, 'YOU', '', '1.8 m')):
        s.text(x, 850, c, 12.5, INK, 'middle', halo='#0d1114')
        if y: s.text(x, y, a, 19 if a != 'YOU' else 14, WIDE if a != 'YOU' else SOFTINK, 'middle', True, '#11151a'); s.text(x, y + 19, b, 12.5, INK, 'middle', halo='#11151a')
    s.text(480, 128, 'THE MOTHER', 19, WIDE, 'middle', True, '#11151a'); s.text(480, 147, 'when the face breaks', 12.5, INK, 'middle', halo='#11151a')
    s.path(f'M236 700h52m-9 -8l10 8l-10 8', 'none', WIDE, 3); s.path(f'M452 700h40m-9 -8l10 8l-10 8', 'none', WIDE, 3)

    rx, rw = 1406, W - 14 - 1406
    cards = [('FIONA', '"Please, somebody, my son."', 'NOBODY CAME', fiona, (0, 1.42), 400, 3,
              ['You see her only in old pictures', 'and notes. Her hands are wounded,', "she holds Aliebel's shirt."], 'WHAT IT TELLS YOU', 'She was not born a monster.', 'This hospital made her one.'),
             ('DR. CLARA', '"Coffee? You look so tired."', 'EVERY MIRROR SHOWS FIONA', clara, (0, 1.55), 400, 4,
              ['She walks with you and helps you,', 'and nothing seems wrong. But she', 'hums a lullaby, and her fingers', 'are always bandaged.'], 'HOW TO KNOW', 'Look at her in a mirror. And never', 'drink what she gives you.'),
             ('THE MOTHER', '"Quiet. You will wake him."', 'HER HAIR IS EVERYWHERE', mother, (.03, 2.30), 330, 12,
              ['The pretty face cracks, Fiona', 'laughs behind it. Hair carries', 'her and comes out of the vents.', 'Seven children glow in it.'], 'HOW TO SURVIVE', 'Knives do not kill her. Cut the', 'braids, then give her her son.')]
    y = 46
    for n, (name, guilt, power, draw, c, zoom, seed, text, head, e1, e2) in enumerate(cards):
        s.panel(rx, y, rw, 266)
        s.o.append(f'<clipPath id="face{n}"><rect x="{rx + 12}" y="{y + 12}" width="196" height="242"/></clipPath><g clip-path="url(#face{n})">'); s.rect(rx + 12, y + 12, 196, 242, 'url(#lamp)')
        draw(Figure(s, rx + 110 - c[0] * zoom, y + 133 + c[1] * zoom, zoom, 1, seed)); s.o.append('</g>'); s.rect(rx + 12, y + 12, 196, 242, 'none', '#8796a1')
        tx = rx + 224
        s.text(tx, y + 32, name, 18, WIDE, bold=True); s.text(tx, y + 53, guilt, 13.5, SOFTINK); s.text(tx, y + 80, power, 13.5, WEAKC, bold=True)
        for i, l in enumerate(text): s.text(tx, y + 102 + i * 19, l, 12.8, INK)
        s.text(tx, y + 198, head, 12.5, HIDEC, bold=True); s.text(tx, y + 217, e1, 12.8, INK); s.text(tx, y + 235, e2, 12.8, INK)
        y += 277

    y, h = 877, H - 14 - 877
    s.panel(14, y, 1000, h, 'B THE LAST FIGHT', 'in the sealed room, 10 x 10 m, seen from above, north up')
    P = 19
    def room(x, title):
        s.text(x, y + 56, title, 13.5, WIDE, bold=True); s.rect(x, y + 68, 10 * P, 10 * P, '#2a1026', '#a9b6c0', 5)
        s.circle(x + 5 * P, y + 68 + 5.4 * P, 2.2 * P, 'none', '#ff5a78', 1.6); s.rect(x + 3.8 * P, y + 68 + 8.75 * P, 2.4 * P, .9 * P, '#5b2440', '#c9a9bd', 1.2)
        s.line(x + 2 * P, y + 68, x + 3 * P, y + 68, NARROW, 6)
        for i in range(5): s.rect(x + 10 * P - 5, y + 68 + (3.9 + i * .44) * P, 10, 7, '#8a5a44', '#11151a', 1)
    def you(x, yy): s.circle(x, yy, 9, NARROW, '#11151a', 2)
    def she(x, yy): s.circle(x, yy, 15, '#11151a', WIDE, 2.5); s.text(x, yy + 5, 'M', 14, WIDE, 'middle', True)
    X = (34, 364, 694); cy = y + 68 + 5.4 * P
    room(X[0], '1 CUT THE FOUR BRAIDS'); room(X[1], '2 FOLLOW THE LIGHTS'); room(X[2], '3 GIVE HER HER SON')
    cx = X[0] + 5 * P
    for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)): s.path(f'M{cx} {cy}Q{cx + a * 48} {cy + b * 8} {cx + a * 66} {cy + b * 52}', 'none', '#0c0a0e', 9); s.path(f'M{cx} {cy}Q{cx + a * 48} {cy + b * 8} {cx + a * 66} {cy + b * 52}', 'none', '#6a6275', 2, 'stroke-dasharray="3 5"')
    she(cx, cy); you(cx - 58, cy + 24); s.path(f'M{cx - 72} {cy + 32}l14 14m0 -14l-14 14', 'none', WEAKC, 3)
    x0 = X[1]; s.rect(x0 + 3, y + 71, 10 * P - 6, 10 * P - 6, '#05060a', 'none', 0, 'fill-opacity=".72"')
    for i in range(7): a = i * .9; s.circle(x0 + 128 + math.cos(a) * 25, y + 122 + math.sin(a) * 21, 9, 'url(#soul)'); s.circle(x0 + 128 + math.cos(a) * 25, y + 122 + math.sin(a) * 21, 3, SOUL)
    she(x0 + 128, y + 122)
    for a, b in ((1.1, 1.3), (8.9, 1.3), (1.1, 8.2), (8.9, 8.2)): s.circle(x0 + a * P, y + 68 + b * P, 22, 'url(#amber)', 'none', 0, 'fill-opacity=".8"' if a < 5 else 'fill-opacity=".0"'); s.rect(x0 + a * P - 3, y + 68 + b * P - 5, 6, 10, '#e6dcc6')
    you(x0 + 48, y + 200); s.path(f'M{x0 + 60} {y + 196}Q{x0 + 120} {y + 190} {x0 + 154} {y + 218}', 'none', NARROW, 2, 'stroke-dasharray="5 4"')
    x0 = X[2]; she(x0 + 95, cy); s.circle(x0 + 95, cy, 40, 'url(#soul)', 'none', 0, 'fill-opacity=".5"'); you(x0 + 95, cy + 40); s.path(f'M{x0 + 95} {cy + 29}v-8', 'none', HIDEC, 3)
    for i in range(7): s.circle(x0 + 30 + i * 21, y + 96 + (i % 2) * 14, 10, 'url(#soul)'); s.circle(x0 + 30 + i * 21, y + 96 + (i % 2) * 14, 3, SOUL)
    s.path(f'M{x0 + 252} {y + 162}H{x0 + 212}m9 -7l-10 7l10 7', 'none', WIDE, 4); s.text(x0 + 256, y + 158, 'Doc', 12.5, WIDE, bold=True); s.text(x0 + 212, y + 192, 'opens the', 12, INK); s.text(x0 + 212, y + 208, 'bricked door', 12, INK)
    for x, ls in zip(X, (('Hair shuts the door behind you. Hide', 'behind the altar when the scissors', 'swing, then cut the braid that stands', 'still. Each one brings her lower.'),
                         ('She hangs at the ceiling in the dark.', 'You see her only by the children. Light', 'the four candles. Do not stay in one', 'place: her hair hears your steps.'),
                         ('She runs at you and laughs. Do not run,', "do not hit. Lay Aliebel's wristband in", 'the empty blanket. She stops, sits', 'down, and the seven lights go home.'))):
        for i, l in enumerate(ls): s.text(x, y + 284 + i * 19, l, 12.6, INK)
    s.text(34, y + 372, 'The wristband lies in the cold room (5). The hidden door opens only if you carry it.', 13, HIDEC); s.text(34, y + 393, 'Then the wall breaks: Doc comes, and through that hole you get out.', 13, SOFTINK)

    nx = 1025
    s.panel(nx, y, 371, h, 'C NUMBERS', 'proposal')
    rows = [('', 'CLARA', 'MOTHER'), ('Walks, m/s', '1.4', '1.8'), ('Hunts, m/s', '-', '4.6'), ('Hair reaches', '-', '4 m'), ('Hears steps', '-', '10 m'), ('Leaves the room', 'yes', 'no'), ('Braids', '-', '4 x 3 cuts'), ('Candles', '-', '4'), ('Checkpoint', '-', 'each part')]
    for i, row in enumerate(rows):
        yy = y + 56 + i * 32
        if i: s.line(nx + 14, yy - 20, nx + 357, yy - 20, '#39434a')
        for x, t in zip((nx + 16, nx + 170, nx + 258), row): s.text(x, yy, t, 13.5 if i else 14, WIDE if not i else SOFTINK if x == nx + 16 else INK, bold=not i)
    s.text(nx + 16, y + 352, 'Low-end phones: she is alone with you.', 12.5, SOFTINK); s.text(nx + 16, y + 371, 'Her hair is a few thick braids and flat', 12.5, SOFTINK); s.text(nx + 16, y + 390, 'pictures, no single hairs.', 12.5, SOFTINK)

    s.panel(rx, y, rw, 200, 'D COLORS', 'black hair, white coat, blue lights')
    for i, (c, a) in enumerate(((HAIR, 'Hair, dry'), (FAIR, "Clara's skin"), (COAT, 'White coat'), (SOUL, 'The children'), (RED, 'Bloodshot'), ('#7fb0cc', 'The blanket'))):
        x, yy = rx + 16 + (i % 3) * 182, y + 42 + (i // 3) * 78
        s.rect(x, yy, 40, 50, c, '#8796a1', 1, 'rx="4"'); s.text(x + 50, yy + 20, a, 12.5, INK); s.text(x + 50, yy + 39, c, 12.5, SOFTINK, bold=True)
    s.panel(rx, y + 211, rw, h - 211, 'E WHAT IS MINE, WHAT IS YOURS')
    for i, (l, c) in enumerate((('From your story: Fiona, her wounded hands, red', INK), ('eyes and laugh, the new face, the children, the', INK), ('demon, the ritual and the coffee.', INK), ('My ideas: the face that breaks, the hair, the', SOFTINK), ('empty blanket, the mirrors, the wristband, and', SOFTINK), ('that you win by giving, not by killing.', SOFTINK))): s.text(rx + 16, y + 258 + i * 22, l, 13.2, c)
    s.save('06_dr_clara')


if __name__ == '__main__':
    sheet()
