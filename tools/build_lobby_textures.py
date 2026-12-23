"""Makes the surfaces of the lobby, sheet 01: checkered floor, laminate, terrazzo, the rusted shutter and the hospital map.

    python3 tools/build_lobby_textures.py        (needs pillow and numpy)
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets')
OUT = os.path.join(ROOT, 'textures')
rnd = random.Random(1)
noise = np.random.default_rng(1)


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


# 2 x 2 squares of 1 m, light and dark, each of 4 tiles: 2 m of floor.
N = 1024
floor = Image.new('RGB', (N, N), (26, 30, 29))
pen = ImageDraw.Draw(floor)
for row in range(4):
    for column in range(4):
        d = rnd.uniform(0.93, 1.06)
        color = (104, 112, 104) if (row // 2 + column // 2) % 2 else (54, 63, 60)
        pen.rectangle((column * 256 + 1, row * 256 + 1, column * 256 + 254, row * 256 + 254), fill=tuple(int(v * d) for v in color))
scuffs = Image.new('L', (N, N), 0)
pen = ImageDraw.Draw(scuffs)
for i in range(90):
    x, y, a = rnd.randint(60, N - 60), rnd.randint(60, N - 60), rnd.uniform(0, 6.28)
    reach = rnd.randint(12, 55)
    pen.line((x, y, x + reach * np.cos(a), y + reach * np.sin(a)), fill=rnd.randint(50, 130), width=rnd.randint(1, 4))
floor = Image.composite(Image.new('RGB', (N, N), (30, 33, 31)), floor, scuffs.filter(ImageFilter.GaussianBlur(1)))
save('lb_floor', shade(floor, clouds(N, (4, 16, 64), 0.5)))

# Wood laminate, 1 m, grain up and down. No joints: those are parts of the desk.
N = 512
grain = np.zeros((N, N))
for i, n in enumerate((16, 64, 256)):
    column = noise.random(n)
    line = np.interp(np.arange(N) * n / N, np.arange(n + 1), np.append(column, column[0]))
    grain += (line[None, :] - 0.5) / (i + 1)
wood = Image.new('RGB', (N, N), (151, 115, 79))
save('lb_laminate', shade(wood, grain * 0.34 + clouds(N, (4, 16), 0.3)))

# Terrazzo, 1 m: chips of stone in cement.
stone = Image.new('RGB', (N, N), (124, 133, 127))
pen = ImageDraw.Draw(stone)
for i in range(2600):
    x, y, r = rnd.randint(0, N), rnd.randint(0, N), rnd.uniform(1.2, 5)
    corners = [(x + r * rnd.uniform(0.6, 1.3) * np.cos(k * 1.26), y + r * rnd.uniform(0.6, 1.3) * np.sin(k * 1.26)) for k in range(5)]
    color = rnd.choice(((165, 170, 160), (86, 94, 90), (146, 128, 108), (104, 112, 112), (188, 188, 176)))
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            if -9 < x + dx < N + 9 and -9 < y + dy < N + 9:
                pen.polygon([(a + dx, b + dy) for a, b in corners], fill=color)
save('lb_terrazzo', shade(stone, clouds(N, (4, 16), 0.34)))

# A roll-down grille of rods and links, 0.5 m. See-through between them.
N = 256
rust = shade(Image.new('RGB', (N, N), (112, 74, 56)), clouds(N, (4, 16, 64), 0.9))
holes = Image.new('L', (N, N), 0)
pen = ImageDraw.Draw(holes)
for i in range(4):
    pen.rectangle((0, i * 64 + 29, N, i * 64 + 34), fill=255)
    for k in range(3):
        x = k * 256 / 3 + (42 if i % 2 else 0)
        for at in (x, x - N, x + N):
            pen.rectangle((at - 2, i * 64 + 32, at + 2, i * 64 + 96), fill=255)
            pen.rectangle((at - 2, i * 64 + 32 - N, at + 2, i * 64 + 96 - N), fill=255)
rust.putalpha(holes)
save('lb_shutter', rust)

# The map of the ground floor, 2.0 x 1.6 m. The rooms are where they are in the game: 12 pixels are 1 m.
W, H, M = 1000, 800, 12
paper = Image.new('RGB', (W, H), (206, 214, 196))
pen = ImageDraw.Draw(paper)
bold = lambda size: ImageFont.truetype(os.path.join(ROOT, 'menu', 'fonts', 'barlow_condensed_600.woff2'), size)
INK, RED, BLUE, GREEN = (34, 48, 52), (168, 56, 50), (55, 101, 140), (63, 122, 82)
pen.rectangle((0, 0, W, 86), fill=(44, 74, 76))
pen.text((26, 14), 'WAIPU HOSPITAL', font=bold(50), fill=(226, 232, 216))
pen.text((W - 26, 26), 'GROUND FLOOR', font=bold(34), fill=(226, 232, 216), anchor='ra')


def at(x, z):
    return (x + 33.4) * M + 10, (z + 29) * M + 116


def room(x0, z0, x1, z1, color, *lines, size=22):
    pen.rectangle((*at(x0, z0), *at(x1, z1)), fill=color, outline=INK, width=4)
    x, y = at((x0 + x1) / 2, (z0 + z1) / 2)
    for i, line in enumerate(lines):
        pen.text((x, y + (i - (len(lines) - 1) / 2) * size), line, font=bold(size), fill=INK, anchor='mm')


HALL = (232, 234, 220)
room(-10, -22, -6, -14, HALL)
room(10, -18, 14, -11, HALL)
room(-10, -18, 14, -14, HALL, 'SERVICE CORRIDOR', size=20)
room(-15, -16, -11, -12, HALL)
room(-26, -28, -10, -16, (214, 190, 128), 'CAFETERIA', size=26)
room(-32, -8, -20, -4.2, HALL)
room(-32, -16, -22, -8, (170, 196, 176), 'PHARMACY')
room(-20, -12, -8, -2, (176, 194, 206), 'WAITING', 'ROOM', size=26)
room(-8, -14, 8, 0, (238, 226, 176), 'MAIN', 'LOBBY', size=30)
room(8, -11, 24, -7, HALL, 'MAIN HALLWAY', size=20)
room(14, -23, 24, -15, (150, 180, 204), 'MRI')
room(14, -15, 24, -11, (150, 180, 204), 'X-RAY')
room(24, -22, 46, -6, (222, 152, 142), 'EMERGENCY', size=34)
for x, z, wide, tall in ((-8, -9, 0, 2.2), (8, -9, 0, 2.2), (24, -9, 0, 2.2), (39, -6, 2.8, 0), (0, 0, 2.2, 0)):
    a, b = at(x - wide / 2, z - tall / 2), at(x + wide / 2, z + tall / 2)
    pen.rectangle((a[0] - 3, a[1] - 3, b[0] + 3, b[1] + 3), fill=HALL)
x, y = at(5.4, -11.6)
pen.ellipse((x - 11, y - 11, x + 11, y + 11), fill=RED, outline=(240, 240, 228), width=3)
pen.text((at(0, 0)[0], at(0, 1.6)[1]), 'MAIN ENTRANCE', font=bold(20), fill=INK, anchor='mm')
pen.text((at(39, 0)[0], at(0, -4.4)[1]), 'AMBULANCES', font=bold(20), fill=RED, anchor='mm')
x, y = 700, 446
pen.ellipse((x - 11, y - 11, x + 11, y + 11), fill=RED)
pen.text((x + 22, y), 'YOU ARE HERE', font=bold(28), fill=RED, anchor='lm')
pen.line((26, 520, W - 26, 520), fill=INK, width=3)
for i, (color, title, names) in enumerate((
        (GREEN, '3  THIRD FLOOR', ('Surgery', 'Psychiatry', 'Chapel')),
        (BLUE, '2  SECOND FLOOR', ('Patient Rooms', "Children's Room", 'Isolation')),
        (INK, 'B  BASEMENT', ('Staff only',)))):
    x = 34 + 326 * i
    pen.rectangle((x, 542, x + 290, 586), fill=color)
    pen.text((x + 14, 564), title, font=bold(30), fill=(232, 236, 222), anchor='lm')
    for k, name in enumerate(names):
        pen.text((x + 14, 612 + 40 * k), name, font=bold(28), fill=INK, anchor='lm')
stain = Image.new('L', (W, H), 0)
pen = ImageDraw.Draw(stain)
for x, y, r in ((930, 700, 130), (40, 480, 70), (560, 790, 90)):
    pen.ellipse((x - r, y - r, x + r, y + r), fill=95)
paper = Image.composite(Image.new('RGB', (W, H), (120, 104, 66)), paper, stain.filter(ImageFilter.GaussianBlur(26)))
save('lb_map', paper)
