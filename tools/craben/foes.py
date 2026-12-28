#!/usr/bin/env python3
"""Draws docs/sketches/craben/08_fighting.svg: Harry, the five kinds of monsters he can kill, his weapons and the new rules."""
import math, random
from draw import Sheet, INK, SOFTINK, WIDE, NARROW, WEAKC, HIDEC
from monsters import Figure, spline, mix, shade_floor, AMBER, DARK, SKIN, SKIN2, VEIN, COAT, STAIN
from missions import FOES, HURTS, M

STEEL, WOOD = '#aeb8c0', '#7a5232'


def fingers(f, c, a0, size, col, n=4, spread=.32):
    for i in range(n):
        a = a0 + (i - (n - 1) / 2) * spread; l = 1 - .12 * abs(i - (n - 1) / 2)
        f.limb([(c[0] + math.cos(a) * size * .3, c[1] + math.sin(a) * size * .3, size * .17), (c[0] + math.cos(a) * size * .8 * l, c[1] + math.sin(a) * size * .8 * l, size * .14), (c[0] + math.cos(a) * size * 1.35 * l, c[1] + math.sin(a) * size * 1.35 * l, size * .08)], col, grain=False, line=.006)
    f.oval(c, size * .45, size * .40, col, math.degrees(a0), 1, DARK, .008)


def eye(f, x, y, r=.022, open_=1.25):
    f.oval((x, y), r * 1.9, r * 2.1, '#2a1a12', 0, .8); f.oval((x, y), r * 1.35, r * open_, '#f7ead0', 0, 1, DARK, .005); f.oval((x, y), r * .42, r * .42, '#1a0c05'); f.glow((x, y), r * 2.6, .4)


def harry(f):
    shade_floor(f, .4); JACKET, TROUSER, FACE = '#b5622f', '#3b4656', '#b98764'
    for s in (-1, 1):
        f.limb([(s * .09, .93, .095), (s * .105, .5, .075), (s * .10, .13, .062)], TROUSER); f.fill(spline([(s * .10 - .06, .15), (s * .10 + .06, .15), (s * .13 + .06, .06), (s * .13 + .055, 0), (s * .10 - .065, 0)], 5, True), '#2a211b', w=.01)
    f.form([(-.19, .86), (-.225, 1.15), (-.24, 1.40), (-.12, 1.50), (.12, 1.50), (.24, 1.40), (.225, 1.15), (.19, .86), (0, .84)], JACKET); f.out()
    f.stroke([(0, 1.47), (0, .86)], '#5f2f14', .012); f.stroke([(-.215, 1.19), (.215, 1.19)], '#e9e2cf', .035, cap='butt'); f.stroke([(-.19, .89), (.19, .89)], '#5f2f14', .02)
    f.fill([(-.10, 1.51), (.10, 1.51), (.03, 1.36), (-.03, 1.36)], '#dcd6c6', w=.008)
    for s in (-1, 1): f.fill([(s * .05, 1.54), (s * .14, 1.49), (s * .10, 1.38), (s * .02, 1.36)], mix(JACKET, '#ffffff', .12), w=.009)
    f.limb([(0, 1.46, .05), (0, 1.58, .048)], mix(FACE, '#3b2a25', .25), grain=False)
    f.form([(-.085, 1.70), (-.08, 1.62), (-.05, 1.55), (0, 1.53), (.05, 1.55), (.08, 1.62), (.085, 1.70), (.065, 1.79), (0, 1.81), (-.065, 1.79)], FACE); f.out()
    f.fill(spline([(-.085, 1.67), (-.075, 1.60), (-.04, 1.545), (0, 1.53), (.04, 1.545), (.075, 1.60), (.085, 1.67), (.05, 1.625), (0, 1.63), (-.05, 1.625)], 6, True), '#4a3a30', w=.006); f.stroke([(-.022, 1.602), (.024, 1.602)], '#8a4f42', .009)
    f.fill(spline([(-.092, 1.71), (-.085, 1.80), (0, 1.845), (.085, 1.80), (.092, 1.71), (.06, 1.765), (-.05, 1.77)], 6, True), '#4a3a30', w=.007)
    for s in (-1, 1): f.oval((s * .034, 1.69), .017, .010, '#f7f2ea', 0, 1, DARK, .004); f.oval((s * .034, 1.69), .008, .009, '#2f4658'); f.stroke([(s * .015, 1.717), (s * .055, 1.722)], '#3a2c24', .010)
    f.stroke(spline([(0, 1.69), (.012, 1.655), (-.006, 1.648)]), '#7d5238', .006)
    # The lamp in his left hand, the axe in his right.
    x, y = f.P((.30, 1.13)); f.raw(f'<path d="M{x:.0f} {y:.0f}L{x + 200:.0f} {y - 26:.0f}L{x + 200:.0f} {y + 86:.0f}Z" fill="url(#beam)"/>')
    f.limb([(.215, 1.40, .068), (.29, 1.18, .056), (.24, 1.10, .045)], JACKET); f.fill([(.20, 1.155), (.31, 1.165), (.34, 1.19), (.34, 1.085), (.31, 1.11), (.20, 1.11)], '#2b3036', w=.008); f.oval((.34, 1.137), .012, .05, '#fff3cf'); f.oval((.245, 1.125), .045, .04, FACE, 0, 1, DARK, .008)
    f.stroke([(-.40, 1.62), (-.22, .74)], DARK, .05); f.stroke([(-.40, 1.62), (-.22, .74)], WOOD, .034)
    f.fill([(-.375, 1.65), (-.36, 1.54), (-.50, 1.45), (-.545, 1.55), (-.52, 1.67)], '#a5342b', w=.012); f.fill([(-.50, 1.45), (-.545, 1.55), (-.52, 1.67), (-.555, 1.66), (-.585, 1.55), (-.53, 1.44)], STEEL, w=.01); f.fill([(-.375, 1.65), (-.36, 1.54), (-.29, 1.59)], '#a5342b', w=.01)
    f.limb([(-.215, 1.40, .068), (-.35, 1.22, .056), (-.31, 1.13, .046)], JACKET); f.oval((-.305, 1.12), .05, .045, FACE, 0, 1, DARK, .008)


