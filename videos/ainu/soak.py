"""No pen (the user on Les Aïnous: « Don't use drawing effect »): each watercolour painting soaks into
the parchment as a whole, lines and washes together, the way wet paint spreads on paper.

The painting (assets/aquarelle/src/CODE.png) is laid on the board as a layer that multiplies onto the
paper (white stays clear). It arrives through a wet front that starts at two or three points inside the
picture's pigment and spreads outward with feathered, uneven edges; the pigment is darker at the wet
edge while it moves, and the picture is sharp from the first frame. Nothing is drawn stroke by stroke.

    import soak; soak.soak(entry, dur=2.2)
"""
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

from vox import asset

LOW = 4          # the mask is computed at 1/LOW of the painting's size
RIM = 0.10       # width of the wet front, in units of the spread


def _ease(u):
    u = min(1.0, max(0.0, u))
    return 1 - (1 - u) ** 2.2


def painting(code, size):
    """The painting as RGBA that multiplies onto the paper: white paper becomes transparent."""
    A = np.asarray(Image.open(asset('aquarelle/src/' + code + '.png')).convert('RGB').resize(size, Image.LANCZOS)).astype(np.float32) / 255
    a = np.clip((1 - A.min(2) - 0.035) / 0.965, 0, 1)
    rgb = np.where(a[..., None] > 1e-3, 1 - (1 - A) / np.maximum(a[..., None], 1e-3), 1)
    return np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8)


class Soak:
    def __init__(self, code, size, seeds=None, rgba=None):
        self.rgba = painting(code, size) if rgba is None else rgba
        h, w = self.rgba.shape[:2]
        size = (w, h)
        self.size = size
        low = LOW if rgba is None else 2                     # words are small: a finer mask
        lw, lh = max(8, w // low), max(8, h // low)
        self.low = (lw, lh)
        pig = np.asarray(Image.fromarray(self.rgba[..., 3]).resize((lw, lh), Image.BILINEAR)).astype(np.float32) / 255
        rng = np.random.default_rng(sum(map(ord, code)) * 13)
        part = ndi.binary_dilation(pig > 0.08, iterations=3)
        # where the paint lands first: given points (fractions of the picture), else the darkest masses
        if seeds:
            pts = [(int(fx * (lw - 1)), int(fy * (lh - 1))) for fx, fy in seeds]
        else:
            heavy = ndi.gaussian_filter(pig, max(lw, lh) / 30)
            pts = []
            for _ in range(3):
                y, x = np.unravel_index(int(np.argmax(heavy)), heavy.shape)
                pts.append((x, y))
                yy, xx = np.mgrid[:lh, :lw]
                heavy = heavy * (1 - np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * (max(lw, lh) / 5) ** 2)))
        src = np.ones((lh, lw), bool)
        for x, y in pts:
            src[y, x] = False
        d = ndi.distance_transform_edt(src)
        n1 = ndi.gaussian_filter(rng.normal(0, 1, (lh, lw)), max(lw, lh) / 22)
        n2 = ndi.gaussian_filter(rng.normal(0, 1, (lh, lw)), max(lw, lh) / 90)
        n1 /= n1.std() + 1e-6
        n2 /= n2.std() + 1e-6
        dmax = max(1.0, float(d[part].max()) if part.any() else float(d.max()))
        # feathered fingers: the front runs faster along the paint (wet paint pulls the water)
        self.rank = d / dmax + 0.16 * n1 + 0.05 * n2 - 0.10 * pig
        self.rank -= self.rank.min()
        self.rank /= max(1e-6, np.percentile(self.rank[part], 99) if part.any() else self.rank.max())
        self._final = None

    def layer(self, p):
        """The painting soaked in to progress p (0..1), RGBA PIL image of the painting's size."""
        if p >= 1:
            if self._final is None:
                self._final = Image.fromarray(self.rgba, 'RGBA')
            return self._final
        f = _ease(p) * (1 + RIM * 2)
        m = np.clip((f - self.rank) / RIM, 0, 1)
        rim = np.clip(1 - np.abs(m - 0.5) / 0.5, 0, 1) * (1 - p)            # the wet edge while it moves
        up = lambda a: np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize(self.size, Image.BILINEAR), np.float32) / 255
        M, R = up(m), up(rim)
        A = self.rgba.astype(np.float32)                                   # sharp from the start (the user: « blurry in the beginning »)
        A[..., :3] *= (1 - 0.20 * R[..., None])
        A[..., 3] *= M
        return Image.fromarray(np.clip(A, 0, 255).astype(np.uint8), 'RGBA')


