"""Felt-tip marker colouring, laid in code over the pen's ink lines (the user's « real felt-tip marker
application » style: broad chisel strokes, visible parallel nib streaks, uneven pressure, overlaps that
darken, colouring that runs outside the lines; the black lines stay on top).

Colours are chosen per drawing: a few seed points, each with a colour name, are spread to the black
lines by a watershed over the ink (`SEEDS` below). The marker then fills each region with parallel strokes
at a hand angle; each stroke overshoots its region by a few px (sometimes much more), so colour crosses
the contours the way a real hand does. Strokes are laid one by one, back and forth, one colour (one
marker) at a time, and the board reveals them in that order after the pen has drawn the lines.
"""
import math
import os
from functools import lru_cache
import numpy as np
from PIL import Image

# the film's marker set (Yayoi Japan, earthy; no red: red is the sun's alone)
INKS = {
    'hemp':   (226, 204, 160),   # undyed hemp, Himiko's robe
    'linen':  (214, 200, 172),   # greyer cloth
    'skin':   (242, 210, 178),
    'hair':   (104, 80, 62),
    'indigo': (92, 112, 156),    # faded indigo
    'straw':  (232, 198, 110),   # thatch, rice
    'wood':   (176, 132, 88),
    'greywood': (150, 134, 112),
    'ochre':  (214, 160, 72),
    'bronze': (150, 160, 110),   # greenish bronze
    'pine':   (110, 140, 96),
    'moss':   (150, 168, 104),
    'stone':  (168, 164, 154),
    'earth':  (190, 160, 118),
    'fire':   (236, 176, 70),
    'smoke':  (190, 190, 186),
    'polish': (214, 214, 190),   # a mirror's polished face
    'bone':   (236, 224, 196),
    'grey':   (170, 166, 160),   # greying hair
}

