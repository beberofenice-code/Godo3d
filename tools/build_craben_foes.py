"""Builds the other monsters of Craben, as on docs/sketches/craben/05_monsters.svg and 08_fighting.svg: the kettle, the orderly,
Doc and Bella. All of them on the same bones, 1.8 m high: their scenes make them as large as they are.

    python3 tools/build_craben_foes.py [kettle orderly doc bella]        (needs numpy)

This overwrites the .glb. The scripts in scripts/craben expect the speeds below, for the size in the scene, and the takes by name.
"""
import math
import os
import sys

import numpy as np

import human
from charkit import blend, euler, shade, skin, smooth, write_glb
from craben_body import *

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters')
WHITE, BLUE, COAT, STAIN = '#d8d4c6', '#4d748c', '#cfcabb', '#7d5636'
sin, cos, tau = math.sin, math.cos, math.tau
SIZE = {'kettle': 1., 'orderly': 1.2, 'doc': 1.5, 'bella': 1.33}


def trunk(p): return human.trunk(p)


# ================================================================ the kettle: a cook who has become one
def kettle():
    b = Body(808); m = b.m; HD = only('Head')
    b.legs('#2b2d33', '#d9d6cc', 1.02, stripes='#454a55')
    B = [((0, .60, .02), .20, .16, .16), ((0, .66, .05), .34, .30, .20), ((0, .76, .08), .435, .40, .24), ((0, .88, .09), .465, .43, .25), ((0, 1.00, .08), .445, .41, .24), ((0, 1.12, .05), .37, .33, .22), ((0, 1.23, .02), .27, .23, .18), ((0, 1.33, 0), .20, .14, .14),
         ((0, 1.42, -.01), .150, .095, .10), ((0, 1.47, -.012), .078, .064, .07)]
    low = lambda p: blend(trunk(p), only('Spine'), .6) if p[1] < 1.2 else trunk(p)
    m.loft(B, lambda j, a: shade('#7a4628', (.16 if (a < 50 or a > 310) else -.05 if a < 100 or a > 260 else -.30) - .05 * (j % 2)) if j < 6 else shade(WHITE, -.05 if a < 90 or a > 270 else -.18), low, n=20, power=2.1)
    # Rivets round him, as on a boiler.
    for i in range(16):
        t = -76 + i * 152 / 15; x = .455 * sin(math.radians(t)); m.box(b.on(B, x, 1.045, .004, power=2.1), (.022, .022, .014), '#b07a48', low)
    # The light in it, and the veins of it.
    for k, c, g in ((.150, HOLE, 'body'), (.128, AMBER, 'glow'), (.066, CORE, 'glow')): b.fill(b.round(B, 0, .86, k, .07, .006 + (.15 - k) * .06, 16, 1.0), c, low, g)
    for i in range(13):
        t = tau * i / 13 + .1; l = .20 + .05 * ((i * 5) % 3); pts = [(sin(t + .22 * sin(q * 3 + i)) * (.13 + l * q / 4), .86 + cos(t + .22 * sin(q * 3 + i)) * (.12 + l * .85 * q / 4)) for q in range(5)]
        if all(abs(x) < .43 and .64 < y < 1.2 for x, y in pts): b.vein(B, pts, .012, low)
        else: b.vein(B, [q for q in pts if abs(q[0]) < .42 and .65 < q[1] < 1.2] or pts[:2], .010, low)
    # What is left of the apron: a bib, its straps, and rags beside the belly.
    m.quad([b.on(B, x, y, .008) for x, y in ((-.115, 1.42), (.115, 1.42), (.15, 1.20), (-.15, 1.20))], shade(WHITE, .1), low, out_dir=(0, 0, 1))
    for i in range(6): x = -.15 + i * .05; m.tri([b.on(B, x, 1.202, .008), b.on(B, x + .05, 1.202, .008), b.on(B, x + .025, 1.202 - .04 - .03 * (i % 3), .010)], shade(WHITE, -.06), low, out_dir=(0, 0, 1))
    for x, y, w, h in ((-.05, 1.36, .05, .06), (.06, 1.28, .07, .05), (.02, 1.22, .04, .05)): b.patch(B, x, y, w, h, shade(STAIN, .1), low, .012)
    for s in (-1, 1): m.ribbon([b.on(B, s * .10, 1.40, .006), (s * .10, 1.455, .02), (s * .095, 1.45, -.06)], .034, shade(WHITE, .05), only('UpperChest'), lambda p: (0, 1, .3), .006)
    # Arms: one is the handle, the other a hand that asks for the cup.
    b.arm('Left', '#e9e6da', '#b7a898', 1.05); b.arm('Right', WHITE, '#a08c7a', 1.0, .5, True)
    # Neck and head are the spout.
    N = '#6b3c22'; w = lambda p: blend(blend(only('UpperChest'), only('Neck'), smooth((p[1] - 1.45) / .05)), HD, smooth((p[1] - 1.54) / .05 + .5))
    m.loft([((0, 1.42, -.01), .080, .07, .075), ((0, 1.50, .0), .062, .058, .06), ((0, 1.56, .012), .066, .066, .066), ((0, 1.62, .018), .084, .086, .084), ((0, 1.68, .016), .090, .088, .090), ((0, 1.74, .006), .080, .070, .080), ((0, 1.76, 0), .05, .04, .05)], lambda j, a: shade(N, (.16 if a < 60 or a > 300 else -.12) - .05 * (j % 2)), w, n=12)
    m.loft([((0, 1.612, .085), .052, .046, .050), ((0, 1.618, .150), .044, .040, .044), ((0, 1.645, .225), .036, .034, .036), ((0, 1.690, .295), .030, .030, .030), ((0, 1.725, .335), .036, .034, .034)], lambda j, a: shade(N, .14 if a < 80 or a > 280 else -.18), HD, n=10, axis='z')
    m.loft([((0, 1.727, .337), .026, .025, .025), ((0, 1.730, .345), .010, .010, .010)], AMBER, HD, n=8, axis='z', material='glow')
    for s in (-1, 1):
        for r, z, c, g in ((.026, .002, '#1c0f08', 'body'), (.019, .005, AMBER, 'glow'), (.010, .007, CORE, 'glow')):
            pts = [np.array([s * .046 + r * sin(tau * i / 9), 1.692 + r * cos(tau * i / 9), .098 - 4.5 * (.046 + s * r * sin(tau * i / 9)) ** 2 + z]) for i in range(9)]; b.fill(pts, c, HD, g)
        m.box((s * .046, 1.726, .094), (.050, .011, .016), '#2a1a12', HD, euler(y=s * 24, z=-s * 18))
    m.loft([((0, 1.735, .002), .094, .092, .096), ((0, 1.785, .0), .098, .096, .100)], '#f0ede2', HD, n=14)
    m.loft([((0, 1.785, 0), .100, .098, .102), ((.01, 1.83, 0), .138, .132, .140), ((.018, 1.88, -.005), .142, .136, .146), ((.02, 1.915, -.008), .110, .104, .112), ((.02, 1.925, -.01), .04, .04, .04)], lambda j, a: shade('#f0ede2', -.10 * (int(a / 26) % 2)), HD, n=14)

    handle = lambda r, k=0.: r.update(LeftUpperArm=euler(x=8 + k, z=58), LeftLowerArm=euler(x=10, z=-104), LeftHand=euler(z=-30), LeftMiddleProximal=euler(z=-20))
    def asks(r, up=0., sway=0.): r.update(RightUpperArm=euler(x=-34 + sway - up, z=-26), RightLowerArm=euler(x=-50), RightHand=euler(x=-10), RightMiddleProximal=euler(z=20))
    def boils(r, p, much=1.):
        r['Spine'] = euler(x=-6 + 1.5 * much * sin(tau * p * 6), z=1.6 * much * sin(tau * p * 4)); handle(r, 3 * sin(tau * p)); asks(r, 0, 4 * sin(tau * p + 1)); r['Head'] = r.get('Head', np.eye(3)) @ euler(x=4 * sin(tau * p * 2), z=6 * sin(tau * p))
    def waddles(r, p): r['Hips'] = r['Hips'] @ euler(z=6 * sin(tau * p)); r['Spine'] = euler(x=-9, z=-9 * sin(tau * p)); handle(r, 5 * cos(tau * p)); asks(r, 0, 9 * cos(tau * p)); r['Head'] = euler(x=5, z=5 * sin(tau * p + 1))
    A = {'LeftUpperArm': (8, 0, 58), 'LeftLowerArm': (10, 0, -104), 'RightUpperArm': (-34, 0, -26), 'RightLowerArm': (-50, 0, 0)}
    s0, h0 = b.stand(10, {**A, 'Spine': (-6, 0, 0)}); s1, h1 = b.stand(22, {**A, 'Spine': (-20, 0, 0), 'Chest': (-12, 0, 0), 'Head': (-24, 0, 0), 'RightUpperArm': (20, 0, -50)}); s2, h2 = b.stand(26, {**A, 'Spine': (12, 0, 0), 'Chest': (14, 0, 0), 'Head': (-6, 0, 0), 'RightUpperArm': (30, 0, -60)})
    spit = b.keyed(1.5, [(0, s0, h0, 0), (.36, s1, h1, -.08), (.44, s1, h1, -.09), (.52, s2, h2, .08), (.72, s2, h2, .06), (1, s0, h0, 0)], 36)
    fall = b.fall(1.6, A, {'LeftUpperArm': (6, 0, 60), 'LeftLowerArm': (0, 0, -60), 'RightUpperArm': (6, 0, -56), 'RightLowerArm': (-20, 0, 0)}, .30)
    return b, {'Drink': b.still(2.4, .905, 0, boils), 'Idle': b.still(1.6, .900, 0, boils), 'Walk': b.moving(.8, .92, .60, .24, .885 - .92, .012, .05, -6, 20, 0, 0, 10, 4, wear=waddles), 'Hunt': b.moving(1.5, .72, .56, .30, .88 - .92, .016, .07, -6, 24, 2, 0, 10, 5, wear=waddles), 'Grab': spit, 'Fall': fall}, np.array([0, .86, .53])


