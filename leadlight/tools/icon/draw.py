"""Draws the app icon, the Android adaptive layers and the splash mark into assets/icon."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/icon"
STONE, LEAD, SHINE = "#1d2329", "#0c0f12", "#6d7b87"
RUBY, SAPPHIRE, AMBER, TEAL = "#c23545", "#2f63bd", "#f2a93b", "#2aa5ab"
# A five by five pane cut into four pieces.
PIECES = [(RUBY, [(0, 0), (3, 0), (3, 2), (0, 2)]),
          (AMBER, [(3, 0), (5, 0), (5, 3), (3, 3)]),
          (TEAL, [(0, 2), (2, 2), (2, 5), (0, 5)]),
          (SAPPHIRE, [(2, 2), (3, 2), (3, 3), (5, 3), (5, 5), (2, 5)])]


def pane(size, extent, mono=False):
    s = 4
    im = Image.new("RGBA", (size * s, size * s))
    d = ImageDraw.Draw(im)
    u = extent * s / 5
    o = (size - extent) * s / 2
    at = lambda p: (o + p[0] * u, o + p[1] * u)
    if mono:
        # Launchers tint this layer, so the lead is cut out of a solid pane.
        for _, pts in PIECES:
            d.polygon([at(p) for p in pts], fill="white")
        ink = (0, 0, 0, 0)
    else:
        d.rounded_rectangle([o - u * .26, o - u * .26, o + u * 5.26, o + u * 5.26], u * .16, fill=LEAD)
        for c, pts in PIECES:
            d.polygon([at(p) for p in pts], fill=c)
        ink = LEAD
    w = int(u * .3)
    for _, pts in PIECES:
        for a, b in zip(pts, pts[1:] + pts[:1]):
            if a[0] == b[0] in (0, 5) or a[1] == b[1] in (0, 5):
                continue
            d.line([at(a), at(b)], fill=ink, width=w)
            for p in (a, b):
                x, y = at(p)
                d.ellipse([x - w * .5, y - w * .5, x + w * .5, y + w * .5], fill=ink)
            if not mono:
                d.line([at(a), at(b)], fill=SHINE, width=max(1, int(u * .045)))
    return im.resize((size, size), Image.LANCZOS)


def on_stone(size, extent, radius):
    im = Image.new("RGBA", (size * 4, size * 4))
    ImageDraw.Draw(im).rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], radius * 4, fill=STONE)
    im = im.resize((size, size), Image.LANCZOS)
    im.alpha_composite(pane(size, extent))
    return im


OUT.mkdir(parents=True, exist_ok=True)
on_stone(512, 330, 96).save(OUT / "icon.png")
on_stone(192, 124, 36).save(OUT / "android_192.png")
pane(432, 184).save(OUT / "android_foreground.png")
Image.new("RGB", (432, 432), STONE).save(OUT / "android_background.png")
pane(432, 184, mono=True).save(OUT / "android_monochrome.png")
pane(512, 300).save(OUT / "splash.png")
