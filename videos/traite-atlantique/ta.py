import os
"""Helpers shared by the acts of La traite atlantique."""
import annotate as A
import scenes as S
import board as BD

ACCENT = (238, 226, 200) if os.environ.get('VOX_BOARD', '') == 'red' else S.PAL.accent          # the motif's ink (oxblood), and only the motif's


def locked(e):
    """One drawing in three: no camera push, the pen is the only movement."""
    e.lock = True
    return e


def route(pts, at, dur=1.4, arrow=False, width=8):
    """The motif: a dashed route in the accent ink between points given as fractions of the
    drawing's image (a map's pins), drawn by the pen inside the drawing's own canvas."""
    def fn(c, lt, e):
        bx, by, bw, bh = e.d.box
        A.connect(c, [(bx + x * bw, by + y * bh) for x, y in pts], lt, at - e.start, dur=dur,
                  dashed=True, dots=False, width=width, sound=False, colour=ACCENT, arrowhead=arrow)
    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    return fn


def chainer(entries):
    """One pen at a time: each mark on a drawing starts when the drawing (or the previous mark) is
    finished, and never before its word is said."""
    G = {e.code: e for e in entries if not e.look}
    done = {c: e.start + e.dur + 0.15 for c, e in G.items()}

    def chain(code, items):
        t = done[code]
        for make, said in items:
            at = max(t, said)
            fn = make(at)
            G[code].extras.append(fn)
            t = at + fn.sound[1] + 0.15
        frame_words(G[code])
    return G, chain


def frame_words(e):
    """Centre the camera on the drawing together with the words written under, above or beside it,
    so a larger drawing and its words both sit inside the frame."""
    h = 880 * e.scale
    words = [f for f in e.extras if getattr(f, 'frac', None) == 'ink' and hasattr(f, 'text')]
    below = [f.dy for f in words if f.dy > 1]
    above = [f.dy for f in words if f.dy < 0]
    e.cam_dy = (((max(below) - 1 + 0.06) * h / 2) if below else 0.0) - (((-min(above) + 0.06) * h / 2) if above else 0.0)
    side = [f for f in words if f.dx > 1 and f.anchor == 'l']
    e.cam_dx = max(0.45 * f.size * len(f.text) for f in side) / 2 if side else 0.0


# Text layouts (the user: « the same composition in every view »): chosen by meaning.
def under(text, at, line=0, size=62, dur=None):
    """The default: centred under the drawing (line 0, then 1 below it)."""
    return write(text, size, 0.50, 1.08 + 0.12 * line * size / 62, at, frac='ink', dur=dur)


def over(text, at, size=62, dur=None):
    """Above the drawing (a date or a heading that opens the view)."""
    return write(text, size, 0.50, -0.08, at, frac='ink', dur=dur)


def big(text, at, line=0, size=104, dur=None):
    """The key word of the sentence, large, under the drawing."""
    return write(text, size, 0.50, 1.10 + 0.16 * line, at, frac='ink', dur=dur)


def side(text, at, line=0, size=66, dur=None, y=0.42):
    """Beside a narrow drawing, on its right, read like a caption in the margin."""
    return write(text, size, 1.06, y + 0.13 * line * size / 66, at, frac='ink', anchor='l', dur=dur)


def mark(kind, geom, at, dur=0.6):
    """One pen mark in the accent ink on the drawing's key detail (the user: « the pen draws but
    never points »), in fractions of the drawing's image: ring (x0, y0, x1, y1), underline
    (x0, x1, y), arrow ((x0, y0), (x1, y1))."""
    def fn(c, lt, e):
        bx, by, bw, bh = e.d.box
        P = lambda x, y: (bx + x * bw, by + y * bh)
        st = at - e.start
        if kind == 'ring':
            (x0, y0), (x1, y1) = P(*geom[:2]), P(*geom[2:])
            A.ring(c, (x0, y0, x1, y1), lt, st, dur=dur, colour=ACCENT, width=9, sound=False)
        elif kind == 'underline':
            (x0, y), (x1, _) = P(geom[0], geom[2]), P(geom[1], geom[2])
            A.underline(c, (x0, y - 10, x1, y), lt, st, dur=dur, colour=ACCENT, width=9, sound=False)
        else:
            A.arrow(c, P(*geom[0]), P(*geom[1]), lt, st, dur=dur, colour=ACCENT, width=9, head=34, sound=False)
    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    return fn


write = BD.write


