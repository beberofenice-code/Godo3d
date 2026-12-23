"""Makes the pictures of the second floor ward and the patient rooms, sheets 08 and 08b: light that falls through barred
windows, a shaft of it, and striped ticking.

    python3 tools/build_ward_textures.py        (needs pillow)
"""
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
BIG = 2
rnd = random.Random(8)


def save(name, picture, size):
    picture.resize(size, Image.LANCZOS).save(os.path.join(OUT, name + '.png'), optimize=True)


# A window of 1.2 x 1.8 m on the floor. White on black: it is added to what lies under it.
W, H = 256 * BIG, 384 * BIG


def window(rain):
    light = Image.new('L', (W, H), 0)
    pen = ImageDraw.Draw(light)
    edge = 16 * BIG
    pen.rectangle((edge, edge, W - edge, H - edge), fill=235)
    for i in range(1, 6):
        x = edge + (W - 2 * edge) * i / 6
        pen.line((x, 0, x, H), fill=0, width=9 * BIG)
    pen.line((0, H / 2, W, H / 2), fill=0, width=14 * BIG)
    if rain:
        for _ in range(70):
            x, y = rnd.uniform(edge, W - edge), rnd.uniform(0, H * 0.8)
            for _ in range(rnd.randint(4, 14)):
                to = x + rnd.uniform(-3, 3) * BIG, y + rnd.uniform(8, 18) * BIG
                pen.line((x, y, *to), fill=rnd.choice((90, 130, 165)), width=rnd.randint(2, 5) * BIG)
                x, y = to
    return light.filter(ImageFilter.GaussianBlur(5 * BIG))


save('window_moon', window(False), (256, 384))
save('window_rain', window(True), (256, 384))

# From the window, left, to where it is gone.
shaft = Image.new('L', (128, 64))
for x in range(128):
    for y in range(64):
        soft = min(1.0, min(y, 63 - y) / 12.0)
        shaft.putpixel((x, y), int(150 * (1 - x / 127) ** 1.3 * soft))
shaft.save(os.path.join(OUT, 'window_shaft.png'), optimize=True)

# Ticking, 1 x 2 m, with old stains.
SIZE = 256 * BIG, 512 * BIG
cloth = Image.new('RGB', SIZE, (201, 194, 168))
pen = ImageDraw.Draw(cloth)
for i in range(13):
    x = SIZE[0] * (i + 0.5) / 13
    pen.line((x, 0, x, SIZE[1]), fill=(104, 104, 98), width=6 * BIG)
    pen.line((x + 8 * BIG, 0, x + 8 * BIG, SIZE[1]), fill=(150, 146, 128), width=2 * BIG)
spots = Image.new('L', SIZE, 0)
pen = ImageDraw.Draw(spots)
for x, y, r in ((0.56, 0.5, 58), (0.5, 0.58, 44), (0.3, 0.8, 26), (0.68, 0.42, 34), (0.75, 0.9, 16)):
    for _ in range(9):
        a, b = SIZE[0] * x + rnd.uniform(-r, r) * 0.5 * BIG, SIZE[1] * y + rnd.uniform(-r, r) * 0.7 * BIG
        q = r * rnd.uniform(0.5, 1.0) * BIG
        pen.ellipse((a - q, b - q, a + q, b + q), fill=170)
cloth.paste((98, 68, 38), mask=spots.filter(ImageFilter.GaussianBlur(5 * BIG)))
save('ticking', cloth, (256, 512))