# ================================================================ the orderly: a bed has grown to his front
def orderly():
    b = Body(212); m = b.m; UC = only('UpperChest'); T = trunk
    b.legs(BLUE, '#d9d6cc', 1.42)
    B = [((0, .80, 0), .19, .14, .16), ((0, .92, 0), .215, .165, .175), ((0, 1.04, 0), .220, .180, .170), ((0, 1.18, -.01), .245, .180, .185), ((0, 1.32, -.02), .275, .165, .205), ((0, 1.41, -.03), .235, .120, .175), ((0, 1.47, -.02), .125, .080, .11)]
    m.loft(B, lambda j, a: shade(BLUE, (.06 if a < 50 or a > 310 else -.04 if a < 110 or a > 250 else -.14) - .04 * (j % 2)), T, n=16)
    for x, y, w, h in ((-.12, .98, .10, .10), (.10, 1.12, .08, .12)): b.patch(B, x, y, w, h, shade(STAIN, -.1), T)
    # The light sits in his back, and nobody has told him.
    b.light(B, 0, 1.20, .068, T, BLUE, back=True)
    for i in range(9):
        t = tau * i / 9 + .3; pts = [(sin(t + .2 * sin(q * 2 + i)) * (.066 + .034 * q), 1.20 + cos(t + .2 * sin(q * 2 + i)) * (.074 + .034 * q)) for q in range(4)]; b.vein(B, pts, .007, T, back=True)
    # The bed, from his knees to his chest: frame, bars, mattress, straps, wheels.
    BED = only('Spine'); z0, z1, x1, y0, y1 = .30, .36, .30, .42, 1.36; W = '#dcd9cf'
    m.box((0, (y0 + y1) / 2, z0), (x1 * 2 - .06, y1 - y0 - .06, .08), '#c9c1ab', BED); m.box((0, 1.21, z1), (.44, .20, .07), '#e6e2d4', BED)
    for x in (-x1, x1): m.box((x, (y0 + y1) / 2, z0 + .02), (.045, y1 - y0 + .12, .045), W, BED)
    for y in (y0, .74, 1.05, y1): m.box((0, y, z0 - .02), (x1 * 2, .035, .035), W, BED)
    for x in (-x1 - .035, x1 + .035):
        for z in (z1 + .06, z1 + .13): m.tube([(x, .66, z), (x, .92, z), (x, 1.18, z)], .012, '#aeb6b8', BED)
        m.tube([(x, .66, z0), (x, .66, z1 + .12)], .012, '#aeb6b8', BED); m.tube([(x, 1.18, z0), (x, 1.18, z1 + .12)], .012, '#aeb6b8', BED)
    for x in (-x1, x1):
        for y in (y0 - .04, y1 + .05): m.box((x, y, z1 + .02), (.03, .05, .10), '#7e8688', BED); m.loft([((x - .016, y, z1 + .11), .008, .045, .045), ((x + .016, y, z1 + .11), .008, .045, .045)], '#1c1c1c', BED, n=8, axis='z') if False else m.box((x, y, z1 + .11), (.03, .085, .085), '#1c1c1c', BED, euler(x=45)); m.box((x, y, z1 + .11), (.032, .085, .085), '#1c1c1c', BED)
    for y in (.62, .88, 1.12): m.box((0, y, z0 + .045), (x1 * 2 - .05, .05, .012), '#5a3a24', BED); m.box((.04, y, z0 + .053), (.06, .062, .010), '#9aa2a4', BED)
    for x, y, w, h in ((-.12, .56, .18, .16), (.12, .98, .14, .12), (-.06, 1.00, .10, .14)): m.box((x, y, z0 + .0415), (w, h, .003), shade(STAIN, -.15), BED)
    for i in range(10):                                                                                     # where flesh and frame are one
        s = -1 if i % 2 else 1; y = .60 + .075 * i; m.tube([b.on(B, s * .16, max(.82, y), -.02), (s * (.20 + .03 * (i % 3)), y, .20), (s * .26, y + .02, z0 - .02)], .020, shade('#8d6e5a', -.1 * (i % 3)), BED)
    for side in ('Left', 'Right'): b.arm(side, BLUE, '#a88f7c', 1.75, .85, True)
    # Head: small on so much of him.
    b.neck('#a08c7a', 1.7); P, face, spot = b.head('#a99784', size=1.06, eyes='frown', mouth=False)
    m.box(face(0, 1.574, .030), (.052, .008, .008), '#1a0c06', only('Head'))
    for x in (-.016, 0, .016): m.box(face(x, 1.578, .032), (.010, .010, .006), '#c9bfa2', only('Head'))
    for a in ([(.030, 1.70), (.044, 1.728), (.030, 1.752)], [(-.02, 1.70), (-.034, 1.73), (-.022, 1.756)], [(.050, 1.63), (.058, 1.60), (.044, 1.576)]):
        for p, q in zip(a, a[1:]): m.box((face(*p, .004) + face(*q, .004)) / 2, (.006, .032, .004), '#6b3f22', only('Head'), euler(z=20 * (1 if p[0] < q[0] else -1)))
    m.loft([((0, 1.722, -.008), .084, .078, .104), ((0, 1.768, -.010), .078, .072, .098), ((0, 1.806, -.014), .046, .042, .058)], lambda j, a: shade(BLUE, .08 - .1 * (int(a / 30) % 2)), only('Head'), n=14)
    grip = lambda r, k=0.: [r.update({side + 'UpperArm': euler(x=-20 + k, z=s * 26, y=s * 8), side + 'LowerArm': euler(x=-74 - k * .4, y=-s * 26), side + 'Hand': euler(x=-12), side + 'MiddleProximal': euler(z=-s * 40)}) for side, s in (('Left', 1), ('Right', -1))]
    def stands(r, p): r['Spine'] = euler(x=4 + 2 * sin(tau * p)); r['Head'] = euler(x=6, y=10 * sin(tau * p), z=4 * sin(tau * 2 * p)); grip(r, 3 * sin(tau * p))
    def pushes(r, p): r['Spine'] = r['Spine'] @ euler(z=4 * sin(tau * p)); grip(r, 4 * cos(tau * 2 * p)); r['Head'] = euler(x=2, z=5 * sin(tau * p))
    G = {}; [G.update({side + 'UpperArm': (-20, s * 8, s * 26), side + 'LowerArm': (-74, -s * 26, 0), side + 'MiddleProximal': (0, 0, -s * 40)}) for side, s in (('Left', 1), ('Right', -1))]
    s0, h0 = b.stand(14, {**G, 'Spine': (4, 0, 0)}); s1, h1 = b.stand(34, {**G, 'Spine': (-14, 0, 0), 'Chest': (-8, 0, 0)}); s2, h2 = b.stand(30, {**G, 'Spine': (22, 0, 0), 'Chest': (12, 0, 0), 'Head': (-20, 0, 0)}); s2['RightUpperLeg'] = (24, 0, 0); s2['RightLowerLeg'] = (18, 0, 0)
    ram = b.keyed(1.5, [(0, s0, h0, 0), (.36, s1, h1, -.16), (.46, s1, h1, -.17), (.58, s2, h2, .34), (.70, s2, h2, .34), (1, s0, h0, 0)], 36)
    # He goes down on his face, onto the bed.
    down, _ = b.stand(10, G); knees = {**G, 'Hips': (14, 0, 0), 'LeftUpperLeg': (-40, 0, 0), 'LeftLowerLeg': (110, 0, 0), 'RightUpperLeg': (-36, 0, 0), 'RightLowerLeg': (112, 0, 0), 'LeftFoot': (40, 0, 0), 'RightFoot': (40, 0, 0)}
    flat = {**G, 'Hips': (86, 0, 4), 'LeftUpperLeg': (4, 0, 8), 'LeftLowerLeg': (4, 0, 0), 'RightLowerLeg': (10, 0, 0), 'LeftFoot': (40, 0, 0), 'RightFoot': (40, 0, 0), 'Head': (-20, 30, 0)}
    s, out, _ = b.keyed(2.0, [(0, down, h0, 0), (.2, {**down, 'Spine': (-12, 0, 0)}, h0, -.05), (.46, knees, .62, 0), (.60, knees, .60, .02), (.80, flat, .46, .24), (.87, {**flat, 'Hips': (82, 0, 4)}, .50, .24), (1, flat, .46, .24)], 40)
    for i, (r, o) in enumerate(out): out[i] = r, o + (0, max(0., -skin(m, b.sk, r, o)[:, 1].min()) if i > 0 else 0, 0)
    return b, {'Drink': b.still(3.2, .895, 0, stands), 'Idle': b.still(3.2, .895, 0, stands), 'Walk': b.moving(.8, 1.1, .62, .27, .870 - .92, .012, .04, -4, 18, 8, 0, 20, 4, wear=pushes), 'Hunt': b.moving(1.6, .78, .56, .34, .86 - .92, .018, .07, -6, 26, 14, 0, 20, 5, wear=pushes), 'Grab': ram, 'Fall': (s, out, 0)}, np.array([0, 1.20, -.19])


