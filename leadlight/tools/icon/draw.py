"""Draws the glass flower of the app icon: Android layers and splash into assets/icon, the store icon into store.

Needs Pillow, numpy, shapely and a Chromium, whose path goes in CHROME.
"""
import base64
import io
import math
import os
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from shapely.affinity import rotate, translate
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/icon"
CHROME = os.environ.get("CHROME", "/opt/pw-browsers/chromium")
LEAD, SHINE, RIM = "#141a24", "#8fa0b4", "#fff8e6"
RUBY, AMBER, EMBER = ("#f0363c", "#d11f45"), ("#ffd21f", "#ffae0a"), ("#ff6a2b", "#f0363c")
TEAL, BLUE, HEART = ("#19b8b4", "#0f8f9e"), ("#2b6cf0", "#3f8cff"), "#fff0b0"
MID = 512

# The single-colour layer is drawn white on black, and its brightness becomes its alpha.
mono = False
made = 0


def mix(a, b, t):
    a, b = ([int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in (a, b))
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def glass(d, tint, grain=.55, rim="#0a1030", dim=.3):
    global made
    if mono:
        return f'<path d="{d}" fill="#fff"/>'
    made += 1
    i = made
    return f'''<defs><linearGradient id="g{i}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{mix(tint, '#ffffff', .34)}"/>
<stop offset=".5" stop-color="{tint}"/><stop offset="1" stop-color="{mix(tint, '#0a1030', .26)}"/></linearGradient>
<clipPath id="c{i}"><path d="{d}"/></clipPath></defs><g clip-path="url(#c{i})"><path d="{d}" fill="url(#g{i})"/>
<use href="#grain" x="{-300 - i * 137 % 600}" y="{-300 - i * 211 % 600}" style="mix-blend-mode:soft-light" opacity="{grain}"/>
<path d="{d}" fill="none" stroke="{rim}" stroke-width="44" opacity="{dim}" filter="url(#soft)"/>
<path d="{d}" fill="none" stroke="#fff" stroke-width="10" opacity=".35" transform="translate(15 17)" filter="url(#fine)"/></g>'''


def lead(d, w=32):
    line = 'fill="none" stroke-linejoin="round" stroke-linecap="round"'
    s = f'<path d="{d}" {line} stroke="{"#000" if mono else LEAD}" stroke-width="{w}"/>'
    if not mono:
        s += f'<path d="{d}" {line} stroke="{SHINE}" stroke-width="{w * .16}" transform="translate({-w * .17} {-w * .17})" opacity=".75"/>'
    return s


def disc(r, x=0, y=0):
    return Point(MID + x, MID + y).buffer(r, 64)


# A quatrefoil with corners, as in Gothic tracery.
FOIL = unary_union([disc(178, 232), disc(178, -232), disc(178, 0, 232), disc(178, 0, -232), box(MID - 262, MID - 262, MID + 262, MID + 262)])


def path(shape):
    d = ""
    for g in getattr(shape, "geoms", [shape]):
        # Slivers left by the cutting are smaller than the lead.
        if g.geom_type == "Polygon" and g.area > 60:
            d += "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in list(g.exterior.coords)[:-1]) + " Z "
    return d


def petal(turn, start, end, width, belly=.55):
    """The two halves of a petal, cut along its rib."""
    bend = math.log(.5) / math.log(belly)
    edge = [(start + (end - start) * t / 24, width * math.sin(math.pi * (t / 24) ** bend) ** .85 if 0 < t < 24 else 0) for t in range(25)]
    return [rotate(translate(Polygon([(x, side * y) for x, y in edge]).buffer(0), MID, MID), -turn, origin=(MID, MID)) for side in (1, -1)]


def flower():
    pieces = []
    for i in range(8):
        a, b = math.radians(i * 45 + 22.5), math.radians(i * 45 + 67.5)
        far = [(MID + 900 * math.cos(k), MID + 900 * math.sin(k)) for k in (a, b)]
        pieces.append((Polygon([(MID, MID), *far]), BLUE[i % 2]))
    for first, start, end, width, belly, tints in ((45, 60, 356, 64, .5, TEAL), (0, 60, 392, 98, .55, RUBY), (45, 30, 196, 60, .55, EMBER), (0, 20, 235, 62, .55, AMBER)):
        for turn in range(first, 360, 90):
            pieces += zip(petal(turn, start, end, width, belly), tints)
    pieces.append((disc(62), HEART))
    s = ""
    for shape, tint in pieces:
        d = path(shape.intersection(FOIL))
        s += glass(d, tint, .6, dim=.22) + lead(d, 20)
    return s


def emblem(size, shaded=True):
    """The flower in its frame, scaled about the middle."""
    rim, edge = path(FOIL.buffer(26)), path(FOIL)
    line = 'fill="none" stroke-linejoin="round"'
    s = ""
    if shaded and not mono:
        s += f'<path d="{rim}" fill="#000820" stroke="#000820" stroke-width="40" opacity=".55" transform="translate(0 22)" filter="url(#far)"/>'
    s += f'<path d="{rim}" fill="{"#000" if mono else LEAD}"/>' + flower()
    if not mono:
        s += f'<circle cx="{MID}" cy="{MID}" r="215" fill="#ffd23c" opacity=".55" filter="url(#glow)" style="mix-blend-mode:soft-light"/>'
    s += f'<path d="{edge}" {line} stroke="{"#000" if mono else LEAD}" stroke-width="34"/><path d="{rim}" {line} stroke="{RIM}" stroke-width="22"/>'
    return f'<g transform="translate({MID * (1 - size)} {MID * (1 - size)}) scale({size})">{s}</g>'


def night():
    return f'''<defs><radialGradient id="night" cx=".5" cy=".45" r=".75"><stop offset="0" stop-color="#1c4a86"/><stop offset="1" stop-color="#07142e"/></radialGradient></defs>
<rect x="-256" y="-256" width="1536" height="1536" fill="url(#night)"/><circle cx="{MID}" cy="{MID}" r="420" fill="#58b7ff" opacity=".55" filter="url(#glow)"/>'''


def grain():
    g = np.asarray(Image.open(ROOT / "assets/glass/glass.png").convert("RGB"), float) / 255
    g = .5 + (g[..., 1] - g[..., 1].mean()) * .75 + (g[..., 0] - g[..., 0].mean()) * .35
    out = io.BytesIO()
    Image.fromarray((np.clip(g, 0, 1) * 255).astype("uint8")).save(out, "PNG")
    return base64.b64encode(out.getvalue()).decode()


def render(art, box=(0, 0, 1024)):
    x, y, side = box
    blur = "".join(f'<filter id="{n}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="{b}"/></filter>'
                   for n, b in (("fine", 3), ("soft", 14), ("far", 26), ("glow", 40)))
    page = f'''<body style="margin:0;background:{"#000" if mono else "transparent"}"><svg xmlns="http://www.w3.org/2000/svg"
viewBox="{x} {y} {side} {side}" width="1536" height="1536" style="display:block"><defs>{blur}
<image id="grain" href="data:image/png;base64,{GRAIN}" width="2400" height="2400"/></defs>{art}</svg>'''
    with tempfile.TemporaryDirectory() as d:
        (Path(d) / "a.html").write_text(page)
        subprocess.run([CHROME, "--headless", "--no-sandbox", "--hide-scrollbars", "--window-size=1536,1536", "--default-background-color=00000000",
                        f"--screenshot={d}/a.png", f"file://{d}/a.html"], check=True, capture_output=True, timeout=60)
        return Image.open(f"{d}/a.png").convert("RGBA")


def rounded(im, size, radius):
    mask = Image.new("L", (size * 4, size * 4))
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], radius * 4, fill=255)
    im = im.resize((size, size), Image.LANCZOS)
    im.putalpha(mask.resize((size, size), Image.LANCZOS))
    return im


def bloom(im):
    """Lets the brightest glass shine over its lead."""
    im = im.convert("RGB")
    return ImageChops.screen(im, im.filter(ImageFilter.GaussianBlur(34)).point(lambda v: int(max(0, v - 70) * .34)))


GRAIN = grain()
full = bloom(render(night() + emblem(1.09)))
full.resize((512, 512), Image.LANCZOS).save(ROOT / "store/icon-512.png")
rounded(full, 512, 96).save(OUT / "icon.png")
rounded(full, 192, 36).save(OUT / "android_192.png")
# A launcher shows the middle two thirds of a layer, often as a circle.
layer = (-256, -256, 1536)
render(night(), layer).convert("RGB").resize((432, 432), Image.LANCZOS).save(OUT / "android_background.png")
render(emblem(1.02), layer).resize((432, 432), Image.LANCZOS).save(OUT / "android_foreground.png")
render(emblem(1.0, False), layer).resize((512, 512), Image.LANCZOS).save(OUT / "splash.png")
mono = True
light = render(emblem(.94), layer).convert("L").resize((432, 432), Image.LANCZOS)
white = Image.new("RGBA", (432, 432), "white")
white.putalpha(light)
white.save(OUT / "android_monochrome.png")
