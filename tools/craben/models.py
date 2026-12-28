"""The furniture of Craben Hospital. Each function builds one thing at 0,0 that looks at +Z, w wide and d deep, as plan.py says."""
import math
import numpy as np
from shapes import Piece, turned, pitched, rolled


def legs(p, w, d, h, stuff='chrome', r=.016, inset=.05):
    for x in (-1, 1):
        for z in (-1, 1): p.tube((x * (w / 2 - inset), 0, z * (d / 2 - inset)), (x * (w / 2 - inset), h, z * (d / 2 - inset)), r, stuff, 6, '')


def wheels(p, w, d, inset=.07):
    for x in (-1, 1):
        for z in (-1, 1): p.tube((x * (w / 2 - inset) - .014, .05, z * (d / 2 - inset)), (x * (w / 2 - inset) + .014, .05, z * (d / 2 - inset)), .05, 'rubber', 8)


def bed(p, w, d, look='bed'):
    """The head is at -Z."""
    fine = look == 'fine'; h = .52
    p.box(0, h - .14, 0, w - .08, .06, d - .1, 'wood_dark' if fine else 'white')
    p.box(0, h - .08, .02, w - .06, .16, d - .14, 'linen'); p.box(0, h + .02, d * .14, w - .01, .075, d * .62, 'blanket' if not fine else 'velvet'); p.box(0, h + .022, -d * .175, w + .0, .082, .16, 'linen')
    for x in ((-w / 4 - .02, w / 4 + .02) if fine else (0,)): p.part(x, h + .085, -d / 2 + .3, pitched(-.12)).box(0, 0, 0, .62, .11, .4, 'linen')
    if fine:
        p.box(0, .1, -d / 2 + .05, w + .1, 1.05, .08, 'wood_dark'); p.box(0, .62, -d / 2 + .1, w - .2, .42, .04, 'vinyl_brown'); p.box(0, .1, d / 2 - .04, w + .04, .55, .07, 'wood_dark'); legs(p, w, d, .4, 'wood_dark', .035)
    else:
        for z, t in ((-d / 2 + .04, .98), (d / 2 - .04, .78)):
            p.path([(-w / 2 + .03, .1, z), (-w / 2 + .03, t, z), (w / 2 - .03, t, z), (w / 2 - .03, .1, z)], .019, 'white'); p.box(0, .52, z, w - .1, t - .6, .018, 'laminate')
        wheels(p, w, d, .05)
        for x in (-1, 1): p.path([(x * (w / 2 + .0), .48, -.5), (x * (w / 2 + .0), .82, -.45), (x * (w / 2 + .0), .82, .22), (x * (w / 2 + .0), .48, .27)], .012, 'chrome'); p.tube((x * w / 2, .65, -.48), (x * w / 2, .65, .25), .009, 'chrome', 5, '')


def gurney(p, w, d):
    p.box(0, .72, 0, w - .1, .05, d - .1, 'steel'); p.box(0, .77, 0, w - .14, .09, d - .16, 'vinyl_green'); p.part(0, .86, -d / 2 + .3, pitched(-.1)).box(0, 0, 0, w - .24, .08, .34, 'linen'); p.box(.03, .80, .25, w - .04, .07, d * .5, 'linen')
    for z in (-d / 2 + .3, d / 2 - .3): p.path([(-w / 2 + .08, .1, z), (-w / 2 + .08, .72, -z * .35), (w / 2 - .08, .72, -z * .35), (w / 2 - .08, .1, z)], .017, 'chrome')
    p.box(0, .28, 0, w - .2, .03, d - .6, 'steel'); wheels(p, w - .02, d - .46, .06)
    for x in (-1, 1): p.path([(x * (w / 2 - .02), .74, -.5), (x * (w / 2 - .02), 1.02, -.44), (x * (w / 2 - .02), 1.02, .44), (x * (w / 2 - .02), .74, .5)], .011, 'chrome')


def exam(p, w, d):
    p.box(0, .12, 0, w - .16, .52, d - .3, 'green', front='green'); p.box(0, .64, 0, w, .1, d, 'vinyl_brown'); p.part(0, .74, -d / 2 + .3, pitched(.22)).box(0, 0, 0, w - .04, .09, .56, 'vinyl_brown'); p.box(0, .742, .15, w * .7, .004, d * .7, 'paper')
    for k in range(3): p.box(w / 2 - .075, .2 + k * .15, 0, .015, .02, .3, 'chrome')


def optable(p, w, d):
    p.box(0, 0, 0, .62, .1, 1.0, 'steel'); p.box(0, .1, 0, .3, .62, .42, 'chrome'); p.box(0, .72, -.02, .6, .05, d - .1, 'steel'); p.box(0, .77, .3, .58, .08, d * .58, 'rubber'); p.part(0, .77, -d * .3, pitched(.12)).box(0, 0, 0, .56, .08, d * .28, 'rubber')
    p.box(.1, .85, .15, .66, .02, 1.0, 'linen'); p.quad(((.44, .30, .65), (.44, .30, -.35), (.44, .87, -.35), (.44, .87, .65)), 'linen', both=True)
    for x in (-1, 1): p.part(x * .52, .78, -.42, turned(-x * .35)).box(0, 0, 0, .5, .05, .14, 'rubber')
    # The lamp above it, on its arm.
    p.tube((0, 3.38, 0), (0, 2.75, 0), .035, 'white', 8, ''); p.tube((0, 2.78, 0), (.4, 2.52, 0), .028, 'white', 8, ''); p.part(.42, 2.34, .0, rolled(.12)).can(0, 0, 0, .46, .13, 'white', 16, .30); p.part(.42, 2.335, .0, rolled(.12)).can(0, 0, 0, .40, .012, 'lamp', 16, caps='a')


def desk(p, w, d):
    p.box(0, .72, 0, w, .04, d, 'laminate')
    if w > 1.2:
        for x in (-w / 2 + .24, w / 2 - .24): drawers(p.part(x, .06, 0), .44, .66, d - .08, 3, 'wood_light')
    else: legs(p, w, d, .72, 'steel', .02)
    p.box(0, .3, -d / 2 + .05, w - .1, .42, .02, 'wood_light')
    p.box(-w * .22, .76, -.02, .3, .012, .22, 'paper'); p.part(-w * .19, .772, .06, turned(.4)).box(0, 0, 0, .21, .006, .3, 'paper'); p.box(w * .3, .76, -d / 2 + .18, .32, .07, .24, 'files')
    # A lamp with a green shade, and a telephone.
    p.can(-w * .36, .76, -d / 2 + .17, .07, .02, 'brass', 10); p.tube((-w * .36, .78, -d / 2 + .17), (-w * .36, 1.1, -d / 2 + .17), .009, 'brass', 6, ''); p.tube((-w * .36 - .13, 1.12, -d / 2 + .19), (-w * .36 + .13, 1.12, -d / 2 + .19), .05, 'vinyl_green', 8)
    chair(p.part(.05, 0, d / 2 + .22, turned(math.pi + .25)))


def drawers(p, w, h, d, n, stuff, grip='chrome'):
    p.box(0, 0, 0, w, h, d, stuff)
    for k in range(n): y = .02 + k * (h - .02) / n; p.box(0, y, d / 2 + .006, w - .03, (h - .02) / n - .015, .014, stuff, 'k'); p.box(0, y + (h - .02) / n * .62, d / 2 + .022, w * .34, .016, .018, grip, 'k')


def chair(p, stuff='vinyl_brown'):
    p.box(0, .43, 0, .43, .05, .42, stuff); p.part(0, .58, -.2, pitched(-.14)).box(0, 0, 0, .42, .34, .035, stuff)
    for x in (-1, 1): p.path([(x * .19, 0, .19), (x * .19, .44, .17)], .011, 'chrome', 5); p.path([(x * .19, 0, -.22), (x * .19, .44, -.18), (x * .19, .94, -.25)], .011, 'chrome', 5)


def bench(p, w, d):
    """A row of seats on a bar."""
    n = max(2, round(w / .58)); s = w / n
    for i in range(n): x = -w / 2 + s * (i + .5); p.part(x, .40, .02, pitched(-.06)).box(0, 0, 0, s - .05, .045, .44, 'vinyl_red' if i % 5 != 3 else 'cream'); p.part(x, .52, -.2, pitched(-.2)).box(0, 0, 0, s - .05, .36, .035, 'vinyl_red' if i % 5 != 3 else 'cream')
    p.box(0, .32, -.02, w - .1, .05, .06, 'steel')
    for x in (-w / 2 + .3, w / 2 - .3): p.box(x, .04, 0, .05, .3, .05, 'steel'); p.box(x, 0, 0, .06, .04, .46, 'steel')


def sofa(p, w, d):
    s = 'velvet'; p.box(0, .1, .02, w - .1, .32, d - .1, s); p.part(0, .4, -d / 2 + .13, pitched(-.12)).box(0, 0, 0, w - .2, .46, .2, s)
    for x in (-1, 1): p.box(x * (w / 2 - .1), .1, .0, .2, .52, d - .04, s); p.tube((x * (w / 2 - .1), .62, -d / 2 + .03), (x * (w / 2 - .1), .62, d / 2 - .03), .105, s, 8)
    n = max(2, round(w / .85))
    for i in range(n): p.box(-w / 2 + .2 + (w - .4) * (i + .5) / n, .42, .05, (w - .4) / n - .02, .13, d - .3, s)
    legs(p, w, d, .1, 'wood_dark', .03)


