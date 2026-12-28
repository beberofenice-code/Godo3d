"""Builds assets/characters/mother/mother.glb, the Mother of docs/sketches/craben/06_dr_clara.svg: Fiona in the white coat of Dr.
Clara, with half of the pretty face still on, the empty blanket in her arms and hair up to the ceiling. The four braids that
carry her, and the lights of the seven children, belong to scripts/craben/mother.gd. Also the three patients of the free ward
and the man without a name, in assets/characters/craben/.

    python3 tools/build_mother.py        (needs numpy)
"""
import math
import os

import numpy as np

import build_clara as clara
import build_patient as patient
import human
from charkit import Skeleton, blend, euler, shade, skin, write_glb

HERE = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters')
only = lambda b: {b: 1.}
HD = only('Head')
HAIR, COAT, PLATE = '#17121a', '#ccc8bc', '#dcc7b6'


def mother():
    clara.WOMAN['mother'] = dict(skin='#9c8676', hair=HAIR, top=COAT, skirt='#c3beb0', leg='#93806f', shoe='#7d6b5c', inner='#7f9ab3', lip='#3a1518', brow='#171216', eye='#c23238', under=-.6)
    m = clara.build('mother')
    face = lambda x, y, z=.0: np.array([x, y, (.0775 if y > 1.60 else .0775 - .16 * (1.60 - y)) + .0035 - 5.0 * x * x + z])

    def patch(pts, color, z):
        q = [face(x, y, z) for x, y in pts]
        for i in range(1, len(q) - 1): m.tri((q[0], q[i], q[i + 1]), color, HD, out_dir=(0, 0, 1))

    # A grin from ear to ear, with too many teeth.
    top = [(-.056, 1.616), (-.040, 1.602), (-.020, 1.594), (0, 1.591), (.020, 1.594), (.040, 1.602), (.056, 1.616)]
    low = [(x * .92, y - .026 * (1 - (x / .062) ** 2) - .003) for x, y in top]
    for a, b, c, d in zip(top, top[1:], low[1:], low): patch([a, b, c, d], '#14060a', .006)
    for i in range(13):
        x = -.048 + .008 * i; t = 1.591 + .025 * (abs(x) / .056) ** 1.6; h = .009 if i % 3 else .012
        patch([(x - .0032, t - .001), (x + .0032, t - .001), (x + .0014, t - h), (x - .0014, t - h)], '#d8ccae', .008)
        patch([(x - .0032, t - .024 * (1 - (x / .062) ** 2)), (x + .0032, t - .024 * (1 - (x / .062) ** 2)), (x, t - .015 * (1 - (x / .062) ** 2))], '#c9bb9b', .009)
    # What is left of the pretty face: a pale plate over her left half, cracked, and pushed outward.
    out = lambda x, y, lift: face(x, y, .012 + lift) + (0.004, 0, 0)
    rim = [(.004, 1.735), (.030, 1.752), (.058, 1.728), (.070, 1.690), (.066, 1.645), (.050, 1.612), (.030, 1.606), (.018, 1.628), (.024, 1.650), (.008, 1.676), (.014, 1.704)]
    q = [out(x, y, .10 * max(0, x)) for x, y in rim]; mid = sum(q) / len(q) + (0, 0, .006)
    for i in range(len(q)): m.tri((mid, q[i], q[(i + 1) % len(q)]), shade(PLATE, .05 * (i % 3) - .04), HD, out_dir=(.2, 0, 1))
    for i in range(7):
        x = .0315 + .0068 * math.sin(math.tau * i / 7); y = 1.6595 + .0062 * math.cos(math.tau * i / 7); u = .0315 + .0068 * math.sin(math.tau * (i + 1) / 7); v = 1.6595 + .0062 * math.cos(math.tau * (i + 1) / 7)
        m.tri((out(.0315, 1.6595, .013), out(x, y, .011), out(u, v, .011)), '#1b161c', HD, out_dir=(0, 0, 1))
    for (x, y), (u, v) in (((.012, 1.700), (.036, 1.690)), ((.036, 1.690), (.046, 1.672)), ((.036, 1.690), (.040, 1.738)), ((.046, 1.640), (.060, 1.652)), ((.046, 1.640), (.036, 1.612))):
        n = np.array([-(v - y), u - x]) * .05; m.quad([out(x - n[0], y - n[1], .0125), out(u - n[0], v - n[1], .0125), out(u + n[0], v + n[1], .0125), out(x + n[0], y + n[1], .0125)], '#2a1a1a', HD, out_dir=(0, 0, 1))
    # Her hair, up and out: flat strips in a fan behind her head, thicker at the root. It bends with her head only a little.
    rnd = np.random.default_rng(1012); W = lambda p: blend(HD, only('UpperChest'), .55)
    for i in range(58):
        a = math.radians(-128 + 256 * (i + .5) / 58 + rnd.uniform(-3, 3)); long = rnd.uniform(.55, .95) * (1.18 if abs(a) > .9 else .92); back = rnd.uniform(-.34, .06)
        way = np.array([math.sin(a), math.cos(a), back]); way /= np.linalg.norm(way); at = np.array([.05 * math.sin(a), 1.72 + .05 * math.cos(a), -.06 - .02 * (i % 3)]); pts = []
        for k in range(6):
            t = k / 5; drop = -.42 * t * t * long * (.35 + abs(math.sin(a))); pts.append(at + way * long * t + (0, drop, -.05 * math.sin(3 * t + i)))
        side = np.cross(way, (0, 0, 1)); side /= np.linalg.norm(side); wide = rnd.uniform(.020, .038); tone = shade(HAIR, .10 * (i % 4))
        for k in range(5):
            w0, w1 = (wide * (1 - (q / 5) ** 1.5) for q in (k, k + 1)); bulge = np.array([0, 0, .012])
            m.quad((pts[k] - side * w0, pts[k] + bulge, pts[k + 1] + bulge, pts[k + 1] - side * w1), tone, W, out_dir=(-.3, 0, 1)); m.quad((pts[k] + bulge, pts[k] + side * w0, pts[k + 1] + side * w1, pts[k + 1] + bulge), shade(tone, -.2), W, out_dir=(.3, 0, 1))
    # Where the braids begin, on her back.
    for s in (-1, 1):
        for y, x, z in ((1.42, .16, -.16), (1.24, .13, -.15)): m.loft([((s * .03, y, -.10), .05, .06, .06), ((s * x, y + .02, z), .065, .07, .07), ((s * (x + .08), y + .03, z - .01), .06, .065, .065)], lambda j, a: shade(HAIR, .16 * (int(a / 40) % 2)), only('UpperChest'), n=9, axis='x')
    return m