# per drawing: (fx, fy, ink) in fractions of the drawing's box
SEEDS = {
    'G24': [
        (0.37, 0.30, 'wood'), (0.44, 0.30, 'wood'), (0.52, 0.30, 'wood'), (0.45, 0.50, 'wood'),
        (0.55, 0.55, 'wood'), (0.62, 0.62, 'wood'),
        (0.30, 0.11, 'stone'), (0.37, 0.07, 'stone'), (0.45, 0.08, 'stone'),
        (0.62, 0.35, 'greywood'), (0.70, 0.45, 'greywood'), (0.75, 0.60, 'greywood'), (0.67, 0.28, 'greywood'), (0.72, 0.68, 'greywood'), (0.67, 0.70, 'greywood'),
        (0.27, 0.60, 'bronze'), (0.37, 0.62, 'bronze'), (0.45, 0.55, 'bronze'), (0.30, 0.72, 'bronze'),
        (0.40, 0.70, 'bronze'), (0.24, 0.52, 'bronze'),
        (0.12, 0.80, 'indigo'), (0.25, 0.90, 'indigo'), (0.50, 0.90, 'indigo'), (0.75, 0.88, 'indigo'),
        (0.90, 0.84, 'indigo'), (0.60, 0.76, 'indigo'), (0.40, 0.93, 'indigo'), (0.08, 0.76, 'indigo'),
        (0.42, 0.82, 'moss'), (0.49, 0.85, 'moss'), (0.56, 0.87, 'moss'), (0.62, 0.85, 'moss'),
        (0.69, 0.83, 'moss'), (0.76, 0.81, 'moss'),
    ],
    'G26': [
        (0.30, 0.35, 'bronze'), (0.70, 0.35, 'bronze'), (0.50, 0.27, 'bronze'), (0.50, 0.60, 'bronze'),
        (0.28, 0.50, 'bronze'), (0.72, 0.50, 'bronze'),
        (0.50, 0.42, 'polish'), (0.40, 0.42, 'polish'), (0.60, 0.45, 'polish'),
        (0.23, 0.47, 'skin'), (0.28, 0.60, 'skin'), (0.75, 0.47, 'skin'), (0.70, 0.60, 'skin'),
        (0.31, 0.68, 'skin'), (0.66, 0.68, 'skin'),
        (0.15, 0.80, 'hemp'), (0.25, 0.90, 'hemp'), (0.85, 0.80, 'hemp'), (0.75, 0.90, 'hemp'),
        (0.10, 0.85, 'hemp'), (0.90, 0.86, 'hemp'),
    ],
    'G27': [
        (0.48, 0.08, 'straw'), (0.56, 0.08, 'straw'), (0.50, 0.15, 'wood'), (0.36, 0.18, 'wood'),
        (0.62, 0.18, 'wood'),
        (0.30, 0.32, 'none'), (0.50, 0.25, 'none'), (0.70, 0.30, 'none'), (0.40, 0.30, 'none'),
        (0.60, 0.32, 'none'), (0.80, 0.34, 'none'), (0.20, 0.36, 'none'),
        (0.08, 0.46, 'straw'), (0.38, 0.50, 'straw'), (0.42, 0.52, 'straw'), (0.36, 0.53, 'straw'), (0.92, 0.50, 'straw'),
        (0.06, 0.54, 'wood'), (0.36, 0.57, 'wood'), (0.92, 0.57, 'wood'),
        (0.20, 0.53, 'none'), (0.52, 0.53, 'none'), (0.82, 0.56, 'none'), (0.19, 0.47, 'none'),
        (0.22, 0.58, 'none'), (0.51, 0.48, 'none'), (0.54, 0.58, 'none'), (0.82, 0.50, 'none'), (0.84, 0.60, 'none'),
        (0.155, 0.525, 'bronze'), (0.49, 0.525, 'bronze'), (0.792, 0.545, 'bronze'),
        (0.24, 0.40, 'pine'), (0.56, 0.41, 'pine'), (0.86, 0.43, 'pine'),
        (0.05, 0.70, 'hemp'), (0.12, 0.73, 'hemp'), (0.17, 0.77, 'hemp'), (0.22, 0.72, 'hemp'),
        (0.26, 0.71, 'hemp'), (0.37, 0.72, 'hemp'), (0.45, 0.72, 'hemp'), (0.50, 0.77, 'hemp'),
        (0.55, 0.72, 'hemp'), (0.61, 0.72, 'hemp'), (0.73, 0.70, 'hemp'), (0.80, 0.73, 'hemp'),
        (0.88, 0.72, 'hemp'), (0.94, 0.72, 'hemp'),
    ],
    'G28': [
        (0.08, 0.43, 'greywood'), (0.18, 0.43, 'greywood'), (0.08, 0.31, 'stone'), (0.17, 0.31, 'stone'),
        (0.06, 0.62, 'linen'), (0.17, 0.62, 'linen'), (0.06, 0.76, 'greywood'), (0.17, 0.76, 'greywood'),
        (0.09, 0.36, 'skin'), (0.18, 0.35, 'skin'), (0.37, 0.31, 'skin'), (0.92, 0.52, 'skin'),
        (0.30, 0.55, 'indigo'), (0.40, 0.60, 'indigo'), (0.35, 0.80, 'indigo'), (0.45, 0.85, 'indigo'),
        (0.44, 0.45, 'indigo'), (0.48, 0.40, 'indigo'), (0.36, 0.52, 'ochre'),
        (0.60, 0.20, 'hemp'), (0.62, 0.32, 'hemp'), (0.67, 0.30, 'hemp'), (0.62, 0.06, 'hair'),
        (0.60, 0.42, 'wood'), (0.75, 0.42, 'wood'), (0.85, 0.42, 'wood'), (0.52, 0.58, 'wood'),
        (0.70, 0.55, 'wood'), (0.82, 0.58, 'wood'), (0.48, 0.32, 'wood'),
        (0.58, 0.82, 'straw'), (0.66, 0.80, 'straw'), (0.73, 0.80, 'straw'), (0.80, 0.78, 'straw'),
        (0.87, 0.77, 'straw'), (0.72, 0.72, 'straw'), (0.62, 0.74, 'straw'),
        (0.92, 0.62, 'hemp'), (0.88, 0.70, 'hemp'), (0.90, 0.47, 'hair'),
    ],
    'G29': [
        (0.12, 0.25, 'skin'), (0.15, 0.32, 'skin'), (0.82, 0.42, 'skin'), (0.86, 0.50, 'skin'),
        (0.04, 0.12, 'hemp'), (0.95, 0.25, 'hemp'),
        (0.38, 0.45, 'bone'), (0.55, 0.48, 'bone'), (0.70, 0.62, 'bone'), (0.62, 0.52, 'bone'),
        (0.48, 0.65, 'fire'), (0.55, 0.72, 'fire'), (0.45, 0.72, 'fire'),
        (0.38, 0.77, 'wood'), (0.60, 0.80, 'wood'), (0.42, 0.84, 'wood'),
        (0.20, 0.88, 'stone'), (0.30, 0.90, 'stone'), (0.70, 0.88, 'stone'), (0.78, 0.82, 'stone'),
        (0.45, 0.95, 'stone'), (0.62, 0.92, 'stone'),
    ],
    'G30': [
        (0.55, 0.30, 'skin'), (0.62, 0.25, 'skin'), (0.50, 0.45, 'skin'),
        (0.82, 0.15, 'hemp'), (0.88, 0.30, 'hemp'), (0.75, 0.10, 'hemp'),
        (0.20, 0.62, 'linen'), (0.45, 0.60, 'linen'), (0.70, 0.50, 'linen'), (0.85, 0.75, 'linen'),
        (0.30, 0.78, 'linen'), (0.60, 0.85, 'linen'),
        (0.30, 0.58, 'moss'), (0.25, 0.55, 'moss'), (0.38, 0.60, 'moss'), (0.48, 0.74, 'moss'),
        (0.58, 0.73, 'moss'), (0.78, 0.62, 'moss'), (0.72, 0.73, 'moss'), (0.85, 0.63, 'moss'),
        (0.30, 0.52, 'stone'), (0.47, 0.75, 'stone'), (0.70, 0.59, 'stone'), (0.51, 0.55, 'stone'),
    ],
    'G31': [
        (0.46, 0.37, 'skin'), (0.45, 0.42, 'skin'), (0.47, 0.45, 'skin'), (0.48, 0.80, 'skin'),
        (0.55, 0.80, 'skin'),
        (0.40, 0.32, 'grey'), (0.36, 0.42, 'grey'), (0.33, 0.36, 'grey'),
        (0.30, 0.60, 'hemp'), (0.60, 0.60, 'hemp'), (0.45, 0.55, 'hemp'), (0.20, 0.85, 'hemp'),
        (0.60, 0.88, 'hemp'), (0.40, 0.90, 'hemp'), (0.65, 0.75, 'hemp'), (0.35, 0.75, 'hemp'),
        (0.42, 0.67, 'indigo'), (0.48, 0.68, 'indigo'), (0.44, 0.72, 'indigo'),
        (0.82, 0.80, 'bronze'), (0.86, 0.88, 'bronze'), (0.88, 0.78, 'bronze'), (0.85, 0.82, 'polish'),
        (0.86, 0.91, 'wood'),
    ],
    'G25': [
        (0.47, 0.17, 'skin'), (0.43, 0.19, 'skin'), (0.53, 0.15, 'skin'), (0.47, 0.24, 'skin'),   # face, neck
        (0.45, 0.71, 'skin'), (0.51, 0.73, 'skin'),                                             # hands
        (0.43, 0.06, 'hair'), (0.55, 0.06, 'hair'), (0.41, 0.11, 'hair'), (0.57, 0.13, 'hair'),
        (0.60, 0.25, 'hair'), (0.63, 0.29, 'hair'),
        (0.60, 0.21, 'indigo'),                                                                 # ribbon
        (0.45, 0.56, 'indigo'), (0.55, 0.56, 'indigo'), (0.50, 0.62, 'indigo'),                 # sash
        (0.35, 0.40, 'hemp'), (0.62, 0.40, 'hemp'), (0.30, 0.65, 'hemp'), (0.68, 0.65, 'hemp'),
        (0.18, 0.85, 'hemp'), (0.85, 0.88, 'hemp'), (0.50, 0.85, 'hemp'), (0.55, 0.42, 'hemp'),
        (0.48, 0.30, 'hemp'), (0.40, 0.85, 'hemp'), (0.62, 0.85, 'hemp'),
    ],
}


