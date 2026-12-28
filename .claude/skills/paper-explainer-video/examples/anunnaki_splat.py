"""Ink-splatter colouring: once the pen has drawn a drawing's lines, the user's colours flood in the way
the ink moves in the user's footage (assets/splat/ink_splatters.mp4, « Some Ink Splatters »).

The footage holds eight takes, and each one is a behaviour of its own (TAKES):

    1 creep      a bloom that creeps upward in feathery fingers
    2 star       a starburst: spiky fibres pushing out in every direction
    3 spatter    a splat thrown down, droplets flung around it, runs dripping below
    4 flood      a drop that floods out in a soft dark wave, streaks radiating
    5 corner     a splash from the lower-left corner, washing up and across, droplets ahead
    6 diagonal   a diagonal throw with shards and droplets scattered along it
    7 comet      a wide bloom with a trail behind it, spreading sideways
    8 rise       translucent fingers rising from the bottom edge

A drawing coloured with take k plays that take's ink, frame by frame, as the colour's mask: the take
is cropped to where its ink ends up, stretched (at most 1.4 : 1) over the drawing's colour, and set
side by side when the drawing is much wider than the take; anchored takes (creep, corner, rise) keep
their origin at the drawing's edge. The grey of the footage is kept, so soft takes stay soft. Once the
take's own motion is spent, the ink keeps spreading from its edges until the whole drawing is
coloured, starting at the pace the take had and easing into the last corners.
The colour is the marker's (marker._from_colour: the user's colours, lightened so the black lines
read through); the lines stay on top.

    import splat; splat.colour(entry, take=3)       # instead of marker.colour(entry)
"""
import os
import subprocess

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import marker as MK

SRC = 'assets/splat/ink_splatters.mp4'
CACHE = 'out/_splat_mattes.npy'
MW, MH = 320, 180                       # the mattes are kept small; they are scaled up per drawing
TAKES = {1: (0, 238), 2: (238, 476), 3: (476, 714), 4: (714, 952),
         5: (952, 1190), 6: (1190, 1428), 7: (1428, 1666), 8: (1666, 1904)}
NAMES = {1: 'creep', 2: 'star', 3: 'spatter', 4: 'flood', 5: 'corner', 6: 'diagonal', 7: 'comet', 8: 'rise'}
TITLES = {1: 'Floraison montante', 2: 'Étoile d’encre', 3: 'Éclaboussure qui coule', 4: 'Inondation',
          5: 'Vague du coin', 6: 'Jet diagonal', 7: 'Comète', 8: 'Doigts qui montent'}
ANCHOR = {1: 'bottom', 5: 'bottom-left', 8: 'bottom'}   # takes that grow from an edge
NOFLIP = {5, 8}
PLAY = 0.72                             # share of the colouring time the take itself plays
SPREAD = 0.3                            # when the spread past the take's ink begins
LOW = 4                                 # masks are computed at 1/LOW of the drawing's size
_M = None
_INFO = {}


def mattes():
    """Ink coverage of every frame of the footage, 0..255, cached."""
    global _M
    if _M is None:
        if not os.path.exists(CACHE):
            raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', SRC, '-map', '0:v:0', '-vf',
                                  f'scale={MW}:{MH},format=gray', '-f', 'rawvideo', '-'],
                                 capture_output=True, check=True).stdout
            a = 255 - np.frombuffer(raw, np.uint8).reshape(-1, MH, MW)
            os.makedirs(os.path.dirname(CACHE), exist_ok=True)
            np.save(CACHE, a)
        _M = np.load(CACHE, mmap_mode='r')
    return _M


def info(k):
    """A take's active frames (until its ink stops moving) and the crop where its ink ends up."""
    if k not in _INFO:
        M = mattes()
        a, b = TAKES[k]
        b = min(b, len(M))
        while b - 1 > a and M[b - 1].mean() > 250:     # filler frames at the very end
            b -= 1
        cov = (M[a:b] > 60).mean((1, 2))
        c0, c1 = cov[:3].min(), cov[-1]
        s = a + int(np.argmax(cov > c0 + 0.005))        # the first frame with moving ink
        e = a + int(np.argmax(cov >= c0 + 0.97 * (c1 - c0)))
        e = max(e, s + 24)
        last = M[e] > 40                                # crop to the main splat; flung drops beyond
        lab, nl = ndi.label(ndi.binary_dilation(last, iterations=2))   # its edge would only land on paper
        big = lab == 1 + int(np.argmax(ndi.sum(last, lab, range(1, nl + 1))))
        ys, xs = np.nonzero(big)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        mx, my = int((x1 - x0) * 0.06), int((y1 - y0) * 0.06)
        crop = (max(0, x0 - mx), max(0, y0 - my), min(MW, x1 + mx), min(MH, y1 + my))
        _INFO[k] = (s, e, crop)
    return _INFO[k]


