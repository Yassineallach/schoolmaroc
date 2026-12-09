"""Ten ink and watercolour behaviours that bring colour into a drawing once its ink lines are drawn,
generated in code (no footage). The user's brief: organic pigment on aged parchment, natural
acceleration and deceleration, irregular shapes, fine secondary droplets, never digital particles.

How it works. Each behaviour builds an ARRIVAL MAP over the drawing: for every point, when the
pigment reaches it. The map is ranked over the drawing's coloured parts (so the colour always covers
the whole drawing by the end, at a pace set by the behaviour's own time curve), and the mask at
progress p is a soft step of (p - arrival). Secondary droplets are small irregular blobs with their
own arrival times. The pigment layer is the user's colour (marker._from_colour: lightened so the
lines read) with watercolour texture: uneven density along the paper fibres, a darker rim while the
front moves (pigment pushed to the edge), sometimes a darker centre; at the end it settles to the
colour with a faint granulation.

  BEHAVIOURS: 1 explosion   2 slow_spread   3 bleed        4 splash      5 droplets
              6 drip        7 radial        8 edge_bleed   9 bloom      10 wash

    import inks; inks.colour(entry, kind='bleed')      # in place of marker.colour(entry)
"""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import marker as MK

LOW = 4
NAMES = {1: 'explosion', 2: 'slow_spread', 3: 'bleed', 4: 'splash', 5: 'droplets',
         6: 'drip', 7: 'radial', 8: 'edge_bleed', 9: 'bloom', 10: 'wash'}
TITLES = {'explosion': 'Explosion d’encre', 'slow_spread': 'Encre qui s’étale', 'bleed': 'Aquarelle qui diffuse',
          'splash': 'Éclaboussure', 'droplets': 'Gouttes', 'drip': 'Coulures', 'radial': 'Éclats rayonnants',
          'edge_bleed': 'Depuis les bords', 'bloom': 'Floraison d’encre', 'wash': 'Lavis'}


# ------------------------------------------------------------------ noise
def fbm(shape, rng, scales=(32, 16, 8, 4), weights=(1, 0.55, 0.3, 0.16), aniso=(1.0, 1.0)):
    out = np.zeros(shape, np.float32)
    for s, w in zip(scales, weights):
        n = ndi.gaussian_filter(rng.normal(0, 1, shape), (s * aniso[0], s * aniso[1]))
        out += w * n / (n.std() + 1e-6)
    return out / (out.std() + 1e-6)


def ridged(shape, rng, scale=6):
    """Thin branching ridges (tendrils, veins)."""
    n = ndi.gaussian_filter(rng.normal(0, 1, shape), scale)
    n /= n.std() + 1e-6
    return np.clip(1 - np.abs(n) * 1.6, 0, 1) ** 3


def polar(h, w, cx, cy):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = xx - cx, yy - cy
    return np.hypot(dx, dy), np.arctan2(dy, dx)


def angular(theta, rng, k=24, sharp=1.0):
    """A random function of the angle (smooth, periodic): the irregular outline of a splash."""
    a = np.zeros_like(theta)
    for j in range(1, k + 1):
        a += rng.normal(0, 1) / j ** (1.2 / sharp) * np.cos(j * theta + rng.uniform(0, 6.28))
    return a / (np.abs(a).max() + 1e-6)


def droplets(h, w, rng, centres, n, rmin, rmax, t0, t1, spread):
    """Secondary droplets thrown around impact points: (arrival map, where they are)."""
    T = np.full((h, w), 9.0, np.float32)
    for _ in range(n):
        cx, cy = centres[rng.integers(len(centres))]
        ang = rng.uniform(0, 6.28)
        dist = spread * (0.35 + rng.random() ** 0.6)
        x, y = cx + np.cos(ang) * dist, cy + np.sin(ang) * dist
        r = rmin + (rmax - rmin) * rng.random() ** 2
        x0, x1 = int(max(0, x - 3 * r)), int(min(w, x + 3 * r + 1))
        y0, y1 = int(max(0, y - 3 * r)), int(min(h, y + 3 * r + 1))
        if x1 <= x0 or y1 <= y0:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        e = 1 + rng.uniform(0.2, 1.2)                     # droplets are stretched along their flight
        u = ((xx - x) * np.cos(ang) + (yy - y) * np.sin(ang)) / e
        v = (-(xx - x) * np.sin(ang) + (yy - y) * np.cos(ang))
        d = np.hypot(u, v) / r + 0.25 * np.sin(np.arctan2(v, u) * rng.integers(3, 7) + rng.uniform(0, 6))
        ta = t0 + (t1 - t0) * (dist / (spread * 1.35))
        T[y0:y1, x0:x1] = np.where(d < 1, np.minimum(T[y0:y1, x0:x1], ta + 0.04 * d), T[y0:y1, x0:x1])
    return T


