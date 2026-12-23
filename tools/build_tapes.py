"""Draws what is on the three tapes in the waiting room, side by side: two pictures of the message, then the other two tapes.

    python3 tools/build_tapes.py        (needs pillow)
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, '..', 'assets', 'textures', 'tapes.png')
W, H, BIG = 320, 240, 3
sheet = Image.new('L', (W * 4, H))


def font(size):
    try:
        return ImageFont.truetype('DejaVuSans-Bold.ttf', size * BIG)
    except OSError:
        return ImageFont.load_default(size * BIG)


def picture(at, paint, blur=1.0):
    image = Image.new('L', (W * BIG, H * BIG), 40)
    pen = ImageDraw.Draw(image)
    box = lambda x0, y0, x1, y1, c, r=0: pen.rounded_rectangle([v * BIG for v in (x0, y0, x1, y1)], r * BIG, fill=c)
    oval = lambda x0, y0, x1, y1, c: pen.ellipse([v * BIG for v in (x0, y0, x1, y1)], fill=c)
    area = lambda points, c: pen.polygon([(x * BIG, y * BIG) for x, y in points], fill=c)
    words = lambda x, y, text, size, c: pen.text((x * BIG, y * BIG), text, fill=c, font=font(size), anchor='mm')
    paint(box, oval, area, words)
    sheet.paste(image.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(blur)), (at * W, 0))


def pharmacist(box, oval, area, words):
    box(0, 0, 320, 240, 74)
    for y in range(20, 150, 10):
        box(30, y, 290, y + 7, 104)
    for x in (44, 70, 238, 262):
        for y in (60, 100):
            box(x, y, x + 14, y + 26, 150, 3)
    area([(92, 240), (104, 160), (138, 142), (182, 142), (216, 160), (228, 240)], 214)
    area([(146, 142), (160, 176), (174, 142)], 70)
    box(148, 118, 172, 150, 150)
    oval(132, 62, 188, 132, 176)
    area([(130, 96), (134, 62), (160, 50), (186, 62), (190, 96), (182, 78), (138, 78)], 26)
    box(138, 88, 158, 102, 30, 4)
    box(162, 88, 182, 102, 30, 4)
    box(150, 114, 170, 118, 80, 2)
    box(0, 206, 320, 240, 126)
    words(274, 18, '03:12', 13, 235)


def soda_machine(box, oval, area, words):
    box(0, 0, 320, 240, 52)
    box(86, 8, 234, 240, 122, 6)
    box(98, 20, 182, 168, 26)
    area([(98, 20), (128, 20), (98, 66)], 200)
    area([(182, 168), (182, 120), (150, 168)], 200)
    box(194, 40, 224, 118, 58, 3)
    box(104, 184, 176, 224, 22, 4)
    box(196, 180, 224, 212, 18, 3)
    area([(306, 196), (262, 176), (262, 188), (234, 188), (234, 204), (262, 204), (262, 216)], 240)
    words(270, 156, 'KEY', 20, 240)


def patients(box, oval, area, words):
    box(0, 0, 320, 240, 150)
    box(14, 14, 306, 226, 60, 4)
    words(160, 52, 'WAIPU HOSPITAL', 20, 230)
    words(160, 84, 'INFORMATION FOR PATIENTS', 13, 200)
    box(145, 112, 175, 206, 225)
    box(113, 144, 207, 174, 225)


def fire_drill(box, oval, area, words):
    box(0, 0, 320, 240, 34)
    words(160, 38, 'FIRE DRILL', 30, 235)
    box(110, 70, 210, 220, 170)
    box(118, 78, 202, 220, 70)
    oval(150, 92, 172, 114, 235)
    area([(148, 118), (174, 118), (190, 150), (180, 154), (170, 138), (172, 168), (190, 206), (178, 210), (160, 176), (146, 208), (134, 204), (150, 166), (148, 138), (136, 152), (128, 146)], 235)


for i, paint in enumerate((pharmacist, soda_machine, patients, fire_drill)):
    picture(i, paint)
sheet.save(OUT, optimize=True)