def _regions(la, seeds):
    """Label map: 0 = paper, k = seed k's region (a watershed over the ink, inside the silhouette)."""
    from scipy import ndimage as ndi
    from skimage.segmentation import watershed
    from skimage.morphology import disk
    ink = la > 60
    # shapes cut by the picture's edge (sleeves leaving the frame): close them along that edge, only
    # where ink reaches it
    edge = np.zeros_like(ink)
    ys_, xs_ = np.nonzero(ink)
    if len(ys_):
        t_, b_, l_, r_ = ys_.min(), ys_.max(), xs_.min(), xs_.max()   # the picture's edge is the ink's box
        near = ndi.binary_dilation(ink, iterations=8)
        edge[t_, l_:r_ + 1] = near[t_, l_:r_ + 1]; edge[b_, l_:r_ + 1] = near[b_, l_:r_ + 1]
        edge[t_:b_ + 1, l_] = near[t_:b_ + 1, l_]; edge[t_:b_ + 1, r_] = near[t_:b_ + 1, r_]
        edge = ndi.binary_closing(edge, structure=np.ones((1, 41))) | ndi.binary_closing(edge, structure=np.ones((41, 1)))
        edge = ndi.binary_dilation(edge, iterations=1)
    ink = ink | edge
    sil = ndi.binary_closing(ink, structure=disk(6), iterations=1)
    sil = ndi.binary_fill_holes(sil)
    sil = ndi.binary_opening(sil, structure=disk(2))
    h, w = la.shape
    markers = np.zeros((h, w), np.int32)
    markers[~ndi.binary_dilation(sil, iterations=3)] = len(seeds) + 1      # the paper around
    for k, (fx, fy, _) in enumerate(seeds, 1):
        x, y = int(fx * w), int(fy * h)
        markers[max(0, y - 3):y + 4, max(0, x - 3):x + 4] = k
    elev = ndi.gaussian_filter(la.astype(np.float32), 1.2)
    lab = watershed(elev, markers)
    lab[lab == len(seeds) + 1] = 0
    lab[~sil] = 0
    return lab


