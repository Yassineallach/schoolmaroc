"""No pen (the user on Les Aïnous: « Don't use drawing effect »): each watercolour painting soaks into
the parchment as a whole, lines and washes together, the way wet paint spreads on paper.

The painting (assets/aquarelle/src/CODE.png) is laid on the board as a layer that multiplies onto the
paper (white stays clear). It arrives through a wet front that starts at two or three points inside the
picture's pigment and spreads outward with feathered, uneven edges; the pigment is darker at the wet
edge while it moves, and the picture starts a little soft and pale (still wet) and dries to its sharp
final state. Nothing is drawn stroke by stroke.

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
    def __init__(self, code, size, seeds=None):
        self.rgba = painting(code, size)
        w, h = size
        self.size = size
        im = Image.fromarray(self.rgba, 'RGBA')
        self.soft = np.asarray(im.filter(ImageFilter.GaussianBlur(max(2, w / 260))))
        lw, lh = max(8, w // LOW), max(8, h // LOW)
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
        dry = min(1.0, max(0.0, (p - 0.35) / 0.65))                       # soft and pale while wet, sharp once dry
        A = self.soft.astype(np.float32) * (1 - dry) + self.rgba.astype(np.float32) * dry
        A[..., :3] *= (1 - 0.20 * R[..., None])
        A[..., 3] *= M * (0.82 + 0.18 * dry)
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
            st['s'] = Soak(e.code, (e.d.box[2], e.d.box[3]), seeds)
        c.alpha_composite(st['s'].layer(lt / dur), (e.d.box[0], e.d.box[1]))

    entry.extras.insert(0, fn)
    return entry
