"""Builds the people of the two clips of Craben, scripts/craben/opening_clip.gd and ending_clip.gd, in
assets/characters/craben_clip/: Fiona and her son, the doctors before they drank the coffee, a guard, a wealthy patient,
Harry without a flashlight's work to do, and the survivor who goes to Waipu three years later.

    python3 tools/build_craben_clip.py [who ...]        (needs numpy)

The movement is written with the poses of tools/build_october.py.
"""
import math
import os
import sys

import numpy as np

import charkit
import human
import build_clara as clara
import build_october as october
import build_patient as patient
import build_surgeon as surgeon
from build_october import Actor, BODY, VEIN, only, wave
from charkit import Skeleton, euler, shade, smooth

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'characters', 'craben_clip')
WHITE = '#dcdad0'


def harry_body():
    """tools/build_harry.py is a list of steps that ends with its file. That one is not written here."""
    write = charkit.write_glb
    charkit.write_glb = lambda *a, **k: None
    try:
        import build_harry
    finally:
        charkit.write_glb = write
    return build_harry.m


def woman(who, well=True, hurt=False, **look):
    clara.WOMAN[who] = {**clara.WOMAN['clara'], **look}
    return clara.build(who, well, hurt, False)


def man(coat, mirror=False, plain=False, beard='', **look):
    """The body of Dr. Jose before October, in other colors."""
    was = {k: getattr(surgeon, k) for k in look}
    for k, v in look.items():
        setattr(surgeon, k, v)
    m = surgeon.body(before=True, coat=coat, mirror=mirror, plain=plain)
    if beard:
        grow(m, beard)
    for k, v in was.items():
        setattr(surgeon, k, v)
    return m


def grow(m, BEARD):
    """The beard of Harry, on anybody."""
    HD = {'Head': 1.}
    m.loft([((0, 1.526, .044), .030, .034, .030), ((0, 1.545, .034), .050, .056, .040), ((0, 1.572, .014), .068, .076, .052), ((0, 1.598, .002), .0775, .0845, .066), ((0, 1.622, 0), .0805, .0845, .050)],
           lambda j, a: shade(BEARD, .10 * (int(a / 26) % 2) - .05), HD, n=17, power=2.5, arc=(-100, 100))                     # beard
    m.box((0, 1.6060, .0850), (.058, .013, .012), shade(BEARD, .06), HD)                                                    # moustache
    for s in (-1, 1):
        m.box((s * .034, 1.5985, .0800), (.018, .022, .012), shade(BEARD, .02), HD, euler(y=s * 14, z=s * 24))


def boy():
    patient.PEOPLE['boy'] = ('#3d7ba6', '#c09a7f', '#2a1d16', 'short', 'none', False)
    return patient.body('boy', before=True)


# ---------------------------------------------------------------- takes
STAND = dict(lf=.03, rf=-.04)
HANGING = lambda p: dict(ly=.88, ry=.88, lz=.10 - .16 * math.cos(math.tau * p), rz=.10 + .16 * math.cos(math.tau * p), lx=.30, rx=-.30)


def walk(who, hold=HANGING, speed=1.25, cycle=1.08, lean=3., **more):
    return who.run(speed, cycle, hold, frames=26, lean=lean, hip=-.030, stance=.60, reach=.34, twist=5., **more)


def carry(who):
    """He comes out of the water with the boy in his arms."""
    return walk(who, lambda p: dict(lx=.20, ly=1.14, lz=.40, rx=-.20, ry=1.06, rz=.42, lout=.9, rout=.9, lh=30, rh=30, up=-10 + 4 * math.sin(math.tau * p), turn=6), .95, 1.25, 9.)


def phone(who):
    """6 s. He listens, and then he stops breathing for a moment."""
    ear = dict(rx=-.135, ry=1.585, rz=.115, rout=1.3, rh=30, rt=30, curl=40, up=-6, turn=-6, lx=.24, ly=.94, lz=.14, lean=4)
    return who.take(6., [(0, ear), (2.6, {}), (3.2, dict(up=8, turn=4, lean=0)), (6., {})], lambda t, k: k.update(tilt=-5 + wave(t, 5.)))


def beg(who):
    """8 s at the side of the bed. She turns to everybody who walks by, and holds out her hand."""
    hold = dict(lean=8, lx=.12, ly=1.02, lz=.36, rx=-.26, ry=1.26, rz=.46, rout=.7, rh=-20, curl=6, lf=.10, rf=-.08)
    def more(t, k):
        k['ry'] += .05 * wave(t, 1.1)
        k['breath'] = 3
    return who.take(8., [(0, dict(hold, twist=-24, turn=-34, up=4)), (1.8, {}), (2.6, dict(twist=6, turn=10, rz=.50)), (4.0, {}), (4.8, dict(twist=30, turn=38, rx=-.10)), (6.2, {}), (7.0, dict(twist=0, turn=0, up=-26, lean=20, ry=1.02, rz=.44)), (8., {})], more)


