"""Draws the wren of the app icon: Android layers and splash into assets/icon, the store icon into store.

Needs Pillow, numpy and a Chromium, whose path goes in CHROME.
"""
import base64
import io
import math
import os
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/icon"
CHROME = os.environ.get("CHROME", "/opt/pw-browsers/chromium")
LEAD, SHINE = "#141a24", "#8fa0b4"
BLUE, TEAL, LIME, RED, IVORY, ORANGE = "#2563e0", "#14b1b7", "#7fd23a", "#f0363c", "#fff3d8", "#ff8a1f"
SUN = "#ffd84a", "#ffb01f"

BODY = "M 296 424 C 350 276 490 196 640 212 C 796 232 866 356 860 500 C 850 734 704 884 500 884 C 300 884 178 764 184 604 C 188 524 236 476 296 424 Z"
TAIL = "M 296 424 L 92 352 L 66 506 L 190 580 Z"
TAIL_TIP = "M 296 424 L 196 186 L 92 352 Z"
BEAK = "M 842 384 C 890 400 940 430 978 470 C 940 505 895 530 850 540 C 866 490 864 434 842 384 Z"
CAP = "M 200 430 L 296 424 C 410 486 520 440 588 344 C 640 286 740 268 900 330 L 900 120 L 200 120 Z"
FACE = "M 532 408 C 556 388 574 366 588 344 C 640 286 740 268 900 330 L 900 590 C 780 650 590 620 532 408 Z"
BREAST = "M 532 408 C 590 620 780 650 900 590 L 900 800 L 480 960 C 650 830 640 580 532 408 Z"
BACK = "M 100 424 L 296 424 C 380 470 460 458 532 408 C 640 580 650 830 480 960 L 100 960 Z"
WING = "M 456 540 C 552 548 584 640 532 716 C 470 800 340 790 244 704 C 286 690 296 656 318 610 C 346 560 392 534 456 540 Z"
FEATHER = "M 244 704 C 340 724 452 700 552 610"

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


def shade(d):
    if mono:
        return ""
    return f'<path d="{d}" fill="#3a1200" stroke="#3a1200" stroke-width="30" stroke-linejoin="round" transform="translate(16 30)" opacity=".35" filter="url(#far)"/>'


def within(d, name, inner):
    return f'<defs><clipPath id="{name}"><path d="{d}"/></clipPath></defs><g clip-path="url(#{name})">{inner}</g>'


def wren(shaded=True):
    ink = "#000" if mono else LEAD
    s = shade(BODY) + shade(TAIL) + shade(TAIL_TIP) if shaded else ""
    s += glass(TAIL, TEAL) + glass(TAIL_TIP, BLUE) + lead(TAIL, 34) + lead(TAIL_TIP, 34)
    s += glass(BEAK, ORANGE, .3) + f'<path d="M 860 462 L 970 470" stroke="{ink}" stroke-width="14"/>' + lead(BEAK)
    s += within(BODY, "body", glass(BACK, BLUE) + glass(CAP, TEAL) + glass(BREAST, RED) + glass(FACE, IVORY, .25))
    s += glass(WING, TEAL) + within(WING, "wing", glass(FEATHER + " L 640 480 L 200 480 Z", LIME) + lead(FEATHER, 28))
    s += within(BODY, "lines", lead(CAP) + lead(FACE) + lead(BREAST)) + lead(WING) + lead(BODY, 42)
    s += f'<circle cx="716" cy="446" r="76" fill="{ink}"/><circle cx="742" cy="418" r="28" fill="#fff"/>'
    return s if mono else s + '<circle cx="694" cy="478" r="13" fill="#fff" opacity=".85"/>'


def sun():
    x, y, r = 520, 560, 1300
    at = lambda a: f"{x + r * math.cos(math.radians(a)):.0f} {y - r * math.sin(math.radians(a)):.0f}"
    turns = range(14, 374, 36)
    s = "".join(glass(f"M {x} {y} L {at(a)} L {at(a + 36)} Z", SUN[i % 2], .4, "#d06a00", .4) for i, a in enumerate(turns))
    s += "".join(f'<path d="M {x} {y} L {at(a)}" stroke="#a34f06" stroke-width="18"/>' for a in turns)
    return s + f'<circle cx="{x}" cy="{y}" r="380" fill="#fff6c0" opacity=".55" filter="url(#glow)"/>'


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


GRAIN = grain()
full = render(sun() + wren())
full.convert("RGB").resize((512, 512), Image.LANCZOS).save(ROOT / "store/icon-512.png")
rounded(full, 512, 96).save(OUT / "icon.png")
rounded(full, 192, 36).save(OUT / "android_192.png")
# A launcher shows the middle two thirds of a layer, often as a circle.
layer, small = (-256, -256, 1536), 'transform="translate(56 50) scale(.89)"'
render(sun(), layer).convert("RGB").resize((432, 432), Image.LANCZOS).save(OUT / "android_background.png")
render(f"<g {small}>{wren()}</g>", layer).resize((432, 432), Image.LANCZOS).save(OUT / "android_foreground.png")
render(wren(False), (-256, -256, 1536)).resize((512, 512), Image.LANCZOS).save(OUT / "splash.png")
mono = True
light = render(f"<g {small}>{wren()}</g>", layer).convert("L").resize((432, 432), Image.LANCZOS)
white = Image.new("RGBA", (432, 432), "white")
white.putalpha(light)
white.save(OUT / "android_monochrome.png")