def table(p, w, d):
    """Round, with chairs."""
    r = min(w, d) / 2; p.can(0, .72, 0, r, .035, 'wood_light' if r > .6 else 'wood_dark', 16, caps='ab'); p.can(0, .03, 0, .05, .69, 'chrome', 8, caps=''); p.can(0, 0, 0, .3, .035, 'steel', 12)
    for a in (.4, 2.2, 3.9, 5.3)[:4 if r > .6 else 2]: chair(p.part(math.sin(a) * (r + .18), 0, math.cos(a) * (r + .18), turned(a + math.pi)), 'vinyl_green')
    p.box(.1, .755, .05, .3, .02, .2, 'vinyl_red')


def counter(p, w, d, stuff='cream', top='laminate', h=.92):
    p.box(0, .08, -.01, w - .04, h - .12, d - .08, stuff); p.box(0, 0, -.03, w - .1, .08, d - .16, 'rubber'); p.box(0, h - .04, 0, w, .04, d, top)
    n = max(1, round(w / .55)); s = (w - .06) / n
    for i in range(n): x = -w / 2 + .03 + s * (i + .5); p.box(x, .11, d / 2 - .045, s - .02, h - .2, .016, stuff, 'k'); p.box(x + s * .36, h - .3, d / 2 - .03, .016, .14, .016, 'chrome', 'k')


def reception(p, w, d):
    """Staff sit behind it, at -Z."""
    p.box(0, 0, d / 2 - .16, w, 1.06, .2, 'wood_dark'); p.box(0, 1.06, d / 2 - .2, w + .1, .05, .42, 'wood_light'); p.box(0, .0, d / 2 - .04, w, .14, .05, 'brass')
    n = max(3, round(w / .62)); s = w / n
    for i in range(n): p.box(-w / 2 + s * (i + .5), .24, d / 2 - .05, s - .1, .68, .03, 'wood_light', 'k')
    for x in (-1, 1): p.box(x * (w / 2 - .1), 0, -.1, .2, 1.06, d - .3, 'wood_dark')
    p.box(0, .72, -.1, w - .4, .04, d - .4, 'laminate'); monitor_box(p.part(-w * .2, .76, -.1, turned(math.pi - .2))); p.box(w * .12, .76, -.06, .5, .03, .22, 'keys'); p.box(w * .3, .76, -.05, .34, .16, .26, 'files')
    p.can(w * .4, 1.11, d / 2 - .2, .04, .05, 'brass', 8); chair(p.part(-w * .1, 0, -d / 2 - .1, turned(.5)), 'vinyl_green')


def monitor_box(p, on=False):
    p.box(0, 0, 0, .34, .03, .3, 'cream'); p.box(0, .03, 0, .4, .33, .36, 'cream', front='rubber'); p.box(0, .06, .182, .32, .26, .006, 'screen' if on else 'glass_dark', 'k')


def panel(p, w, d):
    """Switchboard or console: screens above, knobs below."""
    p.box(0, 0, 0, w, .86, d, 'steel'); p.part(0, .86, .02, pitched(-.5)).box(0, 0, -.02, w - .02, .02, d * .9, 'green'); p.box(0, .86, -d / 2 + .09, w, .92, .18, 'steel')
    n = max(2, round(w / .5)); s = w / n
    for i in range(n):
        x = -w / 2 + s * (i + .5); p.box(x, 1.24, -d / 2 + .185, s - .1, .4, .02, 'rubber', 'k'); p.box(x, 1.28, -d / 2 + .198, s - .17, .32, .008, 'screen' if i % 3 == 1 else 'glass_dark', 'k')
        for k in range(3): p.can(x - .1 + k * .1, .93, -.02, .018, .05, 'rubber' if k else 'lamp_red' if i == 0 else 'brass', 8)
        p.box(x, .12, d / 2 + .005, s - .06, .6, .012, 'steel', 'k')


def shelf(p, w, d, what=None, h=2.0, both=False):
    frame = 'steel' if what != 'files' else 'wood_dark'
    for x in np.linspace(-w / 2 + .02, w / 2 - .02, max(2, round(w / 1.4) + 1)): p.box(x, 0, 0, .04, h, d, frame)
    n = 5; gap = (h - .1) / n
    for k in range(n + 1): p.box(0, .06 + k * gap, 0, w, .025, d, frame)
    if not both: p.box(0, .06, -d / 2 + .01, w, h - .1, .012, frame, 'kbtlr')
    r = np.random.default_rng(int(abs(p.at[0] * 31 + p.at[2] * 17)))
    for k in range(n):
        y = .085 + k * gap
        for side in ((1, -1) if both else (1,)):
            x = -w / 2 + .06
            while x < w / 2 - .2:
                l = min(r.uniform(.3, 1.0), w / 2 - .06 - x); kind = r.random(); dd = d * (.42 if both else .7)
                if kind < .24: x += l * .7; continue
                z = side * (d / 2 - .03 - dd / 2)
                if what in ('medicine', 'files') and kind < .85:
                    q = p.part(x + l / 2, y, z, turned(0 if side > 0 else math.pi)); a, b, t = -l / 2, l / 2, min(.29, gap - .05); u = r.random() * .5
                    c = [q.P(v) for v in ((a, 0, dd / 2), (b, 0, dd / 2), (b, t, dd / 2), (a, t, dd / 2))]; face_part(p.to, c, what, u, l, r.random() < .5); q.quad(((a, t * .8, dd / 2 - .01), (b, t * .8, dd / 2 - .01), (b, t * .8, -dd / 2), (a, t * .8, -dd / 2)), 'cardboard')
                elif kind < .93: p.box(x + l / 2, y, z, l * .86, min(.26, gap - .06), dd, 'cardboard' if kind > .5 else 'linen')
                else: p.can(x + .1, y, z, .07, .2, 'steel', 8)
                x += l + .02


def face_part(to, c, stuff, u, l, lower):
    """One row of the two in the picture."""
    from shapes import STUFF
    n = np.cross(c[1] - c[0], c[3] - c[0]); n /= np.linalg.norm(n); v0, v1 = (1.0 - .015, .54) if lower else (.485, .04)
    to.add(c, n, [(u, v0), (u + l / .62, v0), (u + l / .62, v1), (u, v1)], [(0, 0), (l, 0), (l, .3), (0, .3)], (l, .3, STUFF[stuff], 0))


def cabinet(p, w, d, h=1.95):
    """Glass doors above, drawers below."""
    p.box(0, 0, 0, w, h, d, 'white'); n = max(1, round(w / .85)); s = w / n
    for i in range(n):
        x = -w / 2 + s * (i + .5); p.box(x, .9, d / 2 + .004, s - .08, h - 1.0, .01, 'glass_dark', 'k')
        c = [p.P(v) for v in ((x - s / 2 + .08, 1.0, d / 2 + .011), (x + s / 2 - .08, 1.0, d / 2 + .011), (x + s / 2 - .08, 1.3, d / 2 + .011), (x - s / 2 + .08, 1.3, d / 2 + .011))]; face_part(p.to, c, 'medicine', i * .31, s - .16, i % 2 == 0)
        c = [p.P(v) for v in ((x - s / 2 + .08, 1.45, d / 2 + .011), (x + s / 2 - .08, 1.45, d / 2 + .011), (x + s / 2 - .08, 1.75, d / 2 + .011), (x - s / 2 + .08, 1.75, d / 2 + .011))]; face_part(p.to, c, 'medicine', i * .47 + .2, s - .16, i % 2 == 1)
        p.box(x, .9, d / 2 + .016, .03, h - 1.0, .012, 'white', 'k'); p.box(x + .04, 1.3, d / 2 + .028, .014, .14, .016, 'chrome', 'k')
        for k in range(3): p.box(x, .05 + k * .27, d / 2 + .006, s - .04, .25, .014, 'white', 'k'); p.box(x, .05 + k * .27 + .16, d / 2 + .022, .16, .014, .018, 'chrome', 'k')


def locker(p, w, d, h=1.9):
    n = max(1, round(w / .42)); s = w / n; p.box(0, 0, 0, w, h, d, 'green')
    for i in range(n):
        x = -w / 2 + s * (i + .5); p.box(x, .06, d / 2 + .006, s - .02, h - .1, .014, 'green', 'k'); p.box(x, h - .42, d / 2 + .015, s * .5, .16, .004, 'slats', 'k'); p.box(x + s * .32, h * .52, d / 2 + .022, .02, .1, .02, 'chrome', 'k'); p.box(x, h - .2, d / 2 + .015, .1, .05, .004, 'cream', 'k')


def basin(p, w, d):
    p.box(0, .1, -d / 2 + .02, w, .5, .04, 'steel'); n = max(1, round(w / .85)); s = w / n; p.box(0, .82, -d / 2 + .02, w, .5, .012, 'porcelain')
    for i in range(n):
        x = -w / 2 + s * (i + .5); b = min(.6, s - .06); p.box(x, .66, .0, b, .05, d - .06, 'porcelain'); p.box(x, .71, d / 2 - .06, b, .13, .05, 'porcelain'); p.box(x, .71, -d / 2 + .09, b, .15, .12, 'porcelain')
        for e in (-1, 1): p.box(x + e * (b / 2 - .025), .71, 0, .05, .13, d - .1, 'porcelain')
        p.can(x, .712, .02, .03, .004, 'chrome', 8); p.path([(x, .3, -d / 2 + .1), (x, .66, 0)], .025, 'chrome'); p.path([(x, .86, -d / 2 + .09), (x, 1.02, -d / 2 + .1), (x, 1.04, -d / 2 + .24), (x, .99, -d / 2 + .26)], .013, 'chrome')
        for e in (-1, 1): p.tube((x + e * .1, .86, -d / 2 + .1), (x + e * .1, .92, -d / 2 + .1), .022, 'chrome', 6)
        p.box(x, 1.32, -d / 2 + .015, b, .7, .012, 'glass_dark', 'k'); p.box(x, 1.30, -d / 2 + .012, b + .04, .74, .01, 'chrome', 'k')