def bowed(who):
    """8 s. She bends over the bed, and her shoulders shake."""
    def more(t, k):
        k['lean'] += 1.2 * wave(t, .55) * max(0., wave(t, 2.8))
    return who.take(8., [(0, dict(y=-.10, lean=46, up=-24, lf=.16, rf=-.16, rp=12, lx=.16, ly=.92, lz=.46, rx=-.14, ry=.92, rz=.50, lout=.8, rout=.8)), (8., {})], more)


def led(who):
    """Between two guards, who hold her arms. She looks back."""
    return walk(who, lambda p: dict(lx=.40, ly=1.02, lz=-.08, rx=-.40, ry=1.02, rz=-.06, lout=1., rout=1., turn=48, up=2, tilt=-6), .8, 1.2, -4.)


def leads(who):
    return walk(who, lambda p: dict(lx=.20, ly=1.02, lz=.26, rx=-.20, ry=1.02, rz=.26), .8, 1.2, 4.)


def sits(who):
    """10 s on the edge of a small bed, with nothing in her arms. She cries, and from 5 s on she laughs."""
    def more(t, k):
        cries, laughs = smooth((4.6 - t) / 1.), smooth((t - 5.6) / 1.2)
        k['lean'] += 2.0 * wave(t, .7) * cries + 3.2 * abs(wave(t, .62)) * laughs
        k['up'] += 3.0 * wave(t, .31) * laughs
        k['ry'] += .010 * wave(t, .31) * laughs
    sit = dict(y=.47 - .95, lean=26, up=-30, lf=.42, rf=.38, lx=.10, ly=.80, lz=.34, rx=-.08, ry=.84, rz=.36, lout=.8, rout=.8, lh=10, rh=10, curl=26)
    return who.take(10., [(0, sit), (4.4, {}), (5.4, dict(up=-10)), (7.2, dict(lean=2, up=26, tilt=10)), (10., dict(up=32, tilt=14))], more)


def rite(who):
    """8 s on her knees before the candles. Slowly she lifts both hands."""
    def more(t, k):
        k['side'] += 5 * wave(t, 3.2)
        k['up'] += 3 * wave(t, 1.6)
    kneel = dict(y=-.46, lean=14, up=-20, lf=-.40, rf=-.42, lp=78, rp=78, lx=.22, ly=.74, lz=.34, rx=-.22, ry=.74, rz=.34, lout=.7, rout=.7, lh=-20, rh=-20, curl=8)
    return who.take(8., [(0, kneel), (1.5, {}), (6., dict(lean=-6, up=22, lx=.42, ly=1.42, lz=.30, rx=-.42, ry=1.42, rz=.30, lh=-50, rh=-50)), (8., {})], more)


def tray(who):
    """She carries four cups."""
    return walk(who, lambda p: dict(lx=.17, ly=1.06, lz=.34, rx=-.17, ry=1.06, rz=.34, lout=.7, rout=.7, lh=64, rh=64, lt=0, rt=0, up=-4), .9, 1.12, 0.)


def looks_in(who):
    """8 s with her hands folded, at the window of the newborns."""
    return who.take(8., [(0, dict(lx=.04, ly=1.02, lz=.20, rx=-.04, ry=1.00, rz=.21, lout=.8, rout=.8, up=-8, tilt=8, **STAND)), (4., dict(tilt=13, up=-12)), (8., {})])


def strolls(who):
    """Past her, with a folder, and without a look."""
    return walk(who, lambda p: dict(lx=.06, ly=1.16, lz=.24, lout=.9, lh=30, rx=-.30, ry=.88, rz=.10 + .14 * math.cos(math.tau * p), turn=-10, up=4))


def strides(who):
    return walk(who, lambda p: dict(lx=.18, ly=1.02 + .02 * math.sin(math.tau * p), lz=.34, lh=-20, rx=-.28, ry=.90, rz=.10 + .10 * math.cos(math.tau * p), turn=26, up=0, tilt=4))