def _noise1(n, rng, scale):
    """Smooth 1-D noise of length n, features about `scale` samples wide, around 0 (std ~1)."""
    m = max(2, int(n / max(scale, 1)) + 3)
    pts = rng.normal(0, 1, m)
    xs = np.linspace(0, m - 1, n)
    i = np.floor(xs).astype(int).clip(0, m - 2)
    f = xs - i
    f = f * f * (3 - 2 * f)
    return pts[i] * (1 - f) + pts[i + 1] * f


class Stroke:
    __slots__ = ('y0', 'x0', 'dens', 'frac', 'ink', 'length', 'x')


def _strokes(la, lab, seeds, rng, width):
    """Every marker stroke: a density patch (how much ink), and for each pixel the fraction of the
    stroke's length at which the nib passes it."""
    h, w = la.shape
    yy, xx = np.mgrid[0:h, 0:w]
    out = []
    by_ink = {}
    for k, (_, _, ink) in enumerate(seeds, 1):
        by_ink.setdefault(ink, []).append(k)
    by_ink.pop('none', None)                         # regions left as bare paper
    order = sorted(by_ink, key=lambda i: -sum((lab == k).sum() for k in by_ink[i]))
    from scipy import ndimage as ndi
    for ink in order:
        col = np.array(INKS[ink], np.float32) / 255
        od = -np.log(np.clip(col, 0.03, 1))             # optical density of one coat
        mask = np.isin(lab, by_ink[ink])
        if mask.sum() < 30:
            continue
        theta = math.radians(rng.uniform(22, 48) * (1 if rng.random() < 0.75 else -1))
        u = np.array([math.cos(theta), math.sin(theta)])
        nrm = np.array([-u[1], u[0]])
        grown = ndi.binary_dilation(mask, iterations=2)
        ys, xs = np.nonzero(grown)
        sig = xs * nrm[0] + ys * nrm[1]
        tau = xs * u[0] + ys * u[1]
        step = width * 0.72
        s = sig.min() + step * 0.5
        flip = False
        while s < sig.max():
            sel = np.abs(sig - s) < 0.6
            if sel.any():
                ts = np.sort(tau[sel])
                gaps = np.nonzero(np.diff(ts) > 3.0)[0]
                runs = np.split(ts, gaps + 1)
                for r in runs:
                    if r[-1] - r[0] < 3:
                        continue
                    ov0 = rng.uniform(2, 8) if rng.random() > 0.12 else rng.uniform(12, 26)
                    ov1 = rng.uniform(2, 8) if rng.random() > 0.12 else rng.uniform(12, 26)
                    a, b = r[0] - ov0, r[-1] + ov1
                    st = _one(s + rng.normal(0, 0.8), a, b, u, nrm, width * rng.uniform(0.9, 1.05),
                              od, rng, flip, h, w)
                    if st is not None:
                        st.ink = ink
                        out.append(st)
                    flip = not flip
            s += width * rng.uniform(0.58, 0.86)
    return out


