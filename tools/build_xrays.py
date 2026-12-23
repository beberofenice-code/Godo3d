"""Draws the four X-ray films of mission 04 side by side: one chest, a part of it on each film.

    python3 tools/build_xrays.py        (needs pillow)
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures', 'xray_puzzle.png')
W, H, BIG = 320, 400, 3
BONE = (226, 244, 255)
rnd = random.Random(1988)


def line(pen, points, width):
    points = [(x * BIG, y * BIG) for x, y in points]
    pen.line(points, fill=235, width=int(width * BIG), joint='curve')
    r = width * BIG / 2
    for x, y in (points[0], points[-1]):
        pen.ellipse((x - r, y - r, x + r, y + r), fill=235)


def rib(side, i):
    """From the spine out and down, then back in to the front."""
    top, reach = 78 + 24 * i, 82 + 22 * math.sin(math.pi * (i + 1.2) / 8.5)
    return [(160 + side * (12 + reach * math.sin(math.pi * k / 24 * .93)), top + 62 * (1 - math.cos(math.pi * k / 24)) / 2) for k in range(22)]


def growth(pen, x, y, way, size):
    """Dark branches, which no chest should have."""
    if size < 1.2:
        return
    to = x + math.cos(way) * size * 6, y + math.sin(way) * size * 6
    pen.line([x * BIG, y * BIG, to[0] * BIG, to[1] * BIG], fill=255, width=int(size * BIG))
    for turn in (-.5, .45):
        growth(pen, *to, way + turn + rnd.uniform(-.25, .25), size * .74)


def spine(pen):
    for i in range(13):
        y = 40 + i * 20
        pen.rounded_rectangle([v * BIG for v in (150, y, 170, y + 15)], 4 * BIG, fill=215)
        line(pen, [(141, y + 8), (179, y + 8)], 4)
    for side in (-1, 1):
        line(pen, [(160 + side * 10, 64), (160 + side * 48, 52), (160 + side * 104, 60)], 8)


PARTS = (
    (spine, (160, 210, -1.2), (40, 14)),
    (lambda pen: [line(pen, rib(-1, i), 7) for i in range(7)], (92, 190, 2.4), (100, 14)),
    (lambda pen: [line(pen, rib(1, i), 7) for i in range(4)], (226, 130, -.4), (170, 14)),
    (lambda pen: [line(pen, rib(1, i), 7) for i in range(4, 7)], (232, 206, .7), (236, 14)),
)
try:
    font = ImageFont.truetype('DejaVuSans-Bold.ttf', 12 * BIG)
except OSError:
    font = ImageFont.load_default(12 * BIG)
sheet = Image.new('RGBA', (W * 4, H))
for number, (paint, dark, label) in enumerate(PARTS):
    bones, shade = (Image.new('L', (W * BIG, H * BIG)) for _ in range(2))
    paint(ImageDraw.Draw(bones))
    growth(ImageDraw.Draw(shade), *dark, 7)
    bones = bones.filter(ImageFilter.GaussianBlur(BIG * 1.1))
    ImageDraw.Draw(bones).text((label[0] * BIG, label[1] * BIG), f'FILM {number + 1}', fill=235, font=font, anchor='mm')
    film = Image.new('RGBA', (W * BIG, H * BIG), (13, 39, 64, 66))
    film.paste(Image.new('RGBA', film.size, (4, 10, 18, 225)), (0, 0), shade.filter(ImageFilter.GaussianBlur(BIG)))
    film.paste(Image.new('RGBA', film.size, BONE + (240,)), (0, 0), bones)
    ImageDraw.Draw(film).rectangle((0, 0, W * BIG - 1, H * BIG - 1), outline=(8, 24, 40, 255), width=2 * BIG)
    sheet.paste(film.resize((W, H), Image.LANCZOS), (number * W, 0))
sheet.save(OUT, optimize=True)