def hangs(seconds, frames, pose):
    """Her feet do not touch the floor. pose(p): left, right, lean, head, how far her legs swing."""
    out = []
    for i in range(frames + 1):
        p = i / frames; left, right, lean, head, swing = pose(p); r = {'Hips': euler(x=lean * .3)}
        clara.arms(r, left, right)
        r['Chest'] = euler(x=lean * .7); r['Head'] = euler(*head)
        for side, s in (('Left', 1), ('Right', -1)): r[side + 'UpperLeg'] = euler(x=-4 - s * 3 + swing * math.sin(math.tau * p + s)); r[side + 'LowerLeg'] = euler(x=12 + swing * .6 * math.sin(math.tau * p + s - 1)); r[side + 'Foot'] = euler(x=46)
        out.append((r, np.array([.01 * math.sin(math.tau * p), .012 * math.sin(math.tau * p + 1), 0.])))
    return seconds, out, 0


w = clara.w; L, R = clara.HOLD_L, clara.HOLD_R
SHOW_L, SHOW_R = ((-44, 0, 4), (-60, -40, 0), (0, 0, 0)), ((-46, 0, -4), (-54, 40, 0), (0, 0, 0))


def sits():
    seconds, out, worst = patient.folded(4.4, .118, -2, 146, 136, 14, 14, 3.)
    for i, (r, _) in enumerate(out):
        clara.arms(r, L, R)
        r['Head'] = euler(x=16, z=7 + 3 * w(i / (len(out) - 1)))
    return seconds, out, worst


TAKES = {
    'Idle': hangs(3.6, 30, lambda p: (L, R, 6, (4 + 2 * w(p), 4 * w(p, 1, .2), 8 + 6 * w(p)), 7)),
    'Laugh': hangs(1.6, 32, lambda p: (L, R, 2 + 3 * w(p, 4), (-20 + 5 * w(p, 4), 6 * w(p), 14 * w(p, 1, .25)), 4)),
    'Show': hangs(2.4, 24, lambda p: (SHOW_L, SHOW_R, 12, (2, 0, 10 + 6 * w(p)), 5)),
    'Sit': sits(),
}

# gown, skin, hair, how it is worn, what is bandaged, sleeves over the hands
FREE = {'ward_a': ('#6f8f7c', '#8a6a52', '#8d8983', 'thin', 'arm', False), 'ward_b': ('#7d8fa3', '#b18d73', '#6b4a2e', 'long', 'none', False), 'ward_c': ('#8b8a63', '#7a5842', '#1f1a18', 'short', 'leg', False),
        'nameless': ('#a7a89c', '#a58a76', '#2c2420', 'short', 'none', False)}


def write(m, sk, path, title, takes, rough):
    rest = skin(m, sk, {}, (0, 0, 0)); print(f'{title}: {m.count} triangles, height {rest[:, 1].max():.3f}')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_glb(path, title, m, sk, human.report(takes, m, sk), {'body': {'name': 'Body', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': rough}}}); print(f'{os.path.getsize(path) / 1024:.0f} KB')


if __name__ == '__main__':
    write(mother(), Skeleton(human.bones()), os.path.join(HERE, 'mother', 'mother.glb'), 'Mother', TAKES, .85)
    for who, how in FREE.items():
        patient.PEOPLE[who] = how
        write(patient.body(who), Skeleton(human.bones()), os.path.join(HERE, 'craben', who + '.glb'), 'Patient', {k: v for k, v in patient.takes.items() if who != 'nameless' or k == 'Idle'}, .9)
