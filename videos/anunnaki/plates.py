"""The film's one picture system (the user's notes: « the artwork animation must be consistent », then
the ink-sketch style of their goat reference).

Every picture is a ChatGPT drawing in one black ink-sketch style, a single subject on white
(PROMPTS.md). Each is shown the same way: its lines in the film's ink (cutout.ink_image) are DRAWN onto the same
parchment (the astrolabe theme) stroke by stroke, as if a pen were tracing them (the user's request:
« make every scene like it's being drawn »), then its white fill settles in under the lines; the
same slow camera push runs over every shot, and every cut is the same torn wipe.

How the drawing order is made: the ink lines are split into connected strokes; every stroke grows
from its own starting point along its own line (geodesic distance inside the ink), and the strokes
are drawn one after another in a sweep across the drawing, with overlap. The order is computed once
per drawing and cached in out/_drawon.
"""
import os
from functools import lru_cache
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from vox import W, H, F_HEAD, asset
import presets as P
import scenes as S
import cutout
from style import ENTER, sfx

BOX = (1500, 880)         # every drawing fits the same box
DRAW = 3.0                # the pen takes this long on every shot (less on very short shots)
PUSH = (1.0, 1.05)        # same slow push on every shot


def _placeholder(label):
    im = Image.new('RGB', (1500, 880), (255, 255, 255))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((20, 20, 1480, 860), radius=30, outline=(0, 0, 0), width=8)
    d.text((750, 440), label, font=F_HEAD(56), fill=(0, 0, 0), anchor='mm')
    return im


class Drawing:
    def __init__(self, code, label, backed=True):
        self.code, self.label, self.backed = code, label, backed
        self.path = next((asset(code + e) for e in ('.png', '.jpg') if os.path.exists(asset(code + e))), None)
        import aquarelle as AQ           # the blue watercolour look: the painting's own lines, in blue ink
        self.aq = AQ.ON and os.path.exists(asset('aquarelle/' + code + '.png'))
        if self.aq:
            self.path = asset('aquarelle/' + code + '.png')
        # the red storybook board: a colour drawing on transparency (assets/red/) replaces the ink one
        self.colour = os.environ.get('VOX_BOARD', '') == 'red' and os.path.exists(asset('red/' + code + '.png'))
        if self.colour:
            self.path, self.backed = asset('red/' + code + '.png'), False

    @lru_cache(maxsize=2)
    def ink(self, scale=1.0):
        if self.colour:                                  # shown as painted, its transparency kept
            src = Image.open(self.path).convert('RGBA')
            k = min(BOX[0] * scale / src.width, BOX[1] * scale / src.height)
            return src.resize((int(src.width * k), int(src.height * k)), Image.LANCZOS)
        if self.path:
            src = Image.open(self.path)
            if src.mode == 'RGBA':                      # transparent PNG: put it on white first
                bg = Image.new('RGB', src.size, (255, 255, 255)); bg.paste(src, (0, 0), src); src = bg
            src = src.convert('RGB')
        else:
            src = _placeholder(f'{self.code} · {self.label}')
        k = min(BOX[0] * scale / src.width, BOX[1] * scale / src.height)
        im = cutout.ink_image(src, int(src.width * k), backed=self.backed)
        if self.aq and not self.backed:                 # the lines in the painting's blue ink
            import aquarelle as AQ
            im = AQ.lines(im)
        if os.environ.get('VOX_BOARD', '') == 'red' and not self.colour:   # near-black, denser ink so it reads on red
            a = np.asarray(im).copy()
            al = a[..., 3].astype(np.float32) / 255
            a[..., 3] = (np.clip(al * 1.15, 0, 1) ** 0.7 * 255).astype(np.uint8)
            a[..., :3] = (14, 8, 6)
            im = Image.fromarray(a, 'RGBA')
        return im

    @lru_cache(maxsize=2)
    def layers(self, scale=1.0):
        """(lines, fill, order): the ink lines alone, the paper fill alone (None if unbacked), and
        for every pixel the moment (0..1) its line is drawn."""
        full = self.ink(scale)
        if self.backed:
            src = Drawing(self.code, self.label, backed=False)
            lines = src.ink(scale)
        else:
            lines = full
        la = np.asarray(lines)[..., 3]
        fill = None
        if self.backed:
            fa = np.asarray(full).astype(np.float32)
            fa[..., 3] = np.clip(fa[..., 3] - la, 0, 255)
            fill = Image.fromarray(fa.astype(np.uint8), 'RGBA')
        key = f'{self.code}_{lines.width}' + ('_red' if self.colour else '') + ('_aq' if self.aq else '') if self.path else None
        if ARTIST and not self.colour:
            T, spans = _order_artist(la, key + '_art' if key else None)
        else:
            T, spans = _order(la, key)
        self.spans = spans
        return lines, fill, T


