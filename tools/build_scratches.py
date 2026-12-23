"""Makes assets/textures/scratches.png for the window of the isolation suite: 14 sets of fingernail marks.
Red is how deep a mark is, green is 16 x the number of the nearest set.

    python3 tools/build_scratches.py        (needs numpy and pillow)
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

W, H, SETS, BIG = 1024, 512, 14, 3
rnd = random.Random(10)
# Middle of each set, 0 to 1. The first five are there from the start.
SPOTS = [(.30, .52), (.55, .40), (.78, .56), (.17, .30), (.66, .72), (.42, .28), (.88, .34), (.09, .62), (.50, .66), (.71, .24), (.24, .76), (.60, .54), (.92, .70), (.37, .44)]


def drawn(number, at):
    page = Image.new('L', (W * BIG, H * BIG))
    pen = ImageDraw.Draw(page)
    lean, long, bow = rnd.uniform(-.5, .5), rnd.uniform(90, 165), rnd.uniform(-26, 26)
    if number % 4 == 3:
        lean += 1.25
    along, across = (math.sin(lean), math.cos(lean)), (math.cos(lean), -math.sin(lean))
    for finger in range(4 if number % 3 else 5):
        side = (finger - 1.6) * 13 + rnd.uniform(-3, 3)
        start, end = -long / 2 + rnd.uniform(-16, 16) + abs(finger - 1.5) * 9, long / 2 + rnd.uniform(-34, 12)
        last = None
        for i in range(41):
            u = i / 40
            far = start + (end - start) * u
            off = side + bow * (2 * u - 1) ** 2 + rnd.uniform(-.5, .5)
            point = tuple((at[k] * (W, H)[k] + along[k] * far + across[k] * off) * BIG for k in (0, 1))
            if last:
                pen.line([last, point], fill=int(255 * min(1, .35 + 1.5 * u) * (1 - .6 * u * u)), width=round(BIG * (2.9 - 1.7 * u)))
            last = point
    return np.asarray(page.resize((W, H), Image.LANCZOS), float)


depth, nearest, best = np.zeros((H, W)), np.zeros((H, W)), np.full((H, W), 1e9)
ys, xs = np.mgrid[0:H, 0:W]
for number, at in enumerate(SPOTS):
    marks = drawn(number, at)
    py, px = np.nonzero(marks > 20)
    far = np.full((H, W), 1e9)
    for y, x in list(zip(py, px))[::23]:
        far = np.minimum(far, (ys - y) ** 2 + (xs - x) ** 2)
    far = np.where(marks > 8, 0, far + 1)
    nearest = np.where(far < best, number, nearest)
    best = np.minimum(best, far)
    depth = np.maximum(depth, marks)
out = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
os.makedirs(out, exist_ok=True)
Image.fromarray(np.dstack([depth, nearest * 16, depth * 0]).round().astype('uint8')).save(os.path.join(out, 'scratches.png'))