def sleepless(f):
    shade_floor(f, .36); PANTS = '#4d5560'
    for s, bend in ((-1, 0), (1, .05)):
        f.limb([(s * .085, .86, .085), (s * .10 + bend, .47, .068), (s * .10, .12, .055)], PANTS); f.fill(spline([(s * .10 - .055, .13), (s * .10 + .055, .13), (s * .14 + .05, .04), (s * .14 + .045, 0), (s * .10 - .06, 0)], 5, True), '#1d1a18', w=.01)
    f.limb([(.02, 1.33, .06), (.04, 1.47, .045), (.09, 1.54, .045)], SKIN2, 2)
    q = [(-.10, 1.40), (-.23, 1.33), (-.20, 1.05), (-.24, .72)] + f.rags([(-.24, .66), (.24, .62)], '', 7, .05)[1:] + [(.21, 1.05), (.22, 1.33), (.10, 1.40)]
    f.form(q, COAT, smooth=False); f.glow((0, 1.20), .20, 1); f.vein((0, 1.2), 1.2, .25, .016, 0, True); f.vein((0, 1.2), -1.9, .3, .016, 0, True); f.vein((0, 1.2), 2.8, .2, .014, 0, True); f.vein((.02, 1.2), -.4, .2, .014, 0, True)
    f.oval((-.02, .95), .10, .16, STAIN, 8, .55); f.oval((.09, .80), .05, .07, STAIN, 0, .5); f.out()
    f.oval((0, 1.20), .055, .06, '#ffe2a0', 0, .95); f.glow((0, 1.20), .13, 1)
    for s in (-1, 1): f.fill([(s * .05, 1.41), (s * .13, 1.36), (s * .11, 1.22), (s * .055, 1.13), (s * .075, 1.27)], '#efece2' if s < 0 else '#b3b0a4', w=.009)
    # His head hangs over, his eyes are taped open.
    c = (.125, 1.63); R = lambda x, y: (c[0] + x * .92 + y * .38, c[1] + y * .92 - x * .38)
    f.form([R(*p) for p in ((-.085, .02), (-.075, -.06), (-.045, -.13), (0, -.15), (.045, -.13), (.075, -.06), (.085, .02), (.065, .11), (0, .135), (-.065, .11))], mix(SKIN, '#e8d8c4', .25)); f.vein(R(-.05, .10), -1.2, .14, .010); f.out()
    f.fill(spline([R(*p) for p in ((-.09, .02), (-.08, .115), (0, .15), (.08, .115), (.092, .02), (.07, .08), (.02, .10), (-.05, .085))], 6, True), '#3a332c', w=.007)
    for s in (-1, 1):
        x, y = R(s * .036, .012); eye(f, x, y, .020, 1.35); f.fill([R(s * .036 - .013, .030), R(s * .036 + .013, .030), R(s * .036 + .013, .085), R(s * .036 - .013, .085)], '#e6dcc6', w=.005); f.fill([R(s * .036 - .011, -.008), R(s * .036 + .011, -.008), R(s * .036 + .011, -.045), R(s * .036 - .011, -.045)], '#e6dcc6', w=.005)
    m = spline([R(*p) for p in ((-.03, -.07), (0, -.06), (.03, -.07), (.022, -.115), (-.022, -.115))], 5, True); f.fill(m, '#1a0c05', w=.007); f.glow(R(0, -.09), .05, .8)
    f.stroke([R(.0, -.115), (.13, 1.40), (.115, 1.30)], STAIN, .018, .9)
    f.limb([(-.215, 1.30, .066), (-.30, 1.02, .054), (-.33, .80, .044)], COAT); f.limb([(-.33, .81, .032), (-.34, .72, .028)], SKIN, grain=False); fingers(f, (-.345, .68), -1.7, .075, SKIN)
    f.limb([(.215, 1.30, .066), (.34, 1.10, .054), (.42, .98, .044)], mix(COAT, '#0b0e12', .22)); f.oval((.45, .96), .045, .04, SKIN, 0, 1, DARK, .008)
    f.fill([(.44, 1.05), (.55, 1.03), (.54, .92), (.455, .935)], '#f7f4ea', w=.008); f.stroke(spline([(.548, 1.01), (.59, .98), (.542, .945)]), '#f7f4ea', .014); f.stroke([(.49, .93), (.495, .80), (.485, .62)], STAIN, .010, .8)