# ================================================================ Doc: everybody he did not treat has become a part of him
def doc():
    b = Body(1010, {'LeftShoulder': (.20, 1.44, 0), 'LeftUpperArm': (.46, 1.40, .02), 'LeftLowerArm': (.60, .98, .02), 'LeftHand': (.60, .46, .06), 'LeftMiddleProximal': (.60, .27, .07),
                    'RightShoulder': (-.20, 1.44, 0), 'RightUpperArm': (-.44, 1.38, .02), 'RightLowerArm': (-.52, 1.06, .02), 'RightHand': (-.55, .76, .06), 'RightMiddleProximal': (-.555, .67, .065)}); m = b.m; T = trunk
    b.legs('#3a3b40', '#a08c7a', 1.35, toes='#a08c7a')
    for side, s in (('Left', 1), ('Right', -1)):                                                            # his trousers end in rags
        for i in range(7): a = tau * i / 7; c = np.array([s * .127, .12, -.006]); m.tri((c + (.09 * sin(a - .3), 0, .1 * cos(a - .3)), c + (.09 * sin(a + .3), 0, .1 * cos(a + .3)), c + (.095 * sin(a), -.05 - .03 * (i % 3), .105 * cos(a))), '#2c2d31', human.limb(side), out_dir=(sin(a), 0, cos(a)))
    B = [((0, .78, .02), .20, .16, .17), ((0, .92, .03), .28, .23, .22), ((0, 1.06, .04), .36, .28, .27), ((0, 1.20, .04), .44, .31, .32), ((0, 1.33, .02), .50, .30, .37), ((0, 1.45, -.02), .47, .24, .40), ((0, 1.55, -.06), .36, .16, .34), ((0, 1.63, -.10), .20, .10, .22), ((0, 1.66, -.11), .08, .05, .10)]
    m.loft(B, lambda j, a: shade('#8d7a6a', (.02 if a < 60 or a > 300 else -.18) - .07 * ((j + int(a / 22)) % 2)), T, n=18)
    C = [(c, w + .022, f + .015, k + .025) for c, w, f, k in B[:-1]]; C[0] = ((0, .62, .02), .27, .20, .24)
    m.loft(C, lambda j, a: shade(COAT, (.06 if j > 4 else 0) - (.14 if 100 < a < 260 else 0) - .06 * (int(a / 19) % 2) - (.12 if j == 0 else 0)), T, n=17, arc=(48, 312))
    for i in range(15):                                                                                     # the hem in rags
        a0, a1 = (math.radians(50 + (260) * k / 15) for k in (i, i + 1)); q = lambda a, y, e=0.: np.array([(.27 + e) * sin(a), y, .02 + (.20 if cos(a) > 0 else .24) * cos(a) * (1 + e)])
        m.tri((q(a0, .625), q(a1, .625), q((a0 + a1) / 2, .625 - .05 - .05 * ((i * 7) % 4) / 3, .02)), shade(COAT, -.25), T, out_dir=q((a0 + a1) / 2, 0))
    for x, y, w, h in ((.34, .98, .09, .14), (-.33, 1.10, .08, .12), (.30, .80, .07, .08), (-.27, .86, .08, .10)): b.patch(C, x, y, w, h, shade(STAIN, -.05), T, .005)
    # His own face, sunk into his chest. The glasses are still on it.
    f = lambda x, y, z=0.: b.on(B, x, y, z); F = '#b3a08d'; cy = 1.24
    ring = lambda r, h, z, wob=0., n=16, x=0., y=cy: [f(x + r * (1 + wob * sin(i * 2.3)) * sin(tau * i / n), y + h * (1 + wob * cos(i * 1.7)) * cos(tau * i / n), z) for i in range(n)]
    o, p, q = ring(.200, .235, .004, .06), ring(.165, .200, -.010, .04), ring(.115, .15, .022); b.between(o, p, shade(F, -.45), T); b.between(p, q, lambda i: shade(F, -.12 - .08 * (i % 2)), T); b.fill(q, F, T)
    m.loft([((0, 1.18, .37), .024, .030, .02), ((0, 1.215, .355), .018, .034, .02), ((0, 1.28, .33), .012, .022, .02)], shade(F, .08), T, n=6)
    for s in (-1, 1):
        x = s * .066; y = cy + .055
        for r, z, c, g in ((.058, .040, '#1d1a17', 'body'), (.050, .046, AMBER, 'glow'), (.026, .050, CORE, 'glow')): b.fill(ring(r, r, z, x=x, y=y, n=12), c, T, g)
        m.box(f(s * .055, cy + .130, .03), (.085, .016, .02), '#4a4038', T, euler(z=s * 18))
    m.box(f(0, cy + .058, .05), (.030, .008, .010), '#1d1a17', T)
    b.fill(ring(.062, .066, .026, .05, y=cy - .098), '#120805', T); b.fill(ring(.036, .036, .030, .05, y=cy - .104), AMBER, T, 'glow')
    for i in range(5): m.box(f(-.040 + .020 * i, cy - .046 - .006 * abs(i - 2), .032), (.015, .022, .010), '#d5ccb0', T); m.box(f(-.034 + .017 * i, cy - .150 + .005 * abs(i - 2), .032), (.013, .016, .010), '#c9bfa2', T)
    m.ribbon([f(-.02, 1.09, .015), f(.01, 1.00, .02), f(-.015, .90, .02), f(.02, .80, .02)], .060, '#7c1d1a', T, lambda q: (0, .1, 1), .012); m.box(f(-.02, 1.095, .022), (.05, .035, .03), '#8e2420', T)
    # Three of those who waited: on his shoulders.
    for x, y, z, k, turn, eyes, tone in ((.30, 1.56, .06, .74, 18, 'open', '#a2968a'), (-.29, 1.55, .08, .70, -20, 'shut', '#94887c'), (-.02, 1.68, .02, .82, 4, 'wide', '#ab9d8d')):
        n = Body(3); n.head(tone, size=k, eyes=eyes); R = euler(y=turn, z=-turn * .7); c = np.array([0, 1.55, 0])
        for mat, tris in n.m.tris.items():
            m.tris.setdefault(mat, []).extend([([R @ (q - c) + (x, y, z) for q in p], R @ v, col, [T(np.array([x, y - .05, z]))] * 3) for p, v, col, _ in tris])
        m.loft([((x * .92, y - .08, z - .05), .085, .07, .08), ((x, y + .03, z + .01), .045, .04, .05)], shade(tone, -.2), T, n=8)
    # One arm for all who had to wait, with the watch on it. The other listens.
    a, e, h, d = (b.at('Left' + n) for n in ('UpperArm', 'LowerArm', 'Hand', 'MiddleProximal')); U, L, H, G = (only('Left' + n) for n in ('UpperArm', 'LowerArm', 'Hand', 'MiddleProximal'))
    w = lambda p: blend(blend(blend(only('UpperChest'), U, smooth((p[0] - .36) / .10)), L, smooth((e[1] - p[1]) / .14 + .5)), H, smooth((h[1] - p[1]) / .06 + .5))
    m.loft([((.34, 1.46, 0), .13, .15, .16), ((.47, 1.42, .01), .16, .17, .19), ((.53, 1.28, .02), .15, .16, .17), ((.57, 1.12, .02), .13, .14, .14), ((.60, 1.00, .02), .14, .14, .15), ((.605, .88, .02), .15, .16, .16)], lambda j, g: shade(COAT, -.04 - (.14 if 100 < g < 260 else 0) - .05 * (int(g / 30) % 2)), w, n=11)
    m.loft([((.60, .92, .02), .125, .135, .135), ((.605, .74, .03), .145, .15, .15), ((.60, .56, .05), .115, .12, .12), ((.60, .47, .06), .10, .11, .11)], lambda j, g: shade('#9a8472', -.10 * (int(g / 33 + j) % 2)), w, n=11)
    m.loft([((.60, .575, .05), .124, .130, .130), ((.60, .535, .055), .118, .126, .124)], '#2a1c14', w, n=11, caps=(False, False)); m.loft([((.60, .555, .175), .055, .055, .055), ((.60, .555, .205), .050, .050, .050)], '#b98d3a', L, n=12, axis='z'); m.loft([((.60, .555, .206), .040, .040, .040), ((.60, .555, .209), .040, .040, .040)], '#e8e3cf', L, n=12, axis='z')
    m.box((.60, .568, .211), (.006, .030, .003), DARK, L); m.box((.610, .555, .211), (.022, .006, .003), DARK, L)
    m.loft([((.60, .48, .06), .10, .11, .11), ((.60, .40, .07), .135, .15, .14), ((.60, .30, .075), .130, .155, .14), ((.60, .26, .075), .11, .13, .12)], lambda j, g: shade('#9a8472', -.06 - .08 * (int(g / 40) % 2)), H, n=11)
    for i in range(4): z = .175 - .068 * i; m.loft([((.605, .29, z), .036, .036, .034), ((.590, .17, z), .038, .036, .036), ((.540, .115, z), .032, .030, .030)], shade('#927c6a', -.06 * (i % 2)), G, n=7); m.box((.512, .105, z), (.018, .022, .034), '#2b2018', G)
    m.loft([((.52, .36, .19), .036, .036, .036), ((.49, .24, .20), .030, .030, .030)], '#927c6a', H, n=6)
    b.arm('Right', COAT, '#a08c7a', .95, .75, False)
    c = b.at('RightMiddleProximal'); RH = only('RightHand'); m.loft([((c[0] + .03, c[1] + .02, c[2]), .010, .050, .050), ((c[0] + .045, c[1] + .02, c[2]), .010, .044, .044)], '#b8c0c2', RH, n=12) ; m.box((c[0] + .050, c[1] + .02, c[2]), (.006, .062, .062), AMBER, RH, euler(x=45), material='glow'); m.box((c[0] + .052, c[1] + .02, c[2]), (.006, .062, .062), CORE, RH, material='glow')
    m.tube([(c[0] + .03, c[1] + .05, c[2] - .03), (-.50, .82, .16), (-.40, 1.0, .30), (-.22, 1.10, .36)], .012, '#24282a', lambda p: blend(only('RightHand'), T(p), smooth((p[0] + .52) / .2)))
    def base(r, k=0., s=0.): r.update(LeftUpperArm=euler(x=8 + k, z=4), LeftLowerArm=euler(x=-14), LeftMiddleProximal=euler(z=-14), RightUpperArm=euler(x=-52 + s, z=-14), RightLowerArm=euler(x=-46), RightHand=euler(x=-14, y=30))
    def listens(r, p): r['Spine'] = euler(x=8 + 2 * sin(tau * p)); base(r, 3 * sin(tau * p), 10 * sin(tau * p)); r['Chest'] = euler(y=8 * sin(tau * p))
    def stomps(r, p): r['Spine'] = r['Spine'] @ euler(z=6 * sin(tau * p)); base(r, 22 * cos(tau * p), -10 * cos(tau * p)); r['Chest'] = euler(y=10 * cos(tau * p))
    def storms(r, p): r['Hips'] = r['Hips'] @ euler(z=5 * sin(tau * p)); base(r, 48 * cos(tau * p), -30 * cos(tau * p)); r['Chest'] = euler(x=8, y=16 * cos(tau * p))
    A = {'LeftUpperArm': (8, 0, 4), 'LeftLowerArm': (-14, 0, 0), 'RightUpperArm': (-52, 0, -14), 'RightLowerArm': (-46, 0, 0), 'LeftMiddleProximal': (0, 0, -14)}
    s0, h0 = b.stand(16, {**A, 'Spine': (8, 0, 0)}); s1, h1 = b.stand(24, {**A, 'Spine': (-12, 24, 0), 'Chest': (-10, 26, 0), 'LeftUpperArm': (60, 0, 70), 'LeftLowerArm': (-50, 0, 0)}); s2, h2 = b.stand(40, {**A, 'Spine': (24, -20, 0), 'Chest': (20, -30, 0), 'LeftUpperArm': (-74, -30, 10), 'LeftLowerArm': (-16, 0, 0)}); s3, h3 = b.stand(40, {**A, 'Spine': (24, -26, 0), 'Chest': (18, -34, 0), 'LeftUpperArm': (-30, -50, -10), 'LeftLowerArm': (-20, 0, 0)})
    sweep = b.keyed(1.3, [(0, s0, h0, 0), (.36, s1, h1, -.06), (.44, s1, h1, -.07), (.58, s2, h2, .16), (.70, s3, h3, .16), (1, s0, h0, 0)], 32)
    f0, k0 = b.stand(34, {**A, 'Spine': (18, 0, 0), 'Chest': (14, 0, 0), 'LeftUpperArm': (-110, 0, 10), 'LeftLowerArm': (-20, 0, 0), 'RightUpperArm': (-100, 0, -10)}); f1, k1 = b.stand(20, {**A, 'Spine': (-10, 0, 0), 'LeftUpperArm': (-150, 0, 20), 'LeftLowerArm': (-50, 0, 0), 'RightUpperArm': (-120, 0, -20)})
    smash = b.keyed(1.4, [(0, s0, h0, 0), (.22, f1, k1, -.10), (.36, f0, k0, .20), (.55, f1, k1, -.04), (.70, f0, k0, .24), (1, s0, h0, 0)], 32)
    sink, hs = b.stand(96, {'Spine': (34, 0, 0), 'Chest': (24, 0, 0), 'LeftUpperArm': (-50, 0, 10), 'RightUpperArm': (-40, 0, -10)})
    s, out, _ = b.keyed(3.0, [(0, s0, h0, 0), (.2, s1, h1, -.05), (.5, sink, hs, 0), (.6, sink, hs - .02, 0), (.85, {**sink, 'Hips': (74, 0, 6)}, .50, .2), (1, {**sink, 'Hips': (80, 0, 6)}, .44, .2)], 40)
    for i, (r, off) in enumerate(out): out[i] = r, off + (0, max(0., -skin(m, b.sk, r, off)[:, 1].min()), 0)
    return b, {'Idle': b.still(3.6, .880, 0, listens, apart=.09), 'Walk': b.moving(1.07, 1.10, .60, .34, .850 - .92, .018, .05, -4, 22, 10, 0, 10, 6, wear=stomps), 'Hunt': b.moving(3.47, .54, .40, .40, .84 - .92, .030, .14, -4, 40, 22, 0, 10, 8, wear=storms), 'Grab': sweep, 'Smash': smash, 'Fall': (s, out, 0)}, np.array([0, 1.24, .36])


