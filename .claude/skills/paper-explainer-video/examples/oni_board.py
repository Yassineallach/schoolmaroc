"""The big board, Himiko (engine of La traite atlantique: directed camera, plus the sun motif). The user's notes: « move from one scene to another without transition, like moving a
camera to a new scene, like we have a big board and we're drawing scenes one beside one »; then
« it looks like swiping, not like one board »; « no fill colour »; « use the drawing for the texts too »).

The whole film is one large parchment board, a drafting surface with a faint ruled grid. Every
drawing has its own place on it, laid out in two dimensions: from one drawing the next can be to the
right, up, down or on a diagonal, never back over earlier work. The camera is framed wide enough that
the neighbouring drawings show at the edges, so you see the board around the scene. It rests on a
drawing while the pen draws it (lines only, no fill), then travels over the board to the next place
at a constant height, like a camera on a rostrum, and the pen starts as it lands. Words are written
by the same pen (`write`), stroke by stroke.

    B = Board(entries, before=<previous acts' Entry lists, finished>, end=...)
    SHOTS = [(0.0, B.scene)]
"""
import math
import os
import re
from functools import lru_cache
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from vox import W, H
import scenes as S
import plates as PL
from style import Shot, sfx

CW, CH = 2600, 1500            # each drawing's own canvas: room around it for its words
SCALE = 1.00                  # drawings are drawn smaller than the frame, so the board shows around them
ZOOM = 0.90                   # camera framing at rest (the user: the framing in each view; drawings were too small)
PUSH = float(os.environ.get('VOX_PUSH', 0.08))   # a very slow zoom in on every view (the user), from the moment the camera lands
NEIGHBOURS = os.environ.get('VOX_NEIGHBOURS', '1') == '1'  # 0: fade the neighbours while resting (off: the paintings are spaced apart instead, tools/separate.py)
SHUTTER = 0.5     # the travels' motion blur, in frames
REST_FADE = 0.7   # seconds for the neighbours to fade out after the camera lands, and back in before it leaves
NOLOCK = os.environ.get('VOX_NOLOCK', '1') == '1'  # every view zooms, none locked off (the user)
DIP = 1 / 5200                # on a travel the camera pulls back with the distance (an infinite canvas)
PAN = 1.5                     # seconds for a travel to the neighbouring drawing; longer travels take longer
GROUP = 0.0                   # sentences closer than this share one frame (no travel)
HOP = 1.0                     # a short move to the neighbouring drawing
CLOSE_PAN = 3.2               # the final move in on the last drawing, slow
START_EARLY = 0.45            # the pen starts this long before the camera has fully landed

# The board's composition: a compact random walk (tools/make_layout.py -> layout.json), the
# arrangement the user chose for L'histoire du sel: every next drawing is a neighbour of the last one,
# in any direction, spread out so every drawing has open parchment around it.
import json as _json
LAYOUT = {c: tuple(p) for c, p in _json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'layout.json'))).items()}
SIZE = {}


def world(code):
    return LAYOUT[code]


def mid(a, b_, dy=0):
    """The point between two drawings (to frame both)."""
    (x0, y0), (x1, y1) = LAYOUT[a], LAYOUT[b_]
    return ((x0 + x1) / 2, (y0 + y1) / 2 + dy)


def cluster(first, *codes, margin=1.10):
    """Frame several neighbouring drawings at once: `first` (an Entry) becomes the stop that frames
    them all (no push-in, so none is cropped); the drawings after it are added with stay=True and
    the pen draws each on its own sentence while the camera holds."""
    first.at, first.zoom = frame_of([first.code] + list(codes), margin)
    first.still = True
    return first


def frame_of(codes, margin=1.12):
    """Camera centre and zoom that frame these drawings together (for stops showing a group)."""
    xs0, ys0, xs1, ys1 = [], [], [], []
    for c in codes:
        x, y = LAYOUT[c]
        w, h = 1500 * SIZE.get(c, 1.0) * SCALE, 880 * SIZE.get(c, 1.0) * SCALE
        xs0.append(x - w / 2); xs1.append(x + w / 2); ys0.append(y - h / 2); ys1.append(y + h / 2)
    x0, x1, y0, y1 = min(xs0), max(xs1), min(ys0), max(ys1)
    z = min(W / ((x1 - x0) * margin), H / ((y1 - y0) * margin), ZOOM)
    return ((x0 + x1) / 2, (y0 + y1) / 2), max(0.2, z)


def edge(a, b_, inset=0.0):
    """Points on the facing edges of drawings a and b (for a pen line from one to the other)."""
    (ax, ay), (bx, by) = LAYOUT[a], LAYOUT[b_]
    def out(x, y, c, tx, ty):
        w, h = 1500 * SIZE.get(c, 1.0) * SCALE / 2 * (1 - inset), 880 * SIZE.get(c, 1.0) * SCALE / 2 * (1 - inset)
        dx, dy = tx - x, ty - y
        k = min(w / abs(dx) if dx else 1e9, h / abs(dy) if dy else 1e9)
        return (x + dx * k, y + dy * k)
    return out(ax, ay, a, bx, by), out(bx, by, b_, ax, ay)


def extent():
    """Bounding box of everything on the board (for the final view)."""
    xs = [p[0] for p in LAYOUT.values()]
    ys = [p[1] for p in LAYOUT.values()]
    return min(xs) - 800, min(ys) - 500, max(xs) + 800, max(ys) + 500


