"""Makes the app icon, the wide logo and their sheet from tools/brand_art.py.

Run: python3 tools/build_branding.py. The PNGs are made by Godot (tools/svg_to_png.gd).
"""
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
from brand_art import *

PNG = ROOT / "assets/branding"
SHEET = ROOT / "docs/sketches/branding/app_icon_bettertobeout.svg"
NOTE, DIM, TEXT = "#6fc7d6", "#7a8896", "#c5d0d8"
WHOLE, LAYER = (0, 0, 1024, 1024), (-256, -256, 1536, 1536)


def text(x, y, words, size=11, fill=DIM, **a):
    return f'<text x="{r(x)}" y="{r(y)}" font-size="{size}" fill="{fill}"' + "".join(f' {k.replace("_", "-")}="{v}"' for k, v in a.items()) + f">{words}</text>"


def panel(x, y, w, h, title, sub=""):
    return tag("rect", x=x, y=y, width=w, height=h, rx=6, fill="#0d1218", stroke="#2a343d") + text(x + 20, y + 28, title, 14, "#e4ebf0", font_weight="bold") + (
        text(x + w - 20, y + 28, sub, 11, text_anchor="end") if sub else "")


def art(x, y, size, shape="", what="whole"):
    """The icon, or one layer of it, cut out in a shape."""
    clip = f' clip-path="url(#{shape})"' if shape else ""
    return f'<g transform="translate({r(x)} {r(y)}) scale({size / 1024:.5f})"><g{clip}><use href="#{what}"/></g></g>'


def sheet():
    s = []
    clips = "".join([
        f'<clipPath id="squircle"><path d="{squircle(0, 0, 1024)}"/></clipPath>',
        '<clipPath id="circle"><circle cx="512" cy="512" r="512"/></clipPath>',
        '<clipPath id="rounded"><rect width="1024" height="1024" rx="205"/></clipPath>',
        '<clipPath id="square"><rect width="1024" height="1024"/></clipPath>',
    ])
    parts = f'<g id="back">{background()}</g><g id="front">{doorway()}</g><g id="monogram">{monogram()}</g><g id="whole"><use href="#back"/><use href="#front"/><use href="#monogram"/></g>'
    s.append(tag("rect", width=1600, height=960, fill=ABYSS))
    s.append(text(40, 32, "BRAND 01  APP ICON + LOGO", 16, "#e4ebf0", font_weight="bold"))
    s.append(text(300, 32, "Waipu Hospital, the quarantine doors half open", 12))
    s.append(text(1560, 32, "GODOT 4.8 / ANDROID + iOS", 12, text_anchor="end"))

    # 1. The icon, large.
    s.append(panel(40, 48, 760, 872, "MASTER ICON", "1024 x 1024 px"))
    x, y, big = 100, 96, 640
    s.append(tag("path", d=squircle(x - 2, y - 2, big + 4), fill="none", stroke="#39434a", stroke_width=2))
    s.append(art(x, y, big, "squircle"))
    s.append(f'<g stroke="{NOTE}" fill="none"><path d="M100 750H740M100 744V756M740 744V756"/></g>')
    s.append(tag("rect", x=384, y=742, width=72, height=16, fill="#0d1218") + text(420, 754, "1024 px", 12, NOTE, text_anchor="middle"))
    row = [("BACKGROUND", "back", "corridor, haze"), ("FOREGROUND", "front", "doors, light, creature"), ("OUT", "monogram", "optional layer"), ("ONE COLOR", "mono", "tinted by the phone")]
    for i, (name, what, about) in enumerate(row):
        at = 100 + i * 170
        s.append(tag("rect", x=at, y=778, width=84, height=84, rx=17, fill="#1a222c"))
        if what == "mono":
            s.append(f'<g transform="translate({at} 778) scale({84 / 1024:.5f})">{monochrome()}</g>')
        else:
            s.append(art(at, 778, 84, "rounded", what))
        s.append(text(at, 882, name, 11.5, "#e4ebf0", font_weight="bold") + text(at, 898, about, 11))

    # 2. Masks and small sizes.
    s.append(panel(816, 48, 744, 452, "LAUNCHER MASKS", "dashed ring: safe zone, 66 dp of the 108 dp layer"))
    for i, (name, shape) in enumerate((("CIRCLE", "circle"), ("SQUIRCLE", "squircle"), ("ROUNDED SQUARE", "rounded"))):
        size, cx = 160, 948 + i * 240
        s.append(art(cx - size / 2, 92, size, shape))
        s.append(tag("circle", cx=cx, cy=172, r=r(SAFE * size / 1024), fill="none", stroke=NOTE, stroke_width=1.5, stroke_dasharray="5 4"))
        s.append(text(cx, 272, name, 11.5, "#e4ebf0", font_weight="bold", text_anchor="middle"))
    for left, name, ink, fill in ((836, "DARK WALLPAPER", "#eef3f8", "night"), (1196, "LIGHT WALLPAPER", "#1b232d", "day")):
        s.append(f'<svg x="{left}" y="292" width="344" height="164"><rect width="344" height="164" rx="12" fill="url(#{fill})"/>')
        hills = ("#16212f", "#101925") if fill == "night" else ("#b9cbd6", "#a3bac8")
        s.append(f'<path d="M0 118Q80 84 170 112T344 92V152Q344 164 332 164H12Q0 164 0 152Z" fill="{hills[0]}"/><path d="M0 142Q110 112 210 138T344 128V152Q344 164 332 164H12Q0 164 0 152Z" fill="{hills[1]}"/>')
        for cx, size in ((76, 96), (190, 64), (284, 48)):
            s.append(art(cx - size / 2, 76 - size / 2, size, "squircle"))
            s.append(text(cx, 146, f"{size} px", 11.5, ink, text_anchor="middle", font_weight="bold"))
        s.append("</svg>" + text(left, 476, name, 11.5, "#e4ebf0", font_weight="bold") + text(left + 344, 476, "true size at 100 % zoom", 11, text_anchor="end"))

    # 3. The wide logo.
    s.append(panel(816, 516, 744, 404, "WIDE LOGO", "logo_wordmark_bettertobeout.svg"))
    s.append(tag("rect", x=836, y=558, width=704, height=146, fill=ABYSS) + tag("rect", x=836, y=558, width=704, height=146, fill="url(#none)"))
    s.append(f'<svg x="843" y="{r(631 - 690 * LOGO[1] / LOGO[0] / 2)}" width="690" height="{r(690 * LOGO[1] / LOGO[0])}" viewBox="0 0 {LOGO[0]} {LOGO[1]}">{logo()}</svg>')
    for i, (color, name) in enumerate(((ABYSS, "Dark abyss"), (GLASS, "Smoked glass"), (CRIMSON, "Crimson"), (INK, "Off-white"), (SHEEN, "Wet sheen"))):
        at = 836 + i * 143
        s.append(tag("rect", x=at, y=722, width=34, height=34, rx=4, fill=color, stroke="#59646d"))
        s.append(text(at + 44, 736, color, 11.5, "#e4ebf0", font_weight="bold") + text(at + 44, 751, name, 10.5, TEXT))
    s.append(tag("path", d="M836 774H1540", stroke="#2a343d"))
    s.append(text(836, 796, "GODOT 4.8 EXPORT", 11.5, "#e4ebf0", font_weight="bold") + text(1540, 796, "folder res://assets/branding/", 11, NOTE, text_anchor="end"))
    files = [("res://icon.svg", "project icon"), ("icon_1024.png", "stores, iOS, Android 7"), ("adaptive_foreground.png", "432 px, doors + OUT"),
             ("adaptive_background.png", "432 px, corridor"), ("adaptive_monochrome.png", "432 px, one color"), ("splash.png", "1600 x 720 px, at the start")]
    for i, (name, about) in enumerate(files):
        s.append(text(836, 817 + i * 17.5, name, 11.5, "#6fe39a") + text(1070, 817 + i * 17.5, about, 11.5, TEXT))
    s.append(text(1300, 817, "Letters are shapes,", 11.5) + text(1300, 834.5, "Barlow Condensed (OFL).", 11.5) + text(1300, 852, "No filters, no fonts:", 11.5) + text(1300, 869.5, "every size stays sharp.", 11.5))

    about = ("Brand sheet. Left: the app icon, dark hospital doors half open, a wedge of crimson light falling toward the viewer, "
             "a black creature with pale eyes and three arms gripping the right door, an EXIT bar above and OUT below. "
             "Right: the icon in three launcher masks and at 96, 64 and 48 pixels, the wide logo, five colors and the export files.")
    extra = ('<pattern id="none" width="16" height="16" patternUnits="userSpaceOnUse"><path d="M0 0H8V8H0ZM8 8H16V16H8Z" fill="#141a22" opacity=".55"/></pattern>'
             '<linearGradient id="night" x2="0" y2="1"><stop offset="0" stop-color="#0c1420"/><stop offset="1" stop-color="#22334a"/></linearGradient>'
             '<linearGradient id="day" x2="0" y2="1"><stop offset="0" stop-color="#f3f0e8"/><stop offset="1" stop-color="#cfdde4"/></linearGradient>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1600 960" width="1600" height="960" font-family="\'JetBrains Mono\',\'DejaVu Sans Mono\',Menlo,Consolas,monospace" role="img" aria-labelledby="t d">\n'
            f'<title id="t">BetterToBeOut: app icon and logo</title>\n<desc id="d">{about}</desc>\n<defs>{defs()}{clips}{extra}{parts}</defs>\n' + "\n".join(s) + "\n</svg>\n")


