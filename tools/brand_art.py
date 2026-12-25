"""The drawing of the app icon and the wide logo, as plain SVG. tools/build_branding.py makes the files from it.

The icon is drawn on 1024 x 1024. The adaptive layers reach 256 further out on every side: 1536 is 108 dp,
the 1024 in the middle are the 72 dp a launcher shows. What matters stays within 469 of the middle, the 66 dp
that every launcher shows. No filters, no fonts: Godot reads every shape as it is.
"""
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ABYSS, GLASS, CRIMSON, CORE, INK = "#090c10", "#141a22", "#d93829", "#ff6b5a", "#eef3f8"
BLACK, SHEEN, EYE = "#0a0c10", "#3a4b5c", "#eef4fa"
SAFE = 1024 * 66 / 72 / 2

# The letters of the main menu's title, Barlow Condensed as shapes.
_title = (ROOT / "docs/sketches/ui/00_main_screen_bettertobeout.svg").read_text()
_title = _title[_title.index('<g id="logo">'):]
BETTER_TO_BE, OUT = re.findall(r'<path d="([^"]+)" transform="translate', _title)[:2]


def r(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def poly(*p, **a):
    return tag("path", d="M" + "L".join(f"{r(x)} {r(y)}" for x, y in p) + "Z", **a)


def tag(name, **a):
    return "<" + name + "".join(f' {k.replace("_", "-")}="{v}"' for k, v in a.items()) + "/>"


def smooth(points):
    """A curve through all points."""
    d = f"M{r(points[0][0])} {r(points[0][1])}"
    for i in range(len(points) - 1):
        a, b = points[max(i - 1, 0)], points[i]
        c, e = points[i + 1], points[min(i + 2, len(points) - 1)]
        d += "C%s %s %s %s %s %s" % tuple(r(v) for v in (
            b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6, c[0] - (e[0] - b[0]) / 6, c[1] - (e[1] - b[1]) / 6, *c))
    return d


def spine(points, n=22):
    """Evenly spread points on the curve through the given ones, with their directions."""
    fine = []
    for i in range(len(points) - 1):
        a, b = points[max(i - 1, 0)], points[i]
        c, e = points[i + 1], points[min(i + 2, len(points) - 1)]
        for k in range(24):
            t = k / 24
            fine.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - e[j]) * t * t
                                    + (3 * b[j] - a[j] - 3 * c[j] + e[j]) * t ** 3) for j in (0, 1)))
    fine.append(points[-1])
    way = [0]
    for p, q in zip(fine, fine[1:]):
        way.append(way[-1] + math.dist(p, q))
    out, at = [], 0
    for k in range(n + 1):
        want = way[-1] * k / n
        while at < len(way) - 2 and way[at + 1] < want:
            at += 1
        t = (want - way[at]) / max(way[at + 1] - way[at], 1e-6)
        out.append(tuple(fine[at][j] + (fine[at + 1][j] - fine[at][j]) * t for j in (0, 1)))
    turns = []
    for k in range(n + 1):
        p, q = out[max(k - 1, 0)], out[min(k + 1, n)]
        turns.append(math.atan2(q[1] - p[1], q[0] - p[0]))
    return out, turns


def band(points, wide, off=0.0, start=0.0, end=1.0):
    """A shape along the curve. `wide(t)` is half its width, `off` moves it sideways, as a share of that width."""
    mid, turn = spine(points)
    n = len(mid) - 1
    one, two = [], []
    for k in range(n + 1):
        t = k / n
        if t < start - 1e-6 or t > end + 1e-6:
            continue
        w, nx, ny = wide(t), -math.sin(turn[k]), math.cos(turn[k])
        thin = 1.0
        if off:
            thin = 0.2 * math.sin(math.pi * (t - start) / (end - start))
        c = (mid[k][0] + nx * w * off, mid[k][1] + ny * w * off)
        one.append((c[0] + nx * w * thin, c[1] + ny * w * thin))
        two.append((c[0] - nx * w * thin, c[1] - ny * w * thin))
    return smooth(one) + "L" + smooth(two[::-1])[1:] + "Z"


# From the gap between the doors, round the edge of the right one, on to the frame.
ARMS = [
    ([(600, 306), (640, 290), (692, 296), (742, 288), (782, 254), (816, 240), (842, 260), (836, 290), (814, 296)], 33, 1.5),
    ([(600, 506), (640, 498), (694, 518), (748, 526), (796, 502), (842, 496), (872, 524), (862, 560), (834, 562)], 40, 1.5),
    ([(600, 662), (640, 668), (690, 652), (738, 658), (778, 690), (818, 702), (844, 682), (838, 656), (818, 652)], 33, 1.5),
]
BODY = [(500, 206), (512, 268), (524, 330), (532, 392), (546, 452), (538, 520), (528, 600), (546, 676), (560, 740), (580, 812)]


def arm(points, base, tip):
    def wide(t):
        return max(base + (tip - base) * t ** 0.8 + 2.4 * math.sin(t * 13) * (1 - t), 1)
    return wide