def waits(who):
    """8 s behind the desk. Without looking up she lifts a hand: please wait."""
    desk = dict(lean=16, up=-22, lx=.16, ly=1.00, lz=.34, rx=-.14, ry=1.00, rz=.34, lout=.8, rout=.8, **STAND)
    return who.take(8., [(0, desk), (1.2, {}), (1.9, dict(rx=-.20, ry=1.40, rz=.36, rh=-60, lean=12, curl=4)), (3.9, {}), (4.6, dict(rx=-.14, ry=1.00, rz=.34, rh=0, lean=16, curl=18)), (8., {})],
                    lambda t, k: k.update(lx=k['lx'] + .012 * wave(t, .8)))


def drinks(who, late=0.):
    """10 s with a cup in the right hand. He lifts it, drinks, looks into it, and at 7 s his stomach turns."""
    hold = dict(rx=-.12, ry=1.14, rz=.32, rout=.8, curl=52, rt=0, lx=.28, ly=.90, lz=.10, up=0, **STAND)
    sip = dict(rx=-.045, ry=1.470, rz=.225, rout=1.1, up=12, rh=14)
    return who.take(10., [(0, hold), (.8 + late, {}), (1.9 + late, sip), (3.0 + late, dict(sip, up=22, rh=26)), (4.0 + late, dict(hold, rh=0)), (5.0 + late, dict(up=-18)), (6.6 + late, {}),
                          (7.3 + late, dict(lean=34, up=-12, lx=.06, ly=1.06, lz=.22, lout=1., rx=-.30, ry=.96, rz=.30, side=8)), (8.4 + late, dict(lean=48, up=10, side=-6, y=-.08, lf=.12, rf=-.14)), (10., {})],
                    lambda t, k: k.update(side=k['side'] + 1.6 * wave(t, .23) * smooth((t - 7 - late) / .5)))


def washes(who):
    """10 s before a mirror. He looks up at himself, and then down at his left hand."""
    basin = dict(lean=30, up=-10, lx=.18, ly=.98, lz=.40, rx=-.18, ry=.96, rz=.42, lout=.8, rout=.8, **STAND)
    return who.take(10., [(0, basin), (2.6, dict(lean=12, up=2)), (5.0, {}), (6.0, dict(up=-24, turn=10, lx=.13, ly=1.22, lz=.34, lh=-10, lt=-60, lout=.9, curl=8)), (8.0, {}), (8.6, dict(lean=26, side=-6, rx=.00, ry=1.10, rz=.24, up=-14)), (10., {})],
                    lambda t, k: k.update(ly=k['ly'] + .006 * wave(t, .27) * smooth((t - 5.5) / .5)))


def drags(who):
    """To the lit doors, one hand pressed on his belly."""
    return walk(who, lambda p: dict(rx=.02, ry=1.06, rz=.20, rout=1., lx=.30, ly=.88, lz=.10 - .08 * math.cos(math.tau * p), up=6, side=5 * math.sin(math.tau * p), tilt=6), .8, 1.35, 16.)


def asks(who):
    """9 s. He holds out his left arm, and then he can hardly stand."""
    bent = dict(lean=16, up=10, rx=.02, ry=1.06, rz=.20, rout=1., lx=.26, ly=.92, lz=.16, side=4, **STAND)
    return who.take(9., [(0, bent), (.9, {}), (1.8, dict(lx=.16, ly=1.20, lz=.48, lt=-70, lout=.7, curl=6)), (4.4, {}), (5.2, dict(lean=34, up=16, ly=1.10, lz=.40, y=-.07, lf=.12, rf=-.12)), (9., {})],
                    lambda t, k: k.update(ly=k['ly'] + .008 * wave(t, .25), breath=3))


def listens(who):
    """9 s. Dr. Jose looks at the arm, then into his face, and nods."""
    calm = dict(lx=.16, ly=1.06, lz=.24, rx=-.18, ry=1.04, rz=.22, lout=.8, rout=.8, **STAND)
    def more(t, k):
        k['up'] -= 6 * max(0., math.sin(math.pi * min(1., max(0., (t - 6.2) / .7))))
    return who.take(9., [(0, calm), (1.6, {}), (2.4, dict(lean=12, up=-22, rx=-.16, ry=1.16, rz=.42)), (4.6, {}), (5.4, dict(lean=6, up=2, lx=.24, ly=1.36, lz=.46, lh=30)), (9., {})], more)


def limp(who):
    """In Harry's arms: one under the back, one under the knees."""
    return who.take(3., [(0, dict(pitch=-62, lean=22, up=-14, tilt=16, turn=18, lf=.55, rf=.50, lp=20, rp=26, lx=.10, ly=.98, lz=.30, rx=-.42, ry=.56, rz=-.12, rout=.2, breath=0)), (3., {})])