class Entry:
    def __init__(self, code, label, arrive=None, focus=(0.5, 0.5), extras=(), scale=None, offset=(0, 0),
                 look=False, at=None, zoom=None, stay=False, max_dur=None):
        """A drawing on the board, drawn by the pen as the camera arrives (arrive=None: as soon as the
        travel from the previous stop ends). look=True: a camera stop only, nothing drawn (at= a
        board point, zoom= its framing), e.g. to look back over earlier drawings. stay=True: the
        camera holds where it is (the previous stop frames this drawing too) while the pen draws it."""
        self.look, self.at, self.zoom, self.stay, self.max_dur = look, at, zoom, stay, max_dur
        self.d = None if look else PL.drawing(code, label, backed=False)   # lines only: no fill
        self.code, self.arrive, self.focus, self.extras = code, arrive, focus, list(extras)
        self.scale = (scale or SIZE.get(code, 1.0)) * SCALE
        self.offset = offset


def _ease(u):
    u = min(1.0, max(0.0, u))
    return u * u * (3 - 2 * u)


# ------------------------------------------------------------------ the board surface
_GRAIN = None


def _grain():
    global _GRAIN
    if _GRAIN is None:
        from scipy import ndimage
        r = np.random.default_rng(1913)
        g = ndimage.gaussian_filter(r.normal(0, 1, (1024, 1024)), 0.7)
        _GRAIN = (g / g.std()).astype(np.float32)
    return _GRAIN


def _lines(v, step, w):
    d = np.abs(((v + step / 2) % step) - step / 2)
    return np.clip(1 - d / w, 0, 1)


RED = os.environ.get('VOX_BOARD', '') == 'red'          # the red storybook board (the user)
TEXT_INK = (238, 226, 200) if RED else None             # ivory words on the red board


@lru_cache(maxsize=1)
def _red_tile():
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'red_tile.png')
    return np.asarray(Image.open(p).convert('RGB'), np.float32)


def _red_ground(cx, cy, z):
    """The red distressed paper (tools/red_board.py), fixed to the board: it moves and scales with
    the camera; the tile repeats without a seam (tools/red_board.py --tile), with a dark vignette on screen."""
    t = _red_tile()
    th, tw = t.shape[:2]
    def refl(v, n):
        return np.mod(v.astype(np.int64), n)
    xs = cx + (np.arange(W, dtype=np.float32) - W / 2) / z
    ys = cy + (np.arange(H, dtype=np.float32) - H / 2) / z
    img = t[refl(ys, th)[:, None], refl(xs, tw)[None, :]]
    vy = np.linspace(-1, 1, H, dtype=np.float32)[:, None]
    vx = np.linspace(-1, 1, W, dtype=np.float32)[None, :]
    img = img * (1 - 0.22 * np.clip((vx ** 2 + vy ** 2) / 2, 0, 1) ** 1.2)[..., None]
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')


PAPER_LIGHT = float(os.environ.get('VOX_PAPER_LIGHT', 0.45))  # the user chose B, light parchment (0: the identity's parchment; 1: warm white)
WHITE = np.array((251, 248, 241), np.float32)


@lru_cache(maxsize=2)
def _vignette(k):
    vy = np.linspace(-1, 1, H, dtype=np.float32)[:, None]
    vx = np.linspace(-1, 1, W, dtype=np.float32)[None, :]
    return (1 - 0.14 * (1 - 0.5 * k) * np.clip((vx ** 2 + vy ** 2) / 2, 0, 1) ** 1.3)[..., None]


def ground(cx, cy, z):
    if RED:
        return _red_ground(cx, cy, z)
    """The parchment under the camera, in board coordinates (it moves with the camera): smooth
    large tone changes, fine grain, a faint ruled drafting grid, and an even vignette on screen."""
    k = PAPER_LIGHT
    base = np.array(S.PAL.paper, np.float32) * (1 - k) + WHITE * k
    deep = np.array(S.PAL.paper2, np.float32) * (1 - k) + WHITE * (0.92 * k)
    ink = np.array(S.PAL.ink, np.float32)
    xs = cx + (np.arange(W, dtype=np.float32) - W / 2) / z
    ys = cy + (np.arange(H, dtype=np.float32) - H / 2) / z
    gx = np.maximum(_lines(xs, 120, 1.0 / z) * 0.5, _lines(xs, 600, 1.3 / z))
    gy = np.maximum(_lines(ys, 120, 1.0 / z) * 0.5, _lines(ys, 600, 1.3 / z))
    sx = np.sin(xs / 900.0 + 1.3).astype(np.float32) * 0.18
    g, vig = _grain(), _vignette(k)              # the grain glides with the board, between pixels too
    xi, yi, xf, yf = np.floor(xs).astype(np.int64), np.floor(ys).astype(np.int64), xs - np.floor(xs), (ys - np.floor(ys))[:, None]
    g = (g[:, xi % 1024] * (1 - xf) + g[:, (xi + 1) % 1024] * xf).astype(np.float32)
    out = np.empty((H, W, 3), np.uint8)
    B = 40                                      # a few rows at a time stay in the processor's cache: same sums, faster
    for r in range(0, H, B):
        y = ys[r:r + B]
        lf = (0.5 + sx[None, :] + 0.14 * np.sin(y / 640.0 + 0.4)[:, None]
              + 0.10 * np.sin((xs[None, :] + y[:, None]) / 1500.0)).astype(np.float32)
        lf = np.clip(lf, 0, 1, out=lf) * np.float32(0.35)
        grid = (np.maximum(gx[None, :], gy[r:r + B][:, None]) * 0.11 * (1 - 0.45 * k)).astype(np.float32)
        gr = (g[yi[r:r + B] % 1024] * (1 - yf[r:r + B]) + g[(yi[r:r + B] + 1) % 1024] * yf[r:r + B]).astype(np.float32) * np.float32(3.0)
        v = vig[r:r + B, :, 0].astype(np.float32)
        for c in range(3):
            a = base[c] + (deep[c] - base[c]) * lf
            a += (ink[c] - a) * grid
            a += gr
            a *= v
            out[r:r + B, :, c] = np.clip(a, 0, 255, out=a)
    return Image.fromarray(out, 'RGB').convert('RGBA')