def dragger(f):
    shade_floor(f, 1.0); GOWN = '#8fa9b5'
    # Where his legs were: tubes, still looking for a drip.
    for i in range(7):
        y0 = .20 + f.r.uniform(-.05, .06); p = [(-.42, y0), (-.62, .10 + f.r.uniform(0, .10)), (-.80, .05 + f.r.uniform(0, .12)), (-1.0 - f.r.uniform(-.12, .10), .03 + f.r.uniform(0, .10))]; f.stroke(spline(p), DARK, .042); f.stroke(spline(p), (VEIN, '#6a4a3a', '#8a5a34')[i % 3], .028); f.stroke(spline(p), AMBER, .006, .8)
    f.limb([(.18, .40, .075), (.36, .52, .06), (.50, .24, .05), (.60, .06, .04)], mix(SKIN, '#0b0e12', .45)); fingers(f, (.62, .05), .05, .085, mix(SKIN, '#0b0e12', .4))
    f.form([(-.50, .08), (-.52, .22), (-.36, .32), (-.1, .40), (.14, .53), (.34, .52), (.42, .38), (.30, .22), (.06, .12), (-.25, .06)], GOWN, [(-.1, .12, .4, .07, 0, '#1b2a30', .6)])
    for a in (((-.35, .30), (-.3, .18), (-.34, .07)), ((-.12, .38), (-.06, .24), (-.1, .09)), ((.1, .5), (.12, .32), (.08, .14))): f.stroke(spline(a), '#4b626c', .010, .8)
    for x, y in ((-.28, .2), (-.02, .28), (-.18, .28), (.14, .38), (.2, .24)): f.oval((x, y), .014, .014, '#5f7d8a')
    f.out()
    f.fill(spline([(-.14, .39), (0, .47), (.12, .52), (.06, .42), (-.05, .36)], 5, True), SKIN2, w=.008); f.vein((-.02, .43), .4, .14, .011)
    for i in range(5): f.oval((-.09 + i * .045, .405 + i * .022), .017, .013, mix(SKIN, '#ffffff', .25), 25, 1, DARK, .005)       # his spine
    f.limb([(.34, .43, .07), (.46, .50, .055), (.54, .52, .05)], SKIN, 2)
    f.form([(.50, .56), (.54, .66), (.64, .69), (.74, .64), (.77, .53), (.72, .43), (.62, .40), (.53, .45)], mix(SKIN, '#e8d8c4', .3)); f.vein((.57, .64), -.8, .16, .010); f.out()
    m = spline([(.60, .47), (.68, .475), (.75, .49), (.73, .40), (.66, .36), (.60, .40)], 6, True); f.fill(m, '#1a0c05', w=.008); f.inside(m); f.glow((.67, .42), .08, 1)
    for i in range(6): x = .61 + i * .025; f.fill([(x - .009, .492), (x + .009, .492), (x, .458)], '#e0d5bb', 'none')
    f.out(); eye(f, .635, .555, .021); eye(f, .715, .555, .019)
    for i in range(7): f.stroke(spline([(.53 + i * .028, .66), (.50 + i * .03, .70), (.47 + i * .03, .69 - i * .003)]), '#3a332c', .010)
    f.fill([(.40, .395), (.52, .43), (.51, .47), (.39, .435)], '#e6dcc6', w=.006)
    f.limb([(.26, .42, .085), (.50, .30, .065), (.74, .22, .055), (.90, .07, .045)], SKIN, 5); fingers(f, (.93, .06), -.02, .10, SKIN); f.fill([(.76, .255), (.83, .20), (.79, .145), (.715, .195)], '#f0ede2', w=.006); f.stroke([(.755, .215), (.79, .185)], '#2f6fa8', .012)


