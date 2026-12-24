"""Draws the glass texture, the wood, the pale board and the props on the bench, painted like the islands.

Every prop is a stack of small height maps lit from the top left. Light fades softly into a violet
shade, edges are worn bright, and every part gets a thin coloured line and a soft shadow. Run: python3 tools/bench/draw.py  (needs numpy, Pillow)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2] / "assets"
LIGHT = np.array([-0.46, -0.62, 0.64])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
INK = np.array([0.17, 0.11, 0.17])
INK_WIDTH = 0.8


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255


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


def ramp(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def save(a, name):
    a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(ROOT / name, optimize=True)


def chips(big, count, seed):
    """Tone of straight-edged chips of many sizes, some of them with a pale seam between."""
    rng = np.random.default_rng(seed)
    pts = rng.random((count, 2)) * big
    size = (big ** 2 / count) * rng.uniform(-0.45, 0.45, count)  # a larger number wins more ground
    tones = np.clip(0.5 + 0.19 * rng.standard_normal(count), 0.05, 0.86)
    reach = int(big * 0.19)  # no chip is larger, so only the square around it is worked out
    near, next_ = np.full((2, big, big), np.inf, np.float32)
    tone = np.zeros((big, big), np.float32)
    seam = np.zeros((big, big), np.float32)
    for (px, py), s, c, way in zip(pts, size, tones, rng.random(count) * 6.3):
        xs, ys = [np.arange(int(p) - reach, int(p) + reach) for p in (px, py)]
        dx, dy = np.meshgrid((xs - px).astype(np.float32), (ys - py).astype(np.float32))
        d = dx ** 2 + 1.5 * dy ** 2 - s
        part = np.ix_(ys % big, xs % big)
        old = near[part]
        mine = d < old
        next_[part] = np.where(mine, old, np.minimum(next_[part], d))
        near[part] = np.where(mine, d, old)
        tone[part] = np.where(mine, c + 0.55 * (dx * np.cos(way) + dy * np.sin(way)) / big, tone[part])
    seam = np.exp(-((next_ - near) / (big * 0.09)) ** 2) * ramp(noise((big, big), 4, 4, seed + 1), 0.0, 1.1)
    return tone + 0.2 * seam


def glass():
    """Red: scratches on glass that does not fit yet. Green: chips. Blue: waves with a dark ridge, and hairs across them."""
    n, big = 1024, 2048
    s = noise((n, n), 5, 26, 1, 0.6)
    s = warp(s, noise((n, n), 3, 3, 2) * 32, noise((n, n), 3, 3, 3) * 30)
    s = 0.5 + 0.21 * s + 0.05 * noise((n, n), 40, 60, 4, 0.2)
    mosaic = np.asarray(Image.fromarray(chips(big, 210, 12)).resize((n, n), Image.BOX))

    y, x = np.mgrid[0:n, 0:n] / n
    bands = 8
    run = bands * y + 0.62 * noise((n, n), 2, 1.2, 21) + 0.13 * noise((n, n), 4, 3, 22)
    slope = np.maximum(np.hypot(*np.gradient(run)) * n / bands, 0.35)
    k, f = np.floor(run).astype(int) % bands, run % 1
    rng = np.random.default_rng(7)
    base, thick, strong = 0.5 + 0.1 * rng.standard_normal(bands), rng.uniform(0.06, 0.11, bands), rng.uniform(0.45, 1, bands)
    strong = strong[k] * ramp(noise((n, n), 4, 3, 23), -1.2, 0.8)
    from_ridge = f / slope / thick[k]
    ridge = strong * (0.16 * (1 - ramp(from_ridge, 0.75, 0.95)) + 0.34 * np.exp(-((from_ridge - 0.85) / 0.17) ** 2))
    ribbon = strong * 0.15 * (1 - ramp(f, 0.3, 0.42))
    wave = base[k] + 0.1 * (1 - ramp(f, 0.02, 0.75)) + ribbon - ridge
    hair = 0.5 * noise((n, n), 300, 7, 24) + 0.4 * noise((n, n), 130, 4, 25)
    hair *= 0.55 + 0.45 * ramp(noise((n, n), 5, 4, 26), -0.8, 0.8)
    save(np.dstack([s, mosaic, wave + 0.075 * hair]), "glass/glass.png")


def wood():
    """Red: how light the paint is on four planks. Green: where it is warmer or cooler."""
    h, w = 1024, 2048
    y = np.arange(h)[:, None] / h * np.ones((1, w))
    bend = noise((h, w), 2, 3, 31) * 0.16 + noise((h, w), 4, 5, 32) * 0.04
    rings = 11 * y + bend * 5
    press = noise((h, w), 5, 14, 33, 0.4)  # how hard the brush is pressed
    edge = np.abs((rings + 0.5) % 1 - 0.5) / np.maximum(np.hypot(*np.gradient(rings)), 1e-4)
    line = ramp(press, -0.2, 1.2) * np.exp(-(edge / 2.6) ** 2)
    beside = ramp(press, -0.2, 1.2) * np.exp(-((edge - 6) / 3.5) ** 2)
    strokes = noise((h, w), 7, 90, 36, 0.3) * 0.6 + noise((h, w), 3, 26, 37, 0.3)
    grain = 0.6 + 0.035 * strokes + 0.05 * np.tanh(noise((h, w), 2, 9, 35)) - 0.2 * line + 0.05 * beside
    hue = 0.5 + 0.16 * noise((h, w), 3, 7, 38, 0.6)
    out = np.zeros((h, w, 3))
    rng = np.random.default_rng(5)
    planks = 4
    ph = h // planks
    chips = noise((h, w), 26, 40, 39, 0.2)
    for k in range(planks):
        shift = int(rng.random() * w)
        part, tint, chip = [np.roll(a, shift, axis=1)[k * ph:(k + 1) * ph] for a in (grain, hue, chips)]
        if k % 2:
            part, tint = part[:, ::-1], tint[:, ::-1]
        t = np.arange(ph)[:, None] + 2.0 * noise((1, w), 9, 1, 60 + k)
        part = part * [1.06, 0.93, 1.0, 0.86][k]
        # A plank is rounded a little: worn bright along its upper edge, in shade along the lower one.
        part = part + 0.13 * np.exp(-((t - 9) / (6 + 2.5 * chip)) ** 2) * ramp(chip, -1.6, 0.6)
        part = part + 0.05 * (1 - ramp(t, 8, 70)) - 0.16 * ramp(t, ph - 60, ph - 4)
        seam = ramp(np.minimum(t, ph - 1 - t), 1.5, 6)
        out[k * ph:(k + 1) * ph, :, 0] = part * seam + 0.03 * (1 - seam)
        out[k * ph:(k + 1) * ph, :, 1] = tint + [0.08, -0.06, 0.02, -0.1][k]
    a = (np.clip(out, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(a).resize((w // 2, h // 2), Image.LANCZOS).save(ROOT / "bench/wood.png", optimize=True)


def board():
    """Red: the fine grain of the pale board. Green: where it is warmer or cooler."""
    n = 1024
    y = np.arange(n)[:, None] / n * np.ones((1, n))
    bend = noise((n, n), 1, 2, 71) * 0.10 + noise((n, n), 2, 3, 72) * 0.03
    rings = 9 * y + bend * 4
    broad = 0.5 + 0.5 * np.sin(rings * 2 * np.pi)
    fibre = noise((n, n), 3, 150, 73, 0.2) * 0.6 + noise((n, n), 6, 320, 74, 0.2) * 0.4
    dark = np.exp(-(np.abs((rings + 0.5) % 1 - 0.5) / 0.045) ** 2) * ramp(noise((n, n), 3, 8, 75), -0.4, 1.4)
    grain = 0.55 + 0.07 * (broad - 0.5) + 0.045 * fibre - 0.12 * dark + 0.05 * np.tanh(noise((n, n), 3, 4, 76))
    hue = 0.5 + 0.2 * noise((n, n), 2, 5, 77, 0.6)
    a = (np.clip(np.dstack([grain, hue, grain * 0]), 0, 1) * 255).astype(np.uint8)
    Image.fromarray(a).resize((n // 2, n // 2), Image.LANCZOS).save(ROOT / "bench/board.png", optimize=True)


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
        self.brush = noise(self.a.shape, 26, 8, w * 7 + h, 0.3)

    def add(self, mask, height, colour, gloss=0.3, lift=4.0, alpha=1.0, tint=None):
        gy, gx = np.gradient(height, 1 / self.S)
        nz = 1 / np.sqrt(1 + gx ** 2 + gy ** 2)
        lit = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1)
        halfway = LIGHT + np.array([0, 0, 1])
        halfway = halfway / np.linalg.norm(halfway)
        spec = np.clip((-gx * halfway[0] - gy * halfway[1] + halfway[2]) * nz, 0, 1)
        c = np.broadcast_to(np.asarray(colour, float), self.rgb.shape)
        # The same light as on the islands: warm where it turns, violet in the shade.
        up = ramp(lit, 0.18, 0.72)
        turn = 4 * up * (1 - up)
        tone = (up[..., None] * np.array([1.02, 1.0, 0.98]) + (1 - up)[..., None] * np.array([0.46, 0.4, 0.56])
                + turn[..., None] * np.array([0.1, 0.02, 0.0]) + ramp(lit, 0.72, 1.0)[..., None] * np.array([0.26, 0.22, 0.14]))
        # Loose brushwork, and an edge that is worn bright where it meets the light.
        tone = tone * (1 + 0.035 * self.brush)[..., None]
        solid = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8))
        soft = np.asarray(solid.filter(ImageFilter.GaussianBlur(1.7 * self.S))) / 255
        ey, ex = np.gradient(soft)
        worn = np.clip((ex * -LIGHT[0] + ey * -LIGHT[1]) * 5.5, -0.3, 0.6) * mask
        shade = c * (tone + 0.55 * worn[..., None]) + 0.02
        if gloss > 0.4:
            shine = ramp(spec, 0.965, 0.999)[..., None] * 0.75
            shade = shade * (1 - shine) + (0.3 * shade + 0.7) * shine
        off = int(lift * self.S)
        line = np.asarray(solid.filter(ImageFilter.MaxFilter(2 * int(INK_WIDTH * self.S) + 1))) / 255
        cast = np.roll(line, (off, int(off * 0.7)), (0, 1))
        cast = np.asarray(Image.fromarray((cast * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(lift * 0.36 * self.S))) / 255
        # On what is already there it darkens the paint, on the bench it becomes shadow.
        self.rgb *= 1 - (cast * (1 - line))[..., None] * np.array([0.5, 0.52, 0.38])
        self.fall = np.maximum(self.fall, cast * (0.55 if tint is None else 0.45))
        if tint is not None:
            self.tint = np.maximum(self.tint, cast[..., None] * np.asarray(tint) * 0.55)
        ink = INK * 0.6 + np.clip(c, 0, 1) * 0.16
        for part, paint in ((line, ink), (mask * alpha, shade)):
            m = part[..., None]
            self.rgb = self.rgb * (1 - m) + paint * m
            self.a = self.a + part * (1 - self.a)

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
        """A piece of the same glass as the pane, with a pale cut edge."""
        d = self.poly(pts)
        paint = np.asarray(Image.open(ROOT / "glass/glass.png"), float) / 255
        n = len(paint)
        u, v = [((a / 330 + seed * 0.37) * n).astype(int) % n for a in (self.x, self.y)]
        t = 0.75 * (paint[v, u, 1] - 0.5) + 0.8 * (paint[v, u, 2] - 0.5)
        xs, ys = np.array(pts, float).T
        across = np.clip(((self.x - xs.min()) / np.ptp(xs) + (self.y - ys.min()) / np.ptp(ys)) / 2, 0, 1)
        c = np.asarray(colour) * (1.2 - 0.3 * across + t)[..., None] + np.clip(t, 0, 1)[..., None] * 0.2
        rim = (1 - ramp(d, 1.6, 4.5))[..., None] * 0.55
        c = c * (1 - 0.6 * rim) + rim * 0.62
        self.add(self.edge(d), 0 * d, c, 0, 3.4, 1.0, tint=colour)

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
    return base * np.where(n > 0.9, 0.8, 1.0)[..., None]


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


def knife():
    """The lead knife that lies at the edge of the board."""
    p = Prop(64, 250)
    blade = [(26, 122), (25, 92), (22, 62), (15, 34), (12, 20), (24, 30), (35, 50), (41, 78), (42, 122)]
    d = p.poly(blade)
    p.add(p.edge(d), np.clip(d, 0, 5) * 0.8, STEEL * 1.12, 0.8, 3)
    p.rod((34, 126), (34, 134), 10.5, 10.5, BRASS, 0.8)
    haft = [(24, 140), (44, 140), (46, 168), (43, 192), (47, 222), (41, 236), (27, 236), (21, 222), (25, 192), (22, 168)]
    d = p.poly(haft)
    p.add(p.edge(d), np.sqrt(np.clip(d, 0, 11) * 11), grained(p, rgb("9c2f2c"), 9, 90), 0.5)
    for y in (156, 206):
        p.rod((34, y), (34, y + 0.5), 2.6, 2.6, BRASS, 0.8, 1)
    p.save("knife")


def brush():
    """The flux brush at the other edge."""
    p = Prop(60, 240)
    p.rod((30, 24), (30, 120), 4.5, 8, grained(p, rgb("2f7d86"), 12, 90), 0.5)
    p.rod((30, 120), (30, 136), 8, 6.5, rgb("e3c98a"), 0.5)
    p.box(30, 154, 25, 28, 0, BRASS, 0.8, 4, 4)
    for y in (146, 162):
        p.rod((18, y), (42, y), 1.2, 1.2, BRASS * 0.65, 0.3, 1)
    hair = p.poly([(18, 168), (42, 168), (45, 190), (41, 208), (30, 216), (20, 207), (15, 190)])
    streak = noise(p.a.shape, 90, 3, 61, 0.2)
    p.add(p.edge(hair), np.clip(hair, 0, 7) * 0.8 + 0.25 * streak, rgb("c79a62") * (1 + 0.12 * streak)[..., None], 0.2)
    p.save("brush")


def pencil():
    p = Prop(230, 60)
    u, v = p.turn(112, 28, 4)
    along = np.clip((u + 96) / 192, 0, 1)
    half = np.where(u > 66, np.clip(7 * (92 - u) / 26, -5, 7), 7.0)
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
    c = np.asarray(colour) * np.where(vein > 0.5, 0.68, 1.12)[..., None]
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
        speck = 1.06 - 0.16 * ramp(noise(p.a.shape, 9, 9, 60 + i, 0.2), 0.6, 2.0)
        p.add(p.edge((1 - q) * b), np.sqrt(np.clip(1 - q ** 2, 0, None)) * b * 0.62, rgb(c) * speck[..., None], 0.18, 4.5)
    p.save("stones")


def feather():
    p = Prop(90, 250)
    x0 = 44 + 12 * np.sin((p.y - 30) / 190 * 2.2)
    t = np.clip((p.y - 26) / 150, 0, 1)
    half = 21 * np.sin(np.pi * np.clip(t, 0.0, 1) ** 0.62) ** 0.7
    u = p.x - x0
    split = np.where((np.abs((p.y + np.abs(u) * 1.5) - 118) < 3) & (u > 4), 1, 0)
    d = np.where((p.y > 26) & (p.y < 176), half - np.abs(u), -5) - split * 30
    c = np.where((np.sin(p.y * 0.17 + np.abs(u) * 0.24) > 0.35)[..., None], rgb("5b6470"), rgb("c9c3b4"))
    p.add(p.edge(d), 3.4 * np.exp(-(u / 9) ** 2), c, 0.1, 3)
    shaft = np.where((p.y > 30) & (p.y < 226), 0.8 + (p.y - 30) / 160 - np.abs(u), -5)
    p.add(p.edge(shaft), 0 * p.y, rgb("ded6c2"), 0, 1.2)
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


def twigs():
    """The shadow of a branch that hangs in from the upper left: white where it falls, blurred further from its foot."""
    w, h, s = 1024, 768, 3
    im = Image.new("L", (w * s, h * s))
    dr = ImageDraw.Draw(im)
    rng = np.random.default_rng(8)

    def leaf(at, turn, size):
        t = np.linspace(0, np.pi, 14)
        half = 0.27 * np.sin(t) ** 0.8 * (1 + 0.25 * np.cos(t))
        along = (1 - np.cos(t)) / 2
        x = np.concatenate([along, along[::-1]]) * size
        y = np.concatenate([half, -half[::-1]]) * size
        c, z = np.cos(turn), np.sin(turn)
        dr.polygon([((at[0] + a * c - b * z) * s, (at[1] + a * z + b * c) * s) for a, b in zip(x, y)], fill=255)

    def branch(at, turn, long, wide, depth):
        steps = max(4, int(long / 34))
        p = np.array(at, float)
        for k in range(steps):
            turn += rng.normal(0.035, 0.07)
            q = p + long / steps * np.array([np.cos(turn), np.sin(turn)])
            now = wide * (1 - 0.75 * k / steps)
            dr.line([tuple(p * s), tuple(q * s)], fill=255, width=max(3, int(now * s)))
            p = q
            side = 1 if k % 2 else -1
            if depth and k > 1 and k % 3 == 2:
                branch(p, turn + side * rng.uniform(0.45, 0.8), long * rng.uniform(0.34, 0.46), wide * 0.5, depth - 1)
            if k > 0:
                leaf(p, turn + side * rng.uniform(0.55, 1.05), rng.uniform(46, 68))
        leaf(p, turn, 62)

    branch((-30, 60), 0.16, 860, 13, 1)
    branch((-30, 250), 0.42, 560, 10, 1)
    near, far = [np.asarray(im.resize((w // 2, h // 2), Image.BOX).filter(ImageFilter.GaussianBlur(r)), float) for r in (1.6, 4.2)]
    k = ramp(np.hypot(*np.mgrid[0:h // 2, 0:w // 2]) / (w // 2), 0.15, 0.9)
    Image.fromarray((near * (1 - k) + far * k).astype(np.uint8)).save(ROOT / "bench/twigs.png", optimize=True)


MADE = [glass, wood, board, offcuts, slivers, coil, cutter, iron, knife, brush, pencil, nails, leaves, rose, petals, stones,
        feather, key, dividers, candle, twigs]
if __name__ == "__main__":
    for f in MADE:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