def take_frame(k, u):
    """The take's matte at progress u (0..1 of its active frames), cropped, as float 0..1."""
    s, e, (x0, y0, x1, y1) = info(k)
    fr = mattes()[s + int(round(min(1.0, max(0.0, u)) * (e - s)))]
    return np.clip(fr[y0:y1, x0:x1].astype(np.float32) / 210.0, 0, 1)


class Splat:
    def __init__(self, code, la, take, width=None):
        h, w = la.shape
        self.shape, self.take = (h, w), take
        import aquarelle as AQ
        own = AQ.painted(code, (w, h)) if AQ.ON else None
        if own is not None:                             # the user's watercolour, as painted
            self.rgba = own
            part = ndi.binary_dilation(own[..., 3] > 10, iterations=3)
        elif MK._colour_path(code):
            MK._from_colour(code, la)                   # fills MK._ODMAP[code]: the colour field
            col = np.exp(-MK._ODMAP[code]) * 255
            A = np.asarray(Image.open(MK._colour_path(code)).convert('RGB').resize((w, h), Image.LANCZOS))
            paper = A.min(2) > 228
            part = ~paper & (A.max(2) >= 120)           # the coloured parts, and a little overspill
            part = ndi.binary_dilation(part, iterations=10)
            soft = ndi.gaussian_filter(part.astype(np.float32), 3)
            self.rgba = np.dstack([np.clip(col, 0, 255), np.clip(soft * 255, 0, 255)]).astype(np.uint8)
        else:                                           # coloured from code seeds (maps): the marker's
            self.rgba = np.asarray(MK.Colouring(code, la, width=width or MK.WIDTH).layer(1.0)).copy()   # finished colour
            part = ndi.binary_dilation(self.rgba[..., 3] > 8, iterations=4)
        self.lw, self.lh = w // LOW, h // LOW
        pl = np.asarray(Image.fromarray(part.astype(np.uint8) * 255).resize((self.lw, self.lh), Image.BILINEAR)) > 127
        self.part_low = pl
        rng = np.random.default_rng(sum(map(ord, code)) * 7 + take)
        # where the take goes: the box of the drawing's colour, split into cells if it is much wider
        ys, xs = np.nonzero(pl)
        bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        bw, bh = bx1 - bx0, by1 - by0
        _, _, (cx0, cy0, cx1, cy1) = info(take)
        cw, ch = (cx1 - cx0), (cy1 - cy0)
        n = 1 if take in (5, 8) else int(np.clip(round((bw / bh) / (cw / ch) / 1.6), 1, 3))
        self.inst = []
        flip = take not in NOFLIP and bool(rng.integers(2))
        anchor = ANCHOR.get(take, 'centre')
        for i in range(n):
            gw = bw / n
            sx, sy = gw / cw, bh / ch
            sy, sx = max(sy, sx / 1.4), max(sx, sy / 1.4)     # cover the cell, stretch at most 1.4 : 1
            W_, H_ = int(cw * sx * 1.04) + 1, int(ch * sy * 1.04) + 1
            gx = bx0 + gw * i
            x = gx + (gw - W_) / 2 if 'left' not in anchor else gx - W_ * 0.02
            y = by0 + (bh - H_) / 2 if 'bottom' not in anchor else by1 - H_ * 0.98
            if n > 1:
                x += rng.uniform(-0.06, 0.06) * gw
            delay = i * 0.1 + (rng.uniform(0, 0.04) if n > 1 else 0)
            self.inst.append((int(x), int(y), W_, H_, delay, flip if n == 1 else bool(rng.integers(2))))
        nz = ndi.gaussian_filter(rng.normal(0, 1, (self.lh, self.lw)), 2.5)
        self.noise = (nz / (nz.std() + 1e-6)).astype(np.float32)
        self._final = None
        # the spread past the take: from the take's last ink, ranked so the coverage grows evenly
        end = self.take_mask(1.0)
        d = ndi.distance_transform_edt(end < 0.5) + self.noise * 6
        todo = pl & (end < 0.5)
        r = np.zeros_like(d)
        if todo.any():
            order = np.argsort(d[todo], kind='stable')
            rr = np.empty(order.size, np.float32)
            rr[order] = (np.arange(order.size) + 1) / order.size
            r[todo] = rr
        self.rank, self.todo = r, todo
        # the spread starts at the pace the take had when it slowed down, and eases into the corners
        c = lambda p: float((self.take_mask(p) > 0.5)[pl].mean())
        r0 = (c(SPREAD) - c(SPREAD - 0.1)) / 0.1
        left = max(1e-3, 1 - c(SPREAD))
        self.m0 = float(np.clip(r0 * (1 - SPREAD) * 0.92 / left, 0.4, 2.6))

    def take_mask(self, p):
        out = np.zeros((self.lh, self.lw), np.float32)
        for (x0, y0, W_, H_, delay, flip) in self.inst:
            u = (p - delay) / max(1e-3, PLAY - delay)
            if u <= 0:
                continue
            fr = take_frame(self.take, u)
            if flip:
                fr = fr[:, ::-1]
            im = np.asarray(Image.fromarray((fr * 255).astype(np.uint8)).resize((W_, H_), Image.BILINEAR), np.float32) / 255
            xa, ya, xb, yb = max(0, x0), max(0, y0), min(self.lw, x0 + W_), min(self.lh, y0 + H_)
            if xb > xa and yb > ya:
                np.maximum(out[ya:yb, xa:xb], im[ya - y0:yb - y0, xa - x0:xb - x0], out=out[ya:yb, xa:xb])
        return out

    def mask(self, p):
        out = self.take_mask(p)
        q = (p - SPREAD) / (1 - SPREAD)
        if q > 0 and self.todo.any():                   # the ink keeps spreading past the take's edges
            q = min(1.0, q)
            q = min(1.0, q / 0.92)
            m = self.m0                                  # Hermite: slope m at the start, 0 at the end
            front = (m * (q ** 3 - 2 * q * q + q) + (3 * q * q - 2 * q ** 3)) * 1.04
            sp = np.clip((front - self.rank) / 0.04, 0, 1) * self.todo
            out = np.maximum(out, sp)
        if p >= 0.86:                                   # the last of the grey soaks to full colour
            out = out + (1 - out) * ((p - 0.86) / 0.14) ** 1.5 * self.part_low
        return np.clip(out, 0, 1)

    def layer(self, p):
        if p >= 1 and self._final is not None:
            return self._final
        m = self.mask(min(1.0, p)) if p < 1 else np.ones((self.lh, self.lw), np.float32)
        h, w = self.shape
        mm = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR), np.float32) / 255
        rgba = self.rgba.copy()
        if p < 1:                                       # the wet rim: pigment pushed to the ink's edge
            rim = np.clip(1 - np.abs(mm - 0.55) / 0.35, 0, 1) * (1 - max(0.0, (p - 0.75) / 0.25))
            rgba[..., :3] = (rgba[..., :3] * (1 - 0.22 * rim[..., None])).astype(np.uint8)
        rgba[..., 3] = (rgba[..., 3] * mm).astype(np.uint8)
        im = Image.fromarray(rgba, 'RGBA')
        if p >= 1:
            self._final = im
        return im