def defs(p=""):
    def g(kind, name, stops, **a):
        return f'<{kind} id="{p}{name}"' + "".join(f' {k}="{v}"' for k, v in a.items()) + ' gradientUnits="userSpaceOnUse">' + "".join(
            f'<stop offset="{o}" stop-color="{c}"' + (f' stop-opacity="{q}"' if q != 1 else "") + "/>" for o, c, q in stops) + f"</{kind}>"
    return "".join([
        g("radialGradient", "haze", [(0, "#22090b", 1), (.35, "#18080a", 1), (1, ABYSS, 1)], cx=500, cy=520, r=640),
        g("radialGradient", "halo", [(0, CRIMSON, .5), (.45, CRIMSON, .16), (1, CRIMSON, 0)], cx=490, cy=520, r=470),
        g("linearGradient", "blade", [(0, "#ffd9d2", 1), (.14, "#ff8b7c", 1), (.34, CORE, 1), (.8, CRIMSON, 1)], x1=446, y1=0, x2=640, y2=0),
        g("linearGradient", "spill", [(0, CORE, 1), (.36, CRIMSON, 1), (1, "#5a1410", .5)], x1=490, y1=800, x2=270, y2=1290),
        g("linearGradient", "left", [(0, GLASS, 1), (1, "#263241", 1)], x1=270, y1=0, x2=430, y2=0),
        g("linearGradient", "right", [(0, "#4a2a2c", 1), (.3, SHEEN, 1), (1, "#263241", 1)], x1=648, y1=0, x2=754, y2=0),
        g("linearGradient", "frame", [(0, SHEEN, 1), (1, "#1c2530", 1)], x1=0, y1=176, x2=0, y2=812),
        g("linearGradient", "edge", [(0, CORE, 1), (1, CRIMSON, 1)], x1=0, y1=176, x2=0, y2=870),
        g("linearGradient", "pane", [(0, "#8a1f16", 1), (1, "#3a0f0d", 1)], x1=0, y1=290, x2=0, y2=520),
        g("radialGradient", "exit", [(0, CRIMSON, .55), (1, CRIMSON, 0)], cx=512, cy=134, r=170),
        g("radialGradient", "look", [(0, EYE, .2), (1, EYE, 0)], cx=592, cy=404, r=66),
    ])


def background(p=""):
    """The corridor, out to the end of the adaptive layer."""
    return "".join([
        tag("rect", x=-256, y=-256, width=1536, height=1536, fill=f"url(#{p}haze)"),
        poly((236, 812), (788, 812), (1280, 1190), (1280, 1280), (-256, 1280), (-256, 1190), fill="#000", opacity=".28"),
        poly((236, 176), (788, 176), (1280, -202), (1280, -256), (-256, -256), (-256, -202), fill="#000", opacity=".2"),
        "".join(tag("path", d=f"M{a} {b}L{c} {d}", stroke=SHEEN, stroke_width=3, opacity=".38")
                for a, b, c, d in ((236, 812, -256, 1190), (788, 812, 1280, 1190), (236, 176, -256, -202), (788, 176, 1280, -202))),
    ])


def doorway(p="", small=False):
    """`small` is the mark in the wide logo: no glow around it, and little light on the floor."""
    u = lambda n: f"url(#{p}{n})"
    body = "M500 212" + smooth(BODY[1:])[1:].join(("L", "")) + "L660 812L660 212Z"
    s = [
        "" if small else tag("circle", cx=490, cy=520, r=470, fill=u("halo")),
        # The light on the floor, toward the viewer.
        poly((446, 806), (582, 806), (554, 902), (320, 902), fill=CRIMSON) if small
        else poly((446, 806), (582, 806), (440, 1290), (-190, 1290), fill=u("spill")),
        # The frame and what is behind it.
        tag("path", d="M236 176H788V812H754V212H270V812H236Z", fill=u("frame")),
        tag("path", d="M236 176H788V182H236Z", fill="#6d8093", opacity=".7"),
        tag("rect", x=270, y=212, width=484, height=600, fill="#060709"),
        poly((446, 212), (640, 212), (640, 812), (446, 812), fill=u("blade")),
        # It.
        tag("path", d=body, fill=BLACK),
        tag("path", d="M500 212L" + smooth(BODY[1:])[1:], fill="none", stroke="#ffb3a6", stroke_width=4, opacity=".8"),
        # The right door, a little inward.
        poly((648, 232), (754, 212), (754, 812), (648, 792), fill=u("right")),
        poly((648, 232), (656, 231), (656, 793), (648, 792), fill=CRIMSON, opacity=".8"),
        poly((680, 268), (728, 262), (728, 440), (680, 438), fill="#0d1218", stroke="#5a6b7c", stroke_width=4),
        tag("circle", cx=592, cy=404, r=66, fill=u("look")),
        eyes(),
        "".join(tag("path", d=band(q, arm(q, a, b)), fill=BLACK) for q, a, b in ARMS),
        "".join(tag("path", d=band(q, arm(q, a, b), -.58, .14, .93), fill="#8ea6bb") for q, a, b in ARMS),
        "".join(tag("path", d=band(q, arm(q, a, b), .56, .2, .8), fill=SHEEN) for q, a, b in ARMS),
        # The left door, open toward the viewer.
        poly((270, 212), (430, 160), (430, 884), (270, 812), fill=u("left")),
        poly((430, 160), (450, 172), (450, 868), (430, 884), fill=u("edge")),
        tag("path", d="M270 212L430 160", stroke="#6d8093", stroke_width=5),
        poly((318, 274), (382, 256), (382, 510), (318, 508), fill=u("pane"), stroke="#5a6b7c", stroke_width=5),
        tag("path", d="M318 391L382 383M350 265V509", stroke="#1b232d", stroke_width=6),
        poly((296, 590), (420, 596), (420, 622), (296, 612), fill="#5a6b7c"),
        # The beacon above.
        "" if small else tag("circle", cx=512, cy=134, r=170, fill=u("exit")),
        tag("rect", x=422, y=114, width=180, height=40, rx=8, fill="#14090a", stroke=CRIMSON, stroke_width=4),
        tag("rect", x=434, y=125, width=156, height=18, rx=3, fill=CORE),
    ]
    return "".join(s)


