"""The film's lettering: the Gingsul brush (the user: « Use this font from now on »), drawn letter by letter.

The demo has only A-Z and a-z: its accents are blank and its digits and punctuation print a stamp. So: the small n
loses its top bar (it read « Oñi »), the bar is the hyphen, a small arch is the circumflex. Anything else the demo
cannot write raises an error instead of printing a stamp.
The font file is personal-use licensed: assets/fonts/private/ stays out of git (this repository is public)."""
import os
from functools import lru_cache
import numpy as np
from PIL import Image, ImageFont
from scipy import ndimage as ndi

FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'fonts', 'private', 'Gingsul.ttf')
CIRC = {'â': 'a', 'ê': 'e', 'î': 'i', 'ô': 'o', 'û': 'u'}
TRACK = 0.02
KANJI = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'fonts', 'OniKanji-subset.ttf')


@lru_cache(maxsize=4)
def _font(size):
    if not os.path.exists(FILE):
        raise FileNotFoundError('Gingsul is not in git (personal-use licence): put the user\'s « Gingsul Demo.ttf » at ' + FILE)
    return ImageFont.truetype(FILE, size)


def _raw(ch, size):
    """One glyph on a canvas 2 x size high, its baseline at 1.4 x size; returns (array, advance, left)."""
    f = _font(size)
    pad = size // 2
    im = Image.new('L', (int(f.getlength(ch)) + 2 * pad, 2 * size), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(im).text((pad, int(1.4 * size)), ch, font=f, fill=255, anchor='ls')
    return np.asarray(im).copy(), f.getlength(ch), pad


@lru_cache(maxsize=8)
def _n(size):
    """The small n in two: the arch (the letter) and the bar above it."""
    a, adv, pad = _raw('n', size)
    row = (a > 90).sum(1)
    ys = np.nonzero(row)[0]
    lab, k = ndi.label(ndi.binary_dilation(a > 60, iterations=max(1, size // 60)))
    cy = ndi.center_of_mass(a, lab, range(1, k + 1))
    big = sorted(range(k), key=lambda i: -int((a * (lab == i + 1)).sum(dtype=np.int64)))[:2]
    top = min(big, key=lambda i: cy[i][0]) + 1
    low = max(big, key=lambda i: cy[i][0]) + 1
    mid = (cy[top - 1][0] + cy[low - 1][0]) / 2
    up = np.isin(lab, [i + 1 for i in range(k) if cy[i][0] < mid])
    return a * ~up, a * up, adv, pad


def _crop(a):
    ys, xs = np.nonzero(a > 20)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def _part(a, size, poly, zoom=1.0, about=(0, 0), move=(0, 0)):
    """A piece of a glyph (polygon in 300ths of the size), enlarged about a point and moved."""
    from PIL import ImageDraw
    k = size / 300
    m = Image.new('L', a.shape[::-1], 0); ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in poly], fill=255)
    im = Image.fromarray(np.where(np.asarray(m) > 0, a, 0).astype(np.uint8))
    z = 1 / zoom; ax, ay = about[0] * k, about[1] * k
    return np.asarray(im.transform(im.size, Image.AFFINE, (z, 0, ax - z * (ax + move[0] * k), 0, z, ay - z * (ay + move[1] * k)), Image.BICUBIC))


def _R(size):
    """The demo's R reads « Th »: its P, with the right leg of its A."""
    p, adv, pad = _raw('P', size); a = _raw('A', size)[0]
    leg = _part(a, size, [(226, 300), (262, 290), (330, 425), (300, 440), (262, 400), (233, 343)], 1.08, (240, 330), (0, 14))
    w = max(p.shape[1], leg.shape[1]); f = lambda q: np.pad(q, ((0, 0), (0, w - q.shape[1])))
    return np.maximum(f(p), f(leg)), adv * 1.06, pad


def _k(size):
    """The demo's k reads « p »: its arms are made longer, and the hook on its stem goes."""
    a, adv, pad = _raw('k', size)
    stem = _part(a, size, [(171, 255), (240, 255), (220, 345), (214, 500), (130, 500), (155, 400), (165, 300)])
    arms = _part(a, size, [(221, 325), (340, 325), (340, 430), (218, 430)], 1.42, (222, 396))
    return np.maximum(stem, arms), adv * 1.2, pad


def pad_(size):
    return size // 2


def _glyph(ch, size):
    if ch in 'Rk':
        return {'R': _R, 'k': _k}[ch](size)
    if ch == 'n':
        arch, _, adv, pad = _n(size)
        return arch, adv, pad
    if ch == '-':
        _, bar, adv, pad = _n(size)
        b = _crop(bar)
        out = np.zeros((2 * size, b.shape[1] + 2 * pad), np.uint8)
        y = int(1.4 * size) - int(0.27 * size)
        out[y:y + b.shape[0], pad:pad + b.shape[1]] = b
        return out, b.shape[1] + 0.04 * size, pad
    if ch in CIRC:
        a, adv, pad = _glyph(CIRC[ch], size)
        ys, xs = np.nonzero(a > 90)
        c = Image.fromarray(_crop(_n(size)[0]))
        w = int(0.72 * (xs.max() - xs.min()))
        c = np.asarray(c.resize((w, int(c.height * w / c.width * 1.05)), Image.LANCZOS))
        y0, x0 = ys.min() - c.shape[0] - int(0.03 * size), (xs.min() + xs.max() - w) // 2
        a[y0:y0 + c.shape[0], x0:x0 + w] = np.maximum(a[y0:y0 + c.shape[0], x0:x0 + w], c)
        return a, adv, pad
    if ch in '’\'é':                      # the brush's short bar, turned: an apostrophe, an acute accent
        b = Image.fromarray(np.pad(_crop(_n(size)[1]), size // 3))
        up = ch == 'é'
        b = Image.fromarray(_crop(np.asarray(b.rotate(38 if up else 68, Image.BICUBIC))))
        w = int((0.17 if up else 0.10) * size)
        b = np.asarray(b.resize((w, int(b.height * w / b.width)), Image.LANCZOS))
        if not up:
            out = np.zeros((2 * size, w + 2 * pad_(size)), np.uint8); y = int(1.4 * size) - int(0.66 * size)
            out[y:y + b.shape[0], pad_(size):pad_(size) + w] = b
            return out, w + 0.03 * size, pad_(size)
        a, adv, pad = _glyph('e', size)
        ys, xs = np.nonzero(a > 90)
        y0, x0 = ys.min() - b.shape[0] - int(0.02 * size), (xs.min() + xs.max() - w) // 2 + int(0.03 * size)
        a[y0:y0 + b.shape[0], x0:x0 + w] = np.maximum(a[y0:y0 + b.shape[0], x0:x0 + w], b)
        return a, adv, pad
    if ch == ' ':
        return np.zeros((2 * size, size), np.uint8), 0.30 * size, 0
    if not ('a' <= ch <= 'z' or 'A' <= ch <= 'Z'):
        raise ValueError(f'the Gingsul demo cannot write « {ch} »')
    return _raw(ch, size)


def mask(text, size, pad=20):
    """The word as an ink mask (L image), cropped with a margin."""
    if text == '鬼':                      # the one Japanese character: Yuji Syuku (free, OFL), cut down to it
        im = Image.new('L', (2 * size, 2 * size), 0)
        from PIL import ImageDraw
        ImageDraw.Draw(im).text((size // 2, size // 4), text, font=ImageFont.truetype(KANJI, size), fill=255)
        return Image.fromarray(np.pad(_crop(np.asarray(im)), pad))
    out = np.zeros((2 * size, int((len(text) + 2) * size * 1.2)), np.uint8)
    x = float(size)
    for ch in text:
        a, adv, lp = _glyph(ch, size)
        x0 = int(round(x)) - lp
        out[:, x0:x0 + a.shape[1]] = np.maximum(out[:, x0:x0 + a.shape[1]], a)
        x += adv + TRACK * size
    b = _crop(out)
    return Image.fromarray(np.pad(b, pad))


# 鬼 in the order a hand writes it: ten strokes, their middle lines in fractions of the character
STROKES = [
    [(.29, .01), (.32, .07), (.25, .18)],
    [(.10, .20), (.17, .27), (.20, .45), (.20, .56)],
    [(.22, .20), (.62, .15), (.77, .19), (.69, .28), (.66, .50), (.64, .56)],
    [(.24, .37), (.42, .335), (.56, .355)],
    [(.41, .22), (.41, .47)],
    [(.24, .53), (.42, .505), (.59, .49)],
    [(.32, .57), (.24, .72), (.13, .87), (.02, .97)],
    [(.46, .55), (.465, .75), (.47, .85), (.60, .94), (.88, .95), (.93, .89), (.86, .68)],
    [(.58, .57), (.62, .62), (.54, .77), (.70, .76)],
    [(.65, .61), (.71, .67), (.735, .79)],
]


def kanji_clock(alpha):
    """When each pixel of 鬼 is inked, 0-1: stroke after stroke, along each stroke (9 outside the ink)."""
    ys, xs = np.nonzero(alpha > 0)
    x0, y0, w, h = xs.min(), ys.min(), np.ptp(xs) + 1, np.ptp(ys) + 1
    P = np.stack([(xs - x0) / w, (ys - y0) / h], 1)
    best, T = np.full(len(P), 9.0), np.zeros(len(P))
    L = [sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(q, q[1:])) + 0.10 for q in STROKES]   # +: the brush lifts
    t0 = 0.0
    for q, l in zip(STROKES, L):
        run = 0.0
        for a, b in zip(q, q[1:]):
            a, b = np.array(a), np.array(b); d = b - a; n = np.hypot(*d)
            u = np.clip(((P - a) @ d) / n ** 2, 0, 1)
            dist = np.hypot(*(P - a - u[:, None] * d).T)
            k = dist < best - 1e-6
            best[k], T[k] = dist[k], (t0 + run + u[k] * n) / sum(L)
            run += n
        t0 += l
    out = np.full(alpha.shape, 9.0, np.float32)
    out[ys, xs] = T / T.max() * 0.985
    return out