# ------------------------------------------------------------------ the ten arrival maps
def arrival(kind, h, w, part, rng):
    """(T, drops, curve, edge, rim, centre): arrival map over the drawing (lower = earlier), droplet
    arrivals (in progress units, 9 = none), the time curve p -> front, the soft edge width, how dark
    the moving rim is, and how much darker the centre is while it spreads."""
    ys, xs = np.nonzero(part)
    cx, cy = (xs.mean(), ys.mean()) if len(xs) else (w / 2, h / 2)
    D = max(h, w)
    none = np.full((h, w), 9.0, np.float32)

    if kind == 'explosion':          # 1 bursts fast from a point, branches and thrown droplets, then settles
        r, th = polar(h, w, cx + rng.uniform(-0.1, 0.1) * w, cy)
        T = r / D * (1 - 0.45 * angular(th, rng, 40, 1.8)) - 0.10 * ridged((h, w), rng, 2.5)
        drops = droplets(h, w, rng, [(cx, cy)], 70, 1.0, 4.5, 0.05, 0.35, 0.45 * D)
        return T, drops, lambda p: 1 - (1 - p) ** 2.6, 0.03, 0.35, 0.15

    if kind == 'slow_spread':        # 2 a drop touches and creeps: tendrils first, the centre darkening
        r, th = polar(h, w, cx, cy)
        tend = ridged((h, w), rng, 3.5)
        T = r / D * (1 - 0.25 * angular(th, rng, 16)) - 0.12 * tend + 0.05 * fbm((h, w), rng)
        return T, none, lambda p: p * p * (3 - 2 * p), 0.05, 0.25, 0.35

    if kind == 'bleed':              # 3 pigment travels through the paper fibres: soft, uneven, gradual
        seeds = [(xs[i], ys[i]) for i in rng.integers(0, len(xs), 3)] if len(xs) else [(cx, cy)]
        T = np.min([polar(h, w, sx, sy)[0] for sx, sy in seeds], axis=0) / D
        T = T + 0.10 * fbm((h, w), rng, aniso=(0.35, 1.6)) + 0.05 * fbm((h, w), rng, (6, 3), (1, 0.5))
        return T, none, lambda p: 1 - (1 - p) ** 1.6, 0.12, 0.30, 0.0

    if kind == 'splash':             # 4 a wave enters from one side, droplets flying ahead of its edge
        side = rng.choice([-1, 1])
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        x = xx / w if side > 0 else 1 - xx / w
        T = x + 0.12 * fbm((h, w), rng, (24, 10, 4), (1, 0.5, 0.25)) + 0.06 * np.sin(yy / h * 9 + rng.uniform(0, 6))
        front = [((0.25 if side > 0 else 0.75) * w, y) for y in np.linspace(0.1, 0.9, 6) * h]
        drops = droplets(h, w, rng, front, 90, 0.8, 3.5, 0.05, 0.75, 0.6 * w)
        return T, drops, lambda p: p * p * (3 - 2 * p), 0.04, 0.35, 0.0

    if kind == 'droplets':           # 5 separate drops land one by one, each a splash, then they merge
        k = 7
        pts = [(xs[i], ys[i]) for i in rng.integers(0, len(xs), k)] if len(xs) else [(cx, cy)]
        starts = np.sort(rng.uniform(0, 0.45, len(pts)))
        Ts = []
        for (px, py), s in zip(pts, starts):
            r, th = polar(h, w, px, py)
            Ts.append(s + r / D * 1.6 * (1 - 0.3 * angular(th, rng, 20)))
        T = np.min(Ts, axis=0) + 0.03 * fbm((h, w), rng)
        drops = droplets(h, w, rng, pts, 60, 0.8, 2.8, 0.02, 0.5, 0.12 * D)
        return T, drops, lambda p: p, 0.03, 0.40, 0.1

    if kind == 'drip':               # 6 thick drops fall from above, pool and run; small drops bounce out
        k = 5
        xs_ = np.sort(rng.uniform(0.12, 0.88, k)) * w
        starts = np.sort(rng.uniform(0, 0.4, k))
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        Ts, pts = [], []
        for x0, s in zip(xs_, starts):
            y0 = rng.uniform(0.25, 0.55) * h
            pts.append((x0, y0))
            r, th = polar(h, w, x0, y0)
            pool = s + r / D * 1.5 * (1 - 0.35 * angular(th, rng, 18))
            run = s + 0.02 + np.abs(xx - x0) / w * 6 + np.clip(y0 - yy, 0, None) / h * 0.3   # the trail above
            run = np.where(np.abs(xx - x0) < 3.5 + 2 * np.sin(yy / 9), run, 9)
            Ts += [pool, run]
        T = np.min(Ts, axis=0) + 0.03 * fbm((h, w), rng)
        drops = droplets(h, w, rng, pts, 70, 0.8, 3.0, 0.08, 0.5, 0.1 * D)
        return T, drops, lambda p: p ** 1.2, 0.03, 0.4, 0.15

    if kind == 'radial':             # 7 several impacts, branching rays and fine droplets
        pts = [(xs[i], ys[i]) for i in rng.integers(0, len(xs), 4)] if len(xs) else [(cx, cy)]
        Ts = []
        for (px, py) in pts:
            r, th = polar(h, w, px, py)
            spikes = np.clip(angular(th, rng, 60, 3.0), 0, None) ** 2
            Ts.append(r / D * 1.3 * (1 - 0.6 * spikes) + rng.uniform(0, 0.15))
        T = np.min(Ts, axis=0) - 0.06 * ridged((h, w), rng, 2.0)
        drops = droplets(h, w, rng, pts, 110, 0.7, 2.6, 0.05, 0.45, 0.25 * D)
        return T, drops, lambda p: 1 - (1 - p) ** 1.9, 0.03, 0.35, 0.0

    if kind == 'edge_bleed':         # 8 colour creeps in from the edges of the picture
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        e = np.minimum.reduce([xx / w, (w - xx) / w, yy / h * h / w, (h - yy) / h * h / w])
        T = e + 0.07 * fbm((h, w), rng, (20, 8, 3), (1, 0.5, 0.3), aniso=(1.4, 0.6))
        return T, none, lambda p: p * p * (3 - 2 * p), 0.06, 0.3, 0.0

    if kind == 'bloom':              # 9 underwater bloom: swirling, delicate branching
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        wx = fbm((h, w), rng, (30, 14), (1, 0.5)) * 0.10 * D
        wy = fbm((h, w), rng, (30, 14), (1, 0.5)) * 0.10 * D
        r, th = polar(h, w, cx, cy)
        r = np.hypot(xx + wx - cx, yy + wy - cy)
        T = r / D - 0.10 * ridged((h, w), rng, 3.0) - 0.05 * ridged((h, w), rng, 1.5)
        return T, none, lambda p: 1 - (1 - p) ** 2.0, 0.04, 0.3, 0.3

    if kind == 'wash':               # 10 a broad transparent wash flows across, pooling in places
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        ang = rng.uniform(-0.5, 0.5)
        T = (xx * np.cos(ang) + yy * np.sin(ang)) / w + 0.10 * fbm((h, w), rng, (40, 16), (1, 0.4))
        return T, none, lambda p: p * p * (3 - 2 * p), 0.25, 0.15, 0.0
    raise ValueError(kind)