def eyes(color=EYE):
    return tag("path", d="M541 384Q576 390 594 417Q560 416 541 384Z", fill=color) + tag("path", d="M645 386Q617 392 603 417Q632 416 645 386Z", fill=color)


# The letters are 331 wide and 164 high, from (5, -162).
def monogram(x=512, y=926, wide=356, line=True, color=INK):
    k = wide / 330.7
    t = f"translate({r(x - 5.4 * k - wide / 2)} {r(y - 2 * k)}) scale({k:.4f})"
    back = f'<path d="{OUT}" transform="{t}" fill="{ABYSS}" stroke="{ABYSS}" stroke-width="{r(18 / k)}" stroke-linejoin="round"/>' if line else ""
    return back + f'<path d="{OUT}" transform="{t}" fill="{color}"/>'


def svg(body, box, size=None, extra=""):
    w, h = size or box[2:]
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{" ".join(map(str, box))}" width="{w}" height="{h}">{extra}{body}</svg>\n'


def monochrome():
    """One color, for launchers that tint the icon themselves. The arms and the seam are left open."""
    arms = "".join(tag("path", d=band(q, arm(q, a + 9, b + 5)), fill="#000") for q, a, b in ARMS)
    cut = f'<mask id="m" maskUnits="userSpaceOnUse" x="-256" y="-256" width="1536" height="1536"><rect x="-256" y="-256" width="1536" height="1536" fill="#fff"/>{arms}</mask>'
    white = {"fill": "#fff"}
    return f"<defs>{cut}</defs>" + "".join([
        tag("rect", x=422, y=114, width=180, height=36, rx=8, **white),
        '<g mask="url(#m)">' + tag("path", d="M664 230L788 206V716H664Z", **white) + "</g>",
        poly((236, 212), (430, 160), (430, 716), (236, 716), **white),
        poly((456, 196), (500, 196), (548, 716), (456, 716), fill="#fff", opacity=".55"),
        eyes("#fff"),
        monogram(line=False, color="#fff"),
    ])


LOGO = (1296, 232)


def logo(p=""):
    """The wide logo on nothing. The bar is 4 px at a width of 690."""
    k, big, at = 104 / 46.3, 104 / 162.5, 1024
    slip, y = 9, 114
    words = f'<path d="{BETTER_TO_BE}" transform="translate(212 164) scale({k:.4f})" fill="{INK}"/>'
    out = lambda dx: f'<path d="{OUT}" transform="translate({at + dx} 163) scale({big:.4f})" fill="#fff"/>'
    return "".join([
        f'<clipPath id="{p}whole"><path d="M0 0H1296V{y - 5}H0ZM0 {y + 5}H1296V232H0Z"/></clipPath>',
        f'<clipPath id="{p}slip"><rect x="0" y="{y - 5}" width="1296" height="10"/></clipPath>',
        f'<g transform="translate(-44 -11) scale(.25)">{doorway(p, True)}</g>',
        words,
        f'<g clip-path="url(#{p}whole)">{out(0)}</g><g clip-path="url(#{p}slip)">{out(slip)}</g>',
        tag("rect", x=at - 26, y=y + 5, width=268, height=2, fill=CRIMSON, opacity=".85"),
        tag("rect", x=at + 4, y=186, width=211, height=7.5, fill=CRIMSON),
    ])


def squircle(x, y, size, n=5.0):
    h = size / 2
    pts = []
    for k in range(65):
        a = 2 * math.pi * k / 64
        c, s = math.cos(a), math.sin(a)
        pts.append((x + h + h * math.copysign(abs(c) ** (2 / n), c), y + h + h * math.copysign(abs(s) ** (2 / n), s)))
    return smooth(pts) + "Z"