def main():
    for folder in (PNG, SHEET.parent):
        folder.mkdir(parents=True, exist_ok=True)
    colors = f"<defs>{defs()}</defs>"
    whole = background() + doorway() + monogram()
    SHEET.write_text(sheet())
    wide = svg(colors + logo(), (0, 0, *LOGO))
    (SHEET.parent / "logo_wordmark_bettertobeout.svg").write_text(wide)
    (ROOT / "icon.svg").write_text(svg(f'{colors}<clipPath id="cut"><path d="{squircle(0, 0, 1024)}"/></clipPath><g clip-path="url(#cut)">{whole}</g>', WHOLE, (256, 256)))
    k = 0.62 * 1600 / LOGO[0]
    todo = {
        "icon_1024.png": (svg(colors + whole, WHOLE), 1024),
        "adaptive_background.png": (svg(colors + background(), LAYER), 432),
        "adaptive_foreground.png": (svg(colors + doorway() + monogram(), LAYER), 432),
        "adaptive_monochrome.png": (svg(monochrome(), LAYER), 432),
        "splash.png": (svg(f'{colors}<g transform="translate({r(800 - LOGO[0] * k / 2)} {r(360 - LOGO[1] * k / 2)}) scale({k:.4f})">{logo()}</g>', (0, 0, 1600, 720)), 1600),
    }
    with tempfile.TemporaryDirectory() as tmp:
        asked = []
        for name, (code, size) in todo.items():
            (Path(tmp) / f"{name}.svg").write_text(code)
            asked += [str(Path(tmp) / f"{name}.svg"), str(PNG / name), str(size)]
        subprocess.run(["godot", "--headless", "--path", str(ROOT), "-s", "tools/svg_to_png.gd", "--", *asked], stdin=subprocess.DEVNULL, check=True, timeout=100)


main()
