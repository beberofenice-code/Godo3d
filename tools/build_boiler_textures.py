"""Makes the pictures of the boiler room, sheet 16: the painted marks round the furnace door, the grating of the catwalks
and the face of the pressure gauge.

    python3 tools/build_boiler_textures.py        (needs pillow)
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
BIG = 2
rnd = random.Random(16)


def save(name, picture, size):
    picture.resize(size, Image.LANCZOS).save(os.path.join(OUT, name + '.png'), optimize=True)


# The marks: 3.2 m across. Two rings, 12 signs between them, a star of seven lines, and an eye at each of its points.
SIZE, ACROSS = 1024 * BIG, 3.2
BONE, BLOOD = (216, 199, 166), (150, 34, 28)
marks = Image.new('RGBA', (SIZE, SIZE), BONE + (0,))
pen = ImageDraw.Draw(marks)


def at(radius, turn):
    return SIZE / 2 + radius * math.cos(turn) * SIZE / ACROSS, SIZE / 2 - radius * math.sin(turn) * SIZE / ACROSS


def stroke(points, color, width):
    """A dry brush: uneven, and thin in places."""
    width *= SIZE / ACROSS
    for (x1, y1), (x2, y2) in zip(points[:-1], points[1:]):
        n = max(2, int(math.dist((x1, y1), (x2, y2)) / 3))
        for i in range(n):
            x, y = x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n
            r = width / 2 * rnd.uniform(.75, 1.1)
            pen.ellipse((x - r, y - r, x + r, y + r), fill=color + (rnd.choice((255, 255, 235, 190)),))


for i in range(7):
    a, b = math.pi / 2 + i * math.tau / 7, math.pi / 2 + (i + 3) * math.tau / 7
    stroke([at(1.25, a), at(1.25, b)], BLOOD, .012)
for radius, width in ((.98, .034), (1.27, .026)):
    gaps = [rnd.uniform(0, math.tau) for _ in range(4)]
    ring = [i * math.tau / 240 for i in range(241)]
    part = []
    for turn in ring:
        if any(abs(turn - g) < .02 for g in gaps):
            if len(part) > 1:
                stroke(part, BONE, width)
            part = []
        else:
            part.append(at(radius, turn))
    stroke(part, BONE, width)
SIGNS = [[[(1.04, -.07), (1.21, 0), (1.04, .07)]], [[(1.04, 0), (1.21, 0)], [(1.13, .07), (1.13, -.07)]],
         [[(1.05, -.06), (1.2, -.06), (1.2, .06), (1.05, .06), (1.05, -.06)]], [[(1.21, -.07), (1.12, 0), (1.21, .07)], [(1.12, 0), (1.04, 0)]]]
for i in range(12):
    turn = .13 + i * math.tau / 12
    for line in SIGNS[i % 4]:
        stroke([at(math.hypot(r, o), turn + math.atan2(o, r)) for r, o in line], BONE, .02)
for i in range(7):
    turn = math.pi / 2 + i * math.tau / 7
    x, y = at(1.45, turn)
    r = .075 * SIZE / ACROSS
    stroke([(x + r * math.cos(k * math.tau / 24), y + r * math.sin(k * math.tau / 24)) for k in range(25)], BLOOD, .02)
    pen.ellipse((x - r * .35, y - r * .35, x + r * .35, y + r * .35), fill=BLOOD + (255,))
# Paint that ran.
for i in range(9):
    turn = rnd.uniform(math.pi * 1.1, math.pi * 1.9)
    x, y = at(1.27, turn)
    stroke([(x, y), (x + rnd.uniform(-4, 4), y + rnd.uniform(.05, .16) * SIZE / ACROSS)], BONE, .012)
# The color goes on under the soft edges, so that they do not turn dark.
save('ritual_marks', marks, (1024, 1024))

# The grating: 0.5 m, five by five holes.
side, holes = 256, 5
grate = Image.new('RGBA', (side, side), (150, 160, 165, 0))
pen = ImageDraw.Draw(grate)
for i in range(holes + 1):
    p = i * side / holes
    pen.rectangle((p - 7, 0, p + 7, side), fill=(150, 160, 165, 255))
    pen.rectangle((0, p - 5, side, p + 5), fill=(120, 130, 135, 255))
grate.save(os.path.join(OUT, 'grating.png'), optimize=True)

# The gauge: 0 to 260 PSI over 260 degrees, a green mark at 200, red from 220.
SIZE = 512 * BIG
face = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
pen = ImageDraw.Draw(face)
pen.ellipse((0, 0, SIZE - 1, SIZE - 1), fill=(222, 214, 190, 255))
font = ImageFont.load_default(size=SIZE * .085)


def turn_of(psi):
    return math.radians(220 - psi)


def spot(radius, psi):
    return SIZE / 2 * (1 + radius * math.cos(turn_of(psi))), SIZE / 2 * (1 - radius * math.sin(turn_of(psi)))


for low, high, color in ((190, 210, (52, 122, 70)), (220, 260, (176, 40, 34))):
    pen.line([spot(.84, low + (high - low) * i / 40) for i in range(41)], fill=color, width=int(SIZE * .07))
for psi in range(0, 261, 10):
    long = psi % 50 == 0
    pen.line([spot(.92, psi), spot(.76 if long else .84, psi)], fill=(30, 28, 26), width=int(SIZE * (.012 if long else .006)))
    if long:
        pen.text(spot(.6, psi), str(psi), fill=(30, 28, 26), font=font, anchor='mm')
pen.text((SIZE / 2, SIZE * .7), 'PSI', fill=(30, 28, 26), font=font, anchor='mm')
save('pressure_gauge', face, (512, 512))