# ------------------------------------------------------------------ words written by the pen
# the user: « cursive »: a copperplate script (Great Vibes, OFL), scaled up to read like the old italic
BRUSH = 1.25          # Oni: the user's brush font, its size against Great Vibes' (0: Great Vibes)
TEXT_FONT = (os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'fonts', 'GreatVibes-Regular.ttf'), 1.45)


@lru_cache(maxsize=16)
def _text_ink(text, size, colour=None):
    """A word as ink lines on transparent paper, with its pen order (centre lines, one pen).
    colour: the film's ink by default; the accent only for the motif (the last « ? »)."""
    import vox
    if BRUSH:                                     # Oni: the Gingsul brush (brushfont.py)
        import brushfont
        a = np.asarray(brushfont.mask(text, int(size * BRUSH)))
        rgba = np.zeros(a.shape + (4,), np.uint8)
        rgba[..., :3] = colour or TEXT_INK or S.PAL.ink
        rgba[..., 3] = a
        return Image.fromarray(rgba, 'RGBA'), None, ((0.0, 1.0),)      # soak.nib finds the brush's path itself
    if TEXT_FONT:                                 # the project's own hand (Les Aïnous: a cursive written with a nib)
        f = ImageFont.truetype(TEXT_FONT[0], int(size * TEXT_FONT[1]))
    else:
        f = ImageFont.truetype(os.path.join(os.path.dirname(vox.__file__), '..', 'assets', 'fonts', 'Fraunces500i.ttf'), size)
    d0 = ImageDraw.Draw(Image.new('L', (1, 1)))
    l, t, r, b = d0.textbbox((0, 0), text, font=f)
    pad = 20
    m = Image.new('L', (r - l + 2 * pad, b - t + 2 * pad), 0)
    if TEXT_FONT and re.search(r"['’]", text):    # the cursive sets a wide gap after an apostrophe (« d’ égalité »): close it
        import re as _re
        x = pad - l
        for part in _re.split(r"(['’])", text):
            if not part:
                continue
            ImageDraw.Draw(m).text((x, pad - t), part, font=f, fill=255)
            x += f.getlength(part) * (0.70 if part in "'’" else 1.0)
        bb = m.getbbox()
        if bb:
            m = m.crop((max(0, bb[0] - pad), 0, min(m.width, bb[2] + pad), m.height))
    else:
        ImageDraw.Draw(m).text((pad - l, pad - t), text, font=f, fill=255)
    a = np.asarray(m)
    rgba = np.zeros(a.shape + (4,), np.uint8)
    rgba[..., :3] = colour or TEXT_INK or S.PAL.ink
    rgba[..., 3] = a
    T, spans = PL._order(a, None, step=1, write=True)
    return Image.fromarray(rgba, 'RGBA'), T, spans


def write(text, size, dx, dy, at, dur=None, frac=False, anchor='m', colour=None):
    """An extra for an Entry: the pen writes `text` at (dx, dy) from the drawing's centre (or, with
    frac=True, at fractions of the drawing's box), starting at act time `at`. The writing speed is
    the same for every word (about 9 letters a second) unless dur is given."""
    dur = dur or max(0.5, 0.11 * len(text.replace(' ', '')))
    def fn(c, lt, e):
        lines, T, spans = _text_ink(text, size, colour)
        if frac:
            bx, by, bw, bh = e.d.inkbox if frac == 'ink' else e.d.box
            px, py = bx + dx * bw, by + dy * bh
        else:
            px, py = CW / 2 + dx, CH / 2 + dy
        x0 = int(px - (0 if anchor == 'l' else lines.width / 2))
        y0 = int(py - lines.height / 2)
        PL.draw_layers(c, lines, None, T, lt, at - e.start, dur, x0, y0)
    fn.sound = (at, dur, lambda: _text_ink(text, size, colour)[2])
    fn.dx, fn.dy, fn.frac, fn.size, fn.text, fn.anchor = dx, dy, frac, size, text, anchor
    return fn