class Ink:
    def __init__(self, code, la, kind, seed=None):
        h, w = la.shape
        self.shape, self.kind = (h, w), kind
        MK._from_colour(code, la)
        col = np.exp(-MK._ODMAP[code]) * 255
        A = np.asarray(Image.open(MK._colour_path(code)).convert('RGB').resize((w, h), Image.LANCZOS))
        part = ndi.binary_dilation(~(A.min(2) > 228) & (A.max(2) >= 120), iterations=10)
        self.col = np.clip(col, 0, 255).astype(np.float32)
        self.soft = ndi.gaussian_filter(part.astype(np.float32), 3)
        lh, lw = h // LOW, w // LOW
        self.lh, self.lw = lh, lw
        pl = np.asarray(Image.fromarray(part.astype(np.uint8) * 255).resize((lw, lh), Image.BILINEAR)) > 127
        rng = np.random.default_rng(seed if seed is not None else sum(map(ord, code + kind)))
        T, drops, self.curve, self.edge, self.rim, self.centre = arrival(kind, lh, lw, pl, rng)
        # rank the arrivals over the coloured parts: the colour always finishes, at the curve's pace
        v = np.sort(T[pl]) if pl.any() else np.array([0.0, 1.0])
        T = np.searchsorted(v, T) / max(1, len(v) - 1) * 0.92
        self.T = T.astype(np.float32)
        self.drops = drops
        # watercolour texture: density along the fibres, and a faint granulation that stays
        self.fibre = (0.5 + 0.5 * np.tanh(fbm((h // 2, w // 2), rng, (6, 3, 1.5), (1, 0.6, 0.4), aniso=(0.5, 1.8)))).astype(np.float32)
        self.gran = ndi.gaussian_filter(rng.normal(0, 1, (h, w)), 0.8).astype(np.float32)
        self.gran /= self.gran.std() + 1e-6
        self._final = None

    def mask(self, p):
        f = self.curve(min(1.0, max(0.0, p)))
        m = np.clip((f - self.T) / self.edge + 0.5, 0, 1)
        m = m * m * (3 - 2 * m)
        if self.drops is not None:
            m = np.maximum(m, (self.drops <= f * 1.05).astype(np.float32))
        return m, f

    def layer(self, p):
        if p >= 1 and self._final is not None:
            return self._final
        h, w = self.shape
        m, f = self.mask(p) if p < 1 else (np.ones((self.lh, self.lw), np.float32), 1.0)
        up = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR), np.float32) / 255
        M = up(m)
        fib = np.asarray(Image.fromarray((self.fibre * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR), np.float32) / 255
        settle = max(0.0, (p - 0.8) / 0.2)                   # the wet look dries into the final colour
        dens = 0.78 + 0.22 * fib                             # uneven pigment along the paper fibres
        dens = dens + (1 - dens) * settle * 0.6
        rim = np.clip(1 - np.abs(M - 0.5) / 0.3, 0, 1) * self.rim * (1 - settle)
        cen = 0.0
        if self.centre > 0 and p < 1:                        # the drop's centre is darker while it spreads
            T_up = up(self.T / 0.92)
            cen = np.clip((f - T_up) * 2.0, 0, 1) * (1 - T_up) * self.centre * (1 - settle)
        dark = 1 - np.clip(rim + cen, 0, 0.45)
        g = 1 + 0.035 * self.gran                            # granulation, kept
        rgb = np.clip(self.col * (dark * g)[..., None], 0, 255)
        a = np.clip(M * self.soft * dens, 0, 1)
        im = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), 'RGBA')
        if p >= 1:
            self._final = im
        return im


def colour(entry, kind='bleed', dur=3.0, gap=0.1):
    """Bring a board Entry's colour in with one behaviour once the pen has drawn its lines."""
    if not MK._colour_path(entry.code):
        return MK.colour(entry, dur=min(dur, 2.2), gap=gap)
    st = {}

    def get():
        if 'i' not in st:
            st['i'] = Ink(entry.code, np.asarray(entry.d.layers(entry.scale)[0])[..., 3], kind)
        return st['i']

    def fn(c, lt, e):
        t0 = e.dur + gap
        if lt < t0:
            return
        lay = get().layer(min(1.0, (lt - t0) / dur))
        base = Image.new('RGBA', c.size, (0, 0, 0, 0))
        base.alpha_composite(lay, (e.d.box[0], e.d.box[1]))
        base.alpha_composite(c)
        c.paste(base)

    fn.sound = (entry.start + entry.dur + gap, dur, lambda: ((0.0, 1.0),))
    fn.scratches = lambda: []
    entry.extras.insert(0, fn)