def wc(p, w, d):
    """A stall, with half a wall on both sides and its door open."""
    f = d / 2 + .25
    for x in (-w / 2 - .02, w / 2 + .02): p.box(x, .15, .14, .03, 1.85, d + .25, 'green'); p.tube((x, 0, f), (x, .2, f), .02, 'chrome', 6, '')
    p.box(0, 2.0, f, w + .06, .06, .035, 'green'); p.part(-w / 2, .15, f, turned(-1.15)).box(.3, 0, 0, .62, 1.82, .025, 'green')
    p.box(0, 0, -.12, .22, .36, .34, 'porcelain'); p.can(0, .34, -.05, .2, .07, 'porcelain', 12, .22, ''); p.can(0, .4, -.05, .215, .02, 'rubber', 12); p.can(0, .405, -.05, .14, .018, 'coffee', 10); p.box(0, .45, -d / 2 + .1, .4, .34, .17, 'porcelain'); p.tube((0, .8, -d / 2 + .06), (0, 2.1, -d / 2 + .06), .014, 'chrome', 6, ''); p.box(0, 2.1, -d / 2 + .1, .4, .26, .18, 'white')


def cold(p, w, d):
    """Refrigerators."""
    n = max(1, round(w / .85)); s = w / n
    for i in range(n):
        x = -w / 2 + s * (i + .5); p.box(x, .06, 0, s - .03, 1.86, d, 'white'); p.box(x, 0, 0, s - .06, .06, d - .1, 'rubber'); lit = i % 2 == 0
        p.box(x, .2, d / 2 + .012, s - .07, 1.68, .024, 'white', 'k'); p.box(x, .52, d / 2 + .026, s - .2, 1.2, .006, 'glass_dark', 'k')
        for k in range(3):
            c = [p.P(v) for v in ((x - s / 2 + .12, .58 + k * .38, d / 2 + .031), (x + s / 2 - .12, .58 + k * .38, d / 2 + .031), (x + s / 2 - .12, .86 + k * .38, d / 2 + .031), (x - s / 2 + .12, .86 + k * .38, d / 2 + .031))]; face_part(p.to, c, 'medicine', k * .3 + i * .2, s - .24, k % 2 == 0)
        if lit: p.box(x, 1.735, d / 2 + .028, s - .2, .03, .012, 'lamp', 'k')
        p.box(x + s / 2 - .09, .9, d / 2 + .05, .025, .4, .04, 'chrome')


FREEZER_DOOR, FREEZER_WALL = 1.7, .14


def freezer(p, w, d):
    """The cold store of the kitchen: a room of steel, open in front. Its door is a thing of scripts/craben/freezer.gd."""
    t = FREEZER_WALL; H = 2.4; side = (w - FREEZER_DOOR) / 2
    for x in (-1, 1): p.box(x * (w / 2 - t / 2), 0, 0, t, H, d, 'white'); p.box(x * (FREEZER_DOOR / 2 + side / 2), 0, d / 2 - t / 2, side, H, t, 'white'); p.box(x * (FREEZER_DOOR / 2 + .03), 0, d / 2 + .01, .06, 2.16, .04, 'chrome')
    p.box(0, 0, -d / 2 + t / 2, w, H, t, 'white'); p.box(0, H, 0, w, .10, d, 'white'); p.box(0, 2.14, d / 2 - t / 2, FREEZER_DOOR, H - 2.14, t, 'white'); p.box(0, 0, 0, w - .3, .012, d - .3, 'steel')
    for k in range(9): p.box(-w / 2 + .5 + k * (w - 1) / 8, .02, -d / 2 + t + .01, .02, H - .1, .012, 'steel', 'k')
    p.tube((-w / 2 + .2, 2.2, -.35), (w / 2 - .2, 2.2, -.35), .02, 'chrome', 6, '')
    for x in (-2.1, -1.35, 1.3, 2.05): p.tube((x, 2.2, -.35), (x, 1.95, -.35), .008, 'chrome', 5, ''); p.can(x, 1.0, -.35, .13, .55, 'linen', 9, .19); p.can(x, 1.55, -.35, .19, .40, 'linen', 9, .04)
    for x in (-w / 2 + .5, w / 2 - .5): p.box(x, .012, -d / 2 + .5, .6, .4, .5, 'wood_light'); p.box(x, .412, -d / 2 + .5, .5, .3, .42, 'paper')
    p.box(0, 2.3, 0, .9, .06, .16, 'lamp', 'k')


def vending(p, w, d):
    p.box(0, 0, 0, w, 1.85, d, 'vinyl_brown'); p.box(0, 1.35, d / 2 + .006, w - .1, .42, .012, 'vinyl_red', 'k'); p.box(0, .62, d / 2 + .006, w - .1, .66, .012, 'glass_dark', 'k'); p.box(w * .3, .8, d / 2 + .014, .16, .32, .01, 'keys', 'k'); p.box(-.08, .3, d / 2 + .006, w * .5, .24, .012, 'rubber', 'k')
    for k in range(4): p.can(-w * .3 + k * .13, .66, d / 2 + .02, .035, .1, 'paper', 8)


def curtain(p, w, d):
    """On a rail, not all the way shut."""
    p.tube((-w / 2 - .1, 2.3, 0), (w / 2 + .1, 2.3, 0), .014, 'chrome', 6); stuff = 'curtain_green'; n = max(6, round(w * 5)); a = -w / 2
    for x in (-w / 2, w / 2): p.tube((x, 2.3, 0), (x, 3.38, 0), .008, 'chrome', 5, '')
    e = w / 2 - .25; pts = [(a + (e - a) * i / n, .055 * (1 if i % 2 else -1)) for i in range(n + 1)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]): p.quad(((x0, .28, z0), (x1, .28, z1), (x1, 2.27, z1 * .6), (x0, 2.27, z0 * .6)), stuff, both=True)


def plant(p, w, d):
    p.can(0, 0, 0, .2, .42, 'cream', 10, .27, ''); p.can(0, .36, 0, .25, .03, 'soil', 10); r = np.random.default_rng(int(abs(p.at[0] * 7 + p.at[2] * 13)))
    for i in range(11):
        a, l, up = i * 2.4 + r.uniform(-.3, .3), r.uniform(.38, .7), r.uniform(.5, 1.15); c, s = math.cos(a), math.sin(a); side = np.array([-s, 0, c]) * r.uniform(.05, .09); m = np.array([c * l * .45, .38 + up * .75, s * l * .45]); e = np.array([c * l, .38 + up * r.uniform(.25, .75), s * l]); b = np.array([0, .38, 0])
        p.quad((b - side * .4, b + side * .4, m + side, m - side), 'leaf', both=True); p.quad((m - side, m + side, e + side * .15, e - side * .15), 'leaf', both=True)


def safe(p, w, d):
    p.box(0, 0, 0, w, 1.1, d, 'steel'); p.box(0, .1, d / 2 + .02, w - .14, .9, .05, 'steel', 'k'); p.tube((0, .6, d / 2 + .04), (0, .6, d / 2 + .09), .07, 'brass', 12); p.tube((-.17, .45, d / 2 + .08), (.17, .45, d / 2 + .08), .014, 'chrome', 6); p.tube((0, .28, d / 2 + .08), (0, .62, d / 2 + .08), .014, 'chrome', 6)


def monitor(p, w, d):
    p.box(0, .1, 0, .5, .03, .5, 'steel'); p.box(0, .82, 0, .54, .03, .5, 'steel'); legs(p, .52, .5, .82, 'chrome', .014, .03); wheels(p, .52, .5, .04); p.box(0, .85, 0, .46, .36, .4, 'cream'); p.box(-.05, .92, .204, .3, .24, .008, 'screen' if p.at[0] > 26 else 'glass_dark', 'k')
    for k in range(3): p.tube((.17, .95 + k * .08, .2), (.17, .95 + k * .08, .22), .018, 'rubber', 8)
    p.box(0, .13, 0, .42, .3, .38, 'steel'); p.path([(-.2, .9, .2), (-.32, .5, .28), (-.3, .3, .1)], .006, 'rubber', 4)


def cart(p, w, d):
    for y in (.16, .5, .86): p.box(0, y, 0, w, .025, d, 'steel'); p.box(0, y + .02, d / 2 - .01, w, .04, .015, 'steel'); p.box(0, y + .02, -d / 2 + .01, w, .04, .015, 'steel')
    legs(p, w, d, .9, 'chrome', .012, .02); wheels(p, w, d, .04); p.path([(-w / 2, .88, -d / 2 + .06), (-w / 2 - .1, .98, -d / 2 + .06), (-w / 2 - .1, .98, d / 2 - .06), (-w / 2, .88, d / 2 - .06)], .011, 'chrome')
    p.box(-.05, .885, .1, .3, .06, .2, 'steel'); p.can(.12, .885, -.2, .04, .14, 'frosted', 8); p.can(.2, .885, -.1, .03, .1, 'brass', 8); p.box(0, .525, .0, .4, .14, .3, 'linen')