# ------------------------------------------------------------------ the motif: the sun, in the accent ink
@lru_cache(maxsize=8)
def _sun_ink(r, rays=12):
    """A hand-drawn sun (a slightly uneven ring and tapered rays) in the accent ink, with its pen order:
    the ring first, then the rays one by one."""
    rng = np.random.default_rng(int(r) * 7 + rays)
    pad = int(r * 0.9) + 20
    n = 2 * (r + pad)
    m = Image.new('L', (n, n), 0)
    d = ImageDraw.Draw(m)
    c = n / 2
    w = max(5, int(r / 11))
    pts = []
    for k in range(181):
        a = 2 * math.pi * k / 180 + 0.3
        rr = r * (1 + 0.025 * math.sin(3 * a + 1.1) + 0.012 * rng.normal())
        pts.append((c + rr * math.cos(a), c + rr * math.sin(a)))
    d.line(pts, fill=255, width=w, joint='curve')
    for k in range(rays):
        a = 2 * math.pi * k / rays + rng.uniform(-0.06, 0.06)
        r0, r1 = r * 1.22, r * (1.62 + (0.18 if k % 2 == 0 else 0.0)) + rng.uniform(-4, 4)
        for j in range(12):                                     # tapered: thick at the root, thin at the tip
            u0, u1 = j / 12, (j + 1) / 12
            ww = max(2, int(w * (1 - 0.7 * u0)))
            d.line([(c + (r0 + (r1 - r0) * u0) * math.cos(a), c + (r0 + (r1 - r0) * u0) * math.sin(a)),
                    (c + (r0 + (r1 - r0) * u1) * math.cos(a), c + (r0 + (r1 - r0) * u1) * math.sin(a))], fill=255, width=ww)
    a_ = np.asarray(m)
    rgba = np.zeros(a_.shape + (4,), np.uint8)
    rgba[..., :3] = S.PAL.accent
    rgba[..., 3] = a_
    T, spans = PL._order(a_, None, step=1)
    return Image.fromarray(rgba, 'RGBA'), T, spans


def sun(fx, fy, r, at, dur=1.6, frac='box', rays=12):
    """An extra for an Entry: the pen draws the sun (the film's motif) in the accent ink, centred at
    fractions (fx, fy) of the drawing's box (frac='box') or of its ink (frac='ink'), radius r px."""
    def fn(c, lt, e):
        lines, T, _ = _sun_ink(int(r), rays)
        bx, by, bw, bh = e.d.inkbox if frac == 'ink' else e.d.box
        px, py = bx + fx * bw, by + fy * bh
        PL.draw_layers(c, lines, None, T, lt, at - e.start, dur, int(px - lines.width / 2), int(py - lines.height / 2))
    fn.sound = (at, dur, lambda: _sun_ink(int(r), rays)[2])
    return fn


# ------------------------------------------------------------------ the motif: the star dingir, in the accent ink
@lru_cache(maxsize=8)
def _star_ink(r):
    """The cuneiform sign dingir (the star: « sky », the god An, the mark before every god's name) as a
    scribe presses it: four wedges crossing at the centre, each a triangular head and a tapering tail."""
    rng = np.random.default_rng(int(r) * 11)
    pad = 24
    n = 2 * (r + pad)
    m = Image.new('L', (n, n), 0)
    d = ImageDraw.Draw(m)
    c = n / 2
    w = max(6, int(r / 7))
    for k, a0 in enumerate((0, 90, 45, 135)):
        a = math.radians(a0 + rng.uniform(-4, 4))
        ca, sa = math.cos(a), math.sin(a)
        x0, y0 = c - r * ca, c - r * sa                       # the head of the wedge
        L = 2 * r * rng.uniform(0.94, 1.02)
        for j in range(16):                                   # the tail tapers from the head
            u0, u1 = j / 16, (j + 1) / 16
            ww = max(2, int(w * (1 - 0.75 * u0)))
            d.line([(x0 + L * u0 * ca, y0 + L * u0 * sa), (x0 + L * u1 * ca, y0 + L * u1 * sa)], fill=255, width=ww)
        hs = w * 1.9                                          # the triangular head pressed by the stylus
        px, py = -sa, ca
        d.polygon([(x0 - hs * 0.3 * ca + hs * px, y0 - hs * 0.3 * sa + hs * py),
                   (x0 - hs * 0.3 * ca - hs * px, y0 - hs * 0.3 * sa - hs * py),
                   (x0 + hs * 1.4 * ca, y0 + hs * 1.4 * sa)], fill=255)
    a_ = np.asarray(m)
    rgba = np.zeros(a_.shape + (4,), np.uint8)
    rgba[..., :3] = S.PAL.accent
    rgba[..., 3] = a_
    T, spans = PL._order(a_, None, step=1)
    return Image.fromarray(rgba, 'RGBA'), T, spans


def star(fx, fy, r, at, dur=1.2, frac='box'):
    """An extra for an Entry: the pen presses the star dingir (the film's motif) in the accent ink,
    centred at fractions (fx, fy) of the drawing's box (or its ink), half-width r px."""
    def fn(c, lt, e):
        lines, T, _ = _star_ink(int(r))
        bx, by, bw, bh = e.d.inkbox if frac == 'ink' else e.d.box
        px, py = bx + fx * bw, by + fy * bh
        PL.draw_layers(c, lines, None, T, lt, at - e.start, dur, int(px - lines.width / 2), int(py - lines.height / 2))
    fn.sound = (at, dur, lambda: _star_ink(int(r))[2])
    return fn