ARTIST = os.environ.get('VOX_PEN', 'artist') == 'artist'   # the user: « it's just filling gaps »: outlines first, then shading


LONG = 24                   # a centre-line stroke at least this long (in half-resolution px) is an outline or a fold
HATCH_SPEED = 2.2           # hatching strokes are laid in this much faster than outlines


def _paths(sk):
    """Break a skeleton into strokes at its junctions; every stroke as an ordered list of pixel
    indices from one end to the other."""
    ys, xs = np.nonzero(sk)
    idx = -np.ones(sk.shape, np.int64); idx[ys, xs] = np.arange(len(ys))
    nb = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    H_, W_ = sk.shape
    def neigh(i):
        out = []
        for dy, dx in nb:
            yy, xx = ys[i] + dy, xs[i] + dx
            if 0 <= yy < H_ and 0 <= xx < W_ and idx[yy, xx] >= 0:
                out.append(int(idx[yy, xx]))
        return out
    N = len(ys)
    deg = np.array([len(neigh(i)) for i in range(N)])
    junction = deg >= 3
    seen = junction.copy()
    paths = []
    ends = [i for i in range(N) if not junction[i] and sum(1 for j in neigh(i) if not junction[j]) <= 1]
    for start in ends + list(range(N)):
        if seen[start]:
            continue
        path, cur = [], start
        while cur is not None:
            seen[cur] = True
            path.append(cur)
            nxt = [j for j in neigh(cur) if not seen[j]]
            cur = nxt[0] if nxt else None
        paths.append(path)
    return ys, xs, paths, np.nonzero(junction)[0]


def _greedy(starts, ends, pen):
    """Visit strokes nearest-first (the pen goes to the closest free end); returns [(k, reversed)]."""
    from scipy.spatial import cKDTree
    n = len(starts)
    pts = np.concatenate([starts, ends]).astype(float)
    tree = cKDTree(pts)
    used = np.zeros(n, bool)
    out, k_ = [], 16
    for _ in range(n):
        while True:
            kk = min(k_, len(pts))
            _, ii = tree.query(pen, k=kk)
            ii = np.atleast_1d(ii)
            free = [q for q in ii if q < len(pts) and not used[q % n]]
            if free:
                q = int(free[0]); break
            if kk >= len(pts):
                q = None; break
            k_ *= 4
        if q is None:
            break
        k = q % n
        rev = q >= n
        used[k] = True
        out.append((k, rev))
        pen = starts[k] if rev else ends[k]
        k_ = 16
        if len(out) % 2000 == 0:                       # rebuild on what is left, so queries stay short
            left = np.nonzero(~used)[0]
            if len(left):
                remap = np.concatenate([left, left + n])
                pts2 = pts[remap]
                tree2 = cKDTree(pts2)
                # wrap the remaining search in a small closure
                rest = _greedy(starts[left], ends[left], pen)
                out += [(int(left[k2]), r2) for k2, r2 in rest]
            break
    return out