def pick(code):
    """The take a drawing gets when none is named: the eight in turn, by the drawing's code."""
    return 1 + sum(map(ord, code)) % 8


def colour(entry, take=None, dur=3.5, gap=0.1):
    """Colour a board Entry with one of the footage's ink behaviours once its lines are drawn."""
    if not MK._colour_path(entry.code) and entry.code not in MK.SEEDS:
        return
    k = take or pick(entry.code)
    st = {}

    def get():
        if 's' not in st:
            lines = entry.d.layers(entry.scale)[0]
            st['s'] = Splat(entry.code, np.asarray(lines)[..., 3], k, width=round(MK.WIDTH * entry.scale))
        return st['s']

    def fn(c, lt, e):
        t0 = e.dur + gap
        if lt < t0:
            return
        lay = get().layer(min(1.0, (lt - t0) / dur))
        base = Image.new('RGBA', c.size, (0, 0, 0, 0))
        base.alpha_composite(lay, (e.d.box[0], e.d.box[1]))
        base.alpha_composite(c)
        c.paste(base)

    start = entry.start + entry.dur + gap
    fn.sound = (start, dur, lambda: ((0.0, 1.0),))      # how long the colouring lasts (the board's timing)
    fn.scratches = lambda: []                            # no felt-tip squeak
    entry.extras.insert(0, fn)
