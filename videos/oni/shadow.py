"""G24: the sheet of G20 comes back with the ghost's shadow on it, then the ghost becomes the ogre (the user's choice:
« the shadow changes »). G24ogre.png is the painting as it was made; G24.png is the same painting with the sheet of G20
(the ghost) set into the frame:   python3 shadow.py   makes it."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from vox import asset

GHOST = (519, 96, 1003, 856)          # the paper and its edges, up to the frame's posts, in G20.png
SHEET = (592, 79, 1091, 831)         # and in G24ogre.png
SRC = 'aquarelle/src/%s.png'


def _open(code):
    return Image.open(asset(SRC % code)).convert('RGB')


def _feather(w, h, r=5):
    m = np.zeros((h, w), np.float32); m[r:-r, r:-r] = 1
    return ndi.gaussian_filter(m, r / 2)[..., None]


def make():
    a = _open('G24ogre'); w, h = SHEET[2] - SHEET[0], SHEET[3] - SHEET[1]
    g20 = _open('G20')                    # the master's brush tip lies over the paper there: clean paper from below it
    m = Image.fromarray((_feather(92, 110, 6)[:, :46, 0] * 255).astype(np.uint8))      # soft on its left, top and bottom
    g20.paste(g20.crop((960, 645, 1006, 755)), (960, 522), m)
    g = np.asarray(g20.crop(GHOST).resize((w, h), Image.LANCZOS), np.float32)
    o = np.asarray(a.crop(SHEET), np.float32); f = _feather(w, h)
    a.paste(Image.fromarray((o * (1 - f) + g * f).clip(0, 255).astype(np.uint8)), SHEET[:2])
    a.save(asset(SRC % 'G24'))


def morph(at, dur):
    """The ogre's shadow grows out of the ghost's, like wet paint spreading. Goes under the written character."""
    st = {}

    def fn(c, lt, e):
        p = (lt + e.start - at) / dur
        if p <= 0:
            return
        if not st:
            bx, by, bw, bh = [int(round(v)) for v in e.d.box]
            k = bw / 1536
            x0, y0, x1, y1 = [int(round(v * k)) for v in SHEET]
            g, o = [np.asarray(_open(n).resize((bw, bh), Image.LANCZOS), np.float32)[y0:y1, x0:x1] / 255 for n in ('G24', 'G24ogre')]
            ghost = ndi.gaussian_filter(1 - g.min(2), 6) > 0.16
            d = ndi.distance_transform_edt(~ghost)
            rng = np.random.default_rng(24)
            n1, n2 = [ndi.gaussian_filter(rng.normal(0, 1, d.shape), s) for s in (30, 7)]
            d = d / d[(1 - o.min(2)) > 0.2].max() + 0.10 * n1 / n1.std() + 0.03 * n2 / n2.std()
            st.update(g=g, o=o, d=(d - d.min()) / np.ptp(d), xy=(bx + x0, by + y0))
        if p >= 1 and 'final' in st:
            c.paste(st['final'], st['xy']); return
        q = min(1.0, p); q = q * q * (3 - 2 * q)
        M = np.clip((q * 1.30 - st['d']) / 0.30, 0, 1)[..., None]
        A = st['g'] * (1 - M) + st['o'] * M
        a = np.clip((1 - A.min(2) - 0.035) / 0.965, 0, 1)          # as soak.painting: white paper stays clear
        rgb = np.where(a[..., None] > 1e-3, 1 - (1 - A) / np.maximum(a[..., None], 1e-3), 1)
        im = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a]) * 255).astype(np.uint8), 'RGBA')
        if p >= 1:
            st['final'] = im
        c.paste(im, st['xy'])

    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    fn.scratches = lambda: []                     # silent
    return fn


if __name__ == '__main__':
    make()
