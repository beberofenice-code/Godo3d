#!/usr/bin/env python3
"""Makes the pictures of Craben Hospital in assets/craben: surfaces.png (walls, floors and ceilings, 4 x 4 layers), things.png
(what furniture is made of, 8 x 5 layers) and marks.png (signs, papers, stains). Needs numpy and Pillow. About 40 s;
name one of the three to make only that."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = os.path.join(ROOT, 'assets', 'craben')
FONT = lambda size, weight=600: ImageFont.truetype(os.path.join(ROOT, 'assets', 'menu', 'fonts', f'barlow_condensed_{weight}.woff2'), size)
TYPED = lambda size: ImageFont.truetype(os.path.join(ROOT, 'assets', 'menu', 'fonts', 'jetbrains_mono_400.ttf'), size)

# The order is the number of the layer. Size of one picture in the building, in m.
SURFACES = [('w_way', 3.4), ('w_emergency', 3.4), ('w_public', 3.4), ('w_private', 3.4), ('w_staff', 3.4), ('w_service', 3.4), ('w_outside', 3.4), ('f_way', 4.0),
            ('f_emergency', 4.0), ('f_public', 4.0), ('f_private', 4.0), ('f_staff', 4.0), ('f_service', 4.0), ('f_outside', 4.0), ('c_tiles', 3.0), ('c_plain', 4.0)]
THINGS = ['steel', 'white', 'green', 'cream', 'rubber', 'wood_dark', 'wood_light', 'laminate', 'vinyl_green', 'vinyl_brown', 'vinyl_red', 'linen', 'blanket', 'curtain_green', 'curtain_wine', 'chrome',
          'brass', 'glass_dark', 'paper', 'cardboard', 'leaf', 'soil', 'screen', 'lamp', 'lamp_off', 'lamp_red', 'cork', 'concrete', 'bark', 'night', 'medicine', 'files',
          'film', 'coffee', 'keys', 'frosted', 'slats', 'porcelain', 'exit', 'velvet']


def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def noise(n, scale, seed, m=None, soft=1.0):
    """Goes on at its edges. scale: how many blobs fit across. 0 to 1, mostly around 0.5."""
    m = m or n
    r = np.random.default_rng(seed).normal(size=(n, m))
    fy, fx = np.fft.fftfreq(n)[:, None] * n, np.fft.fftfreq(m)[None] * m
    f = np.hypot(fx, fy)
    spec = np.fft.fft2(r) * np.where(f == 0, 0, 1 / np.maximum(f, scale * .6) ** (1.4 * soft)) * np.exp(-(f / (scale * 24)) ** 2)
    v = np.fft.ifft2(spec).real
    return np.clip(.5 + v / v.std() * .19, 0, 1)


def streaks(n, seed, along=0, count=60, soft=1.2):
    """Fine lines the long way, such as brushed steel or the grain of wood."""
    rows = np.random.default_rng(seed).normal(size=(n, 1)) if along == 0 else np.random.default_rng(seed).normal(size=(1, n))
    v = np.repeat(rows, n, 1) if along == 0 else np.repeat(rows, n, 0)
    f = np.fft.fft(v, axis=0 if along == 0 else 1)
    k = np.abs(np.fft.fftfreq(n) * n); k = k[:, None] if along == 0 else k[None]
    v = np.fft.ifft(f * np.exp(-(k / count) ** 2), axis=0 if along == 0 else 1).real
    return np.clip(.5 + v / v.std() * .2, 0, 1)


def mix(a, b, t): return a + (b - a) * (t[..., None] if isinstance(t, np.ndarray) and t.ndim == 2 else t)


def plain(n, color, seed, rough=.10, m=None):
    v = noise(n, 3, seed, m) * .6 + noise(n, 40, seed + 1, m) * .4
    return np.ones((n, m or n, 1)) * rgb(color) * (1 + (v[..., None] - .5) * 2 * rough)


def grid(n, count, width, m=None, rows=None):
    """Distance to the nearest joint of count tiles across: 1 on it, 0 in the tile. And the number of each tile."""
    y, x = np.mgrid[0:n, 0:n] / n
    rows = rows or count
    fx, fy = (x * count) % 1, (y * rows) % 1
    d = np.minimum(np.minimum(fx, 1 - fx) / count, np.minimum(fy, 1 - fy) / rows)
    ids = (x * count).astype(int) + (y * rows).astype(int) * count
    return np.clip(1.5 - d * n / width, 0, 1), ids, np.minimum(fx, fy), np.minimum(1 - fx, 1 - fy)


def tiles(n, count, color, joint, seed, vary=.07, width=1.6, rows=None):
    j, ids, lit, dark = grid(n, count, width, rows=rows)
    r = np.random.default_rng(seed); tone = 1 + (r.random(ids.max() + 1)[ids] - .5) * 2 * vary
    img = plain(n, color, seed, .05) * tone[..., None]
    img *= 1 + .16 * np.clip(1 - lit * 14, 0, 1)[..., None] - .16 * np.clip(1 - dark * 14, 0, 1)[..., None]
    return mix(img, np.ones(3) * rgb(joint), j), ids


def stain(img, color, seed, scale, over, strength):
    v = noise(img.shape[0], scale, seed)
    return mix(img, rgb(color), np.clip((v - over) / (1 - over) * 2.2, 0, 1) * strength)


def drips(img, seed, count, top, longest, color, strength, wide=(4, 16)):
    n = img.shape[0]; r = np.random.default_rng(seed); layer = Image.new('L', (n, n)); d = ImageDraw.Draw(layer)
    for _ in range(count):
        x, w, l = r.integers(0, n), r.integers(*wide), r.integers(longest // 4, longest)
        for k in range(12): d.rectangle([x - w / 2 * (1 - k / 14), top + l * k / 12, x + w / 2 * (1 - k / 14), top + l * (k + 1) / 12], fill=int(200 * (1 - k / 12)))
    a = np.asarray(layer.filter(ImageFilter.GaussianBlur(3)), float) / 255
    return mix(img, rgb(color), a * strength)


N = 1024
def wall(bottom, top, at, line=None, lines=(), foot='23211f', high=.12, seed=1, dirt=.5):
    """A wall seen from the front: at, how high the lower part goes, in m. lines: (from, to, color, raised) in m."""
    y = (1 - (np.arange(N) + .5) / N) * 3.4
    img = np.where((y < at)[:, None, None], bottom, top).copy()
    for lo, hi, color, raised in lines:
        rows = np.where((y >= lo) & (y < hi))[0]
        if len(rows):
            shade = np.linspace(1.16, .82, len(rows)) if raised else np.ones(len(rows))
            img[rows] = plain(N, color, seed + 9, .06)[rows] * shade[:, None, None]
            if raised: img[rows[-1] + 1:rows[-1] + 7] *= np.linspace(.62, .97, 6)[:, None, None]
    rows = np.where(y < high)[0]; img[rows] = plain(N, foot, seed + 5, .15)[rows]; img[rows[0]:rows[0] + 3] *= 1.7
    # Dirt: rising from the floor, coming down from the ceiling, and hands and trolleys in between.
    low = np.clip(1 - y / .55, 0, 1)[:, None] * noise(N, 9, seed + 20); img = mix(img, rgb('2c261e'), low * .75 * dirt)
    up = np.clip((y - 2.75) / .65, 0, 1)[:, None] * np.clip(noise(N, 4, seed + 21) * 1.5 - .35, 0, 1); img = mix(img, rgb('4a4030'), up * .55 * dirt)
    img = stain(img, '5c5240', seed + 22, 3, .55, .22 * dirt)
    r = np.random.default_rng(seed); sc = Image.new('L', (N, N)); d = ImageDraw.Draw(sc)
    for _ in range(int(60 * dirt)):
        yy, x, l = N - int(r.normal(.62, .22) / 3.4 * N), r.integers(0, N), r.integers(20, 170); d.line([x, yy, x + l, yy + r.integers(-5, 5)], fill=int(r.integers(60, 170)), width=int(r.integers(1, 3)))
    img = mix(img, rgb('1c1a18'), np.asarray(sc.filter(ImageFilter.GaussianBlur(.7)), float) / 255 * .6)
    return np.clip(img, 0, 1)


def surfaces():
    out = {}
    cream, green = plain(N, 'b9b196', 1, .06), plain(N, '4f7a68', 2, .08)
    out['w_way'] = wall(green, cream, 1.32, lines=[(1.32, 1.42, '23463d', False)], seed=11, dirt=1.0)
    t, _ = tiles(N, 17, '8fb3a2', '4d5a52', 3, .09, 2.0)
    out['w_emergency'] = drips(wall(t, plain(N, 'aeb3a2', 4, .06), 2.2, lines=[(2.2, 2.28, '35564b', True)], seed=31, dirt=.9), 5, 9, 0, 420, '3a2413', .55)
    marble = mix(plain(N, 'c0b295', 6, .08), rgb('8a7656'), np.clip(1 - np.abs(noise(N, 3, 8) - .5) * 26, 0, 1) * .55); j, _, _, _ = grid(N, 3, 3, rows=3); marble = mix(marble, rgb('5a4c38'), j * .8)
    out['w_public'] = wall(marble, plain(N, 'b8a988', 9, .05), 2.27, lines=[(2.27, 2.33, 'a98444', True)], foot='3a2f26', high=.16, seed=51, dirt=.6)
    y, x = np.mgrid[0:N, 0:N] / N
    grain = streaks(N, 12, 1, 110) * .6 + noise(N, 10, 13) * .4
    wood = np.ones((N, N, 1)) * rgb('5a3420') * (.72 + .56 * grain[..., None])
    px = (x * 5) % 1; panel = np.minimum(np.minimum(px, 1 - px) * .68, np.minimum(np.abs((1 - y) * 3.4 - .22), np.abs((1 - y) * 3.4 - 1.0)))
    inside = (np.minimum(px, 1 - px) * .68 > .06) & ((1 - y) * 3.4 > .22) & ((1 - y) * 3.4 < 1.0); wood *= np.where(inside, 1.0, .84)[..., None]
    edge = np.clip(1 - np.abs(np.minimum(np.minimum(px, 1 - px) * .68 - .06, np.minimum((1 - y) * 3.4 - .22, 1.0 - (1 - y) * 3.4)) / .012), 0, 1); wood = mix(wood, rgb('1d0f08'), edge * .8)
    paper = plain(N, '6b2f33', 14, .05); u, v = (x * 10) % 1 - .5, (y * 10 + .5 * ((x * 10).astype(int) % 2)) % 1 - .5
    ang, rad = np.arctan2(v, u), np.hypot(u, v * .8); flower = np.clip((.30 + .09 * np.cos(4 * ang) - rad) * 16, 0, 1) - np.clip((.20 + .08 * np.cos(4 * ang) - rad) * 16, 0, 1) + np.clip((.09 - rad) * 20, 0, 1)
    paper = mix(paper, rgb('b08a4a'), np.clip(flower, 0, 1) * .5)
    out['w_private'] = wall(wood, paper, 1.12, lines=[(1.12, 1.2, '7a4a2c', True), (3.2, 3.4, 'b9a988', True)], foot='2a160c', high=.17, seed=71, dirt=.35)
    out['w_staff'] = wall(plain(N, '8a7f62', 15, .06), plain(N, 'b5b7a6', 16, .05), 1.12, lines=[(1.12, 1.17, '4a4334', False)], seed=91, dirt=.8)
    t, _ = tiles(N, 23, 'b4bab0', '5b5b50', 17, .06, 2.0)
    out['w_service'] = drips(wall(t, plain(N, 'a8a99a', 18, .07), 2.36, lines=[(2.36, 2.44, '3b5d66', False)], foot='3a3a36', seed=111, dirt=1.1), 19, 14, 420, 500, '5a3a1c', .5)
    st = plain(N, '8c8778', 20, .10); st = stain(st, '4c4b40', 21, 5, .5, .5); st = mix(st, rgb('2b2f22'), np.clip(1 - (1 - y) * 3.4 / 1.4, 0, 1) * noise(N, 6, 22) * .9)
    cr = np.clip(1 - np.abs(noise(N, 4, 23, soft=1.3) - .5) * 90, 0, 1); out['w_outside'] = np.clip(mix(st, rgb('26241f'), cr * .7), 0, 1)

    t, ids = tiles(N, 8, 'a9a68f', '55523f', 24, .05, 1.3); r = np.random.default_rng(25); odd = (ids % 8 + ids // 8) % 2 == 1
    t = np.where(odd[..., None], t * (rgb('5f7d6c') / rgb('a9a68f')), t); out['f_way'] = stain(stain(t, '3a352a', 26, 3, .56, .26), 'c0bca6', 27, 2, .62, .12)
    t, ids = tiles(N, 13, '7c9184', '414a42', 28, .10, 1.8); out['f_emergency'] = stain(t, '2f2a20', 29, 3, .55, .34)
    v = plain(N, '9b9484', 30, .05); chips = Image.new('RGB', (N, N)); mask = Image.new('L', (N, N)); d, e = ImageDraw.Draw(chips), ImageDraw.Draw(mask)
    for _ in range(9000):
        x0, y0, s = r.integers(0, N), r.integers(0, N), r.integers(2, 8); q = [(x0 + r.integers(-s, s + 1), y0 + r.integers(-s, s + 1)) for _ in range(5)]
        c = [(214, 205, 184), (92, 74, 60), (126, 62, 48), (62, 74, 66), (176, 150, 112)][r.integers(0, 5)]; d.polygon(q, fill=c); e.polygon(q, fill=255)
    v = mix(v, np.asarray(chips, float) / 255, np.asarray(mask, float) / 255 * .8); j, _, _, _ = grid(N, 4, 2.6); v = mix(v, rgb('8a6a34'), j); out['f_public'] = stain(v, '3c3428', 31, 3, .55, .4)
    # Parquet: blocks of five strips, each block turned.
    b = 8; xi, yi = np.floor(x * b).astype(int), np.floor(y * b).astype(int); turned = (xi + yi) % 2 == 1; a, c = np.where(turned, y, x), np.where(turned, x, y)
    strip = np.floor((c * b % 1) * 5).astype(int); sid = strip + 5 * xi + 5 * b * yi; tone = r.random(sid.max() + 1)[sid]
    g = streaks(N, 32, 0, 200); g2 = streaks(N, 33, 1, 200); gr = np.where(turned, g2, g); q = np.ones((N, N, 1)) * rgb('6b4226') * (.72 + .28 * tone + .34 * gr)[..., None]
    f = (c * b % 1) * 5 % 1; h = a * b % 1; q = mix(q, rgb('1c0f07'), np.clip(1.4 - np.minimum(np.minimum(f, 1 - f) / 5, np.minimum(h, 1 - h)) / b * N / 1.1, 0, 1) * .8); out['f_private'] = stain(q, '1c120a', 34, 3, .55, .35)
    v = plain(N, '6f5b43', 35, .06); sp = np.random.default_rng(36).random((N, N)); v = np.where((sp > .985)[..., None], v * 1.35, np.where((sp < .02)[..., None], v * .6, v)); out['f_staff'] = stain(v, '2a2119', 37, 3, .55, .35)
    t, ids = tiles(N, 26, 'a4a598', '4a463b', 38, .08, 1.8); dk = r.random(ids.max() + 1)[ids] > .93; t = np.where(dk[..., None], t * .45, t); out['f_service'] = stain(t, '382d1f', 39, 3, .55, .32)
    v = mix(plain(N, '39422a', 40, .25), rgb('2b2419'), np.clip(noise(N, 5, 41) * 2 - .7, 0, 1)); bl = noise(N, 90, 42, soft=.6); out['f_outside'] = np.clip(v * (.6 + .8 * bl[..., None]), 0, 1)
    j, ids, lit, dark = grid(N, 5, 5.5); v = plain(N, 'b3ae9c', 43, .05); h = np.random.default_rng(44).random((N, N)); h = np.asarray(Image.fromarray((h > .988).astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(.9)), float) / 255
    v = mix(v, rgb('3d3a32'), np.clip(h * 2.2, 0, 1) * .8); wet = np.random.default_rng(45).random(25)[ids]; v *= (.93 + .1 * wet)[..., None]; v = stain(v, '7a6444', 46, 4, .62, .6)
    edge = np.clip(1 - np.abs(noise(N, 4, 46) - .62) * 60, 0, 1); v = mix(v, rgb('5a4426'), edge * .35); out['c_tiles'] = mix(v, rgb('8d8b80'), j)
    v = plain(N, 'b0a48a', 47, .05); v = stain(v, '5e4a2c', 48, 3, .6, .6); out['c_plain'] = mix(v, rgb('4a4232'), np.clip(1 - np.abs(noise(N, 3, 49, soft=1.4) - .5) * 110, 0, 1) * .7)
    return out


T = 256
def things():
    o = {}
    y, x = np.mgrid[0:T, 0:T] / T
    def p(name, color, rough=.06, seed=None): o[name] = plain(T, color, seed or len(o) * 7 + 300, rough)
    p('steel', '71787a'); o['steel'] *= (.82 + .36 * streaks(T, 1, 0, 90))[..., None]; o['steel'] = stain(stain(o['steel'], '3b3a34', 5, 3, .55, .5), '5a3a1e', 6, 6, .68, .6)
    p('white', 'b9bbb0'); o['white'] = stain(o['white'], '6b4c2a', 2, 5, .66, .5)
    p('green', '6d8f80'); o['green'] = stain(o['green'], '3a2a1a', 3, 6, .68, .6)
    p('cream', 'b7a884'); o['cream'] = stain(o['cream'], '54442c', 4, 5, .64, .4)
    p('rubber', '1f2022', .2)
    for n, c, s in (('wood_dark', '51301c', 5), ('wood_light', '8f6a42', 6)):
        g = streaks(T, s, 0, 40) * .55 + noise(T, 12, s + 1) * .15 + streaks(T, s + 2, 0, 110) * .3; o[n] = np.ones((T, T, 1)) * rgb(c) * (.62 + .76 * g[..., None])
    p('laminate', '9c9478', .04); p('vinyl_green', '3f5e4e', .10); p('vinyl_brown', '5d3a24', .12); p('vinyl_red', '6a2424', .12)
    p('linen', 'b9b4a2', .05); f = np.abs(np.sin((x * 3 + noise(T, 3, 7) * .9) * np.pi)); o['linen'] *= (.84 + .2 * f)[..., None]
    p('blanket', '5a6f7c', .05); o['blanket'] *= (.8 + .3 * ((x * 32).astype(int) % 2 * .5 + (y * 32).astype(int) % 2 * .5))[..., None]; o['blanket'] = np.where(((y * 8) % 1 < .10)[..., None], o['blanket'] * .55, o['blanket'])
    for n, c in (('curtain_green', '6f9384'), ('curtain_wine', '5e1f28')): p(n, c, .05); o[n] *= (.52 + .6 * (.5 + .5 * np.sin(x * 2 * np.pi * 5 + np.sin(x * 2 * np.pi * 2) * .8)))[..., None]
    p('chrome', 'a9b1b4', .03); o['chrome'] *= (.7 + .55 * streaks(T, 8, 0, 12))[..., None]
    p('brass', '9c7834', .08); p('glass_dark', '141c1e', .3)
    p('paper', 'c6bfa6', .04); ln = ((y * 22) % 1 < .35) & (x > .1) & (x < .55 + .35 * np.random.default_rng(9).random(22)[(y * 22).astype(int) % 22]); o['paper'] = np.where(ln[..., None], o['paper'] * .45, o['paper'])
    p('cardboard', '8a6a42', .08); p('leaf', '33492a', .35); p('soil', '2a2018', .4)
    p('screen', '1c6a4a', .1); o['screen'] *= (.55 + .6 * ((y * 40) % 1 < .55))[..., None]; w = np.abs(y - .5 - .22 * np.where(np.abs((x * 3) % 1 - .5) < .06, np.sin((x * 3 % 1 - .5) * 52), 0)) < .012; o['screen'] = np.where(w[..., None], rgb('b8ffd8'), o['screen'])
    o['lamp'] = np.ones((T, T, 3)) * rgb('fffaf0'); p('lamp_off', '8f9088', .05); o['lamp_red'] = np.ones((T, T, 3)) * rgb('ff3a28')
    p('cork', '8f6a44', .25); p('concrete', '777468', .14); p('bark', '3a2f26', .35); o['bark'] *= (.55 + .9 * streaks(T, 10, 1, 40))[..., None]
    # The night outside: sky, the edge of a wood, and panes that run with damp.
    sky = mix(np.ones((T, T, 3)) * rgb('0d1a2c'), rgb('2c4660'), np.clip((.75 - np.abs(y - .55) * 1.6), 0, 1)); trees = .62 + .10 * (noise(T, 9, 11)[128][None] - .5) * 4 + .05 * np.sin(x * 40) * noise(T, 20, 12)[60][None]
    sky = np.where((y > trees)[..., None], rgb('060a0e'), sky); o['night'] = sky * (.8 + .4 * noise(T, 14, 13))[..., None]
    r = np.random.default_rng(14); im = Image.new('RGB', (T, T), (14, 14, 14)); d = ImageDraw.Draw(im)
    for k in range(2):
        xx = 2
        while xx < T - 8:
            w, h = int(r.integers(12, 34)), int(r.integers(60, 112)); c = [(182, 178, 160), (120, 60, 46), (70, 104, 118), (150, 126, 66), (84, 112, 82), (58, 34, 20)][r.integers(0, 6)]; base = 124 + 128 * k
            d.rectangle([xx, base - h, xx + w - 3, base], fill=c); d.rectangle([xx, base - h * .7, xx + w - 3, base - h * .35], fill=(200, 194, 172)); d.line([xx + 3, base - h * .6, xx + w - 7, base - h * .6], fill=(60, 50, 44), width=2); xx += w
        d.rectangle([0, base, T, base + 4], fill=(110, 104, 92))
    o['medicine'] = np.asarray(im, float) / 255
    im = Image.new('RGB', (T, T), (12, 11, 10)); d = ImageDraw.Draw(im)
    for k in range(2):
        xx = 1
        while xx < T - 6:
            w, h = int(r.integers(6, 17)), int(r.integers(92, 116)); c = [(150, 122, 78), (168, 150, 108), (96, 58, 40), (64, 78, 84), (130, 112, 84), (78, 40, 38)][r.integers(0, 6)]; base = 124 + 128 * k
            d.rectangle([xx, base - h, xx + w - 2, base], fill=c)
            if w > 9: d.rectangle([xx + 2, base - h + 16, xx + w - 4, base - h + 40], fill=(206, 198, 170))
            xx += w
        d.rectangle([0, base, T, base + 4], fill=(84, 60, 40))
    o['files'] = np.asarray(im, float) / 255
    # A chest on film: something bright sits in it.
    f = np.ones((T, T, 3)) * rgb('0c1a22'); ribs = np.zeros((T, T))
    for k in range(7):
        c = .24 + k * .085; ribs = np.maximum(ribs, np.clip(1 - np.abs(y - c - .25 * (np.abs(x - .5) ** 1.7)) / .014, 0, 1) * (np.abs(x - .5) < .34) * (np.abs(x - .5) > .04))
    ribs = np.maximum(ribs, np.clip(1 - np.abs(x - .5) / .035, 0, 1) * (y > .12) * (y < .93)); body = np.clip(1 - np.hypot((x - .5) / .42, (y - .55) / .5), 0, 1) ** .5
    f = f + body[..., None] * rgb('3f6d82') * .7 + ribs[..., None] * rgb('bfe6f2') * .75 + np.clip(1 - np.hypot(x - .56, y - .5) / .10, 0, 1)[..., None] * rgb('fff2c8') * 1.3; o['film'] = np.clip(f, 0, 1)
    p('coffee', '1e0f07', .2); im = Image.new('RGB', (T, T), (30, 32, 34)); d = ImageDraw.Draw(im)
    for a in range(4):
        for b in range(4): d.rounded_rectangle([10 + a * 62, 10 + b * 62, 58 + a * 62, 58 + b * 62], 6, fill=(176, 172, 156)); d.text((34 + a * 62, 34 + b * 62), '789C456-123+0.=#'[b * 4 + a], font=FONT(34), fill=(30, 30, 30), anchor='mm')
    o['keys'] = np.asarray(im, float) / 255
    wired = np.clip(1 - np.minimum(np.abs((x * 8 + y * 8) % 1 - .5), np.abs((x * 8 - y * 8) % 1 - .5)) / .05, 0, 1); p('frosted', '9db3a8', .06); o['frosted'] = mix(o['frosted'], rgb('4b5a54'), wired * .7)
    p('slats', 'a59f8c', .04); o['slats'] *= (.45 + .75 * ((y * 16) % 1))[..., None]; p('porcelain', 'c4c6bd', .03); o['porcelain'] = stain(o['porcelain'], '7a6236', 15, 4, .68, .4)
    im = Image.new('RGB', (T, T), (10, 96, 60)); d = ImageDraw.Draw(im); d.text((T / 2, T / 2 + 4), 'EXIT', font=FONT(150, 700), fill=(225, 255, 236), anchor='mm'); o['exit'] = np.asarray(im, float) / 255
    p('velvet', '4a1a22', .14)
    return o


# ---------------------------------------------------------------- signs, papers, stains
MARK, TALL = 2048, 3840
SPOTS = {}          # name: (x, y, w, h) in pixels


def marks(signs, below):
    im = Image.new('RGBA', (MARK, TALL), (0, 0, 0, 0)); d = ImageDraw.Draw(im); r = np.random.default_rng(77)
    cursor = [0, 0, 0]
    def spot(name, w, h):
        if cursor[0] + w + 8 > MARK: cursor[0], cursor[1], cursor[2] = 0, cursor[1] + cursor[2] + 8, 0
        x, y = cursor[0] + 4, cursor[1] + 4; cursor[0] += w + 8; cursor[2] = max(cursor[2], h)
        if y + h > TALL: raise SystemExit('marks.png is full at ' + name)
        SPOTS[name] = (x, y, w, h); return x, y
    def sign(name, style):                       # 0.96 x 0.24 m
        x, y = spot('sign ' + name, 384, 96)
        back, ink = {'green': ((30, 66, 56), (226, 230, 212)), 'red': ((122, 32, 26), (240, 232, 214)), 'brass': ((148, 112, 52), (34, 20, 10)), 'white': ((196, 192, 174), (32, 40, 38)), 'arrow': ((30, 66, 56), (226, 230, 212))}[style]
        d.rounded_rectangle([x, y, x + 383, y + 95], 7, fill=back + (255,)); d.rounded_rectangle([x + 5, y + 5, x + 378, y + 90], 4, outline=tuple(int(c * .7 + 60) for c in back) + (255,), width=2)
        size = 58
        while d.textlength(name.upper(), font=FONT(size)) > 350: size -= 2
        d.text((x + 192, y + 50), name.upper(), font=FONT(size), fill=ink + (255,), anchor='mm')
    for q in signs: sign(*q)
    def sheet(name, w, h, paint, back=(198, 191, 168)):
        x, y = spot(name, w, h); q = Image.new('RGBA', (w, h), back + (255,)); paint(ImageDraw.Draw(q), w, h, q); v = 1 + (noise(max(w, h), 4, len(SPOTS))[:h, :w] - .5) * .5
        a = np.asarray(q, float); a[..., :3] *= v[..., None]; im.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (x, y))
    def lines(e, x, y, w, count, step, ink=(60, 54, 46)):
        for k in range(count): e.line([x, y + k * step, x + w * r.uniform(.5, 1), y + k * step], fill=ink, width=2)
    def poster(top, body, color):
        def paint(e, w, h, q):
            e.rectangle([0, 0, w, h * .22], fill=color)
            for k, t in enumerate(top.split('|')): e.text((w / 2, h * (.075 + .085 * k)), t, font=FONT(int(h * .085), 700), fill=(238, 232, 214), anchor='mm')
            for k, t in enumerate(body.split('|')): e.text((w / 2, h * .74 + k * h * .068), t, font=FONT(int(h * .058)), fill=(40, 36, 32), anchor='mm')
            cx, cy = w / 2, h * .46
            if 'HANDS' in top: e.ellipse([cx - 44, cy - 34, cx + 44, cy + 50], outline=color, width=7); [e.line([cx - 30 + 20 * k, cy - 40, cx - 34 + 23 * k, cy - 78], fill=color, width=11) for k in range(4)]
            elif 'QUIET' in top or 'WAIT' in top: e.ellipse([cx - 54, cy - 54, cx + 54, cy + 54], outline=color, width=8); e.line([cx, cy, cx, cy - 38], fill=color, width=8); e.line([cx, cy, cx + 26, cy + 12], fill=color, width=8)
            elif 'COFFEE' in top: e.rounded_rectangle([cx - 46, cy - 20, cx + 34, cy + 56], 10, fill=color); e.arc([cx + 18, cy - 4, cx + 62, cy + 38], -90, 90, fill=color, width=9); [e.arc([cx - 40 + 24 * k, cy - 74, cx - 20 + 24 * k, cy - 34], 90, 270, fill=color, width=5) for k in range(3)]
            else: e.rectangle([cx - 14, cy - 56, cx + 14, cy + 56], fill=color); e.rectangle([cx - 56, cy - 14, cx + 56, cy + 14], fill=color)
            lines(e, w * .1, h * .93, w * .8, 2, 9)
        return paint
    for name, top, body, color in (('poster wait', 'PLEASE WAIT|YOUR TURN', 'Your number will|be called.', (54, 84, 78)), ('poster hands', 'WASH|YOUR HANDS', 'Before and after|every patient.', (44, 78, 110)), ('poster coffee', 'STAFF COFFEE|EVERY NIGHT', 'Second floor.|Dr. Clara invites you.', (96, 52, 28)),
                                   ('poster fees', 'PAY FIRST|THEN DOCTOR', 'Cashier, main lobby.|No exceptions.', (118, 36, 30)), ('poster cross', 'CRABEN|HOSPITAL', 'Caring for those|who matter. Since 1931', (40, 66, 60))): sheet(name, 240, 336, poster(top, body, color))
    def form(e, w, h, q): e.text((14, 10), 'CRABEN HOSPITAL', font=FONT(22, 700), fill=(50, 44, 38)); lines(e, 14, 46, w - 30, 13, 17)
    sheet('form', 192, 272, form); sheet('form old', 192, 272, form, (176, 160, 122))
    def chart(e, w, h, q):
        e.text((12, 8), 'NIGHT SHIFT  OCT 1988', font=FONT(24, 700), fill=(50, 44, 38))
        for k in range(8): e.line([12, 44 + k * 24, w - 12, 44 + k * 24], fill=(90, 82, 70), width=2)
        for k in range(7): e.line([12 + k * (w - 24) / 6, 44, 12 + k * (w - 24) / 6, 212], fill=(90, 82, 70), width=2)
        for k, t in enumerate(('Doc', 'Brian', 'Bella', 'Clara')): e.text((18, 70 + k * 24), t, font=TYPED(15), fill=(40, 40, 60))
        for k in range(4): e.line([w * .3, 80 + k * 24, w - 16, 80 + k * 24], fill=(120, 36, 28), width=3)
    sheet('chart', 288, 232, chart)
    def board(e, w, h, q):
        for a in range(6):
            x, y, ww, hh = r.integers(10, w - 100), r.integers(8, h - 90), r.integers(56, 92), r.integers(56, 84); e.rectangle([x, y, x + ww, y + hh], fill=[(200, 194, 172), (188, 178, 140), (170, 188, 180)][r.integers(0, 3)]); lines(e, x + 7, y + 14, ww - 14, 5, 10); e.ellipse([x + ww / 2 - 4, y + 1, x + ww / 2 + 4, y + 9], fill=(150, 40, 34))
    sheet('board', 448, 264, board, (128, 94, 60))
    def clock(e, w, h, q):
        pass
    x, y = spot('clock', 192, 192); d.ellipse([x, y, x + 191, y + 191], fill=(30, 30, 30, 255)); d.ellipse([x + 9, y + 9, x + 182, y + 182], fill=(204, 200, 182, 255)); c = (x + 95.5, y + 95.5)
    for k in range(12): a = k * np.pi / 6; d.line([c[0] + 70 * np.sin(a), c[1] - 70 * np.cos(a), c[0] + 82 * np.sin(a), c[1] - 82 * np.cos(a)], fill=(30, 30, 30, 255), width=5 if k % 3 == 0 else 3)
    a = (7 + 3 / 60) * np.pi / 6; d.line([*c, c[0] + 44 * np.sin(a), c[1] - 44 * np.cos(a)], fill=(24, 24, 24, 255), width=7); a = 3 * np.pi / 30; d.line([*c, c[0] + 68 * np.sin(a), c[1] - 68 * np.cos(a)], fill=(24, 24, 24, 255), width=5); d.ellipse([c[0] - 6, c[1] - 6, c[0] + 6, c[1] + 6], fill=(24, 24, 24, 255))
    x, y = spot('cross', 192, 192); d.rectangle([x + 66, y + 6, x + 125, y + 185], fill=(142, 32, 26, 255)); d.rectangle([x + 6, y + 66, x + 185, y + 125], fill=(142, 32, 26, 255))
    x, y = spot('xray on', 288, 96); d.rectangle([x, y, x + 287, y + 95], fill=(120, 14, 10, 255)); d.text((x + 144, y + 49), 'X-RAY ON', font=FONT(66, 700), fill=(255, 214, 196, 255), anchor='mm')
    # Stains, with soft edges.
    def soft(name, w, h, alpha, color):
        x, y = spot(name, w, h); a = np.zeros((h, w, 4)); a[..., :3] = rgb(color) * 255; a[..., 3] = np.clip(alpha, 0, 1) * 255; im.paste(Image.fromarray(a.astype(np.uint8)), (x, y))
    for k in range(4):
        n = 256; yy, xx = np.mgrid[0:n, 0:n] / n - .5; rad = np.hypot(xx, yy); body = noise(n, 3, 500 + k) * .5; v = np.clip((.40 - rad + (body - .25) * .55) * 24, 0, 1) * (rad < .49)
        rim = np.clip((.40 - rad + (body - .25) * .55) * 24, 0, 1) * np.clip(1.6 - (.40 - rad + (body - .25) * .55) * 24, 0, 1)
        soft('coffee %d' % (k + 1), n, n, v * (.80 if k < 2 else .5) + rim * .35, '1b0d05' if k < 2 else '2c1a0d')
    for k in range(3):
        n = 256; yy, xx = np.mgrid[0:n, 0:n] / n; line = np.zeros((n, n))
        for q in range(5): c = .15 + .17 * q + .03 * np.sin(yy * 9 + q + k); line = np.maximum(line, np.clip(1 - np.abs(xx - c) / .012, 0, 1) * np.clip(np.sin((yy - .04 * q) * np.pi), 0, 1) * (noise(n, 18, 520 + q + k * 9) > .36))
        soft('scratch %d' % (k + 1), n, n, line * .9, '14100c')
    n = 256; yy, xx = np.mgrid[0:n, 0:n] / n; a = np.zeros((n, n))
    for q in range(9): c, l = r.uniform(.06, .94), r.uniform(.3, .98); a = np.maximum(a, np.clip(1 - np.abs(xx - c - .01 * np.sin(yy * 20 + q)) / (.012 + .012 * r.random()), 0, 1) * (yy < l) * (1 - yy / l * .5))
    soft('drips', n, n, np.maximum(a, np.clip((.09 + .05 * noise(n, 8, 540)[0][None] - yy) * 30, 0, 1)) * .85, '1d0e06')
    # A hand that slid down the wall.
    n = 256; q = Image.new('L', (n, n)); e = ImageDraw.Draw(q); e.ellipse([84, 86, 168, 170], fill=255)
    for k, (a, l) in enumerate(((-.42, 74), (-.14, 88), (.10, 84), (.36, 68), (1.15, 62))): cx, cy = 126 + 40 * np.sin(a), 126 - 40 * np.cos(a); e.line([cx, cy, cx + l * np.sin(a), cy - l * np.cos(a)], fill=255, width=17); e.ellipse([cx + l * np.sin(a) - 9, cy - l * np.cos(a) - 9, cx + l * np.sin(a) + 9, cy - l * np.cos(a) + 9], fill=255)
    a = np.asarray(q.filter(ImageFilter.GaussianBlur(1.5)), float) / 255; yy, xx = np.mgrid[0:n, 0:n] / n; a = np.maximum(a * (.45 + .6 * noise(n, 30, 541)), (np.abs(xx - .5) < .14) * (yy > .6) * (1 - yy) * 1.6 * noise(n, 12, 542)); soft('hand', n, n, a, '24120a')
    # Branches, from the tree in the yard of Waipu.
    q = Image.open(os.path.join(ROOT, 'assets', 'textures', 'ex_twigs.png')).convert('RGBA').resize((384, 384), Image.LANCZOS); x, y = spot('twigs', 384, 384); a = np.asarray(q, float).copy(); a[..., :3] = rgb('2b231c') * 255; im.paste(Image.fromarray(a.astype(np.uint8)), (x, y))
    # Hair that grows through the gap of a door.
    q = Image.new('L', (1024, 1024)); e = ImageDraw.Draw(q)
    for _ in range(210):
        x0 = 512 + r.normal(0, 26); y0 = r.uniform(0, 1024); a = r.uniform(-1, 1) * 1.4 + (np.pi if r.random() < .5 else 0); pts = [(x0, y0)]; l = r.uniform(8, 34)
        for _ in range(16): a += r.normal(0, .28); pts.append((pts[-1][0] + np.cos(a) * l, pts[-1][1] + np.sin(a) * l + 4))
        e.line(pts, fill=int(r.integers(170, 255)), width=int(r.integers(2, 8)), joint='curve')
    q = q.resize((384, 384), Image.LANCZOS); soft('hair', 384, 384, np.asarray(q, float) / 255 * 1.1, '0b0705')
    for q in below: sign(*q)
    return im


def save(pictures, order, cols, size, name):
    rows = -(-len(order) // cols); im = Image.new('RGB', (cols * size, rows * size))
    for i, k in enumerate(order): im.paste(Image.fromarray((np.clip(pictures[k], 0, 1) * 255).astype(np.uint8)), (i % cols * size, i // cols * size))
    im.save(os.path.join(OUT, name), optimize=False)
    return im


if __name__ == '__main__':
    import json
    from multiprocessing import Process
    from dress import SIGNS, BELOW, ABOVE, TOP
    only = sys.argv[1:] or ['surfaces', 'things', 'marks']
    make = {'surfaces': lambda: save(surfaces(), [k for k, _ in SURFACES], 4, N, 'surfaces.png'), 'things': lambda: save(things(), THINGS, 8, T, 'things.png')}
    jobs = [Process(target=make[k]) for k in make if k in only]
    for j in jobs: j.start()
    if 'marks' in only:
        marks(SIGNS, BELOW + ABOVE + TOP).save(os.path.join(OUT, 'marks.png'))
        json.dump({'size': [MARK, TALL], 'spots': SPOTS}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'marks.json'), 'w'), indent=0)
    for j in jobs: j.join()
    print('pictures made')