def _order_artist(alpha, key, step=2):
    """An illustrator's order for ONE pen (the user: « it's just filling gaps »; « match the drawing »).
    1. The silhouettes: the outer contour of every object (the ink closed into solid shapes) is traced
       as one continuous line, starting where the pen is nearest; the ink lying on that contour
       appears as the pen passes.
    2. The inside: the remaining ink is thinned to centre lines and cut into strokes at their crossings;
       each stroke is drawn from one end to the other, the pen always going on to the nearest
       unfinished stroke, like a hand working across the drawing. Short strokes (hatching) go quicker.
    Every ink pixel takes the time of the nearest point of its own line."""
    from skimage.morphology import skeletonize
    from skimage.measure import find_contours
    from scipy.spatial import cKDTree
    cache = os.path.join(asset('..'), 'out', '_drawon', f'{key}.npz') if key else None
    if cache and os.path.exists(cache):
        z = np.load(cache)
        return z['T'], [tuple(x) for x in z['spans']]
    h, w = alpha.shape
    ink = alpha[::step, ::step] > 40
    H2, W2 = ink.shape
    clock, spans = 0.0, []
    T2 = np.full(ink.shape, -1.0)
    # 1. silhouettes
    sil = ndimage.binary_closing(np.pad(ink, 6), structure=np.ones((3, 3)), iterations=5)[6:-6, 6:-6]
    lab, n = ndimage.label(sil)
    if n:
        size = ndimage.sum(sil, lab, np.arange(1, n + 1)); keep = np.zeros(n + 1, bool); keep[1:] = size >= 400
        sil = keep[lab]
    polys = [c for c in find_contours(np.pad(sil, 1).astype(float), 0.5) if len(c) >= 40]
    polys = [c - 1 for c in polys]
    pen = np.array([0.0, W2 / 2])
    outline = np.zeros(ink.shape, bool)
    if polys:
        cpts, ctim = [], []
        left = list(range(len(polys)))
        while left:
            d = [np.min(((polys[k] - pen) ** 2).sum(1)) for k in left]
            k = left.pop(int(np.argmin(d)))
            c = polys[k]
            r0 = int(np.argmin(((c - pen) ** 2).sum(1)))
            c = np.roll(c, -r0, axis=0)
            seg = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
            clock += 6 + 0.15 * float(np.sqrt(min(d)))
            t0 = clock
            cpts.append(c); ctim.append(clock + seg / 1.4)
            clock += seg[-1] / 1.4
            spans.append((t0, clock))
            pen = c[-1]
        cpts = np.concatenate(cpts); ctim = np.concatenate(ctim)
        tree = cKDTree(cpts)
        iy, ix = np.nonzero(ink)
        dist, nn = tree.query(np.c_[iy, ix], distance_upper_bound=3.0)
        on = np.isfinite(dist)
        T2[iy[on], ix[on]] = ctim[nn[on]]
        outline[iy[on], ix[on]] = True
    # 2. the inside, stroke by stroke
    rest = ink & ~outline
    sk = skeletonize(rest) if rest.any() else rest
    if sk.any():
        ys, xs, paths, junc = _paths(sk)
        st = np.array([[ys[p[0]], xs[p[0]]] for p in paths], float)
        en = np.array([[ys[p[-1]], xs[p[-1]]] for p in paths], float)
        tim = np.full(len(ys), -1.0)
        lens = np.array([len(p) for p in paths])
        for group, sp in ((np.nonzero(lens >= LONG)[0], 1.0), (np.nonzero(lens < LONG)[0], HATCH_SPEED)):
            if not len(group):
                continue                               # the structure (long lines), then the hatching
            for k_, rev in _greedy(st[group], en[group], pen):
                k = int(group[k_])
                p = paths[k][::-1] if rev else paths[k]
                a_ = (st[k] if not rev else en[k])
                clock += 1.5 + 0.08 * float(np.hypot(*(a_ - pen)))
                t0 = clock
                tim[p] = clock + np.arange(len(p)) / sp
                clock += len(p) / sp
                spans.append((t0, clock))
                pen = en[k] if not rev else st[k]
        if len(junc):
            ok = tim >= 0
            dm = np.zeros(sk.shape, bool); dm[ys[ok], xs[ok]] = True
            tg = np.zeros(sk.shape); tg[ys[ok], xs[ok]] = tim[ok]
            _, (jy, jx) = ndimage.distance_transform_edt(~dm, return_indices=True)
            tim[junc] = tg[jy[ys[junc], xs[junc]], jx[ys[junc], xs[junc]]]
        grid = np.full(sk.shape, -1.0); grid[ys, xs] = tim
        _, (jy, jx) = ndimage.distance_transform_edt(~sk, return_indices=True)
        T2[rest] = grid[jy, jx][rest]
    T2[T2 < 0] = clock
    T2 /= max(clock, 1e-6)
    spans = [(a / clock, b / clock) for a, b in spans]
    T = np.kron(T2.astype(np.float32), np.ones((step, step), np.float32))[:h, :w]
    if T.shape != (h, w):
        T = np.pad(T, ((0, h - T.shape[0]), (0, w - T.shape[1])), mode='edge')
    merged = []
    for s_, e_ in spans:
        if merged and s_ - merged[-1][1] < 0.004:
            merged[-1] = (merged[-1][0], e_)
        else:
            merged.append((s_, e_))
    if cache:
        os.makedirs(os.path.dirname(cache), exist_ok=True)
        np.savez(cache, T=T, spans=np.array(merged))
    return T, merged


