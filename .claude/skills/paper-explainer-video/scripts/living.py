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


def turn(before, after, box, at, dur, threshold=0.16, edge=0.30, seed=24, seeds=None):
    """The second state grows out of the first one's darkest shape, like wet paint spreading (board time `at`).
    seeds: points of the painting (px) it grows from instead: a face, a mask's edge, a bowl the smoke rises from."""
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
            if seeds is None:
                d = ndi.distance_transform_edt(~(ndi.gaussian_filter(1 - g.min(2), 6) > threshold))
            else:
                far = np.ones(g.shape[:2], bool)
                for px, py in seeds:
                    far[min(far.shape[0] - 1, max(0, int(py * k) - y0)), min(far.shape[1] - 1, max(0, int(px * k) - x0))] = False
                d = ndi.distance_transform_edt(far)
            rng = np.random.default_rng(seed)
            n1, n2 = [ndi.gaussian_filter(rng.normal(0, 1, d.shape), s) for s in (30, 7)]
            d = d / max(1.0, d[np.abs(o - g).max(2) > 0.06].max() if seeds else d[(1 - o.min(2)) > 0.2].max()) + 0.10 * n1 / n1.std() + 0.03 * n2 / n2.std()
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


def lights(before, after, points, at, gap, radius=62, dur=0.45, seed=5):
    """Lights come on one after the other: `before` is the painting with its lights out, `after` with all of them lit, `points`
    the flames in painting pixels, in the order they are lit, one every `gap` seconds. The two paintings must be the same
    everywhere else than within `radius` of a flame."""
    st = {}

    def fn(c, lt, e):
        t = lt + e.start - at
        if t <= 0:
            return
        if t >= gap * (len(points) - 1) + dur and 'final' in st:
            c.paste(st['final'], st['xy']); return
        if not st:
            bx, by, bw, bh = [int(round(v)) for v in e.d.box]
            k = bw / _open(before).width
            xs, ys = [p[0] * k for p in points], [p[1] * k for p in points]
            r = radius * k + 2
            x0, y0, x1, y1 = [int(v) for v in (max(0, min(xs) - r), max(0, min(ys) - r), min(bw, max(xs) + r), min(bh, max(ys) + r))]
            g, o = [np.asarray(_open(n).resize((bw, bh), Image.LANCZOS), np.float32)[y0:y1, x0:x1] / 255 for n in (before, after)]
            Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32)
            own = np.argmin([np.hypot(X - x, Y - y) for x, y in zip(xs, ys)], 0)       # each pixel belongs to its nearest flame
            d = np.min([np.hypot(X - x, Y - y) for x, y in zip(xs, ys)], 0) / r
            st.update(g=g, o=o, own=own, d=d, xy=(bx + x0, by + y0))
        q = np.clip((t - gap * np.arange(len(points))) / dur, 0, 1)
        q = 1 - (1 - q) ** 2
        M = np.clip((q[st['own']] * 1.5 - st['d']) / 0.5, 0, 1)
        M = ndi.gaussian_filter(np.where(q[st['own']] >= 1, 1, M), 2)[..., None]
        A = st['g'] * (1 - M) + st['o'] * M
        a = np.clip((1 - A.min(2) - 0.035) / 0.965, 0, 1)
        rgb = np.where(a[..., None] > 1e-3, 1 - (1 - A) / np.maximum(a[..., None], 1e-3), 1)
        im = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a]) * 255).astype(np.uint8), 'RGBA')
        if (q >= 1).all():
            st['final'] = im
        c.paste(im, st['xy'])

    fn.sound = (at, gap * (len(points) - 1) + dur, lambda: ((0.0, 1.0),))
    fn.scratches = lambda: []
    return fn


def become(before, wall, after, face, thing, src, dst, at, dur, seed=11):
    """One thing leaves its picture and becomes another thing in the next one, while the frame stays still (a face painted on
    a wall shrinks and turns into a roof tile). before: the first painting; wall: the same without the face; after: the second
    painting, whole; face, thing: the two alone, as transparent PNG in the frames of their paintings. src, dst: the same point
    on both (between the eyes) and the size ratio, (x, y, 1.0) and (x, y, 0.54). The new picture grows from the edges inward,
    so the place where the thing lands is painted last, under it."""
    st = {}

    def fn(c, lt, e):
        p = (lt + e.start - at) / dur
        if p <= 0:
            return
        if p >= 1 and 'final' in st:
            c.paste(st['final'], st['xy']); return
        import cv2
        if not st:
            bx, by, bw, bh = [int(round(v)) for v in e.d.box]
            k = bw / _open(before).width
            z = lambda n: np.asarray(_open(n).resize((bw, bh), Image.LANCZOS), np.float32) / 255
            Y, X = np.mgrid[:bh, :bw].astype(np.float32)
            d = 1 - np.hypot(X - dst[0] * k, Y - dst[1] * k) / np.hypot(bw * 0.62, bh * 0.82)
            n = ndi.gaussian_filter(np.random.default_rng(seed).normal(0, 1, d.shape), 26)
            d = np.clip(d, 0, 1) * 0.92 + 0.05 * n / n.std()
            rgba = lambda q: np.asarray(Image.open(asset(SRC % q)).convert('RGBA'), np.float32) / 255
            pre = lambda q: np.dstack([q[..., :3] * q[..., 3:], q[..., 3]])
            st.update(b=z(before), w=z(wall), o=z(after), d=d, k=k, xy=(bx, by), f=pre(rgba(face)), t=pre(rgba(thing)), size=(bw, bh))
        q = min(1.0, p); u = q * q * (3 - 2 * q); k = st['k']
        M = np.clip((q * 1.3 - st['d']) / 0.3, 0, 1)[..., None]
        A = st['w'] * (1 - M) + st['o'] * M
        s = (dst[2] / src[2]) ** u
        cx, cy = src[0] + (dst[0] - src[0]) * u, src[1] + (dst[1] - src[1]) * u
        put = lambda im, o, z: cv2.warpAffine(im, np.float32([[z * k, 0, (cx - o[0] * z) * k], [0, z * k, (cy - o[1] * z) * k]]), st['size'], flags=cv2.INTER_AREA if z * k < 1 else cv2.INTER_LINEAR)
        m = np.clip((u - 0.3) / 0.5, 0, 1); m = m * m * (3 - 2 * m)
        L = put(st['f'], src, s) * (1 - m) + put(st['t'], dst, s * src[2] / dst[2]) * m
        A = A * (1 - L[..., 3:]) + L[..., :3]
        h = min(1.0, q / 0.08); A = st['b'] * (1 - h) + A * h
        h = max(0.0, (q - 0.94) / 0.06); A = A * (1 - h) + st['o'] * h
        A = np.clip(A, 0, 1); a = np.clip((1 - A.min(2) - 0.035) / 0.965, 0, 1)
        rgb = np.where(a[..., None] > 1e-3, 1 - (1 - A) / np.maximum(a[..., None], 1e-3), 1)
        im = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a]) * 255).astype(np.uint8), 'RGBA')
        if p >= 1:
            st['final'] = im
        c.paste(im, st['xy'])

    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    fn.scratches = lambda: []
    return fn