# ------------------------------------------------------------------ the board and its camera
class Board:
    def __init__(self, entries, before=(), end=None, marks=None, before_marks=(), mood=None, cam=None):
        """entries: this act's drawings in order. before: the earlier acts' entries (with their
        words), shown finished on the board; the act opens travelling from the last of them.
        marks: pen lines and words placed on the board itself (Line, Note), across drawings."""
        self.entries = entries
        self.cam = cam            # a directed camera: Camera(keys), overriding the stop-to-stop travels
        self.mood = mood or [(0.0, (1.0, 0.0, 1.0))]
        self.before = [b_ for b_ in before if not b_.look]
        self.last_before = before[-1] if before else None   # may be a look stop (a pull-back): the act opens on it
        prev = self.spot(before[-1]) if before else None
        # one drawing per view, at full size (the user: two framed together « make the draws look
        # small »): every drawing gets its own view; a drawing that used to share the previous view
        # (stay) is reached by a short hop of the camera that sets off on its sentence
        for e in entries:
            if e.look:
                continue
            if getattr(e, 'keep_at', None):          # a view that frames two drawings (the closing loop)
                e.at, e.zoom = e.keep_at
                e.still = not NOLOCK
                continue
            e.at, e.zoom, e.still = None, None, getattr(e, 'lock', False) and not NOLOCK   # lock: no push (one drawing in three)
            if e.stay:
                e.stay, e.hop = False, True
                if e.arrive is not None:
                    e.arrive += HOP
        # quick sentences (the user's note: « some scenes are too fast »): when a drawing's sentence
        # comes less than GROUP seconds after the previous one, the camera does not travel away; it
        # eases back to frame both neighbours and the pen draws the new one beside the last
        for i in range(1, len(entries)):
            e, p = entries[i], entries[i - 1]
            if (e.look or e.stay or e.at is not None or p.look or e.arrive is None or p.arrive is None
                    or e.arrive - p.arrive >= GROUP):
                continue
            e.at, e.zoom = frame_of([p.code, e.code], 1.08)
            e.group = True
        last_z = None
        for i, e in enumerate(entries):
            if not e.look:
                e.d.layers(e.scale)
            if e.stay and prev is not None:
                e.at, e.zoom = prev, (last_z or ZOOM * (1 + PUSH))
            x, y, fx, fy = self.spot(e)
            last_z = e.zoom if (e.look or e.stay or getattr(e, 'still', False)) else (e.zoom or ZOOM) * (1 + PUSH)   # the camera's zoom when this stop ends
            dist = math.hypot(x - prev[0], y - prev[1]) if prev else 0.0
            if e.stay:
                e.pan = 0.05
            elif getattr(e, 'hop', False):
                e.pan = HOP
            elif getattr(e, 'group', False):
                e.pan = 1.0                                          # a short reframing, not a journey
            else:
                e.pan = PAN + min(2.5, max(0.0, dist - 2000) / 9000)   # long travels take longer
            if e.look and e.code == 'CLOSE':
                e.pan = CLOSE_PAN
            if getattr(e, 'fixed_pan', None):
                e.pan = e.fixed_pan
            if e.arrive is None:
                e.arrive = (e.pan + 0.2) if (prev and i == 0) else (entries[i - 1].arrive + 0.1 if i else 0.0)
            if i == 0 and prev is not None and self.before and e.arrive - e.pan < 0.1:
                # the user: « the first draw in act 4 slides into the frame »: an act opens on the
                # previous act's last drawing, at rest; the travel starts on screen, never before the cut
                e.arrive = e.pan + 0.1
            e.start = max(0.0, e.arrive - START_EARLY) if e.arrive > 0 else 0.0
            prev = (x + fx, y + fy)
        for i, e in enumerate(entries):
            nxt = entries[i + 1].arrive - entries[i + 1].pan if i + 1 < len(entries) else (end or e.arrive + 6)
            e.dur = 0.0 if e.look else min(e.max_dur or PL.DRAW, max(1.4, 0.75 * (nxt - e.arrive)))
        self.marks, self.before_marks = (marks if marks is not None else []), before_marks          # kept by reference: acts add marks after building the board
        self.prev = self.before[-1].code if self.before else None
        self.end = end
        self._done = {}

    def spot(self, e):
        if e.at is not None:
            return e.at[0], e.at[1], 0.0, 0.0
        wx, wy = world(e.code)
        fx = (e.focus[0] - 0.5) * 1500 * e.scale * 0.45
        fy = (e.focus[1] - 0.5) * 880 * e.scale * 0.45
        return wx + e.offset[0] + getattr(e, 'cam_dx', 0.0), wy + e.offset[1] + getattr(e, 'cam_dy', 0.0), fx, fy   # cam_dx/dy: frame the drawing with its words

    def camera(self, t):
        """Rest on a drawing (a slow push towards its focus), then travel to the next at the same
        height above the board: a straight, eased move over the surface, no zooming."""
        if self.cam is not None:
            return self.cam(t)[:3]
        es = self.entries
        stops = [(es[0].arrive - es[0].pan if self.prev else -1e9, es[0])]
        stops += [(e.arrive - e.pan, e) for e in es[1:]]
        i = 0
        for k, (t0, _) in enumerate(stops):
            if t >= t0:
                i = k
        t0, e = stops[i]
        x1, y1, fx1, fy1 = self.spot(e)
        rest_from = t0 + e.pan if (i > 0 or self.prev) else 0.0
        zr = e.zoom or ZOOM
        if t >= rest_from:
            nxt = stops[i + 1][0] if i + 1 < len(stops) else (self.end or rest_from + 8)
            u = min(1.0, max(0.0, (t - rest_from) / max(0.5, nxt - rest_from)))
            k = _ease(u)
            kz = u if NOLOCK else k                     # the slow zoom starts the moment the camera lands, at a constant pace
            x, y, z = x1 + fx1 * k, y1 + fy1 * k, zr * (1 + (0.0 if (e.look or e.stay or getattr(e, 'still', False)) else PUSH) * kz)
            return self._zoomin(e, t, x, y, z)
        pe = self.last_before if i == 0 else stops[i - 1][1]
        px, py, pfx, pfy = self.spot(pe)
        x0, y0 = px + pfx, py + pfy
        z0 = (pe.zoom or ZOOM) * (1 + (0.0 if (pe.look or pe.stay or getattr(pe, 'still', False)) else PUSH))
        u = min(1.0, max(0.0, (t - t0) / e.pan))
        k = _ease(u)
        pull = min(0.32, math.hypot(x1 - x0, y1 - y0) * DIP)   # longer travels show more of the board
        if e.look and e.zoom:
            pull = 0.0                                        # a framing stop: zoom straight to it
        z = (z0 + (zr - z0) * k) * (1 - pull * math.sin(math.pi * u))
        return x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, z

    def _zoomin(self, e, t, x, y, z):
        """A slow push into one detail of the drawing and back out (zoomin on the Entry)."""
        zi = getattr(e, 'zoomin', None)
        if not zi:
            return x, y, z
        t0, t1, t2, t3, amt, (fx, fy) = zi
        if t <= t0 or t >= t3:
            return x, y, z
        u = _ease((t - t0) / (t1 - t0)) if t < t1 else (1.0 if t < t2 else 1 - _ease((t - t2) / (t3 - t2)))
        lw, lh = e.d.layers(e.scale)[0].size
        wx, wy = world(e.code)
        tx, ty = wx + e.offset[0] + (fx - 0.5) * lw, wy + e.offset[1] + (fy - 0.5) * lh
        return x + (tx - x) * u, y + (ty - y) * u, z * (1 + amt * u)

    def cell(self, e, t, final=False):
        """One drawing's place (a 1920x1080 cell centred on it), as drawn by time t."""
        if final and e.code in self._done:
            return self._done[e.code]
        lt = t - e.start
        c = Image.new('RGBA', (CW, CH), (0, 0, 0, 0))
        lines, _, order = e.d.layers(e.scale)
        x0, y0 = int(CW / 2 - lines.width / 2), int(CH / 2 - lines.height / 2)
        e.d.box = (x0, y0, lines.width, lines.height)
        bb = lines.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox() or (0, 0, lines.width, lines.height)
        e.d.inkbox = (x0 + bb[0], y0 + bb[1], bb[2] - bb[0], bb[3] - bb[1])   # the drawn part, without the paper margin
        if not getattr(e, 'nopen', False):            # no pen (the user, Les Aïnous): the painting soaks in instead
            PL.draw_layers(c, lines, None, order, lt, 0.0, PL.draw_time(e), x0, y0)
        for fn in e.extras:
            fn(c, lt, e)
        if final:
            self._done[e.code] = c
        return c

    def scene(self, t, D):
        s = Shot(t, D)
        S.env(s, 'bleed')
        cx, cy, z = self.camera(t)
        rot = self.cam(t)[3] if self.cam is not None else 0.0
        if abs(rot) > 0.01:                    # render a little wider so the turned frame has no corners
            a = math.radians(abs(rot))
            z *= math.cos(a) + math.sin(a) * W / H
        frame = ground(cx, cy, z)
        items = [(None, b_) for b_ in self.before] + [(e, e.code) for e in self.entries if not e.look]
        rest = self.rest(t)
        focus = None
        if rest > 0:
            focus = min((e if e is not None else b_ for e, b_ in items),
                        key=lambda q: (world(q.code)[0] + q.offset[0] - cx) ** 2 + (world(q.code)[1] + q.offset[1] - cy) ** 2).code
        for e, b_ in items:
            src = e if e is not None else b_
            if rest >= 0.999 and src.code != focus:
                continue
            wx, wy = world(src.code)
            wx, wy = wx + src.offset[0], wy + src.offset[1]
            dz = z * getattr(src, 'depth', 1.0)   # parallax: depth > 1 sits nearer the camera, moves faster
            sx, sy = (wx - cx) * dz + W / 2, (wy - cy) * dz + H / 2
            if sx + CW * dz / 2 < 0 or sx - CW * dz / 2 > W or sy + CH * dz / 2 < 0 or sy - CH * dz / 2 > H:
                continue
            if e is None:
                c = self._before_cell(b_)
            else:
                if t < e.start - 0.01:
                    continue
                last = max([e.start + PL.draw_time(e)] + [fn.sound[0] + fn.sound[1] for fn in e.extras if hasattr(fn, 'sound')])
                c = self.cell(e, t, final=t > last + 0.3)
            # only the part of the cell that is painted and on screen is resized (same pixels, much faster)
            # placed at its exact position, not on whole pixels: rounding made every slow move tremble by up to
            # a pixel a frame (the user: « camera shaking … is too disturbing »)
            bb = c.getbbox()
            if bb is None:
                continue
            ox, oy, f = sx - CW * dz / 2, sy - CH * dz / 2, c.width / (CW * dz)
            x0, y0 = max(0, math.ceil(ox), math.floor(ox + bb[0] / f) - 3), max(0, math.ceil(oy), math.floor(oy + bb[1] / f) - 3)
            x1, y1 = min(W, math.floor(ox + CW * dz), math.ceil(ox + bb[2] / f) + 3), min(H, math.floor(oy + CH * dz), math.ceil(oy + bb[3] / f) + 3)
            if x1 <= x0 or y1 <= y0:
                continue
            c = c.resize((x1 - x0, y1 - y0), Image.BILINEAR, box=((x0 - ox) * f, (y0 - oy) * f, min(c.width, (x1 - ox) * f), min(c.height, (y1 - oy) * f)))
            if rest > 0 and src.code != focus:
                c.putalpha(c.getchannel('A').point(lambda v, f=1 - rest: int(v * f)))
            frame.alpha_composite(c, (x0, y0))
        for m in self.before_marks:
            m.draw(frame, 1e6, cx, cy, z)
        for m in self.marks:
            m.draw(frame, t, cx, cy, z)
            m.sound()
        if self.cam is not None:
            frame = self.blur(frame, t)
        frame = grade(frame, self.mood_at(t))
        if abs(rot) > 0.01:
            frame = frame.rotate(rot, Image.BICUBIC)
        s.mid.alpha_composite(frame)
        for e in self.entries:                 # the pen's scratch, for drawings and for words
            if e.look:
                for fn in e.extras:
                    if hasattr(fn, 'sound'):
                        at, dur, sp = fn.sound
                        sfx('draw', at, W / 2, dur=dur, gate=PL.gate(sp(), dur))
                continue
            if not getattr(e, 'nopen', False):
                sfx('draw', max(0.0, e.start), W / 2, dur=PL.draw_time(e), gate=PL.gate(e.d.spans, PL.draw_time(e)))
            for fn in e.extras:
                if hasattr(fn, 'scratches'):           # the marker colouring: a felt-tip's squeaks
                    for at, dur in fn.scratches():
                        sfx('marker', at, W / 2, dur=dur)
                elif hasattr(fn, 'sound'):
                    at, dur, sp = fn.sound
                    sfx('draw', at, W / 2, dur=dur, gate=PL.gate(sp(), dur))
        return s

    def blur(self, frame, t):
        """A travel's motion blur (a camera's half-open shutter): without it a fast travel is a row of
        sharp, separate pictures that flicker past. Nothing while the camera rests."""
        a, b = self.cam(t - 0.5 / 30), self.cam(t + 0.5 / 30)
        dx, dy = (b[0] - a[0]) * a[2] * SHUTTER, (b[1] - a[1]) * a[2] * SHUTTER
        n = int(math.ceil(math.hypot(dx, dy)))
        if n < 3:
            return frame
        import cv2
        r = n // 2 + 1
        k = np.zeros((2 * r + 1, 2 * r + 1), np.float32)
        for u in np.linspace(-0.5, 0.5, 4 * n + 1):
            k[int(round(r + u * dy)), int(round(r + u * dx))] += 1
        out = cv2.filter2D(np.asarray(frame)[..., :3], -1, k / k.sum(), borderType=cv2.BORDER_REPLICATE)
        return Image.fromarray(out, 'RGB').convert('RGBA')

    def rest(self, t):
        """How far the neighbours have faded away (0 shown, 1 gone) while the camera rests on one
        painting (the user: « too much interference between scenes, the previous scene appears in
        another scene »): they fade out as a drift begins and back in before the next travel."""
        if self.cam is None or NEIGHBOURS:
            return 0.0
        ks = self.cam.keys
        for a, b in zip(ks, ks[1:]):
            if a[0] <= t < b[0]:
                if (b[4] if len(b) > 4 else 'go') != 'drift':
                    return 0.0
                u = min(t - a[0], b[0] - t) / REST_FADE
                u = min(1.0, max(0.0, u))
                return u * u * (3 - 2 * u)
        return 0.0

    def mood_at(self, t):
        ks = self.mood
        if t <= ks[0][0]:
            return ks[0][1]
        for (ta, a), (tb, b) in zip(ks, ks[1:]):
            if t < tb:
                u = _ease((t - ta) / max(1e-6, tb - ta))
                return tuple(p + (q - p) * u for p, q in zip(a, b))
        return ks[-1][1]

    def _before_cell(self, b_):
        """An earlier act's drawing, finished, with its words."""
        key = '_b_' + b_.code
        if key not in self._done:
            self._done[key] = self.cell(b_, 1e6)
        return self._done[key]