def _order(alpha, key, step=2, write=False):
    """Draw-on time (0..1) for every pixel, and the pen-down spans, for ONE pen: the ink is thinned
    to its centre lines, the pen follows them one line at a time (depth-first along each line,
    lifting at branch ends), and goes on to the nearest unfinished line, so only one place is ever
    being drawn. Every ink pixel takes the time of the nearest centre-line point.
    write=True (words): the pen goes left to right like a hand writing, letter after letter, each
    stroke starting at its top-left."""
    from skimage.morphology import skeletonize
    cache = os.path.join(asset('..'), 'out', '_drawon', f'{key}.npz') if key else None
    if cache and os.path.exists(cache):
        z = np.load(cache)
        return z['T'], [tuple(x) for x in z['spans']]
    h, w = alpha.shape
    ink = alpha[::step, ::step] > 40
    sk = skeletonize(ink)
    ys, xs = np.nonzero(sk)
    N = len(ys)
    if N == 0:
        return np.zeros((h, w), np.float32), [(0.0, 1.0)]
    idx = -np.ones(sk.shape, np.int64); idx[ys, xs] = np.arange(N)
    nb = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    deg = np.zeros(N, np.int32)
    for dy, dx in nb:
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < sk.shape[0]) & (xx >= 0) & (xx < sk.shape[1])
        deg[ok] += (idx[yy[ok], xx[ok]] >= 0)
    seen = np.zeros(N, bool)
    tim = np.zeros(N, np.float64)
    clock, pen = 0.0, (0.0, 0.0)
    spans, down = [], None
    left = N
    while left:
        cand = np.nonzero(~seen)[0]
        if write:                                            # handwriting: the leftmost stroke next, from its top
            xm = xs[cand].min()
            near = cand[xs[cand] <= xm + max(3, sk.shape[0] // 12)]
            s0 = int(near[np.argmin(ys[near] - 6 * (deg[near] <= 1))])
        else:
            d2 = (ys[cand] - pen[0]) ** 2 + (xs[cand] - pen[1]) ** 2 - 4000.0 * (deg[cand] <= 1)   # prefer line ends
            s0 = int(cand[np.argmin(d2)])
        clock += 6 + 0.15 * np.hypot(ys[s0] - pen[0], xs[s0] - pen[1])   # the pen lifts and travels
        stack, prev = [s0], None
        while stack:
            i = stack.pop()
            if seen[i]:
                continue
            if prev is not None and max(abs(ys[i] - ys[prev]), abs(xs[i] - xs[prev])) > 1:
                if down is not None:
                    spans.append((down, clock)); down = None
                clock += 4                                     # back to the branch point
            if down is None:
                down = clock
            seen[i] = True; left -= 1
            clock += 1
            tim[i] = clock
            prev = i
            for dy, dx in nb:
                yy, xx = ys[i] + dy, xs[i] + dx
                if 0 <= yy < sk.shape[0] and 0 <= xx < sk.shape[1]:
                    j = idx[yy, xx]
                    if j >= 0 and not seen[j]:
                        stack.append(j)
        if down is not None:
            spans.append((down, clock)); down = None
        pen = (ys[prev], xs[prev])
    tim /= clock
    spans = [(a / clock, b / clock) for a, b in spans]
    grid = np.ones(sk.shape, np.float64)
    grid[ys, xs] = tim
    _, (iy, ix) = ndimage.distance_transform_edt(~sk, return_indices=True)
    T = grid[iy, ix].astype(np.float32)
    T = np.kron(T, np.ones((step, step), np.float32))[:h, :w]
    # merge tiny spans so the sound follows strokes, not single pixels
    merged = []
    for s_, e_ in spans:
        if merged and s_ - merged[-1][1] < 0.004:
            merged[-1] = (merged[-1][0], e_)
        else:
            merged.append((s_, e_))
    if cache:
        os.makedirs(os.path.dirname(cache), exist_ok=True)
        np.savez(cache, T=T, spans=np.array(merged))
    return T, merged


def drawing(code, label, backed=True):
    """backed=False for open line drawings (neurons) where filling the silhouette closes gaps."""
    return Drawing(code, label, backed)


def plate(s, d, t, start=ENTER, focus_to=(0.5, 0.5), scale=1.0, cx=W / 2, cy=H / 2 + 10):
    """The drawing on the parchment, revealed and pushed the same way in every shot."""
    S.env(s, 'theme')
    im = d.ink(scale)
    fx = cx - im.width / 2 + focus_to[0] * im.width
    fy = cy - im.height / 2 + focus_to[1] * im.height
    d.box = (cx - im.width / 2, cy - im.height / 2, im.width, im.height)   # where it sits, for marks
    s.camera(PUSH[0], PUSH[1], (W / 2, H / 2), (fx, fy))
    draw_on(s, d, t, start, scale, cx, cy)


def gate(spans, dur, rate=100):
    """The pen's up/down pattern as 0/1 per 10 ms over `dur` seconds (for the scratch sound)."""
    n = max(1, int(dur * rate))
    g = [0] * n
    for a, b in spans:
        for i in range(int(a * n), min(n, max(int(a * n) + 1, int(b * n)))):
            g[i] = 1
    return tuple(g)


def draw_time(e):
    """How long the pen takes on one drawing (an Entry may set its own .dur)."""
    return getattr(e, 'dur', None) or DRAW


def draw_layers(layer, lines, fill, order, t, start, dur, x0, y0):
    """Composite a drawing as drawn by time t: lines up to the pen, then the fill settles in."""
    if t < start:
        return
    p = (t - start) / dur
    if fill is not None and p > 0.85:
        k = min(1.0, (p - 0.85) / (0.5 / dur + 0.15))
        fa = np.asarray(fill).copy()
        fa[..., 3] = (fa[..., 3] * k).astype(np.uint8)
        layer.alpha_composite(Image.fromarray(fa, 'RGBA'), (x0, y0))
    if p >= 1.0:
        layer.alpha_composite(lines, (x0, y0))
        return
    la = np.asarray(lines).copy()
    edge = np.clip((p - order) / 0.004, 0, 1)                      # a crisp pen tip on the growing line
    la[..., 3] = (la[..., 3] * edge).astype(np.uint8)
    layer.alpha_composite(Image.fromarray(la, 'RGBA'), (x0, y0))


def draw_on(s, d, t, start, scale, cx, cy):
    """The pen draws the lines, then the white fill settles in under them (0.5 s)."""
    lines, fill, order = d.layers(scale)
    dur = min(DRAW, max(1.2, 0.55 * s.D))
    if t < start:
        return
    sfx('draw', max(0.0, start), cx, dur=dur, gate=gate(d.spans, dur))
    x0, y0 = int(cx - lines.width / 2), int(cy - lines.height / 2)
    draw_layers(s.mid, lines, fill, order, t, start, dur, x0, y0)


def cuts(shots):
    """Same torn wipe on every cut, alternating direction."""
    return [sh if i == 0 else (sh[0], sh[1], 'lr' if i % 2 else 'rl') for i, sh in enumerate(shots)]


def at(d, fx, fy):
    """Screen point of a spot in the drawing, given as fractions of its width and height."""
    x0, y0, w, h = d.box
    return (x0 + fx * w, y0 + fy * h)


def rect(d, f0x, f0y, f1x, f1y):
    a, b = at(d, f0x, f0y), at(d, f1x, f1y)
    return (a[0], a[1], b[0], b[1])


# ---- the drawing sound: a pen scratching on paper, only while the pen is down
import sfx as _sfx


def _s_draw(r, p):
    L = p.get('dur', 3.0)
    n = _sfx._sec(L)
    t = np.arange(n) / _sfx.SR
    if 'gate' in p:                                            # pen down / up, 10 ms steps, exactly as drawn
        g = np.asarray(p['gate'], np.float64)
        gate = np.repeat(g, int(np.ceil(n / len(g))))[:n]
        if len(gate) < n:
            gate = np.pad(gate, (0, n - len(gate)))
    else:
        gate = np.zeros(n)
        for a, b in p.get('spans', ((0, 1),)):
            gate[int(a * n):int(b * n)] = 1.0
    k = int(0.012 * _sfx.SR)                                   # soft pen landings and lifts
    gate = np.convolve(gate, np.ones(k) / k, mode='same')
    wob = 0.75 + 0.25 * np.sin(2 * np.pi * (7 + 3 * r.random()) * t + r.random() * 6)   # the hand's rhythm
    grain = _sfx._crackle(r, n, 2600, 1500, 7000)
    hiss = _sfx._band(r.normal(0, 1, n), 2200, 6500) * 0.55
    body = _sfx._band(r.normal(0, 1, n), 400, 1400) * 0.25    # the nib dragging on the fibres
    return 0.0, _sfx._norm((grain + hiss + body) * gate * wob, 0.22 * 10 ** (-8 / 20))   # the user: « the drawing sound is too loud » (-8 dB)


_sfx.DESIGNS['draw'] = _s_draw