def _one(s, a, b, u, nrm, wd, od, rng, flip, h, w):
    """One chisel stroke along u, centred s across, from a to b along."""
    L = b - a
    corners = []
    for t_ in (a, b):
        for o in (-wd / 2 - 2, wd / 2 + 2):
            corners.append((t_ * u[0] + (s + o) * nrm[0], t_ * u[1] + (s + o) * nrm[1]))
    cx = [c[0] for c in corners]; cy = [c[1] for c in corners]
    x0, x1 = max(0, int(min(cx)) - 1), min(w, int(max(cx)) + 2)
    y0, y1 = max(0, int(min(cy)) - 1), min(h, int(max(cy)) + 2)
    if x1 <= x0 or y1 <= y0:
        return None
    yy, xx = np.mgrid[y0:y1, x0:x1]
    sg = xx * nrm[0] + yy * nrm[1] - s
    tt = xx * u[0] + yy * u[1] - a
    n_t = max(4, int(L) + 1)
    wob = _noise1(n_t, rng, 40) * 1.2                   # the hand's small wander across
    press = 1 + 0.10 * _noise1(n_t, rng, 30)            # pressure along the stroke
    ti = np.clip(tt, 0, n_t - 1).astype(int)
    half = wd / 2 * (0.94 + 0.06 * press[ti])
    over = np.maximum(np.maximum(-tt, tt - L), 0)
    d = np.hypot(sg - wob[ti], over * 1.6)              # nib ends: slightly rounded, a little squared
    inside = d <= half
    if not inside.any():
        return None
    edge = np.clip(1 - (half - d) / 2.2, 0, 1)          # ink pools at the nib's two edges
    soft = np.clip((half + 0.8 - d) / 1.6, 0, 1)        # anti-aliased side
    n_s = int(wd) + 6
    streak = 0.86 + 0.14 * np.tanh(_noise1(n_s, rng, 2.2))   # the nib's fibres: parallel streaks
    si = np.clip(sg - wob[ti] + n_s / 2, 0, n_s - 1).astype(int)
    f = tt / max(L, 1)
    if flip:
        f = 1 - f
    start = 1 + 0.35 * np.exp(-np.clip(f * L, 0, None) / 4)      # a little blot where the nib lands
    tail = np.where(f > 0.86, 1 - (f - 0.86) / 0.14 * 0.45, 1.0)  # it runs drier as it lifts
    sp_ = streak[si]
    dry = np.where(f > 0.86, sp_ ** 3, sp_)
    amt = 0.78 * press[ti] * start * tail * dry * (1 + 0.22 * edge) * soft
    amt = np.where(inside | (soft > 0), amt, 0).astype(np.float32)
    st = Stroke()
    st.y0, st.x0 = y0, x0
    st.dens = (amt[..., None] * od[None, None, :]).astype(np.float16)
    st.frac = np.clip(f, 0, 1).astype(np.float16)
    st.length = L
    st.x = (x0 + x1) / 2
    return st