class Camera:
    """A directed camera as a chain of moves, one per beat of the narration: keys
    (t, x, y, zoom, mode) in board coordinates, each move running from the previous key to this
    one. mode 'go' is a travel (eased in and out, the camera comes to rest), mode 'drift' is a
    slow steady move (linear: a push, a pull or a pan while the narrator speaks). Zoom is
    interpolated in log space so pushes feel even. No curve through the keys: a curve overshoots
    and makes the camera wander (the user: « too random… it's just shaking »)."""
    def __init__(self, keys):
        self.keys = keys

    def __call__(self, t):
        ks = self.keys
        if t <= ks[0][0]:
            return ks[0][1], ks[0][2], ks[0][3], 0.0
        for a, b in zip(ks, ks[1:]):
            if t < b[0]:
                u = (t - a[0]) / max(1e-6, b[0] - a[0])
                go = (b[4] if len(b) > 4 else 'go') == 'go'
                if go:
                    u = u * u * (3 - 2 * u)
                z = math.exp(math.log(a[3]) + (math.log(b[3]) - math.log(a[3])) * u)
                # a travel glides its destination in at an even, eased screen speed: the
                # remaining offset shrinks with u, scaled by the zoom. Moving the centre linearly
                # while zooming makes a push-in creep, then rush and stop hard (the user:
                # « the zoom-in … is not smooth »). Same as linear when the zoom does not change.
                k = (1 - u) * a[3] / z if go else 1 - u
                x = b[1] - (b[1] - a[1]) * k
                y = b[2] - (b[2] - a[2]) * k
                return x, y, z, 0.0
        k = ks[-1]
        return k[1], k[2], k[3], 0.0