def soak(entry, dur=2.2, seeds=None):
    """Make a board Entry arrive without the pen: its painting soaks in over dur seconds."""
    entry.nopen = True
    entry.max_dur = dur                  # the board and the word chain read the entrance's length from here
    st = {}

    def fn(c, lt, e):
        if lt < 0:
            return
        if 's' not in st:
            st['s'] = Soak(e.code, (e.d.box[2], e.d.box[3]), seeds or getattr(e, 'soak_seeds', None))
        c.alpha_composite(st['s'].layer(lt / dur), (e.d.box[0], e.d.box[1]))

    entry.extras.insert(0, fn)
    return entry


def write(text, size, dx, dy, at, dur=1.2, frac=False, anchor='m', colour=None):
    """Words soak in like the paintings (the user: « Give the text the same effect as images »):
    the same call as board.write, but no pen and no scratch."""
    import board as BD
    st = {}

    def fn(c, lt, e):
        if lt < at - e.start:
            return
        if 's' not in st:
            ink = BD._text_ink(text, size, colour)[0]
            pad = 24                                     # room for the wet edge
            a = np.zeros((ink.height + 2 * pad, ink.width + 2 * pad, 4), np.uint8)
            a[pad:pad + ink.height, pad:pad + ink.width] = np.asarray(ink)
            st['s'], st['pad'] = Soak(text, None, rgba=a), pad
        sk, pad = st['s'], st['pad']
        im = sk.layer((lt - (at - e.start)) / dur)
        if frac:
            bx, by, bw, bh = e.d.inkbox if frac == 'ink' else e.d.box
            px, py = bx + dx * bw, by + dy * bh
        else:
            px, py = BD.CW / 2 + dx, BD.CH / 2 + dy
        iw, ih = im.width - 2 * pad, im.height - 2 * pad
        x0 = int(px - (0 if anchor == 'l' else iw / 2)) - pad
        y0 = int(py - ih / 2) - pad
        c.alpha_composite(im, (x0, y0))

    fn.sound = (at, dur, lambda: ((0.0, 1.0),))       # its length, for the one-at-a-time chain
    fn.scratches = lambda: []                          # silent: no pen
    fn.dx, fn.dy, fn.frac, fn.size, fn.text, fn.anchor = dx, dy, frac, size, text, anchor
    return fn


