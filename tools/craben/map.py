#!/usr/bin/env python3
"""Draws a floor of Craben Hospital for the map in the pause menu: assets/craben/map_1f.png, one pixel for every 5 cm.

    python3 map.py 1F
"""
import os, sys
from PIL import Image, ImageDraw
import check, draw, hiding
from plan import *

AREA = (-34, -42, 34, 2); PER = 20
EDGE, THING, GROUND, STAIR = '#93a7b8', '#4a5a69', '#1c2630', '#2f4152'

f = sys.argv[1]; grid = check.owners(f); im = Image.new('RGBA', ((AREA[2] - AREA[0]) * PER, (AREA[3] - AREA[1]) * PER)); d = ImageDraw.Draw(im)
at = lambda x, z: ((x - AREA[0]) * PER, (z - AREA[1]) * PER)
def box(x0, z0, x1, z1, c): a, b = at(x0, z0), at(x1, z1); d.rectangle((a[0], a[1], b[0] - 1, b[1] - 1), fill=c)
for r in ROOMS:
    if r.floor == f: box(r.x0, r.z0, r.x1, r.z1, STAIR if r.kind == 'stairs' or r.name == 'Air shaft' else GROUND)
for g, kind, x, z, w, h, turn in THINGS:
    if g == f and kind != 'curtain': box(x - w / 2, z - h / 2, x + w / 2, z + h / 2, THING)
for along, line, lo, hi, outer in draw.walls(f, grid):
    t = .2 if outer else .12; box(*((lo - t, line - t, hi + t, line + t) if along == 'x' else (line - t, lo - t, line + t, hi + t)), EDGE)
# Doors: a gap with a thin line.
for q in DOORS:
    if q.floor != f or q.kind in ('bricked', 'crawl'): continue
    g = q.width / 2; box(*((q.x - g, q.z - .2, q.x + g, q.z + .2) if q.along == 'x' else (q.x - .2, q.z - g, q.x + .2, q.z + g)), GROUND)
    if q.kind != 'open': box(*((q.x - g, q.z - .08, q.x + g, q.z + .08) if q.along == 'x' else (q.x - .08, q.z - g, q.x + .08, q.z + g)), '#c08a4a')
# Where he can hide, see hiding.py: a green mark.
for h in hiding.places():
    if h['floor'] == f:
        w, e = max(h['w'], .8) / 2, max(h['d'], .8) / 2; box(h['x'] - w, h['z'] - e, h['x'] + w, h['z'] + e, '#0f2a1d'); box(h['x'] - w + .1, h['z'] - e + .1, h['x'] + w - .1, h['z'] + e - .1, '#62e0a0')
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'craben', f'map_{f.lower()}.png'))