def kettle(f):
    shade_floor(f, .5); COPPER, APRON = '#a5745a', '#d9d5c8'
    for s in (-1, 1): f.limb([(s * .13, .42, .085), (s * .15, .24, .075), (s * .15, .10, .06)], '#56606a'); f.fill(spline([(s * .15 - .06, .12), (s * .15 + .06, .12), (s * .20 + .06, .03), (s * .19 + .05, 0), (s * .15 - .07, 0)], 5, True), '#e2dfd4', w=.01)
    # One arm is the handle.
    f.limb([(-.34, 1.14, .07), (-.60, 1.02, .058), (-.60, .74, .05), (-.42, .66, .045)], '#dcd8cb'); f.oval((-.41, .655), .05, .042, SKIN, 0, 1, DARK, .008)
    f.form([(-.22, .38), (-.42, .56), (-.48, .80), (-.42, 1.04), (-.25, 1.22), (0, 1.27), (.25, 1.22), (.42, 1.04), (.48, .80), (.42, .56), (.22, .38), (0, .33)], COPPER, [(-.2, 1.0, .10, .16, 25, '#ffe9d0', .75), (0, .46, .35, .12, 0, '#2a1208', .6)])
    f.glow((0, .78), .42, .85)
    for a in (.3, 1.2, 2.1, 2.9, 3.8, 4.6, 5.5): f.vein((math.cos(a) * .12, .78 + math.sin(a) * .12), a, .30, .020, 0, True)
    f.out(); f.oval((0, .78), .085, .085, '#ffe2a0', 0, .95); f.glow((0, .78), .2, 1)
    f.fill(spline([(-.30, .60), (0, .55), (.30, .60), (.26, .36), (.16, .30), (0, .28), (-.16, .30), (-.26, .36)], 6, True), APRON, w=.011); f.stroke(spline([(-.46, .68), (-.25, .60), (0, .565), (.25, .60), (.46, .68)]), APRON, .030); f.oval((.08, .43), .07, .05, STAIN, 0, .7); f.oval((-.10, .38), .04, .03, STAIN, 0, .6)
    # Neck and mouth, stretched into a spout.
    f.form([(-.12, 1.22), (-.13, 1.36), (-.11, 1.50), (-.03, 1.57), (.07, 1.555), (.13, 1.48), (.24, 1.50), (.36, 1.60), (.42, 1.57), (.36, 1.44), (.24, 1.33), (.14, 1.26)], mix(SKIN, '#d08a6a', .35)); f.vein((0, 1.3), 1.0, .22, .012); f.out()
    f.oval((.40, 1.592), .042, .026, '#1a0c05', -35, 1, DARK, .008); f.glow((.40, 1.592), .09, .9)
    f.stroke(spline([(.20, 1.46), (.29, 1.505), (.35, 1.555)]), '#6b3f2f', .008); f.stroke(spline([(.20, 1.36), (.29, 1.42), (.355, 1.49)]), '#6b3f2f', .008)
    eye(f, -.035, 1.47, .021); eye(f, .055, 1.465, .021)
    f.fill(spline([(-.15, 1.53), (.12, 1.585), (.13, 1.63), (.09, 1.72), (-.03, 1.76), (-.14, 1.70), (-.18, 1.60)], 6, True), '#f3f0e6', w=.011); f.stroke(spline([(-.155, 1.545), (0, 1.585), (.125, 1.60)]), '#a9a598', .020)      # the cook's cap
    for i, (x, y) in enumerate(((.47, 1.66), (.53, 1.76), (.50, 1.87))): f.oval((x, y), .055 + i * .022, .045 + i * .018, '#e8edf0', 0, .28 - i * .06, soft=True)
    f.stroke(spline([(.42, 1.60), (.56, 1.60), (.68, 1.50), (.75, 1.34)]), '#4a2614', .030); f.stroke(spline([(.42, 1.605), (.56, 1.605), (.68, 1.505), (.75, 1.35)]), AMBER, .008, .8)
    for x, y, r in ((.77, 1.24, .020), (.80, 1.12, .015), (.74, 1.17, .012)): f.oval((x, y), r, r * 1.3, '#4a2614')
    f.limb([(.34, 1.14, .07), (.52, .98, .056), (.62, 1.10, .046)], mix('#dcd8cb', '#0b0e12', .2)); fingers(f, (.64, 1.13), 1.0, .07, SKIN)


