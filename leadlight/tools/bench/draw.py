"""Draws the glass texture, the wood, the paper grain and the props on the bench.

Every prop is a stack of small height maps lit from the top left, so all of them share the
light that the lead and the paper use. Run: python3 tools/bench/draw.py  (needs numpy, Pillow)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2] / "assets"
LIGHT = np.array([-0.46, -0.62, 0.64])
LIGHT = LIGHT / np.linalg.norm(LIGHT)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def unit(a):
    return (a - a.min()) / (a.max() - a.min())


def noise(shape, fx, fy, seed, power=1.0):
    """Tileable noise: random waves up to fx by fy cycles across the picture."""
    rng = np.random.default_rng(seed)
    h, w = shape
    y = np.fft.fftfreq(h) * h
    x = np.fft.rfftfreq(w) * w
    r = np.hypot(x[None] / fx, y[:, None] / fy)
    s = np.exp(-r ** 2) * np.where(r > 0, 1 / np.maximum(r, 0.15) ** power, 0)
    f = np.fft.irfft2(s * np.exp(2j * np.pi * rng.random((h, w // 2 + 1))), s=shape)
    return f / f.std()


def warp(a, dx, dy):
    h, w = a.shape
    y, x = np.mgrid[0:h, 0:w].astype(float)
    x, y = x + dx, y + dy
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - x0, y - y0
    g = lambda i, j: a[j % h, i % w]
    return (g(x0, y0) * (1 - u) + g(x0 + 1, y0) * u) * (1 - v) + (g(x0, y0 + 1) * (1 - u) + g(x0 + 1, y0 + 1) * u) * v


def blur(a, r):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r))) / 255


def save(a, name):
    a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(ROOT / name, optimize=True)


def glass():
    """Red: streaks. Green: tone of a facet. Blue: ridges between facets. Alpha: bubbles."""
    n = 512
    s = noise((n, n), 5, 26, 1, 0.6)
    s = warp(s, noise((n, n), 3, 3, 2) * 16, noise((n, n), 3, 3, 3) * 15)
    s = 0.5 + 0.21 * s + 0.05 * noise((n, n), 40, 60, 4, 0.2)
    rng = np.random.default_rng(12)
    pts = rng.random((46, 2)) * n
    y, x = np.mgrid[0:n, 0:n].astype(float)
    x = x + noise((n, n), 4, 4, 5) * 3
    d = []
    for px, py in pts:
        dx = (x - px + n / 2) % n - n / 2
        dy = (y - py + n / 2) % n - n / 2
        d.append(np.hypot(dx * 0.82 + dy * 0.2, dy * 1.15 - dx * 0.12))
    d = np.array(d)
    order = np.argsort(d, axis=0)
    near, far = np.take_along_axis(d, order[:1], 0)[0], np.take_along_axis(d, order[1:2], 0)[0]
    who = order[0]
    lean = rng.random(len(pts)) * np.pi * 2
    rx = (x - pts[who, 0] + n / 2) % n - n / 2
    ry = (y - pts[who, 1] + n / 2) % n - n / 2
    tone = rng.permutation(len(pts))[who] / (len(pts) - 1)
    tone = 0.16 + 0.68 * tone + (rx * np.cos(lean[who]) + ry * np.sin(lean[who])) / 330
    ridge = np.exp(-((far - near) / 5.0) ** 2) * (0.45 + 0.55 * rng.random(len(pts))[who])
    seeds = np.zeros((n, n))
    for _ in range(46):
        bx, by, r = rng.random() * n, rng.random() * n, 0.9 + rng.random() ** 3 * 2.0
        dx = (np.arange(n)[None] - bx + n / 2) % n - n / 2
        dy = (np.arange(n)[:, None] - by + n / 2) % n - n / 2
        q = np.hypot(dx * 0.75, dy) / r
        seeds = np.maximum(seeds, np.exp(-((q - 0.8) * 3) ** 2) * np.where(dx + dy < 0, 1, 0.45))
    save(np.dstack([s, tone, ridge, 0.4 + 0.6 * seeds]), "glass/glass.png")


def paper():
    n = 256
    f = 0.6 * noise((n, n), 70, 70, 21, 0.2) + 0.45 * noise((n, n), 22, 40, 22, 0.4) + 0.5 * noise((n, n), 4, 4, 23)
    specks = noise((n, n), 60, 60, 24, 0.0)
    save(0.955 + 0.017 * f - 0.05 * (specks > 3.0), "bench/paper.png")


def wood():
    h, w = 512, 1024
    y = np.arange(h)[:, None] / h * np.ones((1, w))
    bend = noise((h, w), 2, 3, 31) * 0.16 + noise((h, w), 5, 8, 32) * 0.045
    rings = 0.5 + 0.5 * np.sin(2 * np.pi * (11 * y + bend * 5))
    fibre = noise((h, w), 9, 190, 33, 0.25)
    pores = np.clip(noise((h, w), 40, 240, 34, 0.0) - 1.1, 0, 2)
    grain = 0.52 + 0.21 * (rings ** 2.2 - 0.38) + 0.045 * fibre - 0.12 * pores
    out = np.zeros((h, w))
    rng = np.random.default_rng(5)
    planks = 4
    ph = h // planks
    for k in range(planks):
        part = np.roll(grain, int(rng.random() * w), axis=1)[k * ph:(k + 1) * ph]
        if k % 2:
            part = part[:, ::-1]
        part = part + [0.03, -0.035, 0.0, -0.015][k]
        t = np.arange(ph)
        edge = np.minimum(t, ph - 1 - t)
        lip = np.where(t < 5, 0.10 * (1 - t / 5), 0) - np.where(ph - 1 - t < 5, 0.10 * (1 - (ph - 1 - t) / 5), 0)
        seam = np.where(edge < 2, 0.24, 1.0)
        out[k * ph:(k + 1) * ph] = (part + lip[:, None]) * seam[:, None]
    # Marks a cutting wheel leaves behind.
    yy, xx = np.mgrid[0:h, 0:w]
    for _ in range(26):
        a, cx, cy, ln = rng.normal(0.35, 0.5), rng.random() * w, rng.random() * h, 30 + rng.random() * 120
        dx, dy = (xx - cx + w / 2) % w - w / 2, (yy - cy + h / 2) % h - h / 2
        u, v = dx * np.cos(a) + dy * np.sin(a), dy * np.cos(a) - dx * np.sin(a)
        fade = np.clip(1 - np.abs(u) / ln, 0, 1) ** 0.5
        out += fade * (0.07 * np.exp(-((v - 1.2) / 0.8) ** 2) - 0.12 * np.exp(-(v / 0.8) ** 2))
    save(out, "bench/wood.png")


class Prop:
    """A picture built from lit height maps. Sizes are in canvas units, drawn at 3 pixels each."""
    S = 3

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.y, self.x = np.mgrid[0:h * self.S, 0:w * self.S].astype(float) / self.S
        self.rgb = np.zeros((h * self.S, w * self.S, 3))
        self.a = np.zeros((h * self.S, w * self.S))
        self.fall = np.zeros_like(self.a)
        self.tint = np.zeros_like(self.rgb)

    def add(self, mask, height, colour, gloss=0.3, lift=4.0, alpha=1.0, tint=None):
        gy, gx = np.gradient(height, 1 / self.S)
        nz = 1 / np.sqrt(1 + gx ** 2 + gy ** 2)
        lit = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1)
        halfway = LIGHT + np.array([0, 0, 1])
        halfway = halfway / np.linalg.norm(halfway)
        spec = np.clip((-gx * halfway[0] - gy * halfway[1] + halfway[2]) * nz, 0, 1) ** 42
        c = np.broadcast_to(np.asarray(colour, float), self.rgb.shape)
        shade = c * (0.34 + 0.92 * lit)[..., None] + (gloss * spec)[..., None]
        off = int(lift * self.S)
        cast = blur(np.roll(mask, (off, int(off * 0.7)), (0, 1)), lift * self.S * 0.55)
        # On what is already there it darkens the paint, on the bench it becomes shadow.
        self.rgb *= (1 - 0.55 * cast * (1 - mask))[..., None]
        self.fall = np.maximum(self.fall, cast * (0.62 if tint is None else 0.5))
        if tint is not None:
            self.tint = np.maximum(self.tint, cast[..., None] * np.asarray(tint) * 0.55)
        m = (mask * alpha)[..., None]
        self.rgb = self.rgb * (1 - m) + shade * m
        self.a = self.a + mask * alpha * (1 - self.a)

    def edge(self, d):
        return np.clip(d * self.S + 0.5, 0, 1)

    def turn(self, cx, cy, deg):
        t = np.radians(deg)
        dx, dy = self.x - cx, self.y - cy
        return dx * np.cos(t) + dy * np.sin(t), dy * np.cos(t) - dx * np.sin(t)

    def rod(self, a, b, r0, r1, colour, gloss=0.4, lift=4.0, flat=1.0):
        a, b = np.array(a, float), np.array(b, float)
        v = b - a
        t = np.clip(((self.x - a[0]) * v[0] + (self.y - a[1]) * v[1]) / (v @ v), 0, 1)
        d = np.hypot(self.x - a[0] - t * v[0], self.y - a[1] - t * v[1])
        r = r0 + (r1 - r0) * t
        self.add(self.edge(r - d), np.sqrt(np.clip(r ** 2 - d ** 2, 0, None)) * flat, colour, gloss, lift)
        return t, d

    def box(self, cx, cy, w, h, deg, colour, gloss=0.3, lift=4.0, bevel=2.0, rise=1.0):
        u, v = self.turn(cx, cy, deg)
        d = np.minimum(w / 2 - np.abs(u), h / 2 - np.abs(v))
        self.add(self.edge(d), np.clip(d, 0, bevel) * rise, colour, gloss, lift)
        return u, v

    def poly(self, pts):
        """How far inside the outline each pixel is, below zero outside."""
        pts = np.array(pts, float)
        best = np.full(self.a.shape, 1e9)
        inside = np.zeros(self.a.shape, bool)
        for p, q in zip(pts, np.roll(pts, -1, 0)):
            v = q - p
            t = np.clip(((self.x - p[0]) * v[0] + (self.y - p[1]) * v[1]) / (v @ v), 0, 1)
            best = np.minimum(best, np.hypot(self.x - p[0] - t * v[0], self.y - p[1] - t * v[1]))
            hit = (p[1] > self.y) != (q[1] > self.y)
            if q[1] != p[1]:
                inside ^= hit & (self.x < (q[0] - p[0]) * (self.y - p[1]) / (q[1] - p[1]) + p[0])
        return np.where(inside, best, -best)

    def shard(self, pts, colour, seed):
        d = self.poly(pts)
        n = noise(self.a.shape, 3, 9, seed, 0.6)
        c = np.asarray(colour) * (0.82 + 0.13 * n)[..., None]
        rim = np.exp(-(d / 1.6) ** 2)
        c = c * (1 - 0.35 * np.exp(-((d - 4) / 2.4) ** 2))[..., None] + rim[..., None] * 0.55
        self.add(self.edge(d), np.clip(d, 0, 2.2) * 0.7 + 0.12 * n, c, 0.5, 3.4, 0.9, tint=colour)

    def save(self, name):
        a = self.a + self.fall * (1 - self.a)
        under = self.tint * self.fall[..., None]
        c = np.where(a[..., None] > 0, (self.rgb + under * (1 - self.a)[..., None]) / np.maximum(a, 1e-4)[..., None], 0)
        im = Image.fromarray((np.clip(np.dstack([c, a]), 0, 1) * 255).astype(np.uint8))
        im = im.resize((self.w * 2, self.h * 2), Image.LANCZOS)
        im.save(ROOT / "bench" / (name + ".png"), optimize=True)


RUBY, SAPPHIRE, AMBER, EMERALD, TEAL, ROSE = map(rgb, ["b52a3c", "2c5fc0", "e09a2c", "2c9560", "2aa0a8", "d87a9c"])
BRASS, STEEL, LEADEN, OAK, DARKWOOD = map(rgb, ["c79a45", "9aa4ab", "59646d", "a9764a", "6b4129"])


def grained(p, base, seed, deg=0):
    n = noise(p.a.shape, 4, 60, seed, 0.3) if deg == 0 else noise(p.a.shape, 60, 4, seed, 0.3)
    return base * (1 + 0.09 * n)[..., None]


def offcuts():
    p = Prop(230, 170)
    p.shard([(22, 96), (84, 34), (120, 62), (72, 130)], SAPPHIRE, 1)
    p.shard([(96, 104), (150, 22), (196, 50), (176, 98), (128, 124)], AMBER, 2)
    p.shard([(56, 118), (112, 88), (146, 134), (88, 150)], RUBY, 3)
    p.save("offcuts")


def slivers():
    p = Prop(150, 200)
    p.shard([(30, 24), (62, 14), (74, 116), (38, 104)], TEAL, 4)
    p.shard([(60, 84), (122, 58), (112, 122), (84, 176)], EMERALD, 5)
    p.shard([(20, 126), (62, 112), (52, 176)], ROSE, 6)
    p.save("slivers")


def coil():
    p = Prop(250, 210)
    t = np.linspace(0, 1, 330)
    ang = t * np.pi * 2 * 3.35 - 3.0
    r = 30 + 54 * t
    path = np.stack([98 + r * np.cos(ang), 98 + r * np.sin(ang)], 1)
    way = np.arctan2(*(path[-1] - path[-2])[::-1])
    for k in range(34):  # the loose end straightens as it leaves the coil
        way += 0.055 * (1 - k / 34)
        path = np.vstack([path, path[-1] + 3.4 * np.array([np.cos(way), np.sin(way)])])
    best = np.full(p.a.shape, 1e9)
    for a, b in zip(path[:-1], path[1:]):
        v = b - a
        s = np.clip(((p.x - a[0]) * v[0] + (p.y - a[1]) * v[1]) / max(v @ v, 1e-9), 0, 1)
        best = np.minimum(best, np.hypot(p.x - a[0] - s * v[0], p.y - a[1] - s * v[1]))
    # Lead came is an H from the end: two flat lips with a groove between them.
    high = np.sqrt(np.clip(7.2 ** 2 - best ** 2, 0, None)) * 0.8 - 2.6 * np.exp(-(best / 1.7) ** 2)
    p.add(p.edge(7.2 - best), high, LEADEN * 1.15, 0.45, 4)
    p.save("coil")


def cutter():
    p = Prop(70, 260)
    p.rod((34, 28), (34, 62), 3.5, 5, STEEL, 0.8)
    p.rod((34, 22), (34, 24), 8, 8, STEEL * 1.1, 0.9, 3, 0.5)
    p.rod((34, 62), (34, 84), 9, 9.5, BRASS, 0.8)
    for y in (66, 73, 80):
        p.rod((25, y), (43, y), 1.4, 1.4, BRASS * 0.7, 0.3, 1)
    p.rod((34, 92), (34, 214), 8.5, 13, grained(p, OAK, 7, 90), 0.35)
    p.rod((34, 224), (34, 226), 10, 10, BRASS, 0.8)
    p.save("cutter")


def iron():
    p = Prop(78, 300)
    p.rod((38, 26), (38, 60), 5, 9, rgb("a8643f"), 0.7)
    p.rod((38, 60), (38, 74), 11, 11, STEEL * 0.8, 0.6)
    p.rod((38, 74), (38, 160), 4.6, 4.6, STEEL * 0.72, 0.6)
    p.rod((38, 164), (38, 176), 12, 13, BRASS * 0.8, 0.7)
    p.rod((38, 182), (38, 262), 12, 15, grained(p, DARKWOOD, 8, 90), 0.4)
    p.save("iron")


def pencil():
    p = Prop(230, 60)
    u, v = p.turn(112, 28, 4)
    along = np.clip((u + 96) / 192, 0, 1)
    half = np.where(u > 66, np.clip(7 * (92 - u) / 26, 0, 7), 7.0)
    d = np.minimum(np.minimum(half - np.abs(v), u + 92), 200)
    facet = 4.2 - np.maximum(np.abs(v) - 2.6, 0) * 0.95
    c = np.where((u > 66)[..., None], rgb("d9b480"), rgb("35586e"))
    c = np.where((u > 85)[..., None], rgb("33353a"), c)
    c = np.where(((u < -74) & (u > -80))[..., None], BRASS, c)
    p.add(p.edge(d), facet + along * 0.01, c, 0.45, 3.2)
    p.save("pencil")


def nails():
    p = Prop(150, 120)
    for x, y, deg in [(48, 40, 28), (84, 64, -36), (58, 84, 8), (106, 40, 80)]:
        t = np.radians(deg)
        a = (x - 26 * np.cos(t), y - 26 * np.sin(t))
        b = (x + 26 * np.cos(t), y + 26 * np.sin(t))
        p.rod(a, b, 3.4, 0.8, STEEL * 0.85, 0.8, 2.6)
        p.box(a[0], a[1], 5, 13, deg, STEEL * 0.95, 0.7, 2.6, 1.6)
    p.save("nails")


def leaf_on(p, cx, cy, deg, length, wide, colour, seed):
    u, v = p.turn(cx, cy, deg)
    t = np.clip(u / length + 0.5, 0, 1)
    half = wide * np.sin(np.pi * t ** 0.8) ** 0.9 * (1 + 0.05 * np.sin(t * 60))
    d = np.where((u > -length / 2) & (u < length / 2), half - np.abs(v), -5)
    curl = 5 * (np.abs(v) / wide) ** 1.4 + 2 * np.sin(t * 4)
    vein = np.exp(-(v / 0.9) ** 2) + 0.5 * np.exp(-(((u - np.abs(v) * 1.1) % 9 - 4.5) / 0.9) ** 2)
    c = np.asarray(colour) * (1 + 0.07 * noise(p.a.shape, 9, 9, seed))[..., None]
    c = c * (1 - 0.22 * vein)[..., None]
    p.add(p.edge(d), curl, c, 0.12, 3)
    s = np.radians(deg)
    tip = (cx - np.cos(s) * length * 0.5, cy - np.sin(s) * length * 0.5)
    p.rod(tip, (tip[0] - np.cos(s) * 16, tip[1] - np.sin(s) * 16), 1.4, 1.8, np.asarray(colour) * 0.6, 0.1, 2.5)


def leaves():
    p = Prop(200, 170)
    leaf_on(p, 74, 74, -24, 96, 25, rgb("a8642c"), 41)
    leaf_on(p, 126, 104, 38, 88, 22, rgb("7f7a35"), 42)
    p.rod((66, 128), (84, 134), 11, 8, rgb("a87b45"), 0.5, 3)
    p.rod((58, 125), (62, 126.5), 12, 12, rgb("6d5233"), 0.1, 3, 0.7)
    p.save("leaves")


def rose():
    p = Prop(200, 190)
    leaf_on(p, 128, 122, 32, 84, 20, rgb("4d6b3c"), 43)
    leaf_on(p, 56, 126, 140, 62, 16, rgb("5a7741"), 44)
    for k in range(17):
        t = k * 2.4
        r = 40 * (1 - k / 17) ** 0.8
        size = 25 * (1 - k / 22)
        cx, cy = 92 + r * np.cos(t), 80 + r * np.sin(t)
        u, v = p.turn(cx, cy, np.degrees(t))
        q = np.hypot(u / 0.78, v) / size
        c = rgb("c4566f") * (0.78 + 0.32 * (k / 17)) * (1 - 0.25 * np.clip(-u / size, 0, 1))[..., None]
        p.add(p.edge((1 - q) * size * 0.8), 9 * np.clip(q, 0, 1) ** 3 + u * 0.08, c, 0.08, 1.8)
    p.save("rose")


def petals():
    p = Prop(170, 120)
    for i, (x, y, deg) in enumerate([(42, 48, 20), (92, 36, -50), (120, 78, 110), (66, 86, 200)]):
        u, v = p.turn(x, y, deg)
        q = np.hypot(u / 1.15, v * (1 + 0.25 * u / 20)) / 17
        p.add(p.edge((1 - q) * 15), 6 * np.clip(q, 0, 1) ** 2.4, rgb("cf6a80") * (0.9 + 0.05 * i), 0.1, 2)
    p.save("petals")


def stones():
    p = Prop(200, 150)
    for i, (x, y, a, b, deg, c) in enumerate([(66, 74, 40, 29, -14, "78838a"), (128, 62, 29, 23, 24, "9a9184"),
                                              (112, 106, 19, 15, 0, "5e6a72"), (156, 98, 14, 11, 40, "b3a48d")]):
        u, v = p.turn(x, y, deg)
        q = np.hypot(u / a, v / b) * (1 + 0.035 * noise(p.a.shape, 4, 4, 50 + i))
        speck = 1 + 0.07 * noise(p.a.shape, 40, 40, 60 + i, 0.2) + 0.05 * np.sin(v * 0.7 + u * 0.1)
        p.add(p.edge((1 - q) * b), np.sqrt(np.clip(1 - q ** 2, 0, None)) * b * 0.62, rgb(c) * speck[..., None], 0.18, 4.5)
    p.save("stones")


def feather():
    p = Prop(90, 250)
    x0 = 44 + 12 * np.sin((p.y - 30) / 190 * 2.2)
    t = np.clip((p.y - 26) / 150, 0, 1)
    half = 21 * np.sin(np.pi * np.clip(t, 0.0, 1) ** 0.62) ** 0.7
    u = p.x - x0
    barb = np.sin((p.y + np.abs(u) * 1.5) * 1.9)
    split = np.where((np.abs((p.y + np.abs(u) * 1.5) - 118) < 3) & (u > 4), 1, 0)
    d = np.where((p.y > 26) & (p.y < 176), half - np.abs(u), -5) - split * 30
    c = np.where((np.sin(p.y * 0.17 + np.abs(u) * 0.24) > 0.35)[..., None], rgb("5b6470"), rgb("c9c3b4"))
    p.add(p.edge(d), 3.4 * np.exp(-(u / 9) ** 2) + 0.16 * barb, c, 0.1, 3)
    path = [(44 + 12 * np.sin((y - 30) / 190 * 2.2), y) for y in np.linspace(30, 226, 24)]
    for k, (a, b) in enumerate(zip(path[:-1], path[1:])):
        p.rod(a, b, 0.7 + k * 0.05, 0.75 + k * 0.05, rgb("ded6c2"), 0.3, 1.2)
    p.save("feather")


def key():
    p = Prop(80, 220)
    brass = BRASS * 0.86
    r = np.hypot(p.x - 38, p.y - 48)
    ring = 6 - np.abs(r - 20)
    p.add(p.edge(ring), np.sqrt(np.clip(36 - (r - 20) ** 2, 0, None)), brass, 0.8)
    p.rod((38, 74), (38, 176), 5, 5, brass, 0.8)
    p.rod((29, 78), (47, 78), 4, 4, brass, 0.8, 2)
    for y, w in ((150, 18), (164, 22)):
        p.box(38 + w / 2, y, w, 9, 0, brass, 0.6, 3)
    p.save("key")


def dividers():
    p = Prop(170, 240)
    for x in (34, 128):
        p.rod((82, 44), (82 + (x - 82) * 0.72, 44 + 160 * 0.72), 6, 4.4, BRASS, 0.9)
        p.rod((82 + (x - 82) * 0.72, 44 + 160 * 0.72), (x, 206), 3, 0.8, STEEL, 0.9)
    for r, c in ((13, BRASS), (6, BRASS * 0.75)):
        d = np.hypot(p.x - 82, p.y - 42)
        p.add(p.edge(r - d), np.clip(r - d, 0, 3), c, 0.8, 3)
    p.rod((82, 22), (82, 28), 5, 5, BRASS, 0.8)
    p.save("dividers")


def candle():
    p = Prop(170, 170)
    r = np.hypot(p.x - 78, p.y - 78)
    dish = np.where(r > 50, 6 * np.exp(-((r - 58) / 5) ** 2), 0)
    p.add(p.edge(64 - r), dish + np.clip(64 - r, 0, 3), BRASS * 0.8, 0.7, 6)
    a = np.arctan2(p.y - 78, p.x - 78)
    edge = 34 + 2.5 * np.sin(a * 3 + 1) + 1.6 * np.sin(a * 7)
    p.add(p.edge(edge - r), np.clip(edge - r, 0, 6) * 0.8 - 3 * np.exp(-(r / 15) ** 2), rgb("e8d9b4"), 0.35, 5)
    p.rod((78, 78), (84, 73), 1.8, 1.3, rgb("2a2320"), 0.1, 2)
    p.save("candle")


MADE = [glass, paper, wood, offcuts, slivers, coil, cutter, iron, pencil, nails, leaves, rose, petals, stones,
        feather, key, dividers, candle]
if __name__ == "__main__":
    for f in MADE:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