# ================================================================ Bella: six mouths under a white coat, and a bell
def bella():
    long = {}
    for side, s in (('Left', 1), ('Right', -1)): long |= {side + 'Shoulder': (s * .04, 1.42, 0), side + 'UpperArm': (s * .155, 1.40, -.005), side + 'LowerArm': (s * .20, 1.02, -.004), side + 'Hand': (s * .235, .68, .035), side + 'MiddleProximal': (s * .24, .57, .04)}
    b = Body(214, long); m = b.m; T = trunk; HD = only('Head'); F = '#b8aba0'
    b.legs('#9d8f86', '#6d1613', .72)
    B = [((0, .78, 0), .13, .085, .10), ((0, .92, 0), .135, .088, .10), ((0, 1.02, 0), .105, .072, .08), ((0, 1.14, 0), .108, .076, .085), ((0, 1.28, -.004), .125, .082, .092), ((0, 1.38, -.008), .118, .070, .085), ((0, 1.44, -.012), .06, .05, .058)]
    m.loft(B, lambda j, a: shade('#6a4330', (.08 if a < 50 or a > 310 else -.14) - .06 * (j % 2)), T, n=14)
    skirt = lambda p: blend(blend(T(p), only('LeftUpperLeg'), .7 * smooth((.95 - p[1]) / .2) * (1 + max(-1, min(1, p[0] / .1))) / 2), only('RightUpperLeg'), .5 * smooth((.95 - p[1]) / .2) * (1 - max(-1, min(1, p[0] / .1))) / 2)
    C = [((0, .46, 0), .215, .15, .18), ((0, .62, 0), .195, .135, .16), ((0, .80, 0), .165, .115, .13), ((0, .95, 0), .148, .105, .115), ((0, 1.05, 0), .128, .092, .10), ((0, 1.18, 0), .135, .098, .105), ((0, 1.31, -.004), .152, .100, .108), ((0, 1.40, -.008), .148, .086, .100), ((0, 1.45, -.012), .075, .062, .072)]
    m.loft(C, lambda j, a: shade(COAT, (.08 if j > 5 else 0) - (.12 if 110 < a < 250 else 0) - .06 * (int(a / 19) % 2 if j < 3 else 0)), skirt, n=17, arc=(44, 316))
    m.loft([((0, .52, 0), .17, .12, .14), ((0, .70, 0), .155, .105, .12), ((0, .84, 0), .140, .092, .108)], lambda j, a: shade('#33302f', -.1 * (int(a / 24) % 2)), skirt, n=14, caps=(False, False))
    for x, y, w, h in ((.09, .70, .06, .12), (-.10, .84, .05, .10), (.10, 1.10, .04, .08)): b.patch(C, x, y, w, h, shade(STAIN, .05), skirt, .006)
    # The mouths. Closed, they are slits. She opens them to scream.
    for i, (x, y) in enumerate(((-.042, 1.335), (.044, 1.315), (-.050, 1.225), (.046, 1.205), (-.040, 1.115), (.044, 1.095))):
        r = lambda k, h, z: [b.on(B, x + k * sin(tau * q / 10), y + h * cos(tau * q / 10), z) for q in range(10)]
        b.between(r(.036, .032, .004), r(.028, .023, .010), '#8a3a2c', T); b.fill(r(.028, .023, .009), '#120604', T); b.fill(r(.022, .016, .012), AMBER, T, f'mouth{i + 1}')
        for q in (-.014, -.004, .007, .016): m.box(b.on(B, x + q, y + .015, .014), (.007, .012, .005), '#e0d8be', T); m.box(b.on(B, x + q * .8, y - .016, .014), (.006, .009, .005), '#d0c6a8', T)
    for side in ('Left', 'Right'): b.arm(side, COAT, F, .74, .55, True)
    b.neck(F, .80); P, face, spot = b.head(F, size=.94, eyes='shut', mouth=False, brow='#1d1512')
    m.loft([((0, 1.545, .034), .046, .062, .02), ((0, 1.580, .016), .060, .086, .03), ((0, 1.628, .008), .068, .096, .03)], lambda j, a: shade('#4f8a72', -.10 * (j % 2)), HD, n=12, arc=(-80, 80))
    for i in range(6): m.box((-.030 + .012 * i, 1.585 - .003 * abs(i - 2.5), .106 - 2.4 * (-.030 + .012 * i) ** 2), (.009, .018, .006), '#e0d8be', HD); m.box((-.027 + .011 * i, 1.563 + .003 * abs(i - 2.5), .100 - 2.4 * (-.027 + .011 * i) ** 2), (.008, .014, .006), '#d0c6a8', HD)
    H = '#17110f'
    m.loft([((0, 1.60, -.02), .068, .02, .078), ((0, 1.68, -.012), .078, .062, .096), ((0, 1.735, -.012), .076, .076, .096), ((0, 1.775, -.015), .056, .050, .072), ((0, 1.79, -.016), .02, .02, .03)], lambda j, a: shade(H, .12 * (int(a / 24) % 2)), HD, n=14, arc=None if False else (62, 298))
    m.loft([((0, 1.715, .0), .077, .078, .09), ((0, 1.752, -.006), .070, .068, .088), ((0, 1.785, -.012), .040, .038, .05)], lambda j, a: shade(H, .12 * (int(a / 24) % 2)), HD, n=14)
    m.loft([((0, 1.77, -.055), .030, .030, .030), ((0, 1.805, -.062), .046, .044, .046), ((0, 1.840, -.062), .030, .028, .030)], shade(H, .06), HD, n=10); m.tube([(-.085, 1.785, -.03), (0, 1.812, -.062), (.085, 1.838, -.09)], .005, '#b98d3a', HD); m.box((.090, 1.840, -.092), (.016, .016, .016), '#d8b25a', HD)
    for i in range(14):
        a = math.radians(70 + i * 220 / 13); x, z = .070 * sin(a), -.012 + .086 * cos(a); low = 1.24 - .14 * ((i * 5) % 4) / 3; w = lambda p: blend(T(p), HD, smooth((p[1] - 1.44) / .12))
        m.ribbon([(x, 1.66, z), (x * 1.18, 1.56, z * 1.12), (x * 1.75, 1.42, z * 1.3 - .012), (x * 1.8, low, z * 1.25 - .03)], .030, shade(H, .10 * (i % 2)), w, lambda p: (p[0], 0, p[2] + .01), .004)
    c = b.at('RightMiddleProximal'); G = only('RightMiddleProximal'); y = c[1] - .055                         # the bell, mouth down
    m.loft([((c[0], y + .06, c[2]), .010, .010, .010), ((c[0], y - .02, c[2]), .010, .010, .010)], '#4a3018', G, n=6); m.loft([((c[0], y - .02, c[2]), .014, .014, .014), ((c[0], y - .035, c[2]), .030, .030, .030), ((c[0], y - .075, c[2]), .036, .036, .036), ((c[0], y - .10, c[2]), .052, .052, .052), ((c[0], y - .108, c[2]), .054, .054, .054)], lambda j, a: shade('#b98d3a', .2 if 300 < a or a < 40 else -.1), G, n=12); m.box((c[0], y - .112, c[2]), (.018, .02, .018), '#5a4018', G)
    def arms(r, up=0., ring=0., s=0.): r.update(RightUpperArm=euler(x=-30 - 60 * up, z=-10), RightLowerArm=euler(x=-52 - 40 * up + ring), RightHand=euler(x=20 + 40 * up - ring), RightMiddleProximal=euler(z=16), LeftUpperArm=euler(x=-6 + s, z=8 + 30 * up), LeftLowerArm=euler(x=-16 - 40 * up), LeftHand=euler(x=-10), LeftMiddleProximal=euler(z=-20))
    def waits(r, p): r['Spine'] = euler(x=5, z=3 * sin(tau * p)); arms(r, 0, 0, 4 * sin(tau * p)); r['Neck'] = euler(z=10 * sin(tau * p)); r['Head'] = euler(x=8, z=8 * sin(tau * p + .6))
    def glides(r, p): r['Spine'] = euler(x=7, z=4 * sin(tau * p)); arms(r, 0, 5 * cos(tau * p), 8 * cos(tau * p)); r['Neck'] = euler(z=8 * sin(tau * p)); r['Head'] = euler(x=6, z=8 * sin(tau * p + 1))
    def screams(r, p): k = smooth(p / .15) * (1 - smooth((p - .85) / .15)); r['Spine'] = euler(x=-12 * k); r['Chest'] = euler(x=-14 * k); arms(r, k, 26 * k * sin(tau * p * 12)); r['Neck'] = euler(x=-12 * k); r['Head'] = euler(x=-22 * k, z=6 * k * sin(tau * p * 9))
    A = {'RightUpperArm': (-30, 0, -10), 'RightLowerArm': (-52, 0, 0), 'RightHand': (20, 0, 0), 'LeftUpperArm': (-6, 0, 8), 'LeftLowerArm': (-16, 0, 0), 'LeftMiddleProximal': (0, 0, -20)}
    s0, h0 = b.stand(8, {**A, 'Spine': (5, 0, 0)}); s1, h1 = b.stand(16, {**A, 'Spine': (-10, -20, 0), 'Chest': (-8, -16, 0), 'LeftUpperArm': (-130, 0, 40), 'LeftLowerArm': (-50, 0, 0)}); s2, h2 = b.stand(28, {**A, 'Spine': (24, 20, 0), 'Chest': (18, 24, 0), 'LeftUpperArm': (-70, -30, -6), 'LeftLowerArm': (-10, 0, 0)})
    claw = b.keyed(1.35, [(0, s0, h0, 0), (.36, s1, h1, -.04), (.46, s1, h1, -.05), (.58, s2, h2, .18), (.70, s2, h2, .18), (1, s0, h0, 0)], 32)
    fall = b.fall(2.4, A, {'RightUpperArm': (6, 0, -60), 'RightLowerArm': (-10, 0, 0), 'LeftUpperArm': (6, 0, 50), 'LeftLowerArm': (-20, 0, 0)}, .13)
    return b, {'Drink': b.still(4., .905, 0, waits), 'Idle': b.still(4., .905, 0, waits), 'Walk': b.moving(.68, 1.3, .64, .28, .895 - .92, .008, .03, -4, 16, 5, 0, 8, 3, wear=glides), 'Hunt': b.moving(1.35, .80, .56, .30, .89 - .92, .012, .05, -4, 22, 10, 0, 8, 4, wear=glides), 'Scream': b.still(3., .905, 0, screams, frames=60), 'Grab': claw, 'Fall': fall}, np.array([0, 1.21, .085])


MATERIALS = {'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .8}}, 'glow': {'name': 'Glow', 'doubleSided': True, 'emissiveFactor': [1, .6, .2], 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}}
for i in range(6): MATERIALS[f'mouth{i + 1}'] = {**MATERIALS['glow'], 'name': f'Mouth{i + 1}'}
for title in sys.argv[1:] or list(SIZE):
    b, takes, light = globals()[title](); k = SIZE[title]; rest = skin(b.m, b.sk, {}, (0, 0, 0))
    print(f'--- {title}: {b.m.count} triangles, {rest[:, 1].max() * k:.2f} m high, {np.ptp(rest[:, 0]) * k:.2f} wide, light {np.round((light - b.at("Chest")) * k, 3)} from Chest')
    animations = human.report(takes, b.m, b.sk); path = os.path.join(OUT, title, title + '.glb'); os.makedirs(os.path.dirname(path), exist_ok=True)
    write_glb(path, title.capitalize(), b.m, b.sk, animations, {n: v for n, v in MATERIALS.items() if n in b.m.tris}); print(f'{os.path.getsize(path) / 1024:.0f} KB')
