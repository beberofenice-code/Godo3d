"""Draws the app icon: a burning lantern in a dark doorway. Run: python3 tools/build_icon.py"""
from PIL import Image, ImageDraw, ImageFilter

N = 1728  # four times 432, for smooth edges


def lantern(size):
    """The lantern alone, on nothing, inside the middle two thirds that every launcher shows."""
    im = Image.new("RGBA", (N, N))
    glow = Image.new("RGBA", (N, N))
    ImageDraw.Draw(glow).ellipse((470, 520, 1258, 1308), fill=(255, 176, 74, 150))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(120)))
    d = ImageDraw.Draw(im)
    iron, edge = (20, 24, 28, 255), (92, 104, 110, 255)
    d.arc((664, 420, 1064, 900), 180, 360, fill=edge, width=34)
    d.rounded_rectangle((640, 640, 1088, 730), 24, fill=iron, outline=edge, width=12)
    d.rounded_rectangle((672, 730, 1056, 1150), 30, fill=(255, 196, 107, 255))
    d.ellipse((790, 820, 938, 1130), fill=(255, 240, 205, 255))
    d.polygon([(864, 760), (930, 950), (798, 950)], fill=(255, 240, 205, 255))
    for x in (672, 1038):
        d.rectangle((x - 9, 730, x + 27, 1150), fill=iron)
    d.rounded_rectangle((620, 1150, 1108, 1260), 24, fill=iron, outline=edge, width=12)
    return im.resize((size, size), Image.LANCZOS)


def wall(size):
    im = Image.new("RGBA", (N, N), (11, 15, 19, 255))
    d = ImageDraw.Draw(im)
    d.rectangle((420, 230, 1308, N), fill=(22, 30, 35, 255), outline=(58, 72, 74, 255), width=26)
    d.rectangle((420, 1330, 1308, N), fill=(58, 42, 28, 255))
    return im.resize((size, size), Image.LANCZOS)


def white(im):
    out = Image.new("RGBA", im.size, (255, 255, 255, 0))
    out.putalpha(im.getchannel("A").point(lambda a: 255 if a > 200 else 0))
    return out


front, back = lantern(432), wall(432)
front.save("assets/icon/foreground.png")
back.save("assets/icon/background.png")
white(front).save("assets/icon/monochrome.png")
whole = back.copy()
whole.alpha_composite(front)
whole.crop((60, 60, 372, 372)).resize((192, 192), Image.LANCZOS).save("assets/icon/icon.png")
