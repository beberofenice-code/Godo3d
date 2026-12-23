"""Draws the child's chalk drawing behind the glass in the forest mural, the first clue for mission 08, and the shadow
that the rose in the chapel throws when mission 08 is solved:
    python3 tools/build_drawing.py
"""
import math
import random
from PIL import Image, ImageDraw, ImageFilter

W, H = 440, 360
rng = random.Random(88)
big = Image.new('RGB', (W, H), (43, 52, 50))
d = ImageDraw.Draw(big)


def chalk(points, color, width=5):
    for _ in range(3):
        d.line([(x + rng.uniform(-1.6, 1.6), y + rng.uniform(-1.6, 1.6)) for x, y in points], fill=color, width=width, joint='curve')


def ring(cx, cy, r, color):
    chalk([(cx + (r + rng.uniform(-2.5, 2.5)) * math.cos(a / 20 * math.pi), cy + (r + rng.uniform(-2.5, 2.5)) * math.sin(a / 20 * math.pi)) for a in range(41)], color)


for r, color in ((128, (150, 120, 190)), (86, (214, 164, 84)), (44, (196, 92, 80))):
    ring(160, 172, r, color)
for i in range(8):
    a = i * math.pi / 4
    chalk([(160 + 46 * math.cos(a), 172 + 46 * math.sin(a)), (160 + 126 * math.cos(a), 172 + 126 * math.sin(a))], (205, 207, 196), 2)
# A child beside it, pointing.
white = (226, 226, 214)
ring(365, 190, 22, white)
chalk([(365, 212), (365, 280)], white)
chalk([(365, 280), (345, 325)], white)
chalk([(365, 280), (385, 325)], white)
chalk([(365, 235), (312, 212)], white)
chalk([(365, 235), (392, 262)], white)
dust = Image.effect_noise((W, H), 70).convert('RGB')
Image.blend(big.filter(ImageFilter.GaussianBlur(.7)), dust, .1).save('assets/textures/ring_drawing.png')

# 14, in the round of the rose.
N = 1024
big = Image.new('L', (N, N), 0)
d = ImageDraw.Draw(big)
at = lambda *p: [(N / 2 + x * N / 2, N / 2 - y * N / 2) for x, y in p]
d.polygon(at((-.42, .72), (-.24, .72), (-.24, -.72), (-.46, -.72), (-.46, .4), (-.68, .26), (-.68, .48)), fill=255)
d.polygon(at((.34, .76), (.56, .76), (.56, -.72), (.34, -.72)), fill=255)
d.polygon(at((.34, .76), (.44, .5), (.06, -.12), (-.14, -.12)), fill=255)
d.polygon(at((-.14, -.12), (.74, -.12), (.74, -.34), (-.14, -.34)), fill=255)
big.resize((256, 256), Image.LANCZOS).save('assets/textures/rose_shadow.png')