def grade(frame, mood):
    """The act's mood on the whole board (the parchment and the ink): brightness, warmth (+ warmer,
    - colder) and saturation. Neutral (1, 0, 1) leaves the frame untouched."""
    b, w, sat = mood
    if abs(b - 1) < 1e-3 and abs(w) < 1e-3 and abs(sat - 1) < 1e-3:
        return frame
    a = np.asarray(frame).astype(np.float32)
    rgb = a[..., :3]
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    rgb = lum[..., None] + (rgb - lum[..., None]) * sat
    rgb = rgb * b * np.array([1 + w, 1.0, 1 - w], np.float32)
    a[..., :3] = np.clip(rgb, 0, 255)
    return Image.fromarray(a.astype(np.uint8), frame.mode)


# ------------------------------------------------------------------ pen marks on the board itself
def _screen(p, cx, cy, z):
    return ((p[0] - cx) * z + W / 2, (p[1] - cy) * z + H / 2)


class Line:
    """A pen mark across the board (board coordinates). Two kinds, chosen by meaning:
    a dashed route (a journey, a path on a map) or, with dashed=False and two points, a curved
    hand-drawn arrow with a tapered stroke (a cause, a consequence, a split)."""
    def __init__(self, pts, at, dur=0.9, dashed=True, arrow=True, width=5, bend=0.18):
        self.pts, self.at, self.dur, self.dashed, self.arrow, self.width, self.bend = pts, at, dur, dashed, arrow, width, bend

    def draw(self, frame, t, cx, cy, z):
        import annotate as A
        if t < self.at:
            return
        pts = [_screen(p, cx, cy, z) for p in self.pts]
        w = max(2, self.width * z / ZOOM)
        if not self.dashed and self.arrow and len(pts) == 2:
            A.arrow(frame, pts[0], pts[1], t, self.at, dur=self.dur, colour=S.PAL.ink, width=w,
                    bend=self.bend, head=max(16, 34 * z / ZOOM), sound=False)
            return
        A.connect(frame, pts, t, self.at, dur=self.dur, dashed=self.dashed, dots=False, width=w,
                  sound=False, colour=S.PAL.ink, arrowhead=self.arrow)

    def sound(self):
        sfx('draw', self.at, W / 2, dur=self.dur, gate=PL.gate(((0.0, 1.0),), self.dur))