def xray(p, w, d):
    """The table with the tube above it on its rail."""
    p.box(0, .1, 0, w * .5, .6, d * .5, 'cream'); p.box(0, .7, 0, w, .06, d * .66, 'laminate'); p.box(0, .76, .0, w - .1, .06, d * .5, 'rubber'); p.box(-.2, .56, 0, .5, .1, d * .72, 'steel')
    for z in (-.5, .5): p.box(0, 3.28, z, 3.6, .1, .08, 'steel')
    p.box(.2, 3.16, 0, .5, .14, 1.2, 'steel'); p.can(.2, 1.95, 0, .07, 1.25, 'chrome', 10, caps=''); p.tube((-.12, 1.86, 0), (.52, 1.86, 0), .15, 'cream', 12); p.can(.2, 1.56, 0, .15, .2, 'steel', 4, .10); p.path([(.5, 1.9, .05), (.9, 2.3, .1), (.7, 2.9, .1), (.3, 3.2, .1)], .025, 'rubber'); p.box(.2, 1.72, .22, .34, .16, .06, 'cream', front='keys')


def stand(p, w, d):
    p.box(0, 0, 0, w * .8, .05, d, 'steel'); p.box(0, .05, -d / 2 + .08, .1, 2.1, .1, 'steel'); p.box(0, 1.0, .03, .62, .74, .12, 'cream'); p.box(0, 1.05, .093, .5, .62, .008, 'rubber', 'k')


def hoist(p, w, d):
    p.box(0, 0, 0, w, 2.3, d, 'steel'); p.box(0, .8, d / 2 + .01, w - .24, .84, .02, 'rubber', 'k'); p.box(0, 1.25, d / 2 + .025, w - .24, .4, .02, 'steel', 'k'); p.box(w / 2 - .07, 1.2, d / 2 + .02, .07, .2, .03, 'keys', 'k')


def chute(p, w, d):
    p.box(0, 0, 0, w, 3.36, d, 'steel'); p.part(0, .9, d / 2 + .02, pitched(.10)).box(0, 0, 0, .62, .62, .04, 'white'); p.box(0, 1.46, d / 2 + .06, .3, .025, .04, 'chrome'); p.box(0, 1.62, d / 2 + .01, .5, .12, .012, 'cream', 'k')


def phone(p, w, d):
    p.box(0, 1.0, -d / 2 + .1, .3, .5, .2, 'rubber'); p.box(.03, 1.12, -d / 2 + .205, .14, .16, .012, 'keys', 'k'); p.box(.03, 1.32, -d / 2 + .205, .16, .07, .012, 'chrome', 'k'); p.box(-.1, 1.14, -d / 2 + .23, .05, .24, .05, 'rubber'); p.box(0, .82, -d / 2 + .14, .5, .03, .28, 'steel'); p.path([(-.1, 1.14, -d / 2 + .24), (-.16, .8, -d / 2 + .3), (-.02, .86, -d / 2 + .25), (.0, 1.0, -d / 2 + .18)], .008, 'chrome', 5)
    for x in (-.3, .3): p.box(x, .8, -d / 2 + .16, .03, 1.1, .32, 'cream')


def grate(p, w, d):
    p.box(0, 0, 0, w, .05, d, 'concrete')
    for i in range(8): p.box(-w / 2 + .15 + i * (w - .3) / 7, .05, 0, .035, .03, d - .16, 'steel')
    for z in (-1, 1): p.box(0, .05, z * (d / 2 - .06), w, .05, .1, 'steel')


def tree(p, w, d):
    """Bare, in a round bed of stone."""
    n = 14
    for i in range(n):
        a, b = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n; q = p.part(math.sin((a + b) / 2) * 1.15, 0, math.cos((a + b) / 2) * 1.15, turned((a + b) / 2)); q.box(0, 0, 0, .54, .42, .26, 'concrete')
    p.can(0, 0, 0, 1.05, .34, 'soil', 14); r = np.random.default_rng(8)
    def grow(at, way, l, rad, deep):
        end = at + way * l; p.tube(at, end, rad, 'bark', 7 if deep < 2 else 5, '', rad * .68)
        if deep >= 4: return
        for k in range(2 if deep else 3):
            a = r.uniform(0, 6.28); t = way + np.array([math.cos(a), r.uniform(-.1, .35), math.sin(a)]) * r.uniform(.45, .85); grow(end - way * l * r.uniform(0, .18), t / np.linalg.norm(t), l * r.uniform(.62, .86), rad * .62, deep + 1)
    grow(np.array([0, .3, 0]), np.array([.06, .99, .04]), 1.7, .2, 0)


# ---------------------------------------------------------------- small things
def wheelchair(p, over=False):
    if over: p = p.part(0, .3, 0, rolled(1.45))
    for x in (-1, 1):
        for i in range(14): a, b = i * 2 * math.pi / 14, (i + 1) * 2 * math.pi / 14; p.tube((x * .29, .3 + .29 * math.sin(a), -.08 + .29 * math.cos(a)), (x * .29, .3 + .29 * math.sin(b), -.08 + .29 * math.cos(b)), .015, 'rubber', 5, '')
        for i in range(6): a = i * math.pi / 3; p.tube((x * .29, .3, -.08), (x * .29, .3 + .28 * math.sin(a), -.08 + .28 * math.cos(a)), .004, 'chrome', 4, '')
        p.tube((x * .24, .08, .33), (x * .27, .08, .33), .08, 'rubber', 8); p.path([(x * .24, .12, .33), (x * .24, .46, .3), (x * .24, .46, -.2), (x * .24, .95, -.27), (x * .24, .95, -.4)], .012, 'chrome'); p.path([(x * .24, .46, .2), (x * .24, .7, .2), (x * .24, .7, -.22)], .011, 'chrome'); p.box(x * .24, .7, 0, .05, .03, .34, 'rubber'); p.box(x * .13, .1, .46, .16, .015, .16, 'steel')
    p.box(0, .46, .03, .46, .03, .42, 'vinyl_green'); p.part(0, .5, -.22, pitched(-.12)).box(0, 0, 0, .46, .42, .02, 'vinyl_green')


def drip(p, over=False):
    if over: p = p.part(0, .06, 0, pitched(math.pi / 2 - .02))
    for i in range(5): a = i * 2 * math.pi / 5; p.tube((0, .1, 0), (.27 * math.sin(a), .05, .27 * math.cos(a)), .012, 'chrome', 5, ''); p.ball(.27 * math.sin(a), .03, .27 * math.cos(a), .03, 'rubber', 6)
    p.tube((0, .08, 0), (0, 1.95, 0), .013, 'chrome', 6); p.path([(-.14, 1.9, 0), (0, 1.95, 0), (.14, 1.9, 0)], .008, 'chrome', 5); p.box(.14, 1.6, 0, .13, .24, .04, 'coffee'); p.path([(.14, 1.6, 0), (.12, 1.3, .06), (.03, 1.1, .1), (.1, .8, .12)], .005, 'coffee', 4)


def cup(p, over=False):
    if over: p = p.part(0, .037, 0, pitched(math.pi / 2))
    p.can(0, 0, 0, .032, .09, 'porcelain', 9, .04, 'a'); p.can(0, .07, 0, .034, .004, 'coffee', 9); p.path([(.036, .07, 0), (.066, .06, 0), (.062, .025, 0), (.034, .02, 0)], .005, 'porcelain', 4)


def bin_(p, over=False):
    if over: p = p.part(0, .17, 0, pitched(math.pi / 2)); p.box(.05, .3, .1, .2, .2, .15, 'paper')
    p.can(0, 0, 0, .14, .42, 'steel', 10, .17, 'a'); p.can(0, .36, 0, .15, .03, 'paper', 8)


def blanket(p):
    r = np.random.default_rng(int(abs(p.at[0] * 5 + p.at[2] * 11))); n = 6; h = np.pad(r.uniform(.03, .16, (n - 1, n - 1)), 1); g = [[(-.55 + 1.1 * i / n + r.uniform(-.05, .05), h[k][i], -.4 + .8 * k / n + r.uniform(-.05, .05)) for i in range(n + 1)] for k in range(n + 1)]
    for k in range(n):
        for i in range(n): p.quad((g[k + 1][i], g[k + 1][i + 1], g[k][i + 1], g[k][i]), 'blanket' if i < 4 else 'linen')


def extinguisher(p):
    p.can(0, -.25, .1, .07, .42, 'vinyl_red', 10); p.can(0, .17, .1, .03, .06, 'rubber', 8); p.path([(0, .2, .1), (.1, .14, .12), (.1, -.12, .12)], .012, 'rubber', 5); p.box(0, -.05, .02, .1, .08, .04, 'steel')


def box(p): p.box(0, 0, 0, .46, .4, .36, 'cardboard'); p.box(0, .4, 0, .06, .003, .36, 'cream', 'blr')


def tube_lamp(p, state, light, high):
    """Along X, under the ceiling at y 0. One end can hang down."""
    q = p if state != 'hang' else p.part(-.6, -.04, 0, rolled(-.62)).part(.6, .04, 0)
    q.box(0, -.07, 0, 1.26, .07, .24, 'white', 't'); on = state == 'on'
    for z in (-.06, .06): q.to = light if on else p.to; q.tube((-.58, -.095, z), (.58, -.095, z), .019, 'lamp' if on else 'lamp_off', 6, ''); q.to = p.to
    for x in (-.59, .59): q.box(x, -.115, 0, .025, .05, .2, 'white')
    if state == 'hang': p.path([(.55, 0, 0), (.52, -.3, .03), (.44, -.62, 0)], .006, 'rubber', 4); p.path([(.6, 0, .04), (.66, -.2, .06), (.6, -.45, .02)], .005, 'lamp_red', 4)