def orderly(f):
    shade_floor(f, .72); SCRUB = '#4f6f86'
    for s in (-1, 1): f.limb([(s * .20, .95, .16), (s * .25, .52, .135), (s * .24, .14, .11)], SCRUB); f.fill(spline([(s * .24 - .11, .16), (s * .24 + .11, .16), (s * .30 + .10, .05), (s * .30 + .08, 0), (s * .24 - .12, 0)], 5, True), '#c9cdc8', w=.011)
    f.glow((-.42, 1.45), .28, .9); f.glow((.42, 1.45), .24, .7)
    f.form([(-.36, .90), (-.44, 1.25), (-.54, 1.58), (-.42, 1.82), (-.15, 1.90), (.15, 1.90), (.42, 1.82), (.54, 1.58), (.44, 1.25), (.36, .90), (0, .86)], SCRUB); f.out()
    f.limb([(0, 1.80, .13), (0, 1.90, .11)], SKIN2, grain=False)
    f.form([(-.12, 1.97), (-.13, 2.07), (-.08, 2.16), (.02, 2.18), (.10, 2.14), (.13, 2.04), (.11, 1.92), (.05, 1.85), (-.05, 1.85), (-.11, 1.91)], mix(SKIN, '#e8d8c4', .2)); f.vein((-.05, 2.15), -1.3, .2, .012); f.vein((.07, 2.13), -1.8, .2, .012); f.out()
    eye(f, -.045, 2.03, .020); eye(f, .05, 2.03, .020); f.stroke([(-.08, 2.075), (-.015, 2.06)], '#2a1a12', .014); f.stroke([(.085, 2.075), (.02, 2.06)], '#2a1a12', .014); f.stroke(spline([(-.05, 1.92), (0, 1.94), (.05, 1.92)]), '#3b1f18', .014)
    # The bed that has grown to him.
    for x in (-.52, .52): f.stroke([(x, .20), (x, 1.70)], DARK, .075); f.stroke([(x, .20), (x, 1.70)], STEEL, .052); f.stroke([(x - .010, .25), (x - .010, 1.65)], '#eef3f6', .010, .7)
    f.form([(-.49, .34), (-.49, 1.38), (.49, 1.38), (.49, .34)], '#c5c3b6', [(0, .8, .3, .3, 0, '#6f6a5c', .35)], smooth=False)
    for y in (.60, .86, 1.12): f.stroke(spline([(-.49, y), (0, y - .02), (.49, y)]), '#89867a', .012)
    for x, y in ((-.25, .73), (.0, .73), (.25, .73), (-.25, .99), (0, .99), (.25, .99), (-.25, 1.25), (0, 1.25), (.25, 1.25), (-.25, .47), (0, .47), (.25, .47)): f.oval((x, y), .014, .014, '#89867a', 0, 1, DARK, .004)
    f.oval((.18, .62), .15, .12, STAIN, 10, .55); f.oval((-.22, 1.1), .09, .11, STAIN, 0, .5); f.vein((-.48, 1.0), .2, .35, .018); f.vein((.48, .8), 2.9, .35, .018); f.out()
    for y in (1.44, 1.66): f.stroke([(-.52, y), (.52, y)], DARK, .055); f.stroke([(-.52, y), (.52, y)], STEEL, .036)
    for i in range(5): f.stroke([(-.34 + i * .17, 1.45), (-.34 + i * .17, 1.65)], DARK, .038); f.stroke([(-.34 + i * .17, 1.45), (-.34 + i * .17, 1.65)], STEEL, .022)
    f.stroke([(-.52, .27), (.52, .27)], DARK, .055); f.stroke([(-.52, .27), (.52, .27)], STEEL, .036)
    for x in (-.52, .52): f.oval((x, .10), .085, .095, '#20242a', 0, 1, DARK, .01); f.oval((x, .10), .035, .04, STEEL)
    for s in (-1, 1):
        f.limb([(s * .50, 1.68, .15), (s * .69, 1.36, .12), (s * .60, 1.04, .10)], SKIN, 3); f.limb([(s * .48, 1.72, .17), (s * .62, 1.52, .15)], SCRUB)
        for i in range(4): f.limb([(s * .60, 1.06 - i * .055, .035), (s * .50, 1.055 - i * .055, .033), (s * .44, 1.05 - i * .055, .026)], SKIN, grain=False, line=.008)
        f.stroke([(s * .54, .92), (s * .66, .90)], '#e6dcc6', .035)


def spills(f):
    for x, h, w, seed in ((-.42, .20, .15, 1), (.40, .24, .17, 2), (.0, .40, .20, 3), (.66, .13, .09, 4)):
        f.oval((x, .0), w * 1.9, .035, '#2a140a', 0, 1); f.oval((x - w * .5, .005), w * .6, .010, '#8a5a34', 0, .7)
        q = f.form([(x - w * 1.3, .0), (x - w * .75, h * .22), (x - w * .55, h * .62), (x - w * .25, h * .97), (x + w * .15, h * 1.02), (x + w * .5, h * .72), (x + w * .72, h * .25), (x + w * 1.3, .0)], '#4a2614', [(x - w * .2, h * .75, w * .16, h * .16, 0, '#ffe0b0', .7)]); f.glow((x, h * .3), w * .9, .5); f.out()
        for s in (-1, 1): f.oval((x + s * w * .22, h * .68), w * .12, w * .13, '#ffe2a0', 0, 1, DARK, .005); f.oval((x + s * w * .22, h * .68), w * .04, w * .05, '#1a0c05')
        m = spline([(x - w * .38, h * .45), (x, h * .38), (x + w * .38, h * .45), (x + w * .22, h * .20), (x - w * .22, h * .20)], 5, True); f.fill(m, '#1a0c05', w=.006); f.inside(m)
        for i in range(5): u = x - w * .32 + i * w * .16; f.fill([(u - w * .07, h * .48), (u + w * .08, h * .46), (u + w * .01, h * .30)], '#f7f4ea', '#8f8c82', .003)               # teeth of broken cups
        f.out(); f.limb([(x - w * .6, h * .42, w * .10), (x - w * 1.0, h * .55, w * .08), (x - w * 1.15, h * .82, w * .04)], '#4a2614', grain=False, line=.007); f.limb([(x + w * .6, h * .42, w * .10), (x + w * 1.0, h * .5, w * .08), (x + w * 1.2, h * .75, w * .04)], '#4a2614', grain=False, line=.007)


