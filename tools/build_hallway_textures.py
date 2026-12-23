"""Makes the surfaces of the main hallway, sheet 04: worn paint of the guide stripes, blistered plaster and wired glass.

    python3 tools/build_hallway_textures.py        (needs pillow and numpy)
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
rnd = random.Random(4)
noise = np.random.default_rng(4)


def save(name, picture):
    picture.save(os.path.join(OUT, name + '.png'), optimize=True)


def grain(size, cells, strength):
    """Soft blotches that repeat at the edges, around 0."""
    total = np.zeros((size, size))
    for i, n in enumerate(cells):
        wrapped = np.pad(noise.random((n, n)), 2, mode='wrap')
        step = size // n
        big = np.asarray(Image.fromarray((wrapped * 255).astype('uint8')).resize(((n + 4) * step, (n + 4) * step), Image.BICUBIC), float) / 255
        total += (big[2 * step:2 * step + size, 2 * step:2 * step + size] - 0.5) / (i + 1)
    return total * strength


# Paint, 1 m, white so that each stripe can have its color. See-through where feet have worn it off.
N = 512
wear = grain(N, (4, 16, 64), 1.0)
face = np.clip(225 * (1 + grain(N, (8, 32), 0.35)), 0, 255)
paint = np.dstack([face, face, face, np.where(wear > 0.36, 0, 255)]).astype('uint8')
save('hw_paint', Image.fromarray(paint, 'RGBA'))

# A blister that has burst: loose rim, and the lath behind the plaster.
N = 256
angles = [i * 2 * np.pi / 22 for i in range(22)]
reach = [rnd.uniform(0.62, 1.0) for _ in angles]


def outline(scale, squash=0.8):
    return [(N / 2 + N * 0.47 * scale * r * np.cos(a), N / 2 + N * 0.47 * scale * squash * r * np.sin(a)) for a, r in zip(angles, reach)]


hole = Image.new('RGBA', (N, N), (0, 0, 0, 0))
pen = ImageDraw.Draw(hole)
pen.polygon(outline(1.0), fill=(158, 154, 136, 255))
pen.polygon(outline(0.9), fill=(112, 108, 94, 255))
inside = Image.new('RGBA', (N, N), (22, 21, 19, 255))
lath = ImageDraw.Draw(inside)
for i in range(-1, 9):
    lath.rectangle((0, i * 32 + 8, N, i * 32 + 25), fill=(58 + rnd.randint(-8, 8), 48, 37, 255))
mask = Image.new('L', (N, N), 0)
ImageDraw.Draw(mask).polygon(outline(0.74), fill=255)
shadow = mask.filter(ImageFilter.GaussianBlur(9))
inside = Image.fromarray(np.dstack([np.asarray(inside)[..., :3] * (np.asarray(shadow, float)[..., None] / 255) ** 1.5, np.full((N, N), 255)]).astype('uint8'), 'RGBA')
hole.paste(inside, (0, 0), mask)
pen = ImageDraw.Draw(hole)
for i in range(9):
    x, y, r = rnd.randint(20, N - 20), rnd.randint(16, N - 16), rnd.uniform(3, 8)
    pen.ellipse((x - r, y - r, x + r, y + r), fill=(150, 146, 130, 255))
save('hw_blister', hole)

# Wired glass, 0.25 m: dull, with a square net in it.
glass = Image.new('RGB', (128, 128), (104, 132, 130))
glass = Image.fromarray(np.clip(np.asarray(glass, float) * (1 + grain(128, (4, 16), 0.5)[..., None]), 0, 255).astype('uint8'))
pen = ImageDraw.Draw(glass)
for i in range(0, 128, 16):
    pen.line((i, 0, i, 128), fill=(40, 52, 52), width=2)
    pen.line((0, i, 128, i), fill=(40, 52, 52), width=2)
save('hw_wired_glass', glass)