# ------------------------------------------------------------------ the directed camera (section 19)
TRAVEL = 1.4          # seconds of an eased travel to the next drawing (the camera lands on e.arrive)
PUSH_ON = 0.06        # the slow push while a drawing is explained


def view(e, push=0.0, focus=None):
    """Camera centre and zoom framing one drawing with its words (frame_words), the zoom scaled to
    the drawing's size; push > 0 moves closer, towards `focus` (fractions of its box) if given."""
    x, y = BD.LAYOUT[e.code]
    x += getattr(e, 'cam_dx', 0.0)
    y += getattr(e, 'cam_dy', 0.0)
    z = 0.86 / (e.scale / BD.SCALE) ** 0.85
    if focus is not None:
        fx, fy = focus
        tx = BD.LAYOUT[e.code][0] + (fx - 0.5) * 1500 * e.scale
        ty = BD.LAYOUT[e.code][1] + (fy - 0.5) * 880 * e.scale
        x, y = x + (tx - x) * min(1.0, push * 2.5), y + (ty - y) * min(1.0, push * 2.5)
    return x, y, z * (1 + push)


def wide(entries, margin=1.18):
    """Camera centre and zoom framing several drawings together (a pull-back that connects them)."""
    xs0, ys0, xs1, ys1 = [], [], [], []
    for e in entries:
        x, y = BD.LAYOUT[e.code]
        w, h = 1500 * e.scale / 2, 880 * e.scale / 2 + 140
        xs0.append(x - w); xs1.append(x + w); ys0.append(y - h); ys1.append(y + h)
    x0, x1, y0, y1 = min(xs0), max(xs1), min(ys0), max(ys1)
    z = min(BD.W / ((x1 - x0) * margin), BD.H / ((y1 - y0) * margin))
    return (x0 + x1) / 2, (y0 + y1) / 2, z


def direct(start, beats, end):
    """Camera keys from the act's beats, in order. start: (x, y, z), where the previous act ended.
    beats: ('on', entry[, push, focus]) lands on the drawing at entry.arrive, then pushes slowly
    until the next beat sets off; ('wide', t, [entries], until) travels to frame them together by t
    and holds (a slight drift) until `until`; ('at', t, (x, y, z)) travels to a framing by t.
    Every travel is eased and comes to rest; every hold is a slow linear drift (no curve)."""
    keys = [(0.0,) + tuple(start)]
    cur = tuple(start)

    def land_at(b):
        return b[1].arrive if b[0] == 'on' else b[1]

    def travel(b):
        return b[4] if b[0] == 'wide' and len(b) > 4 else TRAVEL

    for i, b in enumerate(beats):
        t_land = land_at(b)
        t_go = max(keys[-1][0] + 0.05, t_land - travel(b))
        if t_go > keys[-1][0] + 0.05:
            keys.append((t_go,) + cur + ('drift',))
        nxt = land_at(beats[i + 1]) - travel(beats[i + 1]) if i + 1 < len(beats) else end
        if b[0] == 'on':
            e = b[1]
            push = b[2] if len(b) > 2 else PUSH_ON
            focus = b[3] if len(b) > 3 else None
            a = view(e)
            keys.append((t_land,) + a + ('go',))
            cur = view(e, push, focus)
            keys.append((max(t_land + 0.1, nxt),) + cur + ('drift',))
        elif b[0] == 'wide':
            a = wide(b[2])
            keys.append((t_land,) + a + ('go',))
            cur = (a[0], a[1], a[2] * 1.03)
            keys.append((max(t_land + 0.1, min(nxt, b[3])),) + cur + ('drift',))
        else:
            a = tuple(b[2])
            keys.append((t_land,) + a + ('go',))
            cur = a
    keys.sort(key=lambda k: k[0])
    out = []
    for k in keys:                                   # strictly increasing times
        if out and k[0] <= out[-1][0]:
            k = (out[-1][0] + 0.02,) + tuple(k[1:])
        out.append(k)
    return out


def colour_all(entries, end, skip=('M', 'G23')):
    """Felt-tip marker colouring after the pen on every drawing (code-drawn maps and the Brookes plan, a document, stay ink only),
    each as long as the time before the next drawing allows (0.8-2.2 s)."""
    import marker as MK
    for i, e in enumerate(entries):
        if e.look or e.code.startswith(skip):
            continue
        nxt = entries[i + 1].arrive if i + 1 < len(entries) else end
        avail = nxt - (e.start + e.dur) - 0.3
        MK.colour(e, dur=max(0.8, min(2.2, avail)))