def arm_pictures():
    def pipe(f): f.stroke([(-.38, -.10), (.34, .10)], DARK, .075); f.stroke([(-.38, -.10), (.34, .10)], '#7d868d', .055); f.stroke([(-.36, -.08), (.32, .11)], '#c5ced5', .012); f.stroke([(.30, .02), (.36, .19)], DARK, .10); f.stroke([(.30, .02), (.36, .19)], '#69727a', .078)
    def axe(f): f.stroke([(-.40, -.12), (.32, .08)], DARK, .065); f.stroke([(-.40, -.12), (.32, .08)], WOOD, .046); f.fill([(.20, .10), (.34, .14), (.36, .30), (.20, .29)], '#a5342b', w=.014); f.fill([(.20, .29), (.36, .30), (.38, .35), (.17, .34)], STEEL, w=.012); f.fill([(.22, .05), (.36, .09), (.33, -.06)], '#a5342b', w=.012)
    def revolver(f): f.fill([(-.10, .06), (.36, .06), (.36, .125), (-.10, .14)], '#4a525a', w=.012); f.fill([(-.14, .14), (.0, .14), (.0, -.02), (-.10, -.04), (-.18, -.24), (-.31, -.21), (-.22, .02), (-.22, .10)], WOOD, w=.013); f.fill([(-.05, .15), (.12, .15), (.12, -.01), (-.05, -.01)], '#69727a', w=.012); [f.stroke([(-.02 + i * .05, .13), (-.02 + i * .05, .01)], '#30363c', .010) for i in range(3)]; f.stroke(spline([(.10, -.01), (.09, -.10), (-.05, -.10), (-.08, -.03)]), '#30363c', .018); f.fill([(-.16, .14), (-.22, .20), (-.12, .15)], '#30363c', w=.008)
    def shotgun(f): f.fill([(-.08, .03), (.42, .10), (.415, .14), (-.09, .09)], '#4a525a', w=.011); f.fill([(-.08, -.02), (.26, .035), (.26, .07), (-.08, .03)], WOOD, w=.011); f.fill([(-.06, .10), (-.06, -.03), (-.20, -.08), (-.43, -.18), (-.45, -.04), (-.22, .05)], WOOD, w=.013); f.stroke(spline([(-.08, -.04), (-.11, -.11), (-.20, -.08)]), '#30363c', .016)
    def bottle(f): f.fill([(-.09, -.24), (.09, -.24), (.10, .02), (.04, .10), (.04, .20), (-.04, .20), (-.04, .10), (-.10, .02)], '#6b8f7a', w=.013, op=.9); f.fill([(-.09, -.23), (.09, -.23), (.095, -.03), (-.095, -.03)], '#c98a3a', 'none', op=.65); f.fill(spline([(-.03, .18), (.03, .18), (.06, .27), (0, .24), (-.05, .28)], 4, True), '#e6dcc6', w=.008); f.glow((0, .31), .22, 1); f.fill(spline([(-.05, .24), (-.04, .34), (.0, .42), (.03, .33), (.06, .25), (0, .22)], 5, True), '#ffd77a', '#ff8a1a', .010)
    def paddles(f):
        for s in (-1, 1): f.fill([(s * .24 - .11, -.22), (s * .24 + .11, -.22), (s * .24 + .11, -.17), (s * .24 - .11, -.17)], STEEL, w=.010); f.fill([(s * .24 - .08, -.17), (s * .24 + .08, -.17), (s * .24 + .05, .0), (s * .24 + .05, .14), (s * .24 - .05, .14), (s * .24 - .05, .0)], '#2b3036', w=.012); f.oval((s * .24, .08), .022, .022, '#d8332a'); f.stroke(spline([(s * .24, .14), (s * .22, .27), (s * .08, .30), (0, .22)]), '#20242a', .022)
        f.stroke([(-.10, -.20), (-.04, -.15), (.0, -.23), (.05, -.16), (.10, -.20)], '#a8e4ff', .020); f.glow((0, -.19), .16, .8)
    return {'pipe': pipe, 'axe': axe, 'revolver': revolver, 'shotgun': shotgun, 'spirit': lambda f: bottle(Figure(f.s, f.x, f.y + 10, f.k * .72)), 'paddles': paddles}


