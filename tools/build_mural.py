"""Ages the forest mural for the wall of the children's room, and draws the children's own drawings for its pinboard:
    python3 tools/build_mural.py
forest_mural.png stays as it is: the lullaby puzzle takes the animals' heads from it.
"""
import math
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageStat

OUT = 'assets/textures/'
rng = random.Random(909)


def grain(size, cells, low, high):
    """Soft blotches between two shades of grey."""
    small = Image.new('L', (cells * size[0] // size[1], cells))
    small.putdata([rng.randint(low, high) for _ in range(small.width * small.height)])
    return small.resize(size, Image.BICUBIC)


# ---- the mural
W, H = 2048, 1024
mural = Image.open(OUT + 'forest_mural.png').convert('RGB').resize((W, H), Image.LANCZOS)
plaster = Image.open(OUT + 'ed_plaster.png').convert('L')
tile = plaster.resize((900, 900), Image.LANCZOS)
wall = Image.new('L', (W, H))
for x in range(0, W, 900):
    for y in range(0, H, 900):
        wall.paste(tile, (x, y))
mean = ImageStat.Stat(wall).mean[0]
wall = wall.point(lambda v: max(0, min(255, int(243 + (v - mean) * 1.3))))
for layer in (wall, grain((W, H), 7, 205, 255), grain((W, H), 40, 226, 255), grain((W, H), 300, 236, 255)):
    mural = ImageChops.multiply(mural, Image.merge('RGB', [layer] * 3))
# Damp climbs from the floor.
damp = Image.new('L', (W, H), 255)
d = ImageDraw.Draw(damp)
points = [(0, H)]
for i in range(65):
    points.append((i * W / 64, H - 120 - 60 * math.sin(i * 0.7) * math.sin(i * 0.23) - rng.randint(0, 50)))
d.polygon(points + [(W, H)], fill=165)
mural = ImageChops.multiply(mural, Image.merge('RGB', [damp.filter(ImageFilter.GaussianBlur(26))] * 3))
# Hairline cracks.
cracks = Image.new('L', (W, H), 255)
d = ImageDraw.Draw(cracks)
for _ in range(16):
    x, y, a = rng.randint(0, W), rng.randint(0, H), rng.uniform(0, math.tau)
    for _ in range(rng.randint(8, 26)):
        a += rng.uniform(-0.7, 0.7)
        to = (x + math.cos(a) * 16, y + math.sin(a) * 16)
        d.line([(x, y), to], fill=95, width=2)
        x, y = to
mural = ImageChops.multiply(mural, Image.merge('RGB', [cracks.filter(ImageFilter.GaussianBlur(0.6))] * 3))
mural.save(OUT + 'mural_aged.png')

# ---- the pinboard, 1.8 x 0.9 m
W, H = 1024, 512
board = Image.new('RGB', (W, H), (122, 95, 64))
board = ImageChops.multiply(board, Image.merge('RGB', [grain((W, H), 180, 170, 255)] * 3))
RED, YELLOW, BLUE, GREEN, PURPLE, BLACK, BROWN = (176, 66, 56), (206, 160, 52), (76, 112, 164), (84, 130, 74), (120, 86, 142), (38, 38, 42), (122, 84, 54)


class Sheet:
    """One drawing in crayon. Lines wobble and leave gaps."""

    def __init__(self, w, h):
        self.im = Image.new('RGB', (w, h), rng.choice([(214, 206, 182), (205, 199, 178), (218, 212, 192)]))
        self.d = ImageDraw.Draw(self.im)

    def line(self, points, color, width=4):
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 5))
            last = None
            for i in range(n + 1):
                at = (x0 + (x1 - x0) * i / n + rng.uniform(-1.3, 1.3), y0 + (y1 - y0) * i / n + rng.uniform(-1.3, 1.3))
                if last and rng.random() > 0.06:
                    self.d.line([last, at], fill=color, width=width)
                last = at

    def ring(self, x, y, r, color, width=4, tall=1.0):
        self.line([(x + r * math.cos(i * math.tau / 14), y + r * tall * math.sin(i * math.tau / 14)) for i in range(15)], color, width)

    def fill(self, x0, y0, x1, y1, color, step=7):
        points = []
        for i, x in enumerate(range(int(x0), int(x1), step)):
            points += [(x, y0 if i % 2 else y1), (x + step, y1 if i % 2 else y0)]
        self.line(points, color, 4)

    def person(self, x, y, h, color, face=True):
        r = h * 0.16
        self.ring(x, y - h + r, r, BLACK, 3)
        self.line([(x, y - h + 2 * r), (x, y - h * 0.35)], color, 6)
        self.line([(x - h * 0.2, y - h * 0.5), (x, y - h * 0.6), (x + h * 0.2, y - h * 0.5)], color, 4)
        self.line([(x - h * 0.13, y), (x, y - h * 0.35), (x + h * 0.13, y)], color, 4)
        if face:
            for u in (-1, 1):
                self.d.ellipse([x + u * r * 0.4 - 2, y - h + r - 4, x + u * r * 0.4 + 2, y - h + r], fill=BLACK)
            self.line([(x - r * 0.4, y - h + r * 1.4), (x, y - h + r * 1.6), (x + r * 0.4, y - h + r * 1.4)], RED, 2)


