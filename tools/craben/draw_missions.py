#!/usr/bin/env python3
"""Draws docs/sketches/craben/07_missions.svg: the 20 missions with their ways on the floor plans. Takes half a minute."""
from draw import *
import missions
from missions import M, ACTS, SAFE, WEAPONS, foes, gets

ACT = ['#ff8d7a', '#ffc46b', '#d79bff', '#7fd4ff']


def wrap2(t, n):
    out = ['']
    for w in t.split(' '):
        if len(out[-1]) + len(w) + 1 > n and out[-1]: out.append(w)
        else: out[-1] = (out[-1] + ' ' + w).strip()
    return out


def small(s, f, px, py, k, walks):
    X, Z = (lambda x: px + (x + 30) * k), (lambda z: py + (z + 40) * k)
    for r in ROOMS:
        if r.floor == f: s.rect(X(r.x0), Z(r.z0), (r.x1 - r.x0) * k, (r.z1 - r.z0) * k, '#0a0d0f' if r.kind == 'yard' and f != '1F' else FILL[r.kind], 'none', 0, 'fill-opacity=".8"')
    for along, line, lo, hi, outer in walls(f, missions.GRID[f]):
        if hi - lo > .01: s.line(*((X(lo), Z(line), X(hi), Z(line)) if along == 'x' else (X(line), Z(lo), X(line), Z(hi))), OUTWALL if outer else WALL, 3.4 if outer else 1.7)
    for g, along, x, z in WEAK:
        if g == f: s.path('M' + 'L'.join(f'{X(x + u):.1f} {Z(z + v):.1f}' if along == 'x' else f'{X(x + v):.1f} {Z(z + u):.1f}' for u, v in [(-1 + i * .5, .3 * (-1) ** i) for i in range(5)]), 'none', WEAKC, 2)
    for n in 'ABC': x, z = missions.STAIRS[n]; s.text(X(x), Z(z) + 4, n, 14, '#ffffff', 'middle', True, '#0d1114')
    for g, q, _ in SAFE:
        if g == f:
            r = next(r for r in ROOMS if r.floor == f and r.number == q); x, y = X((r.x0 + r.x1) / 2), Z((r.z0 + r.z1) / 2) + (0 if f != '1F' else -26)
            if f == '2F': x += 24; y -= 10
            s.rect(x - 8, y - 8, 16, 16, HIDEC, '#0d1114', 1.5, 'rx="4"'); s.text(x, y + 4.5, 'S', 12.5, '#0d1114', 'middle', True)
    for m, w in zip(M, walks):
        for g, pts in w[1]:
            if g == f: s.path('M' + 'L'.join(f'{X(x):.1f} {Z(z):.1f}' for x, z in pts), 'none', ACT[m.act - 1], 2, 'stroke-opacity=".85" stroke-linejoin="round" stroke-dasharray="6 3"')
    # Where something happens. Pins that would lie on each other move apart.
    pins = {}
    for m in M:
        for i, st in enumerate(m.steps):
            if st[0] == f: pins.setdefault((m.n, missions.room_at(*st[:3]).name), (X(st[1]), Z(st[2]), m))
    at = [[x, y, m] for x, y, m in pins.values()]; home = [(x, y) for x, y, _ in at]
    for _ in range(200):
        for i, a in enumerate(at):
            for b in at[i + 1:]:
                dx, dy = b[0] - a[0], b[1] - a[1]; d = (dx * dx + dy * dy) ** .5 or .1
                if d < 24: a[0] -= dx / d * .6 or .3; a[1] -= dy / d * .6; b[0] += dx / d * .6 or .3; b[1] += dy / d * .6
    for (hx, hy), (x, y, m) in zip(home, at):
        if abs(x - hx) + abs(y - hy) > 7: s.line(hx, hy, x, y, ACT[m.act - 1], 1.2)
        boss = 'BOSS' in m.kind
        s.circle(x, y, 12 if boss else 10, '#11151a', WEAKC if boss else ACT[m.act - 1], 2.6 if boss else 2); s.text(x, y + 4.5, m.n, 12.5, ACT[m.act - 1], 'middle', True)