class Colouring:
    """All the strokes of one drawing, and their timing (0..1 of the colouring's duration)."""

    def __init__(self, code, la, seed=7, width=None):
        rng = np.random.default_rng(hash(code) % 2 ** 32 if seed is None else seed + sum(map(ord, code)))
        h, w = la.shape
        width = width or max(14, min(30, round(min(h, w) / 34)))
        self.shape = (h, w)
        self.lab = _regions(la, SEEDS[code])
        self.strokes = _strokes(la, self.lab, SEEDS[code], rng, width)
        lift = 0.012                                    # pen-lift between strokes, as a share of the length
        tot = sum(s.length for s in self.strokes) * (1 + lift) + 1e-6
        t = 0.0
        self.times = []
        for s in self.strokes:
            d = s.length / tot
            self.times.append((t, t + d))
            t += d * (1 + lift)
        self._state = (-1.0, 0, np.zeros((h, w, 3), np.float32))
        self._final = None

    def density(self, p):
        """Optical density laid down by progress p (0..1)."""
        h, w = self.shape
        if p >= 1 and self._final is not None:
            return self._final
        lp, k, D = self._state
        if p < lp:
            k, D = 0, np.zeros((h, w, 3), np.float32)
        D = D.copy() if k == 0 else D
        while k < len(self.strokes) and self.times[k][1] <= p:
            s = self.strokes[k]
            hh, ww = s.dens.shape[:2]
            D[s.y0:s.y0 + hh, s.x0:s.x0 + ww] += s.dens.astype(np.float32)
            k += 1
        self._state = (p, k, D)
        out = D
        if k < len(self.strokes) and self.times[k][0] < p:
            s = self.strokes[k]
            a, b = self.times[k]
            q = (p - a) / (b - a)
            hh, ww = s.dens.shape[:2]
            out = D.copy()
            out[s.y0:s.y0 + hh, s.x0:s.x0 + ww] += s.dens.astype(np.float32) * (s.frac[..., None] <= q)
        if p >= 1:
            self._final = out
        return out

    def layer(self, p):
        """The marker colour as an RGBA layer (multiply-like: transparent where no ink)."""
        D = self.density(p)
        col = np.exp(-D)                                # what the paper would look like under the ink
        a = 1 - col.min(axis=2)                          # coverage, so it composites over any paper
        a = np.clip(a * 1.0, 0, 1)
        rgb = np.where(a[..., None] > 1e-4, 1 - (1 - col) / np.maximum(a[..., None], 1e-4), 1)
        img = np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8)
        return Image.fromarray(img, 'RGBA')


WIDTH = 48                  # the user chose C: a broad chisel marker (48 px at scale 1)
ON = os.environ.get('VOX_MARKER', '1') == '1'      # VOX_MARKER=0: the ink-only film, unchanged


def colour(entry, dur=2.2, gap=0.1):
    """Colour a board Entry with markers once the pen has drawn its lines: an extra laid UNDER the
    lines (and under any later mark: the sun, words), with the felt-tip's squeak, stroke by stroke."""
    if not ON or entry.code not in SEEDS:
        return
    st = {}

    def get():
        if 'c' not in st:
            lines = entry.d.layers(entry.scale)[0]
            st['c'] = Colouring(entry.code, np.asarray(lines)[..., 3], width=round(WIDTH * entry.scale))
        return st['c']

    def fn(c, lt, e):
        t0 = e.dur + gap
        if lt < t0:
            return
        p = min(1.0, (lt - t0) / dur)
        lay = get().layer(p)
        x0, y0 = e.d.box[0], e.d.box[1]
        base = Image.new('RGBA', c.size, (0, 0, 0, 0))
        base.alpha_composite(lay, (x0, y0))
        base.alpha_composite(c)
        c.paste(base)

    start = entry.start + entry.dur + gap
    fn.sound = (start, dur, lambda: ((0.0, 1.0),))

    def scratches():
        C = get()
        out, a = [], None
        for (t0, t1) in C.times:                       # one squeak per ~0.25 s of strokes
            if a is None:
                a = t0
            if t1 - a >= 0.25 / dur or t1 >= C.times[-1][1]:
                out.append((start + a * dur, max(0.12, (t1 - a) * dur)))
                a = None
        return out
    fn.scratches = scratches
    entry.extras.insert(0, fn)
