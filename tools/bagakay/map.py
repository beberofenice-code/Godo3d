#!/usr/bin/env python3
"""Draws the town of Bagakay for the map in the pause menu: assets/bagakay/map.png, 11 dots for every meter.

    python3 tools/bagakay/map.py
"""
import os
from PIL import Image, ImageDraw

X, Z, W, D, PER = -62, -44, 124, 84, 11
im = Image.new('RGBA', (W * PER, D * PER), '#131b23'); d = ImageDraw.Draw(im)
EDGE, THING, GROUND, STREET, GREEN, SHUT, WATER = '#93a7b8', '#4a5a69', '#1c2630', '#283642', '#1d3029', '#19222b', '#24465a'
at = lambda x, z: ((x - X) * PER, (z - Z) * PER)


def box(x, z, w, h, c, edge=None, gap=()):
    a, b = at(x, z), at(x + w, z + h); d.rectangle((*a, b[0] - 1, b[1] - 1), fill=c)
    if edge: d.rectangle((*a, b[0] - 1, b[1] - 1), outline=edge, width=4)


for s in ((-62, -6, 124, 12), (-62, 28, 124, 10), (-28, -44, 10, 84), (18, -44, 10, 84)): box(*s, STREET)
for s in ((-62, -44, 34, 38), (28, -44, 34, 38), (-62, 6, 34, 22), (28, 6, 34, 22), (-18, 6, 36, 22)): box(*s, SHUT)
box(1, 6, 3.5, 11, STREET); box(-9, 14, 27, 2, STREET); box(3, 14, 5, 15, STREET); box(-9, 28, 27, 2, STREET)
box(-59, -38, 31.4, 31.6, GREEN, THING); box(28, -41, 31, 34.8, GREEN, THING); box(-18, -40, 36, 34, GREEN, THING)
box(-12.5, -36, 25, 4.5, WATER)
for r in ((-2.6, -40, 5.2, 34), (-18, -23.8, 36, 4.6)): pass
box(-1, -31.5, 2, 25, '#2b3a3a'); box(-18, -22.4, 36, 1.8, '#2b3a3a'); d.ellipse((*at(-3, -24.5), *at(3, -18.5)), fill='#34464a'); box(-.8, -22.3, 1.6, 1.6, EDGE)
d.ellipse((*at(-14, -16), *at(-8, -10)), fill=THING)
for r in ((-54, -30, 24, 14), (-35.6, -35.4, 5.6, 5.8), (30, -38, 26, 9.5), (29, 6, 14, 12), (-43, 6, 14, 11), (-9, 16, 12, 12), (8, 18, 9, 10), (4.5, 6, 7, 7.5), (28.5, 20.5, 9, 7.6)): box(*r, GROUND, EDGE)
for r in ((38.6, -38, .15, 9.5), (47.3, -38, .15, 9.5), (29, 14, 14, .15), (34.6, 14, .15, 4), (-43, 12.4, 14, .15), (-9, 21.8, 12, .15), (-5.3, 16, .15, 5.8), (8, 22.6, 9, .15), (4.5, 10, 7, .15), (34.1, 20.5, .15, 7.6)): box(r[0], r[1], max(r[2], .3), max(r[3], .3), EDGE)
box(-35, -30.4, 4.4, .8, GROUND)
for i in range(8):
    for z in (-28.4, -22): box(-34.8 - 1.55 * i, z, .5, 4.4, THING)
box(-52.5, -24.4, .9, 2.8, THING)
# Openings in the walls round the yards.
for r in ((-41.6, -7.0, 3, 1), (-28.2, -30, 1, 14), (-2.6, -6.6, 5.2, 1)): box(*r, STREET)
# Doors, and what blocks the way out of the town.
for x, z, along in ((-30.28, -23, 0), (-52.15, -16.28, 1), (43, -6.3, 1), (31.95, 28.01, 1), (34.13, 25.83, 0), (31.55, -28.6, 1), (40.2, -28.6, 1), (48.9, -28.6, 1), (36, 6.1, 1), (40.95, 14.1, 1), (34.5, 16.05, 0), (-36, 6.1, 1), (-31.35, 12.5, 1), (-2.95, 27.91, 1), (-7.27, 21.87, 1), (-.87, 21.87, 1), (12.55, 27.91, 1), (6.25, 6.1, 1), (9.95, 10.1, 1), (14.33, 22.67, 1)):
    g = 1.1 if (x, z) in ((-30.28, -23), (43, -6.3), (36, 6.1), (-36, 6.1)) else .6
    box(*((x - g, z - .25, 2 * g, .5) if along else (x - .25, z - g, .5, 2 * g)), '#c08a4a')
box(-59.6, -5, 3, 10, THING); box(-18.4, 13.5, 11.4, 3.5, STREET); box(-16.85, 13.6, 2.5, 1.1, THING)
# Where he can hide: green, as on the maps of Craben.
for x, z, w, h in ((31.5, -1.6, 2, 3), (12.8, -1.4, 3, 1.8), (-12.5, 2, 3, 2), (-36.5, 1.6, 3, 1.8), (24.4, -22, 1.8, 3), (-24.6, 20, 1.8, 3), (21.6, 14, 1.8, 3), (10.5, 33.8, 3, 2), (1.7, 17.9, 1.5, 2.2)): box(x - w / 2, z - h / 2, w, h, '#4f8f62')
im.save(os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'bagakay', 'map.png'))