def sheet():
    walks, wrong, bullets = missions.play()
    if wrong: raise SystemExit('\n'.join(wrong))
    missions.write(walks, bullets)
    W, RH = 1980, 446
    H = 88 + 4 * RH + 8
    s = Sheet(W, H, 'CRABEN HOSPITAL / THE 20 MISSIONS', 'FRIDAY, OCTOBER 14, 1988 / YOU ARE HARRY, WHO PULLED ALIEBEL OUT OF THE SEA', 'The twenty missions of Craben Hospital with their ways on the four floor plans.')
    s.o[:] = [o.replace('GODOT 4.8 / 1 UNIT = 1 m / NORTH UP', 'NORTH UP') for o in s.o]
    # Key.
    x = 20; y = 62
    for draw, t in ((lambda x: (s.circle(x, y - 4, 9, '#11151a', INK, 2), s.text(x, y, '7', 12, INK, 'middle', True)), 'mission'), (lambda x: (s.circle(x, y - 4, 10, '#11151a', WEAKC, 2.6), s.text(x, y, '9', 12, INK, 'middle', True)), 'boss'),
                    (lambda x: (s.rect(x - 8, y - 12, 16, 16, HIDEC, 'none', 0, 'rx="4"'), s.text(x, y + .5, 'S', 12.5, '#0d1114', 'middle', True)), 'safe room, saves and heals'), (lambda x: s.line(x - 12, y - 4, x + 12, y - 4, INK, 2, 'stroke-dasharray="6 3"'), 'the shortest way'),
                    (lambda x: s.path(f'M{x - 10} {y - 1}l5 -7 5 7 5 -7 5 7', 'none', WEAKC, 2), 'weak wall, Doc comes through')):
        draw(x + 14); s.text(x + 34, y, t, 13, INK); x += 60 + len(t) * 7.9
    small_ones = sum(n for m in M for k, n in m.foes.items() if k.islower())
    s.text(W - 20, y, f'{small_ones} small monsters, 4 bosses / the computer has walked all of it: {sum(w[0] for w in walks) / 1000:.1f} km, every key and door fits', 13, HIDEC, 'end', True)
    cx, cw, ch = 590, 454, 214
    for a, (f, name, where) in enumerate(ACTS):
        top = 78 + a * RH; col = ACT[a]
        s.panel(14, top, 566, RH - 10)
        s.text(26, top + 23, f'{a + 1}  {name}', 16, col, bold=True); s.text(568, top + 23, TITLE[f], 13, SOFTINK, 'end', True)
        small(s, f, 27, top + 48, 9, walks)
        s.text(26, top + RH - 20, where, 12, SOFTINK)
        mine = [(m, w) for m, w in zip(M, walks) if m.act == a + 1]
        for i in range(6):
            x, y = cx + (i % 3) * (cw + 8), top + (i // 3) * (ch + 8)
            boss = i < 5 and 'BOSS' in mine[i][0].kind
            s.rect(x, y, cw, ch, '#161b20', WEAKC if boss else '#59646d', 2 if boss else 1)
            if i < 5:
                m, w = mine[i]
                s.circle(x + 24, y + 24, 15, '#11151a', col, 2.4); s.text(x + 24, y + 29.5, m.n, 15.5, col, 'middle', True)
                s.text(x + 48, y + 22, m.title, 15.5, INK, bold=True); s.text(x + 48, y + 39, m.kind, 11, WEAKC if 'FIGHT' in m.kind or 'BOSS' in m.kind or 'HOLD' in m.kind or 'CHASE' in m.kind else HIDEC, bold=True)
                s.text(x + 14, y + 65, m.goal, 13.5, WIDE, bold=True)
                for j, l in enumerate(m.card): s.text(x + 14, y + 86 + j * 18, l, 13, INK)
                yy = y + 150
                if m.foes: s.text(x + 14, yy, 'KILL', 11.5, WEAKC, bold=True); s.text(x + 58, yy, foes(m) if 'MOTHER' not in foes(m) else foes(m).replace('THE MOTHER', 'stop THE MOTHER'), 12.5, INK)
                elif 'CHASE' in m.kind: s.text(x + 14, yy, 'RUN', 11.5, WEAKC, bold=True); s.text(x + 58, yy, 'he cannot be killed yet', 12.5, INK)
                else: s.text(x + 14, yy, 'QUIET', 11.5, HIDEC, bold=True); s.text(x + 58, yy, 'no fight', 12.5, INK)
                g = [t for t in gets(m) if t not in ('Dr. Clara opens her door',)] + [f'{n} {t}' for n, t in ((m.bullets, 'bullets'), (m.shells, 'shells')) if n] or ['away from here']
                for j, l in enumerate(wrap2(', '.join(g), 52)[:3]): s.text(x + 14, yy + 20 + j * 16, 'GET' if not j else '', 11.5, HIDEC, bold=True); s.text(x + 58, yy + 20 + j * 16, l, 12.5, INK)
            else:
                s.rect(x + 1, y + 1, cw - 2, ch - 2, '#10161a')
                heads = [('YOU LEARN', ['Hit, step back, aim at the light. Shut doors.', 'Monsters stay dead here. That is new.', 'Dr. Clara is kind. Look into the mirror.']),
                         ('IT GETS HARDER', ['The axe does not break: you always have a weapon.', 'From mission 10 on Doc walks through all floors.', 'He hears your heart, and walls do not stop him.']),
                         ('FIRE, SHOCKS, BULLETS', ['Every monster has something that works best.', "Bella's bell and the serum are for Doc, later.", 'Stairs C open up: a short way down.']),
                         ('THE END OF MAP 2', ['The Mother is stopped, not killed. Doc is killed.', 'You take a man without a name along, to Waipu.', 'There he is case 14: map 1 begins.'])][a]
                s.text(x + 14, y + 27, heads[0], 14.5, col, bold=True)
                for j, l in enumerate(heads[1]): s.text(x + 14, y + 53 + j * 20, l, 12.8, INK)
                g, q, n = SAFE[a]; r = next(r for r in ROOMS if r.floor == g and r.number == q)
                s.text(x + 14, y + 132, 'SAFE ROOM', 11.5, HIDEC, bold=True); s.text(x + 100, y + 132, {'113': 'Doctor on duty', '040': 'the first toilets', '204': 'Milk + bath, with the nurse', '301b': 'bath of private suite 1'}[q] + f', {g}, from {n} on', 12.5, INK)
                k = sum(c for m, _ in mine for t, c in m.foes.items() if t.islower())
                s.text(x + 14, y + 154, 'MONSTERS', 11.5, WEAKC, bold=True); s.text(x + 100, y + 154, f'{k} small ones' + {1: ' + Brian', 2: ' + Bella', 3: ' + the Mother + Doc'}.get(a, ''), 12.5, INK)
                s.text(x + 14, y + 176, 'BANDAGES', 11.5, SOFTINK, bold=True); s.text(x + 100, y + 176, f'{sum(m.bandages for m, _ in mine)}', 12.5, INK)
                s.text(x + 14, y + 198, 'BULLETS', 11.5, SOFTINK, bold=True); s.text(x + 100, y + 198, f'{sum(m.bullets for m, _ in mine)}' + (f', shells {q}' if (q := sum(m.shells for m, _ in mine)) else ''), 12.5, INK)
    s.save('07_missions')


if __name__ == '__main__':
    sheet()
