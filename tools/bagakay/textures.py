"""Paints the pictures of Bagakay: assets/bagakay/town.png (one picture per material, in tiles) and signs.png (what is
written and stained). Also writes tools/bagakay/look.json, for build_town.gd.
    python3 tools/bagakay/textures.py"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'craben'))
from textures import FONT, TYPED, drips, grid, mix, noise, plain, rgb, stain, streaks, tiles  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', '..', 'assets', 'bagakay')
T, COLS = 512, 4
# In this order in the picture. How many m one picture covers. What is to be tinted is nearly white.
WIDE = {'asphalt': 5, 'concrete': 3, 'pavement': 2.4, 'grass': 4, 'stucco': 3.2, 'brick': 2, 'plaster': 3.2, 'tiles': 2, 'boards': 2, 'roof': 2.4, 'tin': 2, 'paint': 2,
        'rubber': 1, 'glass': 2, 'wood': 1.2, 'block': 1.6, 'stone': 3, 'cloth': 1, 'leaf': 1.2, 'goods': 1.6, 'tools': 1.6, 'paper': 1, 'board': 4, 'glow': 1, 'black': 1.4, 'water': 4, 'shutter': 2, 'soil': 3, 'tread': 1.0, 'steel': 1.6}


def cracks(n, seed, scale=4, thin=80): return np.clip(1 - np.abs(noise(n, scale, seed, soft=1.3) - .5) * thin, 0, 1)


def pictures():
    o = {}; y, x = np.mgrid[0:T, 0:T] / T; r = np.random.default_rng(7)
    a = plain(T, '4a4a4b', 1, .10); sp = r.random((T, T)); a = np.where((sp > .97)[..., None], a * 1.45, np.where((sp < .04)[..., None], a * .6, a)); a = mix(a, rgb('18181a'), cracks(T, 3) * .8); o['asphalt'] = stain(a, '2a2724', 4, 3, .55, .5)
    a = plain(T, '8b887f', 5, .08); a = mix(a, rgb('3c3933'), cracks(T, 6) * .55); o['concrete'] = stain(stain(a, '4c4a40', 7, 3, .55, .5), '5b6048', 8, 5, .68, .5)
    a, _ = tiles(T, 4, '85827a', '3d3c36', 9, .10, 2.4); o['pavement'] = stain(a, '3d3b33', 10, 3, .55, .5)
    a = mix(plain(T, '4c5434', 11, .22), rgb('4a3f2c'), np.clip(noise(T, 5, 12) * 2.2 - .8, 0, 1)); b = noise(T, 90, 13, soft=.6); o['grass'] = np.clip(a * (.55 + .9 * b[..., None]), 0, 1)
    a = plain(T, 'd8d4c8', 14, .05); a = stain(a, '8f897a', 15, 3, .52, .55); a = mix(a, rgb('6f6a5e'), cracks(T, 16, 3, 110) * .6); a = drips(a, 17, 12, 0, 380, '5a564a', .55); low = np.clip((y - .80) / .2, 0, 1) * noise(T, 8, 18); o['stucco'] = mix(a, rgb('4b4638'), low * .8)
    j, ids, _, _ = grid(T, 8, 3, rows=24); xx = x * 8 + .5 * ((y * 24).astype(int) % 2); fx = xx % 1; fy = (y * 24) % 1; d = np.minimum(np.minimum(fx, 1 - fx) / 8, np.minimum(fy, 1 - fy) / 24); ids = (xx.astype(int) % 8) + (y * 24).astype(int) * 8
    a = plain(T, '8a4a38', 19, .12) * (.8 + .4 * r.random(200)[ids])[..., None]; o['brick'] = stain(mix(a, rgb('6d675c'), np.clip(1.5 - d * T / 1.6, 0, 1)), '2c2620', 20, 3, .55, .5)
    a = plain(T, 'cfc9b8', 21, .04); a = stain(a, '8b8168', 22, 3, .55, .5); o['plaster'] = mix(a, rgb('6a6250'), cracks(T, 23, 3, 130) * .5)
    a, ids = tiles(T, 6, 'b9b4a4', '58544a', 24, .06, 2.2); a = np.where((((ids % 6) + ids // 6) % 2 == 1)[..., None], a * rgb('8c9a94') / rgb('b9b4a4'), a); o['tiles'] = stain(a, '3b362c', 25, 3, .55, .45)
    g = streaks(T, 26, 0, 60) * .5 + streaks(T, 27, 0, 180) * .5; b = (y * 10) % 1; n = (y * 10).astype(int); a = np.ones((T, T, 1)) * rgb('7a5636') * ((.6 + .7 * g) * (.8 + .4 * r.random(10)[n]))[..., None]; o['boards'] = stain(mix(a, rgb('1c120b'), np.clip(1 - np.minimum(b, 1 - b) * 26, 0, 1)), '2a2018', 28, 3, .55, .45)
    wave = .5 + .5 * np.sin(x * 2 * np.pi * 14); a = plain(T, 'a5a29a', 29, .06) * (.62 + .5 * wave)[..., None]; a = stain(a, '7a4424', 30, 3, .46, .95); a = np.where(((y * 2) % 1 < .012)[..., None], a * .45, a); o['roof'] = stain(a, '4e2c18', 31, 6, .60, .8)
    wave = .5 + .5 * np.sin(x * 2 * np.pi * 11); a = plain(T, 'cbc9c0', 32, .05) * (.68 + .42 * wave)[..., None]; o['tin'] = drips(stain(a, '8a5a36', 33, 4, .60, .8), 34, 9, 0, 300, '7c4a28', .6)
    a = plain(T, 'dcdcd8', 35, .03); a = stain(a, '8a8478', 36, 3, .55, .4); o['paint'] = stain(a, '6b3a20', 37, 7, .70, .9)
    o['rubber'] = plain(T, '1c1d1f', 38, .18)
    a = plain(T, '1b2326', 39, .15); d = np.clip(1 - np.abs(((x + y) * 1.5 % 1) - .5) * 5, 0, 1); a = mix(a, rgb('46545a'), d * .35); o['glass'] = stain(a, '57564c', 40, 3, .52, .55)
    g = streaks(T, 41, 1, 50) * .5 + streaks(T, 42, 1, 170) * .5; o['wood'] = stain(np.ones((T, T, 1)) * rgb('a08060') * (.6 + .75 * g)[..., None], '3a2c1e', 43, 3, .58, .4)
    rows = 8; xx = x * 4 + .5 * ((y * rows).astype(int) % 2); fx, fy = xx % 1, (y * rows) % 1; d = np.minimum(np.minimum(fx, 1 - fx) / 4, np.minimum(fy, 1 - fy) / rows); a = plain(T, '86847d', 44, .14) * (.9 + .2 * r.random(64)[(xx.astype(int) % 4) + (y * rows).astype(int) * 4])[..., None]; o['block'] = stain(mix(a, rgb('57554e'), np.clip(1.6 - d * T / 2, 0, 1) * .8), '3f3d33', 45, 3, .55, .5)
    rows = 7; k = (y * rows).astype(int); off = r.random(rows)[k]; xx = x * 5 + off; fx, fy = xx % 1, (y * rows) % 1; d = np.minimum(np.minimum(fx, 1 - fx) / 5, np.minimum(fy, 1 - fy) / rows); a = plain(T, 'a89c84', 46, .16) * (.75 + .5 * r.random(80)[(xx.astype(int) % 5) + k * 5])[..., None]; a = mix(a, rgb('4b4436'), np.clip(1.6 - d * T / 3, 0, 1) * .85); o['stone'] = drips(stain(a, '3e4033', 47, 3, .5, .7), 48, 8, 0, 420, '34332a', .5)
    f = .5 + .5 * np.sin((x * 3 + noise(T, 3, 49) * .9) * 2 * np.pi); o['cloth'] = stain(plain(T, 'd6d2c6', 50, .05) * (.74 + .32 * f)[..., None], '6f6656', 51, 3, .56, .5)
    im = Image.new('RGB', (T, T), (24, 32, 16)); d = ImageDraw.Draw(im)
    for _ in range(1500):
        cx, cy, a, l = r.uniform(0, T), r.uniform(0, T), r.uniform(0, 6.3), r.uniform(12, 30); c, s = np.cos(a), np.sin(a); k = r.uniform(.5, 1.25); col = tuple(int(min(255, v * k)) for v in (66, 82, 40))
        for ox in (-T, 0, T):
            for oy in (-T, 0, T): d.polygon([(cx + ox - l * c, cy + oy - l * s), (cx + ox - l * .3 * s, cy + oy + l * .3 * c), (cx + ox + l * c, cy + oy + l * s), (cx + ox + l * .3 * s, cy + oy - l * .3 * c)], fill=col)
    o['leaf'] = np.asarray(im, float) / 255
    # Two rows of what a store sells. No real names on it.
    im = Image.new('RGB', (T, T), (26, 24, 22)); d = ImageDraw.Draw(im); cols = [(172, 52, 40), (206, 160, 60), (58, 96, 130), (74, 118, 72), (196, 188, 168), (130, 70, 110), (190, 104, 48), (70, 72, 80)]
    for row in range(4):
        base = (row + 1) * T // 4 - 8; px = 0
        while px < T - 14:
            if r.random() < .22: px += int(r.integers(18, 60)); continue
            w, h, c = int(r.integers(22, 46)), int(r.integers(54, 104)), cols[r.integers(0, len(cols))]; many = int(r.integers(1, 4))
            for _ in range(many):
                if px + w > T: break
                d.rectangle([px, base - h, px + w - 3, base], fill=c); d.rectangle([px + 3, base - int(h * .7), px + w - 6, base - int(h * .42)], fill=tuple(min(255, v + 70) for v in c)); d.line([px, base - h, px, base], fill=tuple(min(255, v + 40) for v in c)); px += w
            px += 3
        d.rectangle([0, base, T, base + 8], fill=(120, 118, 108))
    o['goods'] = stain(np.asarray(im, float) / 255 * .85, '1e1a15', 52, 3, .52, .55)
    im = Image.new('RGB', (T, T), (112, 92, 66)); d = ImageDraw.Draw(im)
    for gy in range(16, T, 32):
        for gx in range(16, T, 32): d.ellipse([gx - 2, gy - 2, gx + 2, gy + 2], fill=(50, 40, 30))
    for i in range(26):
        cx, cy = 46 + (i % 6) * 84 + r.integers(-10, 10), 60 + (i // 6) * 122; k = i % 5; m, w = (150, 154, 156), (134, 84, 44)
        if k == 0: d.rectangle([cx - 4, cy - 6, cx + 4, cy + 60], fill=w); d.rectangle([cx - 20, cy - 18, cx + 18, cy - 4], fill=m)
        elif k == 1: d.polygon([(cx - 8, cy - 26), (cx + 8, cy - 26), (cx + 22, cy + 46), (cx - 20, cy + 46)], fill=m); d.rectangle([cx - 14, cy - 46, cx + 14, cy - 24], fill=w)
        elif k == 2: d.line([cx, cy - 30, cx, cy + 50], fill=m, width=9); d.ellipse([cx - 13, cy - 44, cx + 13, cy - 18], outline=m, width=7)
        elif k == 3: d.rectangle([cx - 6, cy - 34, cx + 6, cy], fill=(168, 52, 38)); d.line([cx, cy, cx, cy + 46], fill=m, width=6)
        else: d.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], outline=(196, 160, 60), width=10)
    o['tools'] = stain(np.asarray(im, float) / 255 * .85, '2c241a', 53, 3, .55, .5)
    ln = ((y * 26) % 1 < .3) & (x > .08) & (x < .5 + .42 * r.random(26)[(y * 26).astype(int) % 26]); a = plain(T, 'cdc6ae', 54, .04); o['paper'] = np.where(ln[..., None], a * .5, a)
    a = plain(T, '2c4638', 55, .06); sm = noise(T, 6, 56); o['board'] = mix(a, rgb('aeb8a8'), np.clip(sm - .55, 0, 1) * .5)
    o['glow'] = np.ones((T, T, 3))
    a = plain(T, '0c0a0c', 57, .4); v = np.clip(1 - np.abs(noise(T, 6, 58) - .5) * 22, 0, 1); o['black'] = mix(a, rgb('2c2630'), v * .9)
    a = plain(T, '22302e', 59, .12); o['water'] = mix(a, rgb('5b6b62'), np.clip(noise(T, 6, 60) * 2.4 - 1.35, 0, 1) * .6)
    wave = (y * 16) % 1; o['shutter'] = drips(stain(plain(T, 'b2b0a8', 61, .05) * (.60 + .5 * np.sin(wave * np.pi))[..., None], '7a4a2a', 62, 4, .58, .8), 63, 8, 0, 380, '6b3c20', .5)
    a = plain(T, '5a4a38', 64, .2); b = noise(T, 60, 65, soft=.7); o['soil'] = np.clip(a * (.6 + .8 * b[..., None]), 0, 1)
    # Steel: a plate to walk on, with its raised bars lying crosswise, and one with a seam and rivets.
    k = 10; ix, iy = (x * k).astype(int), (y * k).astype(int); fx, fy = x * k % 1 - .5, y * k % 1 - .5; s = np.where((ix + iy) % 2 == 0, 1, -1) * .7071; along, across = (fx + s / .7071 * fy) * .7071, (fx - s / .7071 * fy) * .7071
    f = np.clip((1 - np.hypot(along / .40, across / .13)) * 5, 0, 1); lit = np.roll(np.roll(f, 2, 0), 2, 1); a = plain(T, '83898c', 66, .06) * (1 - .45 * np.clip(lit - f, 0, 1) + .50 * f)[..., None]
    a = stain(a, '4a4c4c', 67, 3, .56, .5); o['tread'] = stain(a, '6a4128', 68, 6, .80, .6)
    a = plain(T, 'c6cbcd', 69, .035) * (.94 + .10 * streaks(T, 70, 1, 90))[..., None]; edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y % .5, .5 - y % .5)); a = a * (1 - .55 * (edge < .006))[..., None]
    for px in np.arange(.0625, 1, .125):
        for py in (.045, .455, .545, .955):
            d = np.hypot(x - px, y - py); h = np.hypot(x - px - .004, y - py - .005); a = a * (1 - .5 * np.clip((.020 - h) * 260, 0, 1) * (d > .015))[..., None]; a = np.where((d < .015)[..., None], a * (1.12 - 16 * (x - px + y - py))[..., None], a)
    for px in (.045, .955):
        for py in np.arange(.10, 1, .10):
            d = np.hypot(x - px, y - py); a = np.where((d < .015)[..., None], a * (1.12 - 16 * (x - px + y - py))[..., None], a)
    o['steel'] = drips(stain(a, '7a4a2c', 71, 5, .80, .5), 72, 7, 0, 260, '7a4a2c', .35)
    return o


S = 2048
def signs():
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0)); spots = {}; state = {'x': 0, 'y': 0, 'h': 0}
    waiting = []
    def put(name, tile): k = .76 if tile.size[0] > 450 else 1; waiting.append((name, tile.resize((int(tile.size[0] * k), int(tile.size[1] * k)), Image.LANCZOS)))
    def pack(name, tile):
        w, h = tile.size
        if state['x'] + w > S: state.update(x=0, y=state['y'] + state['h'] + 6, h=0)
        assert state['y'] + h <= S, name
        im.paste(tile, (state['x'], state['y'])); spots[name] = [state['x'] / S, state['y'] / S, w / S, h / S]; state['x'] += w + 6; state['h'] = max(state['h'], h)
    def age(t, seed, much=.5):
        a = np.asarray(t, float) / 255; n = max(t.size); v = noise(n, 5, seed)[:t.size[1], :t.size[0]]; f = noise(n, 40, seed + 1)[:t.size[1], :t.size[0]]
        a[..., :3] = mix(a[..., :3], rgb('4a3c2c'), np.clip(v * 2 - .9, 0, 1) * much); a[..., 3] *= np.where(f > .80, .25, 1); return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    def words(d, box, text, color, size, weight=700, typed=False):
        while True:
            f = TYPED(size) if typed else FONT(size, weight); b = d.multiline_textbbox((0, 0), text, font=f, align='center', spacing=size * .16)
            if b[2] - b[0] <= box[2] - box[0] or size < 9: break
            size -= 2
        d.multiline_text(((box[0] + box[2] - b[2] - b[0]) / 2, (box[1] + box[3] - b[3] - b[1]) / 2), text, font=f, fill=color, align='center', spacing=size * .16)
    def plate(name, w, h, back, ink, text, size, seed, edge=None, stripe=None, weight=700, much=.5):
        t = Image.new('RGBA', (w, h), back); d = ImageDraw.Draw(t)
        for i, c in enumerate(stripe or []): d.rectangle([0, h - 14 * (len(stripe) - i), w, h - 14 * (len(stripe) - i - 1)], fill=c)
        if edge: d.rectangle([4, 4, w - 5, h - 5], outline=edge, width=6)
        words(d, (16, 8, w - 16, h - 8 - 14 * len(stripe or [])), text, ink, size, weight); put(name, age(t, seed, much))
    plate('store', 1000, 150, '#e8e4d6', '#1f5a4a', 'BAGAKAY 24', 118, 1, stripe=['#1f5a4a', '#d8a23a'])
    plate('hardware', 1000, 150, '#d8a23a', '#33211a', 'DIY HARDWARE & TOOLS', 100, 2, edge='#33211a')
    plate('bakery', 640, 130, '#e9dcc0', '#8a3a24', 'PANADERYA', 96, 3, edge='#8a3a24'); plate('barber', 640, 130, '#d8dcdc', '#27477a', 'BARBER SHOP', 92, 4, stripe=['#a8322a', '#d8dcdc', '#27477a'])
    plate('sari', 640, 130, '#c9553a', '#f2e6c8', 'SARI-SARI STORE', 84, 5); plate('hall', 1000, 120, '#e4e0d2', '#22392c', 'BARANGAY HALL · BAGAKAY', 80, 6, edge='#22392c')
    plate('school', 1000, 130, '#e4e0d2', '#1f3a5a', 'BAGAKAY ELEMENTARY SCHOOL', 84, 7, edge='#1f3a5a'); plate('welcome', 1000, 190, '#2d5a48', '#efe9d4', 'WELCOME TO BAGAKAY\nA quiet town', 66, 8, edge='#efe9d4')
    plate('pharmacy', 640, 130, '#e6ece6', '#2c6a44', 'BOTIKA', 100, 9, edge='#2c6a44'); plate('repair', 640, 130, '#44505a', '#e8c25a', 'VULCANIZING', 88, 10); plate('eatery', 640, 130, '#e0b24a', '#6a1f1a', 'CARINDERIA', 92, 11)
    plate('park', 640, 130, '#efe9d4', '#33402c', 'BAGAKAY TOWN PARK', 72, 12, edge='#33402c'); plate('room1', 250, 90, '#e4e0d2', '#1f3a5a', 'GRADE 1', 58, 13); plate('room2', 250, 90, '#e4e0d2', '#1f3a5a', 'GRADE 2', 58, 14); plate('room3', 250, 90, '#e4e0d2', '#1f3a5a', 'GRADE 3', 58, 15)
    plate('open', 250, 110, '#a8322a', '#f4ecd8', 'OPEN 24', 66, 16); plate('closed', 250, 110, '#d8d4c4', '#a8322a', 'CLOSED', 66, 17); plate('jeep', 500, 80, '#f0d060', '#a8322a', 'BAGAKAY – PARK', 56, 18, much=.35); plate('bus', 500, 80, '#20242a', '#e8c25a', 'OUT OF SERVICE', 50, 19, much=.3)
    plate('health', 900, 130, '#e6ece6', '#a8322a', 'BAGAKAY HEALTH CENTER', 88, 60, edge='#2c6a5a'); plate('potnote', 300, 200, '#efe6b8', '#23303a', 'BACK SOON.\nMidwife: the key is\nunder the one I\nNEVER WATER', 34, 61, much=.2)
    plate('eyes', 200, 270, '#e8e6da', '#1c1c20', 'E\nF  P\nT O Z\nL P E D', 54, 62, much=.4); plate('redcross', 120, 120, '#e8e6da', '#b0281e', '+', 150, 63, much=.2)
    plate('stay', 420, 300, '#d8d2bc', '#a8231c', 'STAY INSIDE\nDO NOT ANSWER\nTHE DOOR', 62, 20); plate('noone', 420, 200, '#d8d2bc', '#22201c', 'IT IS NOT\nANY OF OUR BELLS', 50, 21); plate('masses', 420, 300, '#e6dfc8', '#33211a', 'SUNDAY\n6 · 8 · 10\nRing the bell and\nwe will all come', 48, 22)
    # On a wall, by hand: no plate under it.
    def hand(name, w, h, text, size, color, seed):
        t = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(t); words(d, (4, 4, w - 4, h - 4), text, color, size, 600); t = t.filter(ImageFilter.GaussianBlur(1.0)); a = np.asarray(t, float).copy(); v = noise(max(w, h), 30, seed)[:h, :w]; a[..., 3] *= np.clip(.35 + v * 1.1, 0, 1); put(name, Image.fromarray(a.astype(np.uint8)))
    hand('who', 560, 170, 'WHO IS RINGING?', 96, '#1a0c0a', 23); hand('her', 520, 170, "DON'T LET HER IN", 90, '#1a0c0a', 24)
    hand('chalk', 700, 330, 'Mon   the bell   6:10\nTue   the bell   6:10\nWed   the bell   6:10\nThu   nobody was at the door', 58, '#d8dccc', 25); hand('sums', 420, 260, '7 + 5 = 12\n9 - 4 = 5\n6 + 8 = ?', 66, '#cdd2c2', 26)

    # Stains: what spreads from the infected, blood, oil, and leaves.
    def blob(name, n, color, seed, scale, over, spread=1.):
        yy, xx = np.mgrid[0:n, 0:n] / n - .5; f = np.hypot(xx, yy) * 2; v = noise(n, scale, seed); a = np.clip((v + (1 - f * spread) * .9 - over) * 6, 0, 1) * (f < .98); c = np.ones((n, n, 3)) * rgb(color) * (.7 + .6 * noise(n, 9, seed + 1))[..., None]; put(name, Image.fromarray((np.dstack([np.clip(c, 0, 1), a * .92]) * 255).astype(np.uint8)))
    blob('black1', 300, '100c10', 30, 5, .95); blob('blood', 260, '3a0d0a', 32, 4, .98); blob('oil', 260, '15130f', 34, 3, 1.0)
    n = 380; t = Image.new('L', (n, n)); d = ImageDraw.Draw(t); r = np.random.default_rng(36)
    for i in range(26):
        a, px, py, w = i * 2 * np.pi / 26 + r.normal(0, .1), n / 2, n / 2, r.uniform(7, 14)
        for _ in range(int(r.integers(9, 19))): a += r.normal(0, .32); q, e = px + 10 * np.cos(a), py + 10 * np.sin(a); d.line([px, py, q, e], fill=235, width=max(1, int(w))); px, py, w = q, e, w * .90
    d.ellipse([n / 2 - 46, n / 2 - 40, n / 2 + 46, n / 2 + 40], fill=245); a = np.asarray(t.filter(ImageFilter.GaussianBlur(1.4)), float); put('veins', Image.fromarray(np.dstack([np.full((n, n), 12), np.full((n, n), 9), np.full((n, n), 13), a]).astype(np.uint8)))
    n = 300; t = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(t)
    for _ in range(46):
        cx, cy, k, w, h = *r.uniform(30, n - 30, 2), r.uniform(0, 6.3), r.uniform(8, 26), r.uniform(5, 16); c, s = np.cos(k), np.sin(k); col = [(196, 188, 168, 255), (92, 74, 50, 255), (70, 66, 60, 255), (120, 86, 48, 255)][r.integers(0, 4)]
        d.polygon([(cx + a * w * c - b * h * s, cy + a * w * s + b * h * c) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=col)
    put('litter', t)
    # A window with a curtain, dark; and one where somebody still has a candle.
    for name, lit in (('window', False), ('window_lit', True)):
        t = Image.new('RGBA', (220, 260), '#4a4236'); d = ImageDraw.Draw(t); d.rectangle([14, 14, 205, 245], fill='#12181a' if not lit else '#6a4520')
        for i in range(12): d.rectangle([14 + i * 8, 14, 18 + i * 8, 245], fill='#2f3634' if not lit else '#8f6430')
        d.rectangle([106, 14, 114, 245], fill='#4a4236'); d.rectangle([14, 126, 205, 133], fill='#4a4236'); put(name, age(t, 40 + lit, .3))
    t = Image.new('RGBA', (300, 420), '#5d6a66'); d = ImageDraw.Draw(t)                    # what the bathroom mirror throws back
    for i in range(420): d.line([0, i, 300, i], fill=(70 + i // 12, 84 + i // 14, 84 + i // 16, 255))
    put('mirror', age(t, 44, .35))
    r = np.random.default_rng(50); n = 420; yy, xx = np.mgrid[0:n, 0:n] / n - .5; ang, f = np.arctan2(yy, xx), np.hypot(xx, yy) * 2; petals = .5 + .5 * np.cos(ang * 12); lead = (np.abs(f - .95) < .03) | (np.abs(f - .55) < .02) | (np.abs(f - .2) < .02) | ((np.abs(((ang * 12 / (2 * np.pi)) % 1) - .5) > .47) & (f > .2)); col = np.where((f < .2)[..., None], rgb('c9a24a'), np.where((f < .55)[..., None], np.where((petals > .5)[..., None], rgb('8a2f28'), rgb('2f4f7a')), np.where((petals > .5)[..., None], rgb('2c6a54'), rgb('b0803a')))); col = np.where(lead[..., None], .06, col); put('rose', Image.fromarray((np.dstack([col, f < .98]) * 255).astype(np.uint8)))
    for one in sorted(waiting, key=lambda q: -q[1].size[1]): pack(*one)
    return im, spots


if __name__ == '__main__':
    o = pictures(); order = list(WIDE); rows = -(-len(order) // COLS); im = Image.new('RGB', (COLS * T, rows * T))
    for i, k in enumerate(order): im.paste(Image.fromarray((np.clip(o[k], 0, 1) * 255).astype(np.uint8)), (i % COLS * T, i // COLS * T))
    im.save(os.path.join(OUT, 'town.png')); s, spots = signs(); s.save(os.path.join(OUT, 'signs.png'))
    json.dump({'layers': {k: [i, WIDE[k]] for i, k in enumerate(order)}, 'signs': spots}, open(os.path.join(HERE, 'look.json'), 'w'), indent=0); print(len(order), 'pictures', im.size, len(spots), 'signs')