def pin(sheet, x, y, turn, color):
    paper = sheet.im.convert('RGBA').rotate(turn, expand=True, resample=Image.BICUBIC)
    shade = Image.new('RGBA', paper.size, (0, 0, 0, 0))
    shade.paste((20, 16, 12, 130), mask=paper.getchannel('A'))
    board.paste(shade, (x + 5, y + 6), shade.filter(ImageFilter.GaussianBlur(3)))
    board.paste(paper, (x, y), paper)
    d = ImageDraw.Draw(board)
    cx = x + paper.width // 2
    d.ellipse([cx - 6, y + 8, cx + 6, y + 20], fill=color, outline=BLACK)


home = Sheet(250, 180)
home.fill(4, 150, 246, 176, GREEN)
home.line([(80, 150), (80, 85), (170, 85), (170, 150)], BLUE, 5)
home.line([(70, 87), (125, 45), (180, 87)], RED, 6)
home.line([(115, 150), (115, 115), (138, 115), (138, 150)], BROWN)
home.ring(215, 35, 18, YELLOW, 6)
for i in range(8):
    a = i * math.tau / 8
    home.line([(215 + 24 * math.cos(a), 35 + 24 * math.sin(a)), (215 + 36 * math.cos(a), 35 + 36 * math.sin(a))], YELLOW)
home.person(35, 152, 55, PURPLE)
home.person(205, 152, 40, RED)
home.person(230, 152, 60, BLUE)

ward = Sheet(260, 185)
for i in range(4):
    x = 12 + i * 46
    ward.line([(x, 150), (x, 112), (x + 34, 112), (x + 34, 150)], BLUE)
    ward.fill(x + 3, 120, x + 30, 134, GREEN, 6)
    if i != 2:
        ward.ring(x + 9, 106, 7, BLACK, 3)
ward.person(225, 160, 130, BLACK, False)
ward.fill(212, 88, 238, 128, (232, 230, 222), 5)

door = Sheet(170, 230)
door.line([(35, 215), (35, 25), (135, 25), (135, 215)], BROWN, 7)
door.fill(42, 32, 130, 95, BROWN, 6)
door.line([(50, 110), (120, 110), (120, 185), (50, 185), (50, 110)], BLUE, 5)
for x in (68, 94):
    door.line([(x + 4, 112), (x + 4, 172)], BLACK, 9)
    door.line([(x, 178), (x + 14, 178)], BLACK, 8)

spider = Sheet(230, 170)
spider.line([(5, 12), (225, 12)], BLACK, 5)
spider.ring(115, 62, 16, BLACK, 9)
for u in (-1, 1):
    for i in range(4):
        spider.line([(115 + u * 14, 56 + i * 5), (115 + u * (45 + i * 6), 34 + i * 16), (115 + u * (70 + i * 5), 62 + i * 18)], BLACK, 4)
spider.line([(70, 158), (70, 128), (165, 128), (165, 158)], PURPLE, 5)
spider.ring(88, 120, 8, BLACK, 3)

rabbit = Sheet(160, 200)
rabbit.ring(80, 140, 38, BROWN, 6, 1.15)
rabbit.ring(80, 82, 25, BROWN, 6)
for u in (-1, 1):
    rabbit.ring(80 + u * 13, 38, 8, BROWN, 5, 2.6)
    rabbit.d.ellipse([80 + u * 10 - 4, 76, 80 + u * 10 + 4, 84], fill=BLACK)
    rabbit.line([(80 + u * 10, 84), (80 + u * 10, 108)], BLACK, 4)

pin(home, 48, 40, 3, RED)
pin(ward, 338, 48, -2, YELLOW)
pin(door, 640, 36, 2, BLUE)
pin(rabbit, 832, 60, -4, RED)
pin(spider, 60, 290, -3, YELLOW)
rainbow = Sheet(230, 165)
for i, color in enumerate((RED, YELLOW, GREEN, BLUE, PURPLE)):
    r = 92 - i * 12
    rainbow.line([(115 + r * math.cos(a * math.pi / 12), 140 - r * math.sin(a * math.pi / 12)) for a in range(13)], color, 7)
rainbow.line([(12, 146), (218, 146)], GREEN, 5)
pin(rainbow, 375, 300, 3, GREEN)
d = ImageDraw.Draw(board)
for x, y in ((690, 330), (760, 390), (900, 340), (960, 440), (320, 270)):
    d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=rng.choice([RED, YELLOW, BLUE]), outline=BLACK)
# A torn corner still hangs from its pin.
d.polygon([(748, 384), (800, 380), (790, 410), (770, 404), (757, 430)], fill=(205, 199, 178))
d.ellipse([755, 385, 765, 395], fill=RED, outline=BLACK)
board = ImageChops.multiply(board, Image.merge('RGB', [grain((W, H), 6, 190, 255)] * 3))
board.save(OUT + 'child_drawings.png')
