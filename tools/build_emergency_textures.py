"""Makes the surfaces of Emergency, sheet 03: wall tiles, plaster, worn flooring, torn curtains and hazard stripes.

    python3 tools/build_emergency_textures.py        (needs pillow and numpy)
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
rnd = random.Random(3)
noise = np.random.default_rng(3)


def save(name, picture):
    picture.save(os.path.join(OUT, name + '.png'), optimize=True)


def clouds(size, cells, strength):
    """Soft blotches that repeat at the edges, around 0."""
    total = np.zeros((size, size))
    for i, n in enumerate(cells):
        small = noise.random((n, n))
        wrapped = np.pad(small, 2, mode='wrap')
        step = size // n
        big = np.asarray(Image.fromarray((wrapped * 255).astype('uint8')).resize(((n + 4) * step, (n + 4) * step), Image.BICUBIC), float) / 255
        total += (big[2 * step:2 * step + size, 2 * step:2 * step + size] - 0.5) / (i + 1)
    return total * strength


def shade(picture, by):
    """Lighter and darker, by the blotches."""
    return Image.fromarray(np.clip(np.asarray(picture, float) * (1 + by[..., None]), 0, 255).astype('uint8'))


# 16 x 16 tiles of 0.15 m: 2.4 m of wall.
N, T = 1024, 64
tiles = Image.new('RGB', (N, N), (38, 46, 43))
pen = ImageDraw.Draw(tiles)
for row in range(16):
    for column in range(16):
        x, y = column * T, row * T
        d = rnd.uniform(0.9, 1.08)
        face = tuple(int(v * d) for v in (92, 112, 104))
        pen.rectangle((x + 2, y + 2, x + T - 3, y + T - 3), fill=face)
        pen.line((x + 3, y + 3, x + T - 4, y + 3), fill=tuple(int(v * 1.2) for v in face), width=2)
        pen.line((x + 3, y + T - 4, x + T - 4, y + T - 4), fill=tuple(int(v * 0.8) for v in face), width=2)
        fate = rnd.random()
        if fate < 0.025:  # gone: the mortar shows
            pen.rectangle((x + 2, y + 2, x + T - 3, y + T - 3), fill=(66, 64, 57))
            for i in range(4):
                pen.line((x + 6, y + 10 + 13 * i, x + T - 8, y + 12 + 13 * i), fill=(54, 52, 47), width=3)
        elif fate < 0.08:  # cracked
            at = [(x + rnd.randint(4, T - 5), y + 3)]
            for i in range(1, 5):
                at.append((min(max(at[-1][0] + rnd.randint(-14, 14), x + 4), x + T - 5), y + i * 15))
            pen.line(at, fill=(40, 48, 45), width=2)
save('ed_wall_tiles', shade(tiles, clouds(N, (4, 16), 0.38)))

plaster = Image.new('RGB', (512, 512), (122, 126, 112))
save('ed_plaster', shade(plaster, clouds(512, (4, 8, 32, 128), 0.3)))

# 4 x 4 tiles of 0.5 m: 2 m of floor.
floor = Image.new('RGB', (N, N), (40, 44, 42))
pen = ImageDraw.Draw(floor)
for row in range(4):
    for column in range(4):
        d = rnd.uniform(0.94, 1.05)
        color = (96, 104, 98) if (row + column) % 2 else (80, 90, 86)
        pen.rectangle((column * 256 + 1, row * 256 + 1, column * 256 + 254, row * 256 + 254), fill=tuple(int(v * d) for v in color))
scuffs = Image.new('L', (N, N), 0)
pen = ImageDraw.Draw(scuffs)
for i in range(70):
    x, y, a = rnd.randint(60, N - 60), rnd.randint(60, N - 60), rnd.uniform(0, 6.28)
    reach = rnd.randint(12, 55)
    pen.line((x, y, x + reach * np.cos(a), y + reach * np.sin(a)), fill=rnd.randint(50, 130), width=rnd.randint(1, 4))
floor = Image.composite(Image.new('RGB', (N, N), (34, 36, 34)), floor, scuffs.filter(ImageFilter.GaussianBlur(1)))
save('ed_floor', shade(floor, clouds(N, (4, 16, 64), 0.45)))

# A curtain, 5.3 m along and 2.1 m down. See-through where it is torn. The folds come from the shader.
W, H = 2048, 1024
cloth = Image.new('RGB', (W, H), (143, 168, 154))
pen = ImageDraw.Draw(cloth)
for x in range(0, W, 32):
    pen.line((x, 0, x, H), fill=(128, 152, 139), width=5)
pen.rectangle((0, 0, W, 34), fill=(188, 198, 186))
dirt = Image.new('L', (W, H), 0)
pen = ImageDraw.Draw(dirt)
for x in range(0, W, 8):
    pen.rectangle((x, H - rnd.randint(60, 230), x + 8, H), fill=rnd.randint(60, 150))
cloth = Image.composite(Image.new('RGB', (W, H), (70, 74, 60)), cloth, dirt.filter(ImageFilter.GaussianBlur(22)))
blood = Image.new('L', (W, H), 0)
pen = ImageDraw.Draw(blood)
for cx, cy, count in ((330, 420, 60), (980, 620, 36), (1560, 380, 75)):
    for i in range(count):
        x, y, r = rnd.gauss(cx, 75), rnd.gauss(cy, 95), min(abs(rnd.gauss(0, 6)) + 1.5, 13)
        pen.ellipse((x - r, y - r, x + r, y + r), fill=230)
        if r > 7:
            pen.line((x, y, x + rnd.randint(-3, 3), y + rnd.randint(40, 190)), fill=210, width=int(r * 0.5))
cloth = Image.composite(Image.new('RGB', (W, H), (88, 24, 22)), cloth, blood.filter(ImageFilter.GaussianBlur(1.5)))
whole = Image.new('L', (W, H), 255)
pen = ImageDraw.Draw(whole)
hem, x = [(0, H)], 0
while x < W:
    hem.append((x, H - rnd.choice((4, 12, 30, 55, 90))))
    x += rnd.randint(14, 46)
pen.polygon(hem + [(W, H - 20), (W, H)], fill=0)
for i in range(13):  # slits, wider in the middle
    x, y, tall, wide = rnd.randint(60, W - 60), rnd.randint(330, 800), rnd.randint(70, 200), rnd.randint(8, 26)
    pen.polygon(((x, y), (x + wide, y + tall * 0.45), (x + wide * 0.3, y + tall), (x - wide * 0.6, y + tall * 0.5)), fill=0)
pen.polygon(((1180, H), (1210, 520), (1290, 640), (1330, 590), (1400, H)), fill=0)
cloth.putalpha(whole)
save('ed_curtain', cloth.resize((1024, 512), Image.LANCZOS))

stripes = Image.new('RGB', (256, 256), (201, 164, 48))
pen = ImageDraw.Draw(stripes)
for i in range(-256, 512, 128):
    pen.polygon(((i, 0), (i + 64, 0), (i + 64 + 256, 256), (i + 256, 256)), fill=(24, 24, 22))
save('ed_hazard', shade(stripes, clouds(256, (4, 16, 64), 0.7)))