def plays(who):
    """6 s on his knees at a castle of sand."""
    return who.take(6., [(0, dict(y=-.50, lean=26, up=-18, lf=-.40, rf=-.42, lp=78, rp=78, lx=.12, ly=.46, lz=.42, rx=-.14, ry=.46, rz=.42, lout=.8, rout=.8, curl=30)), (2.4, dict(rx=-.20, ry=.62, rz=.38, up=-8)), (4.2, dict(rx=-.10, ry=.48, rz=.46, up=-20)), (6., dict(rx=-.14, ry=.46, rz=.42, up=-18))],
                    lambda t, k: k.update(ly=k['ly'] + .03 * abs(wave(t, 1.2))))


def sleeps(who):
    """Flat on a bed. Whoever puts him there lays him down."""
    return who.take(3., [(0, dict(lf=.02, rf=0., lx=.24, ly=.88, lz=.06, rx=-.24, ry=.88, rz=.06, tilt=6, turn=14, breath=.6)), (3., {})])


actor = lambda: Actor(Skeleton(human.bones()), human.legs(), .92, True)
COATED = lambda **k: lambda: {'Man': man(True, **k)}
CAST = {
    'fiona': (lambda: {'Fiona': woman('fiona2', False, **clara.WOMAN['fiona'])}, {'Beg': beg, 'Bowed': bowed, 'Led': led, 'Sits': sits, 'Rite': rite, 'Walk': walk}),
    'newcomer': (lambda: {'Clara': woman('newcomer', hurt=True)}, {'Tray': tray, 'LooksIn': looks_in}),
    'bella': (lambda: {'Bella': woman('bella', skin='#cfae98', hair='#8a6334', top='#d9d6cb', skirt='#6d3a40', inner='#b98a90', lip='#a83e3a', brow='#5e4326', eye='#35506a')}, {'Waits': waits, 'Drinks': lambda w: drinks(w, .3)}),
    'lady': (lambda: {'Lady': woman('lady', skin='#d2ab93', hair='#4a4644', top='#7b2338', skirt='#7b2338', leg='#b48f7c', shoe='#1a1416', inner='#d8bf6a', lip='#b3282c', brow='#2c2826', eye='#2c1d18')}, {'Walk': walk}),
    'doc': (COATED(mirror=True, beard='#9a968d', SCRUBS='#51606e', SKIN='#a9805f', HAIR='#8f8c86', COAT='#e6e4da'), {'Strides': strides, 'Drinks': drinks}),
    'brian': (COATED(SCRUBS='#7a6a4d', SKIN='#c79d80', HAIR='#5b2f1c', COAT='#dfe0d8'), {'Strolls': strolls, 'Drinks': lambda w: drinks(w, .6)}),
    'guard': (lambda: {'Man': man(False, plain=True, SCRUBS='#2b3340', SKIN='#a57c60', HAIR='#17130f', CLOG='#141414', UNDER='#1b1f26')}, {'Leads': leads}),
    'boy': (lambda: {'Boy': boy()}, {'Plays': plays, 'Limp': limp, 'Sleeps': sleeps}),
    'harry': (lambda: {'Harry': harry_body()}, {'Carry': carry, 'Phone': phone, 'Walk': walk}),
    'survivor': (lambda: {'Survivor': man(False, plain=True, beard='#54483f', SCRUBS='#6d6558', SKIN='#a38a79', HAIR='#54483f', CLOG='#2a211b', SOLE='#15110e', UNDER='#8e8676'), 'Veins': only(october.taken_veins)}, {'Washes': washes, 'Drags': drags, 'Asks': asks}),
    'jose': (lambda: {'Jose': man(True, True)}, {'Listens': listens}),
}
SHINE = october.SHINE

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for title in sys.argv[1:] or CAST:
        make, takes = CAST[title]
        parts, one, animations = make(), actor(), {}
        for name, take in takes.items():
            one.worst = 0.
            animations[name] = take(one)
            print(f'{title:9} {name:8} {animations[name][0]:5.2f} s  leg stretch {one.worst * 1000:.0f} mm')
        path = os.path.join(OUT, title + '.glb')
        used = {k: v for k, v in {'body': BODY, 'lamp': SHINE, 'vein': VEIN}.items() if any(k in part.tris for part in parts.values())}
        charkit.write_glb(path, title.capitalize(), parts, one.sk, animations, used)
        print(f'{title:9} {" + ".join(f"{k} {part.count}" for k, part in parts.items())} triangles, {os.path.getsize(path) / 1024:.0f} KB')