class Note:
    """Words handwritten by the pen on the board itself (board coordinates of their centre, or of
    their left end with anchor='l')."""
    def __init__(self, text, size, xy, at, dur=None, anchor='m'):
        self.text, self.size, self.xy, self.at, self.anchor = text, size, xy, at, anchor
        self.dur = dur or max(0.5, 0.11 * len(text.replace(' ', '')))

    def draw(self, frame, t, cx, cy, z):
        if t < self.at:
            return
        lines, T, _ = _text_ink(self.text, self.size)
        tile = Image.new('RGBA', lines.size, (0, 0, 0, 0))
        PL.draw_layers(tile, lines, None, T, t, self.at, self.dur, 0, 0)
        tile = tile.resize((max(1, int(tile.width * z)), max(1, int(tile.height * z))), Image.BILINEAR)
        sx, sy = _screen(self.xy, cx, cy, z)
        x0 = sx - (0 if self.anchor == 'l' else tile.width / 2)
        if -tile.width < x0 < W and -tile.height < sy < H + tile.height:
            frame.alpha_composite(tile, (int(x0), int(sy - tile.height / 2)))

    def sound(self):
        sfx('draw', self.at, W / 2, dur=self.dur, gate=PL.gate(_text_ink(self.text, self.size)[2], self.dur))


class StarMark:
    """The star dingir pressed by the pen on the board itself (board coordinates of its centre)."""
    def __init__(self, xy, r, at, dur=0.8):
        self.xy, self.r, self.at, self.dur = xy, int(r), at, dur

    def draw(self, frame, t, cx, cy, z):
        if t < self.at:
            return
        lines, T, _ = _star_ink(self.r)
        tile = Image.new('RGBA', lines.size, (0, 0, 0, 0))
        PL.draw_layers(tile, lines, None, T, t, self.at, self.dur, 0, 0)
        tile = tile.resize((max(1, int(tile.width * z)), max(1, int(tile.height * z))), Image.BILINEAR)
        sx, sy = _screen(self.xy, cx, cy, z)
        if -tile.width < sx < W + tile.width and -tile.height < sy < H + tile.height:
            frame.alpha_composite(tile, (int(sx - tile.width / 2), int(sy - tile.height / 2)))

    def sound(self):
        sfx('draw', self.at, W / 2, dur=self.dur, gate=PL.gate(_star_ink(self.r)[2], self.dur))


def final_view():
    """The closing stop: the whole board in view."""
    x0, y0, x1, y1 = extent()
    z = min(W / (x1 - x0), H / (y1 - y0))
    return Entry('END', 'tout le tableau', look=True, at=((x0 + x1) / 2, (y0 + y1) / 2), zoom=z)
