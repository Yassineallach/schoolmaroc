"""Living paintings: a part of a watercolour painting changes while the narrator says so (SKILL.md, section 25).

    import living
    # assets/aquarelle/src/G24.png     the painting as it soaks in (the first state)
    # assets/aquarelle/src/G24ogre.png the same painting in its second state
    G['G24'].extras.insert(1, living.turn('G24', 'G24ogre', (592, 79, 1091, 831), at, 1.5))

`insert(1, ...)`: after the painting itself (extras[0], put there by soak.soak) and under any word written on it.
The box is in pixels of the 1536 x 1024 painting; both states must match along its border.

    living.set_in('G24ogre', 'G20', (519, 96, 1003, 856), (592, 79, 1091, 831), 'G24')

builds the first state when a scene comes back: a part of an earlier painting set into the new one's frame."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from vox import asset

SRC = 'aquarelle/src/%s.png'


def _open(code):
    return Image.open(asset(SRC % code)).convert('RGB')


def set_in(base, other, src_box, dst_box, out, soft=5):
    """`other`'s src_box, resized, into `base` at dst_box, saved as `out`. Take the boxes up to a line that both
    paintings share (a frame's posts): what sticks out of a smaller box stays visible as a stray mark."""
    a = _open(base)
    w, h = dst_box[2] - dst_box[0], dst_box[3] - dst_box[1]
    g = np.asarray(_open(other).crop(src_box).resize((w, h), Image.LANCZOS), np.float32)
    o = np.asarray(a.crop(dst_box), np.float32)
    m = np.zeros((h, w), np.float32); m[soft:-soft, soft:-soft] = 1
    m = ndi.gaussian_filter(m, soft / 2)[..., None]
    a.paste(Image.fromarray((o * (1 - m) + g * m).clip(0, 255).astype(np.uint8)), dst_box[:2])
    a.save(asset(SRC % out))


def turn(before, after, box, at, dur, threshold=0.16, edge=0.30, seed=24):
    """The second state grows out of the first one's darkest shape, like wet paint spreading (board time `at`)."""
    st = {}

    def fn(c, lt, e):
        p = (lt + e.start - at) / dur
        if p <= 0:
            return
        if not st:
            bx, by, bw, bh = [int(round(v)) for v in e.d.box]
            k = bw / _open(before).width
            x0, y0, x1, y1 = [int(round(v * k)) for v in box]
            g, o = [np.asarray(_open(n).resize((bw, bh), Image.LANCZOS), np.float32)[y0:y1, x0:x1] / 255 for n in (before, after)]
            d = ndi.distance_transform_edt(~(ndi.gaussian_filter(1 - g.min(2), 6) > threshold))
            rng = np.random.default_rng(seed)
            n1, n2 = [ndi.gaussian_filter(rng.normal(0, 1, d.shape), s) for s in (30, 7)]
            d = d / max(1.0, d[(1 - o.min(2)) > 0.2].max()) + 0.10 * n1 / n1.std() + 0.03 * n2 / n2.std()
            st.update(g=g, o=o, d=(d - d.min()) / np.ptp(d), xy=(bx + x0, by + y0))
        if p >= 1 and 'final' in st:
            c.paste(st['final'], st['xy']); return
        q = min(1.0, p); q = q * q * (3 - 2 * q)
        M = np.clip((q * (1 + edge) - st['d']) / edge, 0, 1)[..., None]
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