def shade(p, on, light):
    p.tube((0, 0, 0), (0, -.42, 0), .012, 'brass', 6, ''); p.can(0, -.03, 0, .07, .03, 'brass', 10, caps='a'); q = p.part(0, 0, 0); q.to = light if on else p.to; q.can(0, -.68, 0, .24, .24, 'lamp' if on else 'lamp_off', 14, .15, 'a'); p.can(0, -.45, 0, .17, .03, 'brass', 14, caps='ab')


# ---------------------------------------------------------------- the basement
def gas(p, w, d):
    """Two bottles of oxygen on a chain."""
    for x, c in ((-w / 4 - .01, 'green'), (w / 4 + .01, 'white')) if w > .6 else ((0, 'green'),): p.can(x, 0, 0, .13, 1.25, c, 10, caps='b'); p.ball(x, 1.25, 0, .13, c, 8, .7); p.can(x, 1.32, 0, .035, .13, 'brass', 8); p.tube((x - .07, 1.42, 0), (x + .07, 1.42, 0), .02, 'brass', 6)
    p.box(0, .8, -d / 2 + .02, w, .05, .03, 'steel')


def crate(p, w, d, h=.8):
    p.box(0, 0, 0, w - .06, h, d - .06, 'wood_light')
    for y in (.02, h / 2 - .05, h - .11):
        for z in (-1, 1): p.box(0, y, z * (d / 2 - .02), w, .1, .03, 'wood_dark')
        for x in (-1, 1): p.box(x * (w / 2 - .02), y, 0, .03, .1, d, 'wood_dark')
    p.box(w * .1, h, 0, .4, .3, .36, 'cardboard')


def stove(p, w, d):
    """A row of gas rings with ovens below, and a pot that nobody took off."""
    p.box(0, .06, 0, w, .82, d, 'steel'); p.box(0, .88, -.02, w, .03, d - .04, 'rubber'); p.box(0, .88, -d / 2 + .03, w, .3, .05, 'chrome'); n = max(2, round(w / .62)); s = w / n
    for i in range(n):
        x = -w / 2 + s * (i + .5); p.can(x, .905, .0, .17, .03, 'steel', 10, caps='b')
        if i % 2 == 0: p.box(x + s / 2, .16, d / 2 + .008, s * 2 - .1, .5, .016, 'steel', 'k'); p.tube((x, .6, d / 2 + .05), (x + s, .6, d / 2 + .05), .013, 'chrome', 6)
        p.tube((x, .79, d / 2), (x, .79, d / 2 + .035), .03, 'rubber', 8)
    for i, r, h in ((1, .17, .26), (max(2, n - 3), .2, .2)): x = -w / 2 + s * (i + .5); p.can(x, .935, 0, r, h, 'steel', 12, caps=''); p.can(x, .935 + h * .8, 0, r - .01, .01, 'coffee', 12); p.tube((x - r - .06, .935 + h * .8, 0), (x + r + .06, .935 + h * .8, 0), .012, 'chrome', 6)


def boiler(p, w, d):
    """Lying on two feet, with a fire door."""
    r = min(w, d) / 2 - .12; y = r + .28
    for z in (-1, 1): p.box(0, 0, z * (d / 2 - .45), w - .5, .7, .3, 'concrete')
    p.tube((0, y, -d / 2 + .1), (0, y, d / 2 - .12), r, 'steel', 16); p.tube((0, y, d / 2 - .13), (0, y, d / 2 - .06), r - .1, 'rubber', 16)
    for z in (-d / 2 + .3, 0, d / 2 - .3): p.tube((0, y, z - .03), (0, y, z + .03), r + .02, 'steel', 16)
    p.box(0, y - .62, d / 2 - .05, .56, .44, .06, 'steel', 'k'); p.box(0, y - .5, d / 2 - .015, .36, .06, .02, 'lamp_off', 'k'); p.tube((.2, y - .44, d / 2 - .02), (.34, y - .44, d / 2 + .05), .016, 'chrome', 6)
    for x in (-.36, .36): p.tube((x, y + .34, d / 2 - .08), (x, y + .34, d / 2 - .01), .12, 'brass', 12); p.tube((x, y + .34, d / 2 - .012), (x, y + .34, d / 2 - .004), .10, 'paper', 12)
    p.path([(0, y + r - .02, 0), (0, 2.72, 0), (0, 2.72, -d / 2)], .09, 'cream', 8); p.tube((-.5, y + r * .82, -.4), (-.5, 2.98, -.4), .13, 'steel', 8, '')


def pipe(p, w, d):
    """Pipes along the floor, one thick and one thin, with flanges and wheels."""
    p.tube((-w / 2, .42, 0), (w / 2, .42, 0), .19, 'steel', 10); p.tube((-w / 2, .82, -.08), (w / 2, .82, -.08), .07, 'cream', 8); n = max(2, round(w / 1.6))
    for i in range(n + 1): x = -w / 2 + .05 + i * (w - .1) / n; p.tube((x - .03, .42, 0), (x + .03, .42, 0), .25, 'steel', 10); p.box(x, 0, 0, .1, .26, .3, 'concrete')
    for i in range(n): x = -w / 2 + (i + .5) * w / n; p.can(x, .58, 0, .035, .2, 'brass', 8); p.tube((x, .42, .1), (x, .42, .24), .03, 'brass', 6)
    for x in (-w / 2 + .2, w / 2 - .2): p.path([(x, .42, 0), (x, .42, -d / 2 + .05), (x, 2.98, -d / 2 + .05)], .11, 'steel', 8)


def engine(p, w, d):
    """The generator: a diesel on the left, the dynamo on the right. The crank and the fuse are on its front."""
    p.box(0, 0, 0, w, .22, d, 'concrete'); p.box(-w * .18, .22, 0, w * .56, .72, d * .56, 'green'); p.box(-w * .18, .94, 0, w * .5, .34, d * .4, 'green')
    for i in range(6): x = -w * .4 + i * w * .088; p.box(x, 1.28, 0, .30, .16, .44, 'steel'); p.can(x, 1.44, 0, .05, .07, 'brass', 8); p.path([(x, 1.38, -.2), (x, 1.5, -.34), (x, 1.5, -.42)], .035, 'steel')
    p.tube((-w * .44, 1.5, -.44), (w * .1, 1.5, -.44), .11, 'steel', 10); p.path([(w * .06, 1.5, -.44), (w * .06, 2.98, -.44)], .12, 'steel', 8)
    p.tube((w * .13, .98, 0), (w * .2, .98, 0), .72, 'rubber', 18); p.tube((w * .2, .98, 0), (w * .44, .98, 0), .6, 'cream', 16); p.tube((w * .44, .98, 0), (w * .47, .98, 0), .5, 'steel', 16); p.box(w * .32, .22, 0, w * .2, .3, .9, 'steel')
    for i in range(5): p.tube((w * (.22 + i * .05), .98, 0), (w * (.225 + i * .05), .98, 0), .625, 'steel', 16)
    p.box(-w * .46, .3, 0, .16, 1.0, 1.0, 'steel', front=None); p.box(-w * .47, .4, 0, .16, .8, .84, 'slats')
    p.box(.0, .22, d / 2 - .28, 1.5, 1.05, .2, 'steel'); p.box(.0, 1.27, d / 2 - .28, 1.56, .04, .26, 'steel')
    for x in (-.55, -.32): p.tube((x, 1.08, d / 2 - .19), (x, 1.08, d / 2 - .165), .085, 'brass', 12); p.tube((x, 1.08, d / 2 - .166), (x, 1.08, d / 2 - .16), .07, 'paper', 12)


def tank(p, w, d):
    r = min(w, d) / 2 - .04; h = 2.3 if r > 1 else 1.7; p.can(0, .12, 0, r, h - .12, 'steel', 18, caps='b'); p.can(0, 0, 0, r - .1, .12, 'concrete', 16, caps=''); p.can(0, h, 0, r * .3, .06, 'steel', 12)
    for y in (.4, h / 2, h - .3): p.can(0, y, 0, r + .015, .05, 'steel', 18, caps='')
    p.path([(r * .5, h, 0), (r * .5, 2.98, 0)], .07, 'cream', 8); p.box(0, h * .55, r + .005, .5, .34, .012, 'cream', 'k')
    for x in (-.16, .16): p.tube((x + r * .5, .3, r * .87), (x + r * .5, h, r * .87), .014, 'chrome', 5, '')
    for k in range(round((h - .4) / .28)): p.tube((r * .5 - .16, .4 + k * .28, r * .87), (r * .5 + .16, .4 + k * .28, r * .87), .012, 'chrome', 5, '')


def bier(p, w, d):
    """For the last goodbye: a trolley with a cloth down to the floor."""
    p.box(0, .02, 0, w - .06, .74, d - .06, 'curtain_wine'); p.box(0, .76, 0, w, .05, d, 'velvet'); p.box(0, .81, -d / 2 + .28, .5, .08, .34, 'linen')
    for x in (-1, 1): p.can(x * (w / 2 + .35), 0, -d / 2 + .2, .13, .03, 'brass', 10); p.can(x * (w / 2 + .35), .03, -d / 2 + .2, .016, 1.1, 'brass', 6, caps=''); p.can(x * (w / 2 + .35), 1.13, -d / 2 + .2, .07, .02, 'brass', 10); p.can(x * (w / 2 + .35), 1.15, -d / 2 + .2, .03, .16, 'porcelain', 8)


