"""Makes the decay of the waiting room and the pharmacy, sheets 02 and 05: a streak of mold and a patch of peeled paint.

    python3 tools/build_waiting_textures.py        (needs pillow)
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
rnd = random.Random(27)


def blob(cx, cy, rx, ry, n=16):
    return [(cx + math.cos(i / n * math.tau) * rx * rnd.uniform(.68, 1.1), cy + math.sin(i / n * math.tau) * ry * rnd.uniform(.68, 1.1)) for i in range(n)]


# Mold: it starts at the ceiling, runs down and frays into spots. 1.6 x 2 m.
W, H = 512, 640
alpha = Image.new('L', (W, H), 0)
pen = ImageDraw.Draw(alpha)
for _ in range(46):
    x, w, h = rnd.gauss(W / 2, W * .15), rnd.uniform(6, 34), H * rnd.uniform(.25, .92)
    for y in range(int(h)):
        t = y / h
        pen.line((x - w / 2 * (1 - .7 * t), y, x + w / 2 * (1 - .7 * t), y), fill=max(0, int(215 * (1 - t) ** 1.2)))
alpha = alpha.filter(ImageFilter.GaussianBlur(4))
pen = ImageDraw.Draw(alpha)
for _ in range(420):
    x, y, r = rnd.gauss(W / 2, W * .17), abs(rnd.gauss(0, H * .3)), rnd.uniform(1, 6)
    if 8 < x < W - 8 and y < H - 8:
        pen.ellipse((x - r, y - r, x + r, y + r), fill=rnd.randint(130, 230))
mold = Image.new('RGBA', (W, H), (5, 7, 6, 0))
mold.putalpha(alpha)
mold.save(os.path.join(OUT, 'mold.png'), optimize=True)

# Peeled paint: bare plaster with a lifted, lighter edge. 1 m across.
BIG, SIZE = 2, 512
paint = Image.new('RGBA', (SIZE * BIG, SIZE * BIG), (57, 65, 60, 0))
pen = ImageDraw.Draw(paint)
for _ in range(7):
    points = blob(rnd.uniform(300, 724), rnd.uniform(300, 724), rnd.uniform(90, 270), rnd.uniform(70, 190))
    pen.polygon(points, fill=(57, 65, 60, 255))
    pen.line(points + points[:1], fill=(167, 179, 166, 255), width=9, joint='curve')
paint.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(OUT, 'peeled_paint.png'), optimize=True)