def sheet():
    W, H = 1980, 1330
    s = Sheet(W, H, 'CRABEN HOSPITAL / FIGHT BACK', 'HARRY, FIVE KINDS OF MONSTERS YOU CAN KILL, AND WHAT YOU KILL THEM WITH', 'Design sheet of the small monsters of Craben Hospital, the weapons and the rules of fighting.')
    s.o[:] = [o.replace(' / NORTH UP', '') for o in s.o]
    s.o.append('''<defs><filter id="soft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="9"/></filter>
<radialGradient id="amber"><stop offset="0" stop-color="#ffe2a0"/><stop offset=".25" stop-color="#ffb03a" stop-opacity=".75"/><stop offset="1" stop-color="#ff8a1a" stop-opacity="0"/></radialGradient>
<radialGradient id="lamp" cx=".3" cy=".4" r=".85"><stop offset="0" stop-color="#7f8d86"/><stop offset=".5" stop-color="#434f50"/><stop offset="1" stop-color="#161c20"/></radialGradient>
<linearGradient id="beam"><stop offset="0" stop-color="#fff3cf" stop-opacity=".5"/><stop offset="1" stop-color="#fff3cf" stop-opacity="0"/></linearGradient>
<clipPath id="stage"><rect x="26" y="78" width="1928" height="596"/></clipPath></defs>''')
    s.panel(14, 46, W - 28, 770, 'A WHO YOU ARE, AND WHO IS IN YOUR WAY', 'lines every 0.5 m')
    k, ground = 238, 640
    s.o.append('<g clip-path="url(#stage)">'); s.rect(26, 78, 1928, 596, 'url(#lamp)'); s.rect(26, ground - 1.25 * k, 1928, 1.25 * k, '#22403c', 'none', 0, 'fill-opacity=".55"')
    for i in range(42): s.line(26 + i * 48, ground - 1.25 * k, 26 + i * 48, ground, '#0d1719', 1.3, 'stroke-opacity=".6"')
    for i in range(1, 7): s.line(26, ground - i * 48, 1954, ground - i * 48, '#0d1719', 1.3, 'stroke-opacity=".6"')
    s.rect(26, ground - 1.27 * k, 1928, 7, '#6d7f78', 'none', 0, 'fill-opacity=".7"'); s.rect(26, ground, 1928, 40, '#171c1e')
    for m in range(1, 5): s.line(66, ground - m * .5 * k, 1954, ground - m * .5 * k, '#dfe8ec', 1, 'stroke-opacity=".17"'); s.text(34, ground - m * .5 * k + 5, f'{m * .5:.1f}', 13, INK)
    at = [(200, harry, 'HARRY', 'You. 1.84 m', 1), (452, sleepless, 'THE SLEEPLESS', '1.76 m', 2), (775, dragger, 'THE DRAGGER', '0.7 m high, 2 m long', 3), (1082, kettle, 'THE KETTLE', '1.76 m', 4), (1440, orderly, 'THE ORDERLY', '2.18 m', 5), (1768, spills, 'THE SPILLS', '0.2 to 0.4 m', 6)]
    for x, d, *_ , seed in at: d(Figure(s, x, ground, k, 1, seed))
    s.o.append('</g>')
    head = {'HARRY': 176, 'THE SLEEPLESS': 188, 'THE DRAGGER': 440, 'THE KETTLE': 160, 'THE ORDERLY': 104, 'THE SPILLS': 510}
    for x, _, a, b, _ in at: s.text(x - (20 if a == 'HARRY' else 0), head[a], a, 18, NARROW if a == 'HARRY' else WIDE, 'middle', True, '#11151a'); s.text(x, 664, b, 12.5, INK, 'middle', halo='#11151a')
    texts = [('He pulled Aliebel out', 'of the sea. Three wounds', 'and he falls. A bandage', 'heals one.'), ('A doctor who drank.', 'Slow, never stops, eyes', 'taped open. Weak spot:', 'the light in his chest.'), ('Under beds and shelves.', 'Holds you by the leg.', 'Weak spot: the head.', 'Jump, or hit down.'),
             ('The cook. Spits hot', 'coffee, 7 m far. Weak', 'spot: the belly. Fire or', 'a bullet: it bursts.'), ('Grown into a bed. From', 'the front nothing gets', 'through. Weak spot: his', 'back. Shock him first.'), ('Coffee that stands up.', 'Out of sinks and drains,', 'always several. One hit', 'each. Fire takes all.')]
    for (x, *_), ls in zip(at, texts):
        for i, l in enumerate(ls): s.text(x, 704 + i * 20, l, 13.5, INK, 'middle')
    count = {n: sum(m.foes.get(n, 0) for m in M) for n in FOES if n.islower()}
    for (x, *_), n in zip(at[1:], ('sleepless', 'dragger', 'kettle', 'orderly', 'spill')): s.text(x, 796, f'{count[n]} in the 20 missions', 12.5, SOFTINK, 'middle')
    s.text(at[0][0], 796, 'afraid of nothing but the sea', 12.5, SOFTINK, 'middle')

    # Weapons and how many hits.
    y, h = 826, H - 14 - 826
    s.panel(14, y, 1246, h, 'B WHAT YOU KILL THEM WITH', 'number of hits / on the weak spot half as many')
    arms = [('pipe', 'Iron pipe', 'mission 2', 'breaks after 8 hits'), ('axe', 'Fire axe', 'mission 6', 'never breaks'), ('revolver', 'Revolver', 'mission 4', 'very loud'), ('spirit', 'Burning bottle', 'mission 11', 'all within 2 m'), ('paddles', 'Shock paddles', 'mission 13', 'stops them for 4 s'), ('shotgun', 'Shotgun', 'mission 17', 'only near, 5 m')]
    pics = arm_pictures(); x0, step = 150, 184
    for i, (key, name, when, what) in enumerate(arms):
        cx = x0 + 70 + i * step; s.rect(cx - 82, y + 38, 166, 104, '#20282c', '#59646d'); pics[key](Figure(s, cx, y + 96, 150, 1, 2)); s.text(cx, y + 162, name, 14, WIDE, 'middle', True); s.text(cx, y + 180, when, 12, SOFTINK, 'middle'); s.text(cx, y + 197, what, 12, SOFTINK, 'middle')
    names = [('spill', 'Spill'), ('sleepless', 'Sleepless'), ('dragger', 'Dragger'), ('kettle', 'Kettle'), ('orderly', 'Orderly'), ('BRIAN', 'Brian'), ('BELLA', 'Bella'), ('DOC', 'Doc')]
    for j, (n, label) in enumerate(names):
        yy = y + 230 + j * 27; s.line(26, yy - 18, 1248, yy - 18, '#39434a'); s.text(28, yy, label, 13.5, INK if n.islower() else WEAKC, bold=not n.islower())
        for i, (key, *_) in enumerate(arms):
            hits = math.ceil(FOES[n] / HURTS[key]); best = {'spill': 'spirit', 'sleepless': 'axe', 'dragger': 'axe', 'kettle': 'spirit', 'orderly': 'paddles', 'BRIAN': 'shotgun', 'BELLA': 'revolver', 'DOC': 'shotgun'}[n]
            cx = x0 + 70 + i * step
            early = n == 'BRIAN' and key in ('spirit', 'paddles', 'shotgun') or n == 'BELLA' and key == 'shotgun'
            if n == 'BRIAN': best = 'revolver'
            if key == best: s.rect(cx - 30, yy - 14, 60, 19, '#1d4a33', 'none', 0, 'rx="4"')
            s.text(cx, yy, '-' if early else hits, 13.5, HIDEC if key == best else SOFTINK if early else INK, 'middle', key == best)
    s.text(28, y + 458, 'Green: a good choice.  - : you do not have it yet.  Doc: only while he is stuck in the cistern.', 12.8, SOFTINK)
    s.text(28, y + 480, 'Kitchen knives and bottles from Waipu are here too, to stab, to throw and to lead them away.', 12.8, SOFTINK)

    rx, rw = 1270, W - 14 - 1270
    s.panel(rx, y, rw, 300, 'C WHAT IS NEW, AND ONLY IN CRABEN')
    for i, (a, b) in enumerate((('Killed is killed', 'They stay down, also after loading.'), ('Three wounds', 'Red edges on the screen show how many.'), ('Bandages', '4 seconds. Not while somebody holds you.'), ('Bullets', f'{sum(m.bullets for m in M)} in the whole hospital. No boss needs one.'), ('Noise', 'A shot is heard on the whole floor.'), ('Safe rooms', 'One on each floor. Saves and heals.'), ('Easy / hard', 'More or fewer wounds, bullets and hints.'))):
        s.text(rx + 16, y + 54 + i * 34, a, 13.8, WIDE, bold=True); s.text(rx + 190, y + 54 + i * 34, b, 13.2, INK)
    s.panel(rx, y + 310, rw, h - 310, 'D WAIPU STAYS AS IT IS')
    for i, l in enumerate(('In Waipu nothing can be killed, you hide and run. Here you', 'fight. So both maps feel different.', 'Low-end phones: never more than 5 small ones at a time, and', 'the same ones are used again: 5 kinds, 2 looks each.', 'No blood: they are full of coffee, and fall apart into it.')): s.text(rx + 16, y + 362 + i * 22, l, 13.2, INK if i != 4 else SOFTINK)
    s.save('08_fighting')


if __name__ == '__main__':
    sheet()