def cross(p, w, d):
    p.box(0, .9, -d / 2 + .04, .12, 1.5, .06, 'wood_dark'); p.box(0, 1.85, -d / 2 + .04, .8, .12, .06, 'wood_dark'); p.box(0, 0, 0, w, .85, d, 'wood_dark'); p.box(0, .85, .02, w + .1, .04, d + .06, 'linen')
    for x in (-.4, .4): p.can(x, .89, 0, .04, .14, 'porcelain', 8)


def drawer_of_dead(p, w, d):
    """Two steel doors, one above the other. Nine of ten have a name."""
    p.box(0, 0, 0, w, 2.0, d, 'white')
    for y in (.1, 1.05): p.box(0, y, d / 2 + .012, w - .08, .86, .024, 'steel', 'k'); p.box(0, y + .1, d / 2 + .03, w - .3, .66, .012, 'chrome', 'k'); p.box(-w / 2 + .2, y + .36, d / 2 + .06, .05, .24, .05, 'steel'); p.box(w * .2, y + .62, d / 2 + .038, .2, .1, .006, 'paper', 'k')


def slab(p, w, d):
    """The table where they looked for the reason."""
    p.box(0, 0, 0, .5, .72, 1.1, 'porcelain'); p.box(0, .72, 0, w, .08, d, 'chrome')
    for x in (-1, 1): p.box(x * (w / 2 - .02), .8, 0, .04, .06, d, 'chrome')
    for z in (-1, 1): p.box(0, .8, z * (d / 2 - .02), w, .06, .04, 'chrome')
    p.can(0, .802, d * .36, .05, .006, 'rubber', 8); p.path([(w * .2, .8, -d / 2 + .06), (w * .2, 1.2, -d / 2 + .06), (0, 1.24, -d / 2 + .16)], .014, 'chrome')
    p.tube((0, 2.98, 0), (0, 2.4, 0), .03, 'white', 8, ''); p.can(0, 2.22, 0, .36, .16, 'white', 14, .16); p.can(0, 2.21, 0, .30, .012, 'lamp', 14, caps='a')


def scale(p, w, d):
    p.box(0, 0, 0, .5, .8, .4, 'white'); p.box(0, .8, 0, .56, .03, .46, 'steel'); p.can(0, .83, -.06, .03, .62, 'steel', 8); p.tube((0, 1.5, -.1), (0, 1.5, 0), .16, 'cream', 14); p.tube((0, 1.5, .001), (0, 1.5, .006), .13, 'paper', 14); p.can(0, .92, .1, .1, .05, 'chrome', 12, .16, 'a')


def coffin(p, w, d, h=.5):
    p.box(0, 0, 0, w, h * .72, d, 'wood_dark'); p.box(0, h * .72, 0, w - .06, h * .16, d - .08, 'wood_dark'); p.box(0, h * .88, 0, w - .3, h * .08, d - .3, 'wood_dark')
    for x in (-w * .3, 0, w * .3): p.tube((x - .1, h * .4, d / 2 + .03), (x + .1, h * .4, d / 2 + .03), .012, 'brass', 6)


def hearse(p, w, d):
    """The long black car. It looks at +Z."""
    p.box(0, .34, 0, w - .24, .52, d, 'rubber'); p.box(0, .86, -.62, w - .38, .62, d - 2.1, 'rubber'); p.box(0, .86, d / 2 - .62, w - .34, .08, 1.2, 'rubber')
    p.part(0, .86, d / 2 - 1.48, pitched(-.55)).box(0, 0, 0, w - .46, .7, .03, 'glass_dark')
    for x in (-1, 1):
        for z, l in ((-d * .30, 1.3), (-d * .02, 1.0), (d * .16, .55)): p.box(x * (w / 2 - .185), .98, z, .012, .4, l, 'glass_dark')
        p.box(x * (w / 2 - .115), .58, 0, .014, .04, d - .2, 'chrome')
        for z in (-d / 2 + .9, d / 2 - .85): p.tube((x * (w / 2 - .34), .33, z), (x * (w / 2 - .1), .33, z), .33, 'rubber', 14); p.tube((x * (w / 2 - .1), .33, z), (x * (w / 2 - .09), .33, z), .17, 'chrome', 12)
        p.tube((x * .66, .66, d / 2), (x * .66, .66, d / 2 + .02), .11, 'chrome', 10); p.tube((x * .66, .66, d / 2 + .02), (x * .66, .66, d / 2 + .026), .09, 'lamp_off', 10); p.box(x * .8, .62, -d / 2 - .01, .14, .2, .02, 'vinyl_red')
    p.box(0, .52, d / 2 + .01, .9, .24, .02, 'slats'); p.box(0, .36, d / 2 + .03, w - .2, .1, .08, 'chrome'); p.box(0, .36, -d / 2 - .03, w - .2, .1, .08, 'chrome'); p.box(0, 1.48, -.7, .5, .06, 1.6, 'chrome')


def washer(p, w, d):
    p.box(0, .05, 0, w - .04, 1.35, d - .1, 'white'); p.box(0, 1.4, 0, w - .04, .22, d - .3, 'steel'); f = d / 2 - .05; p.tube((0, .72, f), (0, .72, f + .04), .36, 'chrome', 16); p.tube((0, .72, f + .04), (0, .72, f + .05), .27, 'glass_dark', 16); p.box(.31, .68, f + .05, .06, .1, .04, 'steel')
    for x in (-.4, -.28): p.tube((x, 1.52, d / 2 - .15), (x, 1.52, d / 2 - .12), .04, 'rubber', 8)


def linen(p, w, d):
    """What came down the chute since September."""
    r = np.random.default_rng(5); n = 8; g = [[(-w / 2 + w * i / n, max(.02, (1 - ((i / n - .5) ** 2 + (k / n - .5) ** 2) * 3.4) * .7 + r.uniform(-.1, .1)) if 0 < i < n and 0 < k < n else .01, -d / 2 + d * k / n) for i in range(n + 1)] for k in range(n + 1)]
    for k in range(n):
        for i in range(n): p.quad((g[k + 1][i], g[k + 1][i + 1], g[k][i + 1], g[k][i]), ('linen', 'linen', 'blanket', 'curtain_green')[(i * 3 + k * 5) % 7 % 4])


def files(p, w, d, h=2.0):
    """Shelves of the archive, open on both sides. Below them it is empty and dark: high enough to lie in."""
    r = np.random.default_rng(int(abs(p.at[0] * 31 + p.at[2] * 17))); low = .52; n = 4; gap = (h - low) / n
    for x in np.linspace(-w / 2 + .02, w / 2 - .02, round(w / 1.8) + 1): p.box(x, 0, 0, .04, h, d, 'wood_dark')
    for k in range(n + 1): p.box(0, low + k * gap - .025, 0, w, .025, d, 'wood_dark')
    for k in range(n):
        for side in (1, -1):
            x = -w / 2 + .06
            while x < w / 2 - .25:
                l = min(r.uniform(.4, 1.1), w / 2 - .06 - x); dd = d * .42; z = side * (d / 2 - .03 - dd / 2)
                if r.random() < .16: x += l * .6; continue
                q = p.part(x + l / 2, low + k * gap, z, turned(0 if side > 0 else math.pi)); a, b, t = -l / 2, l / 2, min(.29, gap - .05); c = [q.P(v) for v in ((a, 0, dd / 2), (b, 0, dd / 2), (b, t, dd / 2), (a, t, dd / 2))]
                face_part(p.to, c, 'files', r.random() * .5, l, r.random() < .5); q.quad(((a, t * .8, dd / 2 - .01), (b, t * .8, dd / 2 - .01), (b, t * .8, -dd / 2), (a, t * .8, -dd / 2)), 'cardboard'); x += l + .02


def cot(p, w, d):
    """A clear tub for a newborn on a white cart, with a card at its foot."""
    legs(p, w - .04, d - .1, .72, 'white', .014, .02); wheels(p, w - .04, d - .1, .035); p.box(0, .3, 0, w - .04, .02, d - .12, 'white'); p.box(0, .305, .1, w - .12, .1, .3, 'linen'); p.box(0, .72, 0, w, .03, d, 'white')
    p.box(0, .75, 0, w - .08, .06, d - .1, 'linen'); p.box(0, .805, .12, w - .1, .03, d * .5, 'blanket')
    for x in (-1, 1): p.box(x * (w / 2 - .02), .75, 0, .012, .24, d - .04, 'frosted')
    for z in (-1, 1): p.box(0, .75, z * (d / 2 - .02), w - .04, .24, .012, 'frosted')
    p.box(0, .84, d / 2 - .005, .16, .1, .006, 'paper')


def crib(p, w, d):
    """The warm place beside the bed of the mother: a small mattress, and a heater above it."""
    p.box(0, 0, 0, w - .2, .8, d - .1, 'cream'); p.box(0, .8, 0, w, .05, d, 'white'); p.box(0, .85, 0, w - .3, .06, d - .16, 'linen')
    for x in (-1, 1): p.box(x * (w / 2 - .02), .85, 0, .02, .16, d, 'frosted')
    p.box(0, .85, -d / 2 + .05, .14, 1.0, .08, 'steel'); p.box(0, 1.8, 0, .7, .1, .3, 'steel'); p.box(0, 1.785, 0, .6, .015, .2, 'lamp_off')


