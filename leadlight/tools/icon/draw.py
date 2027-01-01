"""Draws the glass flower of the app icon: Android layers and splash into assets/icon, the store icon into store.

Glass and lead follow assets/shaders/glass.gdshader with the texture and colours of the puzzle, so a change there belongs here too.
Needs Pillow, numpy, scipy and shapely.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from shapely.affinity import rotate, translate
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/icon"
MID = 512
CELL = 140.0  # size of a cell of the puzzle, which sets how large the chips in the glass are
LEAD, FRAME, RIM = 10.0, 15.0, 11.0  # half widths
IVORY = (1.0, 0.97, 0.90)
LIGHT = 1.12
FALL = np.array([0.6, 0.8])


def tint(c):
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255


RUBY, SAPPHIRE, AMBER, TEAL, AMETHYST, HEART = map(tint, ("c23545", "2f63bd", "e59b2b", "2aa5ab", "7f4fb0", "f6dc9a"))
GRAIN = np.asarray(Image.open(ROOT / "assets/glass/glass.png").convert("RGB"), float) / 255


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


def disc(r, x=0, y=0):
    return Point(MID + x, MID + y).buffer(r, 64)


# A quatrefoil with corners, as in Gothic tracery.
FOIL = unary_union([disc(178, 232), disc(178, -232), disc(178, 0, 232), disc(178, 0, -232), box(MID - 262, MID - 262, MID + 262, MID + 262)])


def petal(turn, start, end, width, belly=.55, ribbed=True):
    """A petal, cut along its rib or in one piece."""
    bend = math.log(.5) / math.log(belly)
    edge = [(start + (end - start) * t / 32, width * math.sin(math.pi * (t / 32) ** bend) ** .85 if 0 < t < 32 else 0) for t in range(33)]
    halves = [Polygon([(x, side * y) for x, y in edge]).buffer(0) for side in (1, -1)]
    shapes = halves if ribbed else [unary_union([h.buffer(.01) for h in halves])]
    return [rotate(translate(h, MID, MID), -turn, origin=(MID, MID)) for h in shapes]


def pieces():
    """Every piece of glass with its colour, cut by the pieces that lie on it."""
    stack = []
    for i in range(8):
        a, b = math.radians(i * 45 + 22.5), math.radians(i * 45 + 67.5)
        far = [(MID + 900 * math.cos(k), MID + 900 * math.sin(k)) for k in (a, b)]
        stack.append((Polygon([(MID, MID), *far]), SAPPHIRE))
    for first, start, end, width, belly, colour, ribbed in PETALS:
        for turn in range(first, 360, 90):
            stack += [(p, colour) for p in petal(turn, start, end, width, belly, ribbed)]
    stack.append((disc(66), HEART))
    out, above = [], Polygon()
    for shape, colour in reversed(stack):
        seen = shape.intersection(FOIL).difference(above)
        above = unary_union([above, shape])
        out += [(g, colour) for g in getattr(seen, "geoms", [seen]) if g.geom_type == "Polygon" and g.buffer(-LEAD).area > 250]
    return out


PETALS = ((45, 60, 356, 70, .5, TEAL, True), (0, 60, 392, 104, .55, RUBY, True), (45, 30, 200, 62, .55, AMETHYST, False), (0, 20, 240, 64, .55, AMBER, False))


def along(shapes):
    """Points close together on the outlines, each with the way its line runs."""
    out = []
    for s in shapes:
        q = np.array(s.exterior.coords)
        for a, b in zip(q[:-1], q[1:]):
            long = np.hypot(*(b - a))
            if long > 1e-6:
                n = max(1, math.ceil(long))
                out.append(np.concatenate([a + (b - a) * (np.arange(n)[:, None] + .5) / n, np.repeat([(b - a) / n], n, 0)], 1))
    return np.concatenate(out)


def texture(u, v, channel):
    size = GRAIN.shape[0]
    return map_coordinates(GRAIN[..., channel], [(v * size) % size, (u * size) % size], order=1, mode="grid-wrap")


def sheet(p, seed):
    """Chips and waves of the glass at p, in cells."""
    tilt = (seed - .5) * .5
    gu = (p[..., 0] - p[..., 1] * tilt) * .155 + seed * 3.7
    gv = (p[..., 1] + p[..., 0] * tilt) * .155 + seed * 7.1
    chips, waves = texture(gu, gv, 1) - .5, texture(gu, gv, 2) - .5
    under = texture(gv * .63 + .37, gu * .63 + .37, 1) - .5
    return chips * .36 + waves * .62 + under * .2, under


def through(colour, p, rng):
    """One piece as the shader draws it, from the part of the sheet that shows its chips best."""
    def worth(seed):
        tone = sheet(p[::7], seed)[0]
        return tone.std() - 2 * abs(tone.mean() - .05)
    seed = max(rng.uniform(size=24), key=worth)
    tone, under = sheet(p, seed)
    c = colour + (colour[[1, 2, 0]] - colour[[2, 0, 1]]) * (under * .16)[..., None]
    grey = (c @ [.3, .59, .11])[..., None]
    c = mix(c, grey, (np.clip(-tone, 0, .5) * .5)[..., None])
    c = c * (1 + tone)[..., None]
    return mix(c, np.array([1, .98, .92]), (np.clip(tone, 0, 1) * .4)[..., None]) * (.97 + .08 * seed)


def metal(away, k, half):
    """Steel between two ink lines, with one bright streak on the side of the light. k goes from 0 in the middle to 1 at the edge."""
    ink = np.clip(1.9 / half, .2, .5)
    t = -(away @ [.92, 1.0]) * k / (1 - ink)
    low, middle, high, edge = np.array([[.08, .10, .17], [.21, .27, .37], [.66, .74, .82], [.03, .03, .06]])
    c = mix(low, middle, smooth(-.75, .15, t)[..., None])
    c = mix(c, high, (smooth(.02, .34, t) * (1 - smooth(.62, .95, t)))[..., None])
    return mix(c, edge, smooth(1 - ink - .6 / half, 1 - ink + .6 / half, k)[..., None])


def nearest(points, at):
    flat = at.reshape(-1, 2)
    i = cKDTree(points[:, :2]).query(flat, workers=-1)[1]
    off, run = flat - points[i, :2], points[i, 2:]
    off -= run * np.clip((off * run).sum(1) / (run * run).sum(1), -.5, .5)[:, None]
    d = np.hypot(*off.T)
    way = off / np.maximum(d, 1e-6)[:, None]
    return d.reshape(at.shape[:2]), way.reshape(at.shape)


def mask(shape, place, side):
    im = Image.new("L", (side * 3, side * 3))
    for g in getattr(shape, "geoms", [shape]):
        ImageDraw.Draw(im).polygon([tuple(place(np.array(q)) * 3) for q in g.exterior.coords], fill=255)
    return np.asarray(im.resize((side, side), Image.BOX), float) / 255


def emblem(size, corner=0.0, span=1024.0, side=1536, shaded=True, mono=False):
    """The flower in its frame as premultiplied colour and alpha. The picture shows a square of the sheet."""
    scale = side / span * size  # pixels to a unit of the drawing
    shift = MID - (MID - corner) / size
    y, x = np.mgrid[:side, :side] + .5
    at = np.stack([x, y], -1) / scale + shift
    place = lambda q: (q - shift) * scale
    glass = pieces()
    d, away = nearest(along([g for g, _ in glass]), at)
    fd, faway = nearest(along([FOIL.buffer(4)]), at)
    inside = mask(FOIL, place, side)
    cover = np.clip((LEAD - d) * scale + .5, 0, 1) * (inside > 0)
    fcover = np.clip((FRAME - fd) * scale + .5, 0, 1)
    if mono:
        alpha = inside * (1 - cover) * (1 - fcover)
        ring = np.clip((RIM - np.abs(nearest(along([FOIL.buffer(4 + FRAME + RIM + 5)]), at)[0])) * scale + .5, 0, 1)
        return None, np.maximum(alpha, ring)
    rgb = np.zeros((side, side, 3))
    rng = np.random.default_rng(3)
    for g, colour in glass:
        m = mask(g.buffer(2), place, side) > 0
        rgb[m] = through(colour, at[m] / CELL, rng)
    gap = np.minimum(d - LEAD - .055 * CELL * (away @ FALL), fd - FRAME - .055 * CELL * (faway @ FALL)) / CELL
    rgb *= mix(np.array([.52, .48, .58]), 1.0, smooth(-.02, .034, gap)[..., None])
    rgb *= (LIGHT + .13 * smooth(.03, .1, gap) * (1 - smooth(.1, .26, gap)))[..., None]
    rgb = mix(rgb, metal(away, np.clip(d / LEAD, 0, 1), LEAD), cover[..., None])
    rim = mask(FOIL.buffer(4 + FRAME + 2 * RIM), place, side)
    body = mask(FOIL.buffer(4), place, side)
    rgb = mix(np.array(IVORY) * (1 - .1 * smooth(-.2, .9, faway @ FALL))[..., None], rgb, body[..., None])
    rgb = mix(rgb, metal(faway, np.clip(fd / FRAME, 0, 1), FRAME), fcover[..., None])
    alpha = np.maximum(rim, fcover)
    rgb = np.clip(rgb, 0, 1) * alpha[..., None]
    if shaded:
        fallen = gaussian_filter(np.roll(rim, (int(20 * scale), int(12 * scale)), (0, 1)), 16 * scale) * .6
        rgb += np.array([0, .03, .10]) * (fallen * (1 - alpha))[..., None]
        alpha = alpha + fallen * (1 - alpha)
    return rgb, alpha


def night(corner=0.0, span=1024.0, side=1536):
    y, x = (np.mgrid[:side, :side] + .5) * span / side + corner
    r = np.hypot(x - MID, y - 470)
    c = mix(tint("2a68a8"), tint("07142e"), smooth(60, 800, r)[..., None])
    return c + np.random.default_rng(1).uniform(-.004, .004, c.shape)  # against bands


def picture(rgb, alpha=None):
    if alpha is None:
        return Image.fromarray((np.clip(rgb, 0, 1) * 255).round().astype("uint8"))
    full = np.concatenate([rgb / np.maximum(alpha, 1e-4)[..., None], alpha[..., None]], -1)
    return Image.fromarray((np.clip(full, 0, 1) * 255).round().astype("uint8"), "RGBA")


def rounded(im, size, radius):
    shape = Image.new("L", (size * 4, size * 4))
    ImageDraw.Draw(shape).rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], radius * 4, fill=255)
    im = im.resize((size, size), Image.LANCZOS).convert("RGBA")
    im.putalpha(shape.resize((size, size), Image.LANCZOS))
    return im


if __name__ == "__main__":
    rgb, alpha = emblem(1.07)
    full = picture(rgb + night() * (1 - alpha)[..., None])
    full.resize((512, 512), Image.LANCZOS).save(ROOT / "store/icon-512.png")
    rounded(full, 512, 96).save(OUT / "icon.png")
    rounded(full, 192, 36).save(OUT / "android_192.png")
    # A launcher shows the middle two thirds of a layer, often as a circle.
    layer = {"corner": -256.0, "span": 1536.0}
    picture(night(**layer)).resize((432, 432), Image.LANCZOS).save(OUT / "android_background.png")
    picture(*emblem(1.0, **layer)).resize((432, 432), Image.LANCZOS).save(OUT / "android_foreground.png")
    picture(*emblem(1.0, shaded=False, **layer)).resize((512, 512), Image.LANCZOS).save(OUT / "splash.png")
    light = emblem(.94, mono=True, **layer)[1]
    picture(np.ones((*light.shape, 3)) * light[..., None], light).resize((432, 432), Image.LANCZOS).save(OUT / "android_monochrome.png")
