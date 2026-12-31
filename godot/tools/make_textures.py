#!/usr/bin/env python3
"""Bakes the vinyl surfaces of Wobble Rush: for every pattern a grey picture (light and dark, tinted in the game)
and a normal map (the relief). All patterns are drawn here from scratch and repeat without a seam.

  python3 godot/tools/make_textures.py            all of them
  python3 godot/tools/make_textures.py grip belt  only some

One picture covers 4 x 4 m of floor. Needs numpy and Pillow."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

N = 512
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"
Y, X = np.mgrid[0:N, 0:N].astype(float) + 0.5
rng = np.random.default_rng(7)


def wrap(d, n=N):
    return (d + n / 2) % n - n / 2


def blur(a, s):
    f = np.fft.fftfreq(N)
    g = np.exp(-2 * (np.pi * s) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


def cloud(s):
    """Soft seamless blotches between -1 and 1."""
    a = blur(rng.standard_normal((N, N)), s)
    return a / np.abs(a).max()


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grain(cx, cy, length, width, angle):
    """Distance to a short rounded bar."""
    dx, dy = wrap(X - cx), wrap(Y - cy)
    c, s = np.cos(angle), np.sin(angle)
    u, v = dx * c + dy * s, -dx * s + dy * c
    return np.hypot(np.maximum(np.abs(u) - length / 2, 0), v) - width / 2


def dome(d, soft, height):
    return height * (1 - smooth(-soft, 1.5, d))


def seams(every, depth=5.0, wrinkles=True):
    """Welded seams with the little creases that air pressure pulls into vinyl next to them."""
    h = np.zeros((N, N))
    for a, b in ((X, Y), (Y, X)):
        d = np.abs(wrap(a, every))
        h -= depth * np.exp(-(d / 3.2) ** 2)
        if wrinkles:
            k = np.zeros(N)
            for f in range(9, 34):
                k += rng.normal() * np.sin(2 * np.pi * f * (np.arange(N) / N) + rng.uniform(0, 7)) / 5
            along = np.interp(b, np.arange(N) + 0.5, np.maximum(k, 0), period=N)
            h += along * 1.5 * np.exp(-(d / 15.0)) * (d > 3)
    return h


def skin(amount=1.0):
    """The vinyl itself: a fine cloth print and a few soft dents."""
    weave = 0.10 * (np.sin(X * np.pi / 2) * np.sin(Y * np.pi / 2))
    return amount * (weave + 1.6 * cloud(26) + 0.5 * cloud(9))


def shade(h, tone, ao=0.05):
    """Light and dark painted along with the relief, so it still reads on low graphics."""
    hollow = blur(h, 7) - h
    g = tone + 0.018 * cloud(40) + 0.01 * cloud(12) - ao * np.clip(hollow, -1.2, 3.0)
    return g


def save(name, h, g, strength=1.0):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2 * strength
    z = 1 / np.sqrt(1 + dx * dx + dy * dy)
    n = np.dstack([-dx * z, dy * z, z]) * 0.5 + 0.5
    Image.fromarray((np.clip(n, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / f"{name}_n.png", optimize=True)
    Image.fromarray((np.clip(g, 0, 1) * 255 + 0.5).astype(np.uint8), "L").convert("RGB").save(OUT / f"{name}_a.png", optimize=True)
    print(name, "relief %.1f..%.1f" % (h.min(), h.max()), "tone %.2f..%.2f" % (g.min(), g.max()))


def lines(every, half=2.2, depth=5.0, bevel=5.0):
    """Clean grooves between plates."""
    d = np.minimum(np.abs(wrap(X, every)), np.abs(wrap(Y, every)))
    return -depth * (1 - smooth(half - 1.0, half + bevel, d)), d


def deck():
    """Course floors: plates of 2 x 2 m with a tread, a bolt in every corner."""
    h, d = lines(256)
    tread = np.zeros((N, N))
    for i in range(16):
        for j in range(16):
            turn = np.pi / 4 if (i + j) % 2 else -np.pi / 4
            tread = np.maximum(tread, dome(grain(i * 32 + 16, j * 32 + 16, 13, 6, turn), 2.0, 1.0))
    tread *= smooth(20, 30, d)
    bolts = np.zeros((N, N))
    for x in (17, 239):
        for y in (17, 239):
            bolts = np.maximum(bolts, dome(np.hypot(wrap(X - x, 256), wrap(Y - y, 256)) - 5.5, 2.0, 1.0))
    plates = ((X // 256 + Y // 256) % 2) * 0.030
    h = h + 1.7 * tread + 2.0 * bolts + skin(0.25)
    save("deck", h, shade(h, 0.925, 0.03) + plates + 0.022 * tread - 0.07 * bolts, 0.55)


def hexdeck():
    """Islands and small pads: six-sided tiles about a metre wide, each a shade of its own."""
    near = np.full((N, N), 1e9)
    next_ = np.full((N, N), 1e9)
    tone = np.zeros((N, N))
    shades = rng.permutation(np.linspace(-0.028, 0.028, 16))
    for i in range(4):
        for j in range(4):
            dx, dy = np.abs(wrap(X - (i * 128 + 64 * (j % 2) + 32))), np.abs(wrap(Y - (j * 128 + 40)))
            q = np.maximum(dx, dx * 0.5 + dy * 0.75)          # how far out inside a hexagon
            closer = q < near
            next_ = np.where(closer, near, np.minimum(next_, q))
            tone = np.where(closer, shades[i * 4 + j], tone)
            near = np.minimum(near, q)
    gap = next_ - near
    h = -5.0 * (1 - smooth(2.0, 11.0, gap)) + 1.2 * (smooth(24, 27, near) - smooth(33, 36, near)) + skin(0.25)
    save("hexdeck", h, shade(h, 0.935, 0.035) + tone, 0.55)


def ramp():
    """Slopes: wide arrows that point ahead (up in the picture), with grip bars across."""
    t = (Y - 0.75 * np.abs(wrap(X, 256))) % 256
    mark = smooth(0, 3, t) * (1 - smooth(82, 85, t))
    bars = 0.5 + 0.5 * np.sin(2 * np.pi * Y / 32)
    h = 1.6 * mark + 1.5 * smooth(0.3, 0.7, bars) + skin(0.2)
    save("ramp", h, 0.80 + 0.17 * mark + 0.015 * bars, 0.5)


def frost():
    """Floors of the ice station: brushed plates with rime along the grooves."""
    h, d = lines(256, 2.0, 4.0, 6.0)
    rime = 1 - smooth(4, 34 + 16 * cloud(14), d)
    scratch = np.zeros((N, N))
    for _ in range(46):
        scratch = np.maximum(scratch, dome(grain(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(30, 90), 1.6, rng.uniform(-0.5, 0.5) + np.pi / 2), 1.5, 1.0))
    h = h + 1.3 * rime * (0.6 + 0.4 * cloud(4)) - 0.7 * scratch + skin(0.6)
    save("frost", h, 0.915 + 0.035 * cloud(44) + 0.075 * rime + 0.022 * scratch, 0.5)


def panel():
    """Walls and the sides below a floor: upright ribs of sheet metal, a groove every two metres."""
    rib = np.abs(wrap(X, 64))
    d = np.abs(wrap(Y, 256))
    up = 1 - smooth(17, 23, rib)
    h = 4.0 * up * smooth(5, 9, d) - 3.0 * (1 - smooth(1.5, 5, d)) + skin(0.2)
    save("panel", h, 0.86 + 0.09 * up - 0.05 * (1 - smooth(1.5, 6, d)), 0.5)


def grip():
    """Course floors: little lagoon waves, raised, in staggered rows that swap direction."""
    h = seams(N) + skin(0.7)
    top = np.zeros((N, N))
    rows, cols = 4, 3
    sy, sx = N / rows, N / cols
    for r in range(rows):
        for c in range(cols):
            x = wrap(X - (c + 0.5 + 0.5 * (r % 2)) * sx)
            y = wrap(Y - (r + 0.5) * sy)
            flip = -1 if r % 2 else 1
            crest = 11 * flip * np.sin(2 * np.pi * x / 84)
            slope = 11 * 2 * np.pi / 84 * np.cos(2 * np.pi * x / 84)
            along = np.maximum(np.abs(x) - 42, 0)
            d = np.hypot((y - crest) / np.sqrt(1 + slope * slope), along) - 8
            h += dome(d, 5, 5.0)
            top = np.maximum(top, 1 - smooth(-3, 1, d))
    save("grip", h, shade(h, 0.955, 0.035) + 0.04 * top, 0.55)


def studs():
    """Islands and resting places: round studs in staggered rows."""
    h = seams(N) + skin(0.7)
    top = np.zeros((N, N))
    step = N / 6
    for r in range(6):
        for c in range(6):
            d = np.hypot(wrap(X - (c + 0.5 + 0.5 * (r % 2)) * step), wrap(Y - (r + 0.5) * step)) - 14
            h += dome(d, 9, 5.0)
            top = np.maximum(top, 1 - smooth(-4, 1, d))
    save("studs", h, shade(h, 0.955, 0.035) + 0.04 * top, 0.55)


def quilt():
    """Soft pads: diamonds sewn into thick foam, with a button where the seams cross."""
    p = N / 4
    a, b = np.abs(np.sin(np.pi * (X + Y) / p)), np.abs(np.sin(np.pi * (X - Y) / p))
    pillow = np.minimum(a, b)
    h = 13 * pillow ** 0.55 + skin(0.6)
    for r in range(8):
        for c in range(8):
            if (r + c) % 2 == 0:
                d = np.hypot(wrap(X - c * p / 2), wrap(Y - r * p / 2)) - 8
                h += dome(d, 7, 6.0)
    save("quilt", h, shade(h, 0.965, 0.028), 0.55)


def waves():
    """Sand and snow: long soft ribs."""
    y = Y + 9 * np.sin(2 * np.pi * X / N) + 5 * np.sin(4 * np.pi * X / N + 1.3)
    rib = 0.5 + 0.5 * np.sin(2 * np.pi * y / (N / 8))
    h = 7 * rib ** 1.6 + skin(0.9)
    save("waves", h, shade(h, 0.96, 0.03), 0.45)


def rolls():
    """Sides of platforms, walls and posts: blown-up tubes lying on top of each other."""
    p = N / 8
    f = (Y % p) / p * 2 - 1
    tube = np.sqrt(np.clip(1 - f * f, 0, 1))
    k = np.zeros(N)
    for q in range(14, 60):
        k += rng.normal() * np.sin(2 * np.pi * q * np.arange(N) / N + rng.uniform(0, 7)) / 7
    crease = np.interp(X, np.arange(N) + 0.5, k, period=N) * np.abs(f) ** 5
    h = 17 * tube + 1.7 * crease + skin(0.5)
    save("rolls", h, 0.88 + 0.11 * tube + 0.012 * cloud(20) - 0.02 * np.clip(-crease, 0, 2), 0.42)


def vinyl():
    """Everything round: smooth skin with a weld here and there."""
    h = skin(1.0)
    save("vinyl", h, 0.975 + 0.02 * cloud(40) + 0.008 * cloud(10), 0.6)


def belt():
    """Conveyors: ribbed rubber with wide chevrons that point up the picture."""
    p = N / 16
    rib = np.abs(np.sin(np.pi * Y / p)) ** 0.5
    d = np.full((N, N), 1e9)
    for r in range(2):
        for s in (-1, 1):
            cx, cy = N / 2 + s * 74, r * N / 2 + N / 4
            d = np.minimum(d, grain(cx, cy, 170, 58, s * 0.62))
    mark = 1 - smooth(-2, 2, d)
    h = 4 * rib + 3 * mark
    save("belt", h, 0.78 + 0.05 * rib + 0.2 * mark, 0.5)


def sea():
    """The lagoon: a few long wave strokes that swell in the middle, and wide soft patches of light (blue channel)."""
    m = np.zeros((N, N))
    spots = [(60, 70, 74), (250, 40, 56), (420, 120, 84), (140, 210, 90), (330, 250, 66), (480, 330, 58), (70, 380, 64), (260, 420, 88), (400, 470, 60)]
    for i, (cx, cy, length) in enumerate(spots):
        x, y = wrap(X - cx), wrap(Y - cy)
        t = np.clip(x / (length / 2), -1, 1)
        crest = length * 0.11 * np.sin(t * np.pi + i)
        thick = 4.4 * (1 - t * t) ** 0.7
        d = np.hypot(y - crest, np.maximum(np.abs(x) - length / 2, 0)) - thick
        m = np.maximum(m, 1 - smooth(-1.2, 1.2, d))
    light = 0.5 + 0.5 * cloud(34)
    g = (np.clip(np.dstack([m, m, light]), 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(g).save(OUT / "sea.png", optimize=True)
    print("sea")


# ------------------------------------------------ Moonlight Funfair

def wood(lie, n, amount=1.0):
    """Painted boards side by side. lie: the coordinate along the boards. Returns height, tone per board and the gaps."""
    across = Y if lie is X else X
    p = N / n
    k = np.floor(across / p).astype(int) % n
    f = (across % p) / p * 2 - 1
    board = (1 - np.abs(f) ** 9) * 6.0
    tone = np.array([0.0, 0.030, -0.022, 0.016, -0.030, 0.024, -0.008, 0.010] * 4)[k]
    off = np.array([0.0, 0.5, 0.2, 0.72, 0.38, 0.9, 0.12, 0.6] * 4)[k] * N
    grain_ = np.zeros((N, N))
    for q in range(5):
        grain_ += np.sin(f * (3.1 + 2.2 * q) + 2.2 * np.sin(2 * np.pi * (lie + off) / N * (1 + q % 3)) + k * 1.7 + q) / (1.5 + q)
    joint = np.abs(wrap(lie - off))                              # where two boards meet end to end
    board -= 5.0 * np.exp(-(joint / 2.6) ** 2)
    for s_ in (-1, 1):                                          # round nail heads
        for g_ in (-0.5, 0.5):
            d = np.hypot(wrap(lie - off - s_ * 13), (f - g_) * p / 2) - 3.4
            board += dome(d, 3, 2.4)
    return board + amount * 0.9 * grain_ + skin(0.4), tone, grain_


def planks():
    """Boardwalk: painted boards across the way."""
    h, tone, g = wood(X, 8)
    save("planks", h, shade(h, 0.95, 0.045) + tone + 0.012 * g, 0.5)


def boards():
    """Sides of the piers: boards standing up."""
    h, tone, g = wood(Y, 8)
    save("boards", h, shade(h, 0.93, 0.055) + tone * 1.3 + 0.014 * g, 0.5)


def star_d(cx, cy, r, turn=0.0, inner=0.52):
    """Distance to a star with soft corners."""
    dx, dy = wrap(X - cx), wrap(Y - cy)
    a = (np.arctan2(dy, dx) + turn + np.pi / 5) % (2 * np.pi / 5) - np.pi / 5
    q = np.hypot(dx, dy)
    px, py = q * np.cos(a), np.abs(q * np.sin(a))
    ax, ay = r, 0.0
    bx, by = r * inner * np.cos(np.pi / 5), r * inner * np.sin(np.pi / 5)
    ex, ey = bx - ax, by - ay
    t = np.clip(((px - ax) * ex + (py - ay) * ey) / (ex * ex + ey * ey), 0, 1)
    d = np.hypot(px - ax - t * ex, py - ay - t * ey)
    side = ex * (py - ay) - ey * (px - ax)
    return np.where(side > 0, -d, d) - 3.0


def stars_up():
    """Dance floor: big tiles with a raised star on each, turned a little every time."""
    h = seams(N / 2, 5.0, False) + skin(0.6)
    top = np.zeros((N, N))
    for r in range(2):
        for c in range(2):
            d = star_d((c + 0.5) * N / 2, (r + 0.5) * N / 2, 78, 0.35 * (r * 2 + c) + 0.3)
            h += dome(d, 8, 5.0)
            top = np.maximum(top, 1 - smooth(-4, 1, d))
            for q in range(4):
                a = np.pi / 4 + q * np.pi / 2
                d = np.hypot(wrap(X - (c + 0.5) * N / 2 - np.cos(a) * 132), wrap(Y - (r + 0.5) * N / 2 - np.sin(a) * 132)) - 9
                h += dome(d, 7, 4.0)
                top = np.maximum(top, 1 - smooth(-4, 1, d))
    save("startile", h, shade(h, 0.93, 0.035) + 0.065 * top, 0.55)


# ------------------------------------------------ Frosty Peaks

def snow():
    """Trodden snow: soft dents, crumbs, and a few snowflake prints."""
    h = 5.5 * cloud(30) + 2.6 * cloud(11) + 1.1 * cloud(4)
    mark = np.zeros((N, N))
    for cx, cy, r, turn in ((130, 120, 44, 0.2), (390, 210, 34, 0.7), (210, 380, 38, 0.45), (440, 450, 30, 0.1)):
        for k in range(6):
            a = turn + k * np.pi / 3
            d = grain(cx + np.cos(a) * r * 0.55, cy + np.sin(a) * r * 0.55, r, 9, a)
            for s_ in (-1, 1):
                b = a + s_ * 0.9
                bx, by = cx + np.cos(a) * r * 0.72, cy + np.sin(a) * r * 0.72
                d = np.minimum(d, grain(bx + np.cos(b) * r * 0.18, by + np.sin(b) * r * 0.18, r * 0.36, 7, b))
            mark = np.maximum(mark, 1 - smooth(-3, 2.5, d))
    h -= 3.6 * mark
    save("snow", h, shade(h, 0.965, 0.03) - 0.055 * mark, 0.55)


def piste():
    """Slopes and long ways: grooves as a snow groomer leaves them, along the way."""
    x = X + 2.0 * np.sin(2 * np.pi * Y / N) + 1.1 * np.sin(6 * np.pi * Y / N + 1)
    rib = 0.5 + 0.5 * np.cos(2 * np.pi * x / (N / 16))
    h = 6.0 * rib ** 0.7 + 2.6 * cloud(16) + 0.9 * cloud(4)
    lane = np.exp(-(wrap(X, N / 2) / 9.0) ** 2)
    h -= 3 * lane
    save("piste", h, shade(h, 0.955, 0.03) - 0.03 * lane, 0.45)


def icetile():
    """Resting places: blocks of ice with a frosted rim and a few cracks and bubbles."""
    p = N / 4
    y = np.floor(Y / p)
    fx, fy = ((X + (y % 2) * p / 2) % p) / p * 2 - 1, (Y % p) / p * 2 - 1
    edge = np.maximum(np.abs(fx), np.abs(fy))
    h = 7.0 * (1 - smooth(0.80, 1.0, edge)) + 0.9 * cloud(22)
    g = 0.93 + 0.055 * smooth(0.55, 0.92, edge) - 0.05 * smooth(0.95, 1.0, edge)
    for _ in range(26):
        d = np.hypot(wrap(X - rng.uniform(0, N)), wrap(Y - rng.uniform(0, N))) - rng.uniform(2, 5)
        g += 0.035 * (1 - smooth(-1, 1, d))
    for _ in range(9):
        d = grain(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(30, 70), 2.2, rng.uniform(0, 3))
        g += 0.03 * (1 - smooth(-1, 1.5, d))
    save("icetile", h, g + 0.012 * cloud(30), 0.5)


def logs():
    """Sides of the mountain platforms: tree trunks lying on top of each other."""
    n = 6
    p = N / n
    k = np.floor(Y / p).astype(int) % n
    f = (Y % p) / p * 2 - 1
    tube = np.sqrt(np.clip(1 - f * f, 0, 1))
    bark = np.zeros((N, N))
    for q in range(6):
        bark += np.sin(f * (4 + 2.6 * q) + 1.7 * np.sin(2 * np.pi * X / N * (1 + q % 4) + k * 2.1 + q) + k) / (1.4 + q)
    h = 21 * tube + 2.2 * bark * tube + skin(0.4)
    g = 0.80 + 0.17 * tube + np.array([0, 0.03, -0.03, 0.02, -0.015, 0.035])[k] + 0.03 * bark
    for i in range(7):
        r = i % n
        d = np.hypot(wrap(X - (i * 211 + 60) % N), (Y - (r + 0.5) * p) * 1.35)
        g -= 0.09 * np.exp(-((d - 9) / 3.0) ** 2) + 0.05 * np.exp(-(d / 5.0) ** 2)
        h += dome(d - 9, 8, 3.0)
    save("logs", h, g, 0.42)


def knit():
    """Woolly things: rows of plaits. Runs over everything as a second layer, so it only darkens the gaps."""
    cols, rows = 8, 10
    px, py = N / cols, N / rows
    h = np.zeros((N, N))
    for c in range(cols):
        for r in range(rows):
            for s_ in (-1, 1):
                dx, dy = wrap(X - (c + 0.5 + s_ * 0.235) * px), wrap(Y - (r + 0.5) * py)
                a = s_ * 0.95
                u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
                q = (u / (px * 0.50)) ** 2 + (v / (px * 0.27)) ** 2
                h = np.maximum(h, 11 * np.sqrt(np.clip(1 - q, 0, 1)) + 0.5 * np.sin(v * 1.1) * (q < 0.9))
    save("knit", h + skin(0.3), 0.80 + 0.19 * smooth(0.5, 8.0, h), 0.42)


def billow():
    """The sea of clouds: heaps of round puffs, big ones carrying small ones. Red = height, green = the small puffs alone."""
    out = np.zeros((N, N))
    fine = np.zeros((N, N))
    for size, count, high in ((92, 26, 1.0), (50, 80, 0.55), (26, 260, 0.27)):
        layer = np.zeros((N, N))
        for cx, cy, r in zip(rng.uniform(0, N, count), rng.uniform(0, N, count), rng.uniform(0.7, 1.15, count) * size):
            d = np.hypot(wrap(X - cx), wrap(Y - cy)) / r
            layer = np.maximum(layer, np.sqrt(np.clip(1 - d * d, 0, 1)) * r / size)
        out += layer * high
        if size < 60:
            fine += layer * high
    out, fine = blur(out, 1.6), blur(fine, 1.2)
    g = np.dstack([out / out.max(), fine / fine.max(), 0.5 + 0.5 * cloud(40)])
    Image.fromarray((np.clip(g, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / "billow.png", optimize=True)
    print("billow")


def stars():
    """Night sky for the whole dome (twice as wide as high): round toy stars, a few big ones, and a pale band."""
    w, h = 2048, 1024
    v, u = np.mgrid[0:h, 0:w].astype(float) + 0.5
    lat = (0.5 - v / h) * np.pi
    lon = u / w * 2 * np.pi
    d = np.stack([np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon)])
    axis = np.array([0.35, 0.72, 0.6])
    axis /= np.linalg.norm(axis)
    off = np.tensordot(axis, d, 1)
    puffs = sum(np.sin(d[0] * a + b) * np.sin(d[2] * a * 1.3 + c) * np.sin(d[1] * a + c * 2) for a, b, c in ((9, 1, 2), (17, 3, 5), (31, 2, 4))) / 3
    img = 0.16 * np.exp(-(off / 0.16) ** 2) * (0.75 + 0.5 * puffs)
    for _ in range(620):
        z = rng.uniform(-0.05, 1)
        a = rng.uniform(0, 2 * np.pi)
        x, y = a / (2 * np.pi) * w, (0.5 - np.arcsin(z) / np.pi) * h
        r = rng.choice([1.0, 1.4, 2.0, 2.9], p=[0.5, 0.3, 0.15, 0.05])
        wide = r / max(np.sqrt(1 - min(z * z, 0.98)), 0.15)
        x0, x1, y0, y1 = int(x - wide - 3), int(x + wide + 4), max(int(y - r - 3), 0), min(int(y + r + 4), h)
        xs = np.arange(x0, x1)
        q = np.hypot((xs[None, :] + 0.5 - x) / wide, (np.arange(y0, y1)[:, None] + 0.5 - y) / r)
        img[y0:y1, xs % w] = np.maximum(img[y0:y1, xs % w], (1 - smooth(0.6, 1.25, q)) * rng.uniform(0.55, 1.0))
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "L").save(OUT / "stars.png", optimize=True)
    print("stars")


def land():
    """Paint strokes for the land of the scenery (shader LAND). Red: tufts and small flowers on a lawn, green: soft
    blotches, blue: strokes that run along the layers of a rock."""
    red = np.zeros((N, N))
    for _ in range(46):
        cx, cy, a, big = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(-0.25, 0.25), rng.uniform(0.8, 1.25)
        for lean in (-0.62, 0.0, 0.62):
            up = lean + a - np.pi / 2
            long = (26 if lean == 0 else 19) * big
            d = grain(cx + np.cos(up) * long * 0.55, cy + np.sin(up) * long * 0.55, long, 7.5 * big, up)
            red = np.maximum(red, 1 - smooth(-1.2, 1.2, d))
    blue = np.full((N, N), 0.5)
    for _ in range(120):
        d = grain(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(30, 120), rng.uniform(5, 13), rng.normal(0, 0.05))
        on = 1 - smooth(-2.5, 2.5, d)
        blue = blue * (1 - on) + rng.choice([0.22, 0.36, 0.72, 0.9]) * on
    g = np.stack([red, 0.5 + 0.5 * cloud(34), blur(blue, 0.8)], -1)
    Image.fromarray((np.clip(g, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / "land.png", optimize=True)
    print("land")


def valley():
    """The snow under the mountains, 330 m of it: red and green = slope to the right and down, blue = height."""
    h = 1.0 * cloud(46) + 0.42 * cloud(19)
    h = (h - h.min()) / (h.max() - h.min())
    # broad crests, soft hollows
    h = blur(0.6 * h + 0.4 * smooth(0.25, 0.8, h), 3)
    sx, sy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    top = np.percentile(np.abs(np.stack([sx, sy])), 99.5)
    g = np.stack([0.5 + 0.5 * sx / top, 0.5 + 0.5 * sy / top, h], -1)
    Image.fromarray((np.clip(g, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / "valley.png", optimize=True)
    print("valley", "a fifth of it lies below %.3f" % np.percentile(h, 20))


JOBS = {f.__name__: f for f in (land, valley, deck, hexdeck, ramp, frost, panel, grip, studs, quilt, waves, rolls, vinyl, belt, sea, planks, boards, stars_up, snow, piste, icetile, logs, knit, billow, stars)}
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or JOBS:
        JOBS[name]()