def coffee(p, w, d):
    """The kitchen of the doctors: a counter, and the machine that they all drank from."""
    counter(p, w, d, 'wood_light', 'laminate'); m = p.part(-w * .16, .92, -.08)
    m.box(0, 0, 0, .62, .1, .46, 'steel'); m.box(0, .1, -.14, .62, .42, .18, 'steel'); m.box(0, .52, 0, .66, .12, .48, 'chrome')
    for x in (-.16, .16): m.can(x, .1, .06, .085, .17, 'coffee', 12, .07, 'ab'); m.can(x, .27, .06, .05, .03, 'rubber', 10); m.tube((x, .4, .06), (x, .52, .06), .05, 'rubber', 10)
    m.box(.24, .56, .245, .05, .05, .01, 'lamp_red', 'k')
    for k in range(5): p.can(w * .12 + k * .13, .92, -.18 + .05 * (k % 2), .04, .09, 'porcelain', 10, .045)
    p.box(w * .4, .92, -.1, .34, .26, .28, 'white'); p.box(w * .4, 1.62, -d / 2 + .16, .9, .62, .32, 'wood_light'); p.box(-w * .34, 1.62, -d / 2 + .16, .9, .62, .32, 'wood_light')


def bunk(p, w, d):
    """Two beds, one above the other."""
    for y in (.42, 1.45): p.box(0, y - .06, 0, w, .06, d, 'steel'); p.box(0, y, 0, w - .06, .14, d - .06, 'linen'); p.box(0, y + .13, d * .12, w - .04, .06, d * .64, 'blanket'); p.box(0, y + .14, -d / 2 + .26, w - .3, .1, .36, 'linen')
    for x in (-1, 1):
        for z in (-1, 1): p.box(x * (w / 2 - .02), 0, z * (d / 2 - .02), .045, 1.8, .045, 'steel')
    for k in range(4): p.tube((w / 2 + .02, .36 + k * .3, d / 2 - .5), (w / 2 + .02, .36 + k * .3, d / 2 - .1), .014, 'steel', 6)


def steamer(p, w, d):
    """Where they boil their knives clean: a round steel door with a wheel."""
    p.box(0, 0, 0, w, 1.9, d - .1, 'steel'); r = .56; p.tube((0, .98, d / 2 - .06), (0, .98, d / 2 + .04), r, 'chrome', 18); p.tube((0, .98, d / 2 + .04), (0, .98, d / 2 + .07), r - .12, 'steel', 18)
    for a in range(6): p.tube((0, .98, d / 2 + .13), (.2 * math.cos(a * 1.047), .98 + .2 * math.sin(a * 1.047), d / 2 + .13), .012, 'rubber', 5, '')
    p.box(w * .36, 1.62, d / 2 - .03, .26, .18, .02, 'keys', 'k'); p.tube((-w * .34, 1.7, d / 2 - .06), (-w * .34, 1.7, d / 2 - .02), .1, 'brass', 12); p.tube((-w * .34, 1.7, d / 2 - .02), (-w * .34, 1.7, d / 2 - .012), .08, 'paper', 12)


def board_table(p, w, d):
    """A long table of dark wood, with chairs on both sides. One of them fell over."""
    p.box(0, .70, 0, w, .06, d, 'wood_dark'); p.box(0, .62, 0, w - .3, .08, d - .3, 'wood_dark')
    for z in (-1, 1): p.box(0, .06, z * (d / 2 - .7), .5, .56, .22, 'wood_dark'); p.box(0, 0, z * (d / 2 - .7), 1.0, .06, .34, 'wood_dark')
    n = max(2, int(d / 1.1))
    for i in range(n):
        for s in (-1, 1):
            if (i, s) == (1, 1): chair(p.part(s * (w / 2 + .5), .22, (i + .5 - n / 2) * 1.05, rolled(1.52)), 'vinyl_red'); continue
            chair(p.part(s * (w / 2 + .22), 0, (i + .5 - n / 2) * 1.05, turned(-s * math.pi / 2)), 'vinyl_red')
    for x, z, t in ((.5, 1.6, .2), (-.5, .4, 1.4), (.45, -1.5, 2.9)): p.part(x, .76, z, turned(t)).box(0, 0, 0, .22, .006, .3, 'paper')


def piano(p, w, d):
    """A grand piano, its lid open. The keys look at whoever sits before it."""
    p.box(0, .62, -.06, w - .1, .30, d - .34, 'rubber'); p.box(0, .62, d / 2 - .2, w - .1, .10, .30, 'rubber')
    p.box(0, .721, d / 2 - .18, w - .34, .02, .17, 'porcelain')
    n = 30
    for k in range(n):
        if k % 7 not in (2, 6): p.box(-(w - .34) / 2 + (k + 1) * (w - .34) / n, .74, d / 2 - .215, .018, .014, .10, 'rubber')
    for x in (-1, 1): p.box(x * (w / 2 - .11), .62, d / 2 - .2, .12, .16, .32, 'rubber')
    p.box(0, .90, -.08, w - .24, .012, d - .5, 'brass', 'b'); p.part(-w / 2 + .07, .93, -.06, rolled(.62)).box((w - .1) / 2, 0, 0, w - .1, .025, d - .36, 'rubber'); p.tube((w / 2 - .35, .92, -.3), (w / 2 - .55, 1.68, -.3), .012, 'brass', 5, '')
    p.part(0, .93, d / 2 - .42, pitched(-.25)).box(0, 0, 0, .7, .26, .02, 'wood_dark'); p.part(.06, .96, d / 2 - .405, pitched(-.25)).box(0, 0, 0, .42, .24, .006, 'paper')
    for x, z in ((-w / 2 + .3, d / 2 - .4), (w / 2 - .3, d / 2 - .4), (0, -d / 2 + .3)): p.tube((x, 0, z), (x, .64, z), .045, 'rubber', 8, '', .07)
    p.box(0, .42, d / 2 + .3, .8, .07, .32, 'velvet')
    for x in (-1, 1):
        for z in (-1, 1): p.box(x * .34, 0, d / 2 + .3 + z * .12, .04, .42, .04, 'wood_dark')


def bathtub(p, w, d):
    for x, z, ww, dd in ((0, -d / 2 + .04, w, .08), (0, d / 2 - .04, w, .08), (-w / 2 + .05, 0, .10, d - .16), (w / 2 - .05, 0, .10, d - .16)): p.box(x, .12, z, ww, .46, dd, 'porcelain')
    p.box(0, .10, 0, w - .1, .06, d - .1, 'porcelain'); p.box(0, .34, 0, w - .18, .008, d - .16, 'glass_dark'); p.path([(-w / 2 + .12, .58, 0), (-w / 2 + .12, .86, 0), (-w / 2 + .3, .86, 0), (-w / 2 + .3, .78, 0)], .016, 'chrome')
    for x in (-1, 1):
        for z in (-1, 1): p.can(x * (w / 2 - .16), 0, z * (d / 2 - .12), .035, .12, 'brass', 6)


def pew(p, w, d):
    p.box(0, .40, .02, w, .05, d - .06, 'wood_dark'); p.part(0, .44, -d / 2 + .06, pitched(-.10)).box(0, 0, 0, w, .48, .035, 'wood_dark')
    for x in (-w / 2 + .03, 0, w / 2 - .03): p.box(x, 0, 0, .05, .42, d - .04, 'wood_dark')
    for x in (-w / 2 + .03, w / 2 - .03): p.box(x, .42, -.02, .05, .3, d - .08, 'wood_dark')
    p.box(0, .80, -d / 2 - .05, w, .03, .16, 'wood_dark')


def altar(p, w, d):
    """Two steps, a table with a white cloth, a cross on the wall, and flowers that died long ago."""
    p.box(0, 0, .22, w + 1.2, .08, d + .5, 'wood_dark'); p.box(0, .08, 0, w - .2, .84, d - .2, 'wood_dark'); p.box(0, .92, 0, w, .05, d, 'linen'); p.box(0, .52, d / 2 - .02, w - .5, .40, .02, 'linen'); p.box(0, .56, d / 2 - .004, .34, .26, .006, 'curtain_wine', 'k')
    p.box(0, 1.35, -d / 2 + .05, .09, 1.35, .06, 'wood_light'); p.box(0, 2.18, -d / 2 + .06, .72, .09, .06, 'wood_light')
    for x in (-1, 1):
        p.can(x * .92, .97, -.1, .07, .22, 'brass', 8, .04)
        for k in range(4): p.tube((x * .92, 1.18, -.1), (x * .92 + .14 * math.cos(k * 1.7), 1.42 - .05 * k, -.1 + .1 * math.sin(k * 1.7)), .005, 'bark', 4, ''); p.part(x * .92 + .14 * math.cos(k * 1.7), 1.42 - .05 * k, -.1 + .1 * math.sin(k * 1.7)).ball(0, 0, 0, .03, 'bark', 5)


def confess(p, w, d):
    """Two doors with a curtain, side by side."""
    h = 2.25; p.box(0, 0, -.06, w, h, d - .12, 'wood_dark'); p.box(0, h, 0, w + .12, .1, d + .06, 'wood_dark')
    for x in (-1, 0, 1): p.box(x * (w / 2 - .04), 0, d / 2 - .05, .08, h, .1, 'wood_dark')
    for x in (-1, 1): p.box(x * w / 4, .1, d / 2 - .08, w / 2 - .1, h - .3, .03, 'curtain_wine' if x < 0 else 'wood_light', 'k'); p.box(x * w / 4, h - .18, d / 2 - .05, w / 2 - .1, .16, .06, 'wood_dark', 'k')


def mattress(p, w, d):
    p.box(0, 0, 0, w, .14, d, 'linen'); p.box(.03, .14, d * .1, w - .06, .05, d * .55, 'blanket'); p.part(0, .14, -d / 2 + .28, turned(.15)).box(0, 0, 0, .5, .09, .34, 'linen')