def _spline(pts, k=24):
    """Catmull-Rom through the points: a route that bends like a brush stroke, not a ruler."""
    P = np.array(pts, float)
    if len(P) < 3:
        return np.linspace(P[0], P[-1], k * 2)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1:i + 3]
        for u in np.linspace(0, 1, k, endpoint=False):
            out.append(0.5 * (2 * p1 + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    out.append(P[-2])
    return np.array(out)


class Trickle:
    """A route as wet ink running along its path (the user: « make it ink trickle »): a line of
    uneven width whose wet head is a darker pooled bead, a pale bleed spreading a little behind
    it, the arrowhead filling last. Precomputed once as an arc-length field; each frame is a mask."""

    def __init__(self, pts, size, colour, width=9, arrow=True, seed=7):
        W, H = size
        rng = np.random.default_rng(seed)
        C = _spline([(x * W, y * H) for x, y in pts])
        seg = np.hypot(*np.diff(C, axis=0).T)
        s = np.concatenate([[0], np.cumsum(seg)])
        n = max(2, int(s[-1] / 2))
        u = np.linspace(0, s[-1], n)
        xy = np.stack([np.interp(u, s, C[:, 0]), np.interp(u, s, C[:, 1])], 1)
        # width breathes along the path (the brush loads and runs dry), with a small sideways wander
        wob = ndi.gaussian_filter1d(rng.normal(0, 1, n), 40)
        wob /= np.abs(wob).max() + 1e-6
        r = width / 2 * (1 + 0.40 * wob) * (0.85 + 0.15 * np.cos(np.linspace(0, 3.3, n)))
        nrm = np.gradient(xy, axis=0)[:, ::-1] * [1, -1]
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-6
        xy = xy + nrm * ndi.gaussian_filter1d(rng.normal(0, 1, n), 60)[:, None] * 30
        self.total = float(u[-1])
        self.xy, self.u, self.r = xy, u, r
        S = Image.new('F', size, 1e9)
        Hd = Image.new('F', size, 1e9)
        from PIL import ImageDraw
        d, dh = ImageDraw.Draw(S), ImageDraw.Draw(Hd)
        for i in range(n - 1, -1, -1):              # the nearest-to-start value wins
            x, y = xy[i]
            d.ellipse([x - r[i], y - r[i], x + r[i], y + r[i]], fill=float(u[i]))
            R = r[i] * 2.6
            dh.ellipse([x - R, y - R, x + R, y + R], fill=float(u[i]))
        if arrow:
            tip, back = xy[-1], xy[max(0, n - 12)]
            v = (tip - back) / (np.linalg.norm(tip - back) + 1e-6)
            p = np.array([-v[1], v[0]])
            L = width * 3.6
            tri = [tuple(tip + v * L * 0.35), tuple(tip - v * L + p * L * 0.55), tuple(tip - v * L - p * L * 0.55)]
            Ar = Image.new('F', size, 1e9)
            ImageDraw.Draw(Ar).polygon(tri, fill=self.total)
            self.total += 40.0                      # the head fills a moment after the line arrives
        self.S = np.asarray(S, np.float32)
        if arrow:
            self.S = np.minimum(self.S, np.asarray(Ar, np.float32))   # the line keeps its own order under the head
        self.H = ndi.gaussian_filter(np.asarray(Hd, np.float32).clip(0, 1e5), 2.0)
        self.H[np.asarray(Hd) > 1e8] = 1e9
        grain = ndi.gaussian_filter(rng.normal(0, 1, (H, W)), 1.2)
        self.grain = (1 + 0.10 * grain / (grain.std() + 1e-6)).astype(np.float32)
        self.colour = np.array(colour, np.float32)
        ys, xs = np.nonzero(np.asarray(Hd) < 1e8)
        pad = int(width * 4)
        self.crop = (max(0, xs.min() - pad), max(0, ys.min() - pad), min(W, xs.max() + pad), min(H, ys.max() + pad))

    def layer(self, p):
        x0, y0, x1, y1 = self.crop
        S, Hh, g = self.S[y0:y1, x0:x1], self.H[y0:y1, x0:x1], self.grain[y0:y1, x0:x1]
        L = _ease(p) * self.total
        line = np.clip((L - S) / 6.0, 0, 1)
        head = np.exp(-np.clip(L - S, 0, None) / 22.0) * line * (1 - min(1.0, max(0.0, (p - 0.85) / 0.15)))
        bleed = np.clip((L - 30 - Hh) / 40.0, 0, 1) * 0.10
        a = np.clip(np.maximum(line * (0.82 + 0.18 * head) * g, bleed), 0, 1)
        rgb = self.colour[None, None] * (1 - 0.35 * head[..., None])
        im = Image.fromarray(np.dstack([rgb * np.ones_like(a)[..., None], a * 255]).astype(np.uint8), 'RGBA')
        Lb = min(L, float(self.u[-1]))
        fade = 1 - min(1.0, max(0.0, (p - 0.8) / 0.2))
        if fade > 0 and L > 1:                      # the wet bead at the tip: a pooled drop that runs ahead
            from PIL import ImageDraw
            i = int(np.searchsorted(self.u, Lb))
            i = min(i, len(self.u) - 1)
            x, y = self.xy[i] - (x0, y0)
            R = self.r[i] * 1.75
            bead = Image.new('L', im.size, 0)
            ImageDraw.Draw(bead).ellipse([x - R, y - R * 0.9, x + R, y + R * 0.9], fill=int(235 * fade))
            bead = bead.filter(ImageFilter.GaussianBlur(1.2))
            dark = Image.new('RGBA', im.size, tuple(int(v * 0.6) for v in self.colour) + (0,))
            dark.putalpha(bead)
            im = Image.alpha_composite(im, dark)
        return im, (x0, y0)


def trickle(pts, at, dur=1.6, arrow=True, width=9, colour=None):
    """A map route that runs in as wet ink, between points given as fractions of the painting's box."""
    st = {}
    if colour is None:
        from ta import ACCENT as colour

    def fn(c, lt, e):
        if lt < at - e.start:
            return
        if 't' not in st:
            bx, by, bw, bh = e.d.box
            st['t'] = Trickle(pts, (bw, bh), colour, width, arrow, seed=int(at * 100) % 997)
        im, (x0, y0) = st['t'].layer((lt - (at - e.start)) / dur)
        c.alpha_composite(im, (e.d.box[0] + x0, e.d.box[1] + y0))

    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    fn.scratches = lambda: []
    return fn


def nib(text, size, dx, dy, at, dur=None, frac=False, anchor='m', colour=None):
    """Words written with a dip pen (the user: « make the text written with ink nib »): letter after
    letter in the hand's order, the ink wet and dark where the nib has just passed, with a slight
    bleed into the paper, drying to the film's ink a moment later; a small pool where the nib lands.
    The same call as board.write; the nib's scratch is heard while it writes."""
    import board as BD
    import plates as PL
    dur = dur or max(0.6, 0.12 * len(text.replace(' ', '')))
    WET = 0.45                                   # seconds for the ink to dry
    st = {}

    def fn(c, lt, e):
        lt0 = lt - (at - e.start)
        if lt0 < 0:
            return
        if 'ink' not in st:
            ink, T, spans = BD._text_ink(text, size, colour)
            pad = 10
            a = np.zeros((ink.height + 2 * pad, ink.width + 2 * pad, 4), np.uint8)
            a[pad:pad + ink.height, pad:pad + ink.width] = np.asarray(ink)
            # cursive (the user): one joined-up line, so the nib travels left to right along the
            # script's slant, letter after letter, instead of the print-letter stroke order
            hh, ww = a.shape[:2]
            yy, xx = np.mgrid[:hh, :ww].astype(np.float32)
            sweep = xx + 0.36 * (hh - yy)
            on = a[..., 3] > 0
            lo, hi = sweep[on].min(), sweep[on].max()
            Tp = np.where(on, (sweep - lo) / max(1.0, hi - lo), 9.0).astype(np.float32)
            Tp = np.where(on, Tp * 0.985, 9.0).astype(np.float32)
            st.update(ink=a.astype(np.float32), T=Tp, pad=pad, final=Image.fromarray(a, 'RGBA'))
        a, T, pad = st['ink'], st['T'], st['pad']
        p = lt0 / dur
        if frac:
            bx, by, bw, bh = e.d.inkbox if frac == 'ink' else e.d.box
            px, py = bx + dx * bw, by + dy * bh
        else:
            px, py = BD.CW / 2 + dx, BD.CH / 2 + dy
        iw, ih = a.shape[1] - 2 * pad, a.shape[0] - 2 * pad
        x0 = int(px - (0 if anchor == 'l' else iw / 2)) - pad
        y0 = int(py - ih / 2) - pad
        if p >= 1 + WET / dur:
            c.alpha_composite(st['final'], (x0, y0))
            return
        shown = np.clip((p - T) / 0.004, 0, 1)
        age = np.where(shown > 0, (p - T) * dur, 0)
        wet = np.exp(-age / (WET / 2.5)) * shown
        out = a.copy()
        out[..., 3] *= shown
        out[..., :3] *= (1 - 0.45 * wet[..., None])                        # fresh ink: darker, glossy
        bleed = ndi.gaussian_filter(out[..., 3] * wet, 1.6) * 0.55          # the wet line spreads a hair into the paper
        tip = (np.abs(p - T) < 0.012) & (a[..., 3] > 0)                     # a small pool under the nib
        if tip.any():
            bleed += ndi.gaussian_filter(tip.astype(np.float32) * 255, 2.2) * 1.4
        out[..., 3] = np.clip(np.maximum(out[..., 3], bleed), 0, 255)
        c.alpha_composite(Image.fromarray(out.astype(np.uint8), 'RGBA'), (x0, y0))

    fn.sound = (at, dur, lambda: ((0.0, 1.0),))                           # the nib's scratch, one joined-up line
    fn.dx, fn.dy, fn.frac, fn.size, fn.text, fn.anchor = dx, dy, frac, size, text, anchor
    return fn
