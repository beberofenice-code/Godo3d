"""Makes the clean surfaces of the October 1988 clip, assets/textures/oc_*.png: wall tiles, a waxed floor, plaster and the
sun on a wall. The rooms of the game are the same ones, ruined.

    python3 tools/build_october_textures.py        (needs pillow and numpy)
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
rnd = random.Random(1988)
noise = np.random.default_rng(1988)


def save(name, picture):
    picture.save(os.path.join(OUT, name + '.png'), optimize=True)


def clouds(size, cells, strength):
    """Soft blotches that repeat at the edges, around 0."""
    total = np.zeros((size, size))
    for i, n in enumerate(cells):
        wrapped = np.pad(noise.random((n, n)), 2, mode='wrap')
        step = size // n
        big = np.asarray(Image.fromarray((wrapped * 255).astype('uint8')).resize(((n + 4) * step, (n + 4) * step), Image.BICUBIC), float) / 255
        total += (big[2 * step:2 * step + size, 2 * step:2 * step + size] - .5) / (i + 1)
    return total * strength


def shade(picture, by):
    """Lighter and darker, by the blotches."""
    return Image.fromarray(np.clip(np.asarray(picture, float) * (1 + by[..., None]), 0, 255).astype('uint8'))


# 8 x 8 glazed tiles of 0.15 m: 1.2 m of wall.
N, T = 512, 64
tiles = Image.new('RGB', (N, N), (176, 186, 178))
pen = ImageDraw.Draw(tiles)
for row in range(8):
    for column in range(8):
        x, y = column * T, row * T
        face = [int(v * rnd.uniform(.96, 1.04)) for v in (112, 168, 150)]
        pen.rounded_rectangle((x + 2, y + 2, x + T - 3, y + T - 3), 4, fill=tuple(face))
        pen.line((x + 5, y + 4, x + T - 6, y + 4), fill=tuple(min(255, int(v * 1.22)) for v in face), width=2)
        pen.line((x + 4, y + 5, x + 4, y + T - 6), fill=tuple(min(255, int(v * 1.12)) for v in face), width=2)
        pen.line((x + 5, y + T - 5, x + T - 6, y + T - 5), fill=tuple(int(v * .86) for v in face), width=2)
save('oc_tiles', shade(tiles, clouds(N, (2, 4), .10)))

# 4 x 4 tiles of 0.5 m, gray, so that the mesh gives them their color.
tiles = Image.new('RGB', (N, N), (120, 120, 118))
pen = ImageDraw.Draw(tiles)
for row in range(4):
    for column in range(4):
        base = 236 if (row + column) % 2 else 176
        pen.rectangle((column * 128 + 1, row * 128 + 1, column * 128 + 126, row * 128 + 126), fill=(int(base * rnd.uniform(.97, 1.03)),) * 3)
specks = Image.fromarray((noise.random((N, N)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.1))
specks = (np.asarray(specks, float) - 127) / 127
save('oc_floor', shade(tiles, clouds(N, (2, 8), .12) + specks * .30))

# Plaster, nearly white, for the same reason.
save('oc_plaster', shade(Image.new('RGB', (256, 256), (232, 232, 230)), clouds(256, (4, 16, 64), .10)))

# The sun through a window of six by two panes, low and soft. Black adds nothing.
W, H = 256, 256
sun = Image.new('L', (W, H), 0)
pen = ImageDraw.Draw(sun)
for column in range(4):
    for row in range(3):
        pen.rectangle((22 + column * 55, 22 + row * 73, 22 + column * 55 + 45, 22 + row * 73 + 63), fill=255)
sun = np.asarray(sun.filter(ImageFilter.GaussianBlur(3.2)), float)
save('oc_sun', Image.fromarray(np.clip(sun * (1 + clouds(256, (4, 8), .25)), 0, 255).astype('uint8')))
