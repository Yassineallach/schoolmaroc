"""Ink-splatter colouring: once the pen has drawn a drawing's lines, the user's colours flood in
through ink blooms, as if coloured ink were dropped on wet paper and spread.

The blooms are the user's own footage (assets/splat/ink_splatters.mp4, « Some Ink Splatters »: black
ink spreading on white, eight takes of about 10 s). Each take's ink coverage is a mask; a drawing gets
two to four blooms, placed on the masses of its colour and started one after another, the takes
played about five times faster than filmed. The last 35 % of the time the ink keeps spreading from
the blooms' edges until the whole drawing is coloured, so the final state is the full colouring.
The colour is the same as the marker's (marker._from_colour: the user's colours, lightened so the
black lines read through, overspill in each part's own colour); the lines stay on top.

    import splat; splat.colour(entry)        # instead of marker.colour(entry)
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
TAKES = [(0, 238), (238, 476), (476, 714), (952, 1190), (1190, 1428), (1428, 1666)]   # the blooms
GROW = 0.55                             # share of the colouring time the blooms take
LOW = 4                                 # masks are computed at 1/LOW of the drawing's size
_M = None


def mattes():
    """Ink coverage of every frame of the footage, 0..1 (uint8 0..255), cached."""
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


class Splat:
    def __init__(self, code, la, n=None):
        h, w = la.shape
        self.shape = (h, w)
        MK._from_colour(code, la)                       # fills MK._ODMAP[code]: the colour field
        col = np.exp(-MK._ODMAP[code]) * 255
        A = np.asarray(Image.open(MK._colour_path(code)).convert('RGB').resize((w, h), Image.LANCZOS))
        paper = A.min(2) > 228
        # where colour goes: the coloured parts and a little overspill around them
        part = ~paper & (A.max(2) >= 120)
        part = ndi.binary_dilation(part, iterations=10)
        soft = ndi.gaussian_filter(part.astype(np.float32), 3)
        self.rgba = np.dstack([np.clip(col, 0, 255), np.clip(soft * 255, 0, 255)]).astype(np.uint8)
        # the blooms: centres on the colour masses, takes and sizes chosen per drawing
        rng = np.random.default_rng(sum(map(ord, code)) * 7)
        ys, xs = np.nonzero(part[::8, ::8])
        n = n or int(np.clip(round(part.mean() * 9), 3, 6))
        from scipy.cluster.vq import kmeans2
        pts = np.stack([xs, ys], 1).astype(np.float32) * 8
        cent, _ = kmeans2(pts, n, minit='++', seed=int(rng.integers(1 << 30)))
        cent = cent[np.argsort(cent[:, 0] + 0.3 * cent[:, 1])]          # left to right, roughly
        self.lw, self.lh = w // LOW, h // LOW
        self.blooms = []
        for i, (cx, cy) in enumerate(cent):
            a, b = TAKES[int(rng.integers(len(TAKES)))]
            size = w * rng.uniform(0.55, 0.8) / LOW                    # the take's frame width on the drawing
            delay = i * (GROW * 0.6) / max(1, n - 1)
            flip = bool(rng.integers(2))
            self.blooms.append((a, b, cx / LOW, cy / LOW, size, delay, flip))
        self.part_low = np.asarray(Image.fromarray(part.astype(np.uint8) * 255).resize((self.lw, self.lh), Image.BILINEAR)) > 127
        nz = np.random.default_rng(sum(map(ord, code))).normal(0, 1, (self.lh, self.lw))
        nz = ndi.gaussian_filter(nz, 3)
        self.noise = (nz / (nz.std() + 1e-6)).astype(np.float32)
        self._final = None
        self._front = None
        # the blooms' pace of coverage (share of the drawing per unit of progress), for the spread after
        a_ = float((self.mask(GROW * 0.5) > 0.5)[self.part_low].mean())
        b_ = float((self.mask(GROW) > 0.5)[self.part_low].mean())
        self._front = None
        self._slope = max(0.2, (b_ - a_) / (GROW * 0.5))

    def mask(self, p):
        M = mattes()
        out = np.zeros((self.lh, self.lw), np.float32)
        for (a, b, cx, cy, size, delay, flip) in self.blooms:
            u = (p - delay) / (GROW - delay * 0.5)
            if u <= 0:
                continue
            u = min(1.0, u)
            fr = M[a + int(u ** 0.8 * (b - a - 30))]
            im = Image.fromarray(np.ascontiguousarray(fr[:, ::-1] if flip else fr))
            sw, sh = int(size), int(size * MH / MW)
            im = np.asarray(im.resize((max(1, sw), max(1, sh)), Image.BILINEAR), np.float32) / 255
            x0, y0 = int(cx - sw / 2), int(cy - sh / 2)
            xa, ya, xb, yb = max(0, x0), max(0, y0), min(self.lw, x0 + sw), min(self.lh, y0 + sh)
            if xb > xa and yb > ya:
                np.maximum(out[ya:yb, xa:xb], im[ya - y0:yb - y0, xa - x0:xb - x0], out=out[ya:yb, xa:xb])
        f = (p - GROW) / (1 - GROW)
        if f > 0:                                        # the ink keeps spreading from the blooms' edges
            if self._front is None:                      # where the front is, once the blooms are done
                d = ndi.distance_transform_edt(out < 0.5) + self.noise * 10
                c0 = float((out > 0.5)[self.part_low].mean())
                self._front = (d, np.sort(d[self.part_low & (out <= 0.5)]), c0, self._slope)
            d, ds, c0, slope = self._front
            # coverage keeps the pace the blooms had, then eases into the last corners
            k = (1 - c0) / max(1e-3, slope * (1 - GROW))   # how much longer than « at the blooms' pace »
            ease = 1 - (1 - f) ** max(1.0, 1 / max(1e-3, min(1.0, 1 / k)))
            q = min(1.0, ease)
            r = ds[min(len(ds) - 1, int(q * (len(ds) - 1)))] if len(ds) else 0.0
            if f >= 1:
                r = (ds[-1] if len(ds) else 0) + 20
            out = np.maximum(out, np.clip((r - d) / 8.0, 0, 1))
        return out

    def layer(self, p):
        if p >= 1 and self._final is not None:
            return self._final
        m = self.mask(min(1.0, p)) if p < 1 else np.ones((self.lh, self.lw), np.float32)
        h, w = self.shape
        mm = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR), np.float32) / 255
        rgba = self.rgba.copy()
        if p < 1:                                        # the wet rim: pigment pushed to the bloom's edge
            rim = np.clip(1 - np.abs(mm - 0.55) / 0.35, 0, 1) * (1 - max(0.0, (p - 0.75) / 0.25))
            rgba[..., :3] = (rgba[..., :3] * (1 - 0.22 * rim[..., None])).astype(np.uint8)
        rgba[..., 3] = (rgba[..., 3] * mm).astype(np.uint8)
        im = Image.fromarray(rgba, 'RGBA')
        if p >= 1:
            self._final = im
        return im


def colour(entry, dur=3.0, gap=0.1):
    """Colour a board Entry with ink blooms once the pen has drawn its lines (under the lines)."""
    if not MK._colour_path(entry.code):
        return MK.colour(entry, dur=dur, gap=gap)       # drawings with code seeds keep the marker
    st = {}

    def get():
        if 's' not in st:
            lines = entry.d.layers(entry.scale)[0]
            st['s'] = Splat(entry.code, np.asarray(lines)[..., 3])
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