def glass(p, w, d):
    """A wall of glass between two beds."""
    p.box(0, 0, 0, w, .9, .06, 'cream'); p.box(0, .9, 0, w - .06, 1.1, .012, 'frosted', 'lrtb'); p.box(0, 2.0, 0, w, .05, .06, 'cream')
    for x in (-w / 2 + .025, 0, w / 2 - .025): p.box(x, .9, 0, .05, 1.1, .06, 'cream')


BLOCKS = ('vinyl_red', 'vinyl_green', 'brass', 'blanket', 'wood_light')
def toys(p, w, d):
    """A carpet, blocks, a ball, and a train that went off its rails."""
    p.box(0, 0, 0, w, .012, d, 'curtain_wine'); p.box(0, .012, 0, w - .3, .004, d - .3, 'blanket')
    for k in range(9): a = k * 2.4; r = .12 + .055 * k; p.part(r * math.cos(a) * 1.4, .016, r * math.sin(a), turned(a)).box(0, 0, 0, .11, .11, .11, BLOCKS[k % 5])
    p.part(.06, .126, .02, turned(.5)).box(0, 0, 0, .11, .11, .11, 'vinyl_red'); p.part(-w * .32, .14, d * .22).ball(0, 0, 0, .13, 'vinyl_red', 10)
    for k in range(3): c = p.part(w * .18 + k * .22, .02, -d * .28, turned(.25 * k)); c.box(0, .04, 0, .18, .10, .10, BLOCKS[k]); [c.tube((x, .035, -.06), (x, .035, .06), .035, 'rubber', 8) for x in (-.05, .05)]


def house(p, w, d):
    """Big enough for a child to go in. A door, two windows, a roof, a chimney."""
    h = 1.05
    for x in (-1, 1): p.box(x * (w / 2 - .02), 0, 0, .04, h, d, 'cream')
    p.box(0, 0, -d / 2 + .02, w, h, .04, 'cream'); p.box(-w * .32, 0, d / 2 - .02, w * .36, h, .04, 'cream'); p.box(w * .32, 0, d / 2 - .02, w * .36, h, .04, 'cream'); p.box(0, .86, d / 2 - .02, w * .3, h - .86, .04, 'cream')
    for x in (-1, 1): p.box(x * w * .33, .42, d / 2 + .004, .4, .36, .012, 'glass_dark', 'k'); p.box(x * w * .33, .40, d / 2 + .02, .48, .03, .05, 'vinyl_green'); p.part(0, h + .46, 0, rolled(-x * .366)).box(x * w * .27, -.03, 0, w * .57, .04, d + .2, 'vinyl_red')
    for z in (-1, 1): p.quad(((-w / 2, h, z * (d / 2 - .02)), (w / 2, h, z * (d / 2 - .02)), (0, h + .45, z * (d / 2 - .02)), (-w / 4, h + .225, z * (d / 2 - .02))), 'cream', both=True)
    p.box(w * .3, h + .2, -.2, .2, .5, .2, 'wood_light')


def horse(p, w, d):
    """On two bent runners."""
    for x in (-1, 1): p.path([(x * .16, .13, -d / 2 + .02), (x * .16, .03, -d * .25), (x * .16, .012, 0), (x * .16, .03, d * .25), (x * .16, .13, d / 2 - .02)], .02, 'wood_light')
    for x in (-1, 1):
        for z in (-1, 1): p.tube((x * .15, .03, z * .25), (x * .08, .44, z * .2), .025, 'cream', 6)
    p.box(0, .42, 0, .22, .22, .58, 'cream'); p.part(0, .56, .25, pitched(.55)).box(0, 0, 0, .13, .38, .17, 'cream'); p.part(0, .86, .42, pitched(.45)).box(0, 0, 0, .12, .13, .28, 'cream'); p.box(0, .62, .20, .03, .32, .10, 'vinyl_brown'); p.box(0, .64, -.06, .24, .05, .26, 'vinyl_red'); p.box(0, .30, -.32, .05, .3, .05, 'vinyl_brown')


def ritual(p, w, d):
    """A ring of salt, a star of ropes of hair, five small lights that nobody blows out, and seven little shoes."""
    n = 28; r = w / 2 - .2
    for k in range(n): a, b = (math.tau * q / n for q in (k, k + 1)); p.tube((r * math.sin(a), .008, r * math.cos(a)), (r * math.sin(b), .008, r * math.cos(b)), .03, 'linen', 4, '')
    five = [(1.75 * math.sin(q * 1.2566), 1.75 * math.cos(q * 1.2566)) for q in range(5)]
    for q in range(5): a, b = five[q], five[(q + 2) % 5]; p.tube((a[0], .02, a[1]), (b[0], .02, b[1]), .025, 'rubber', 5, '')
    for x, z in five: p.can(x, 0, z, .05, .22, 'paper', 8, .045); p.box(x, .22, z, .02, .06, .02, 'lamp')
    for q in range(7): a = q * .8976 + .4; s = p.part(1.1 * math.sin(a), 0, 1.1 * math.cos(a), turned(a + q)); s.box(0, .0, 0, .06, .045, .14, ('vinyl_red', 'blanket', 'brass', 'vinyl_green', 'porcelain', 'vinyl_brown', 'curtain_wine')[q]); s.box(0, .045, -.035, .055, .03, .06, 'linen')


def nest(p, w, d):
    """The old cistern: black water that glows from below, and what has grown out of it, up the walls."""
    r = w / 2; n = 20
    for k in range(n):
        a, b = (math.tau * q / n for q in (k, k + 1)); m = (a + b) / 2; c = p.part(r * math.sin(m), 0, r * math.cos(m), turned(m)); c.box(0, 0, 0, math.tau * r / n + .06, .10, .34, 'concrete')
        p.quad(((0, .035, 0), (r * math.sin(a), .035, r * math.cos(a)), (r * math.sin(m) * 1.01, .035, r * math.cos(m) * 1.01), (r * math.sin(b), .035, r * math.cos(b))), 'coffee')
    rnd = np.random.default_rng(16)
    for k in range(17):
        a = k * 2.399; r0, r1 = rnd.uniform(1.6, 2.9), rnd.uniform(4.6, 5.6); x, z = math.sin(a), math.cos(a); m = max(abs(x), abs(z)); r1 = min(r1, 5.75 / m); q = [(r0 * x, .02, r0 * z), (r0 * x * 1.25, .5 + .5 * rnd.random(), r0 * z * 1.25), (r1 * x * .82, .34 * rnd.random() + .1, r1 * z * .82), (r1 * x, .9 + rnd.random(), r1 * z), (r1 * x * 1.0, 2.9, r1 * z)]
        for (u, v), t in zip(zip(q, q[1:]), (.11, .09, .07, .045)): p.tube(u, v, t, 'bark', 6, '', t * .8)
        if k % 3 == 0: p.part(*q[1]).ball(0, .04, 0, .10, 'lamp_red', 7)
    for k in range(6): a = k * 1.05 + .3; p.part(2.2 * math.sin(a), .04, 2.2 * math.cos(a), turned(a)).box(0, 0, 0, .3, .03, .2, ('linen', 'blanket', 'green')[k % 3])


KIND = {'ritual': ritual, 'nest': nest, 'table': board_table, 'piano': piano, 'bathtub': bathtub, 'pew': pew, 'altar': altar, 'confess': confess, 'mattress': mattress, 'glass': glass, 'toys': toys, 'house': house, 'horse': horse,
        'cot': cot, 'crib': crib, 'coffee': coffee, 'bunk': bunk, 'steamer': steamer, 'lamp': lambda p, w, d: None, 'bed': bed, 'fine': lambda p, w, d: bed(p, w, d, 'fine'), 'gurney': gurney, 'exam': exam, 'optable': optable, 'desk': desk, 'bench': bench, 'sofa': sofa, 'round': table, 'counter': counter, 'reception': reception, 'panel': panel, 'cabinet': cabinet, 'locker': locker, 'basin': basin,
        'wc': wc, 'cold': cold, 'curtain': curtain, 'plant': plant, 'safe': safe, 'monitor': monitor, 'cart': cart, 'xray': xray, 'stand': stand, 'hoist': hoist, 'chute': chute, 'phone': phone, 'grate': grate, 'tree': tree, 'shelf': shelf,
        'gas': gas, 'crate': crate, 'stove': stove, 'boiler': boiler, 'pipe': pipe, 'engine': engine, 'tank': tank, 'bier': bier, 'cross': cross, 'drawer': drawer_of_dead, 'slab': slab, 'scale': scale, 'hearse': hearse, 'coffin': coffin, 'washer': washer, 'linen': linen, 'swing': locker}
SMALL = {'wheelchair': wheelchair, 'wheelchair_over': lambda p: wheelchair(p, True), 'drip': drip, 'drip_over': lambda p: drip(p, True), 'cup': cup, 'cup_over': lambda p: cup(p, True), 'chair': chair, 'chair_over': lambda p: chair(p.part(0, .22, 0, rolled(1.52))),
         'bin': bin_, 'bin_over': lambda p: bin_(p, True), 'blanket': blanket, 'pillow': lambda p: p.box(0, 0, 0, .6, .11, .38, 'linen'), 'box': box, 'extinguisher': extinguisher, 'phone_off': lambda p: (p.box(0, 0, 0, .2, .07, .22, 'rubber'), p.box(.3, 0, .1, .22, .05, .05, 'rubber'))}
