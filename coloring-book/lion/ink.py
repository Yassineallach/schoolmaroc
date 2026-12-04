"""
ink.py - a small vector "inking" toolkit for coloring-book line art.

Everything is drawn as SVG paths:
  * closed shapes  -> Catmull-Rom splines converted to cubic Beziers,
                      filled white (so nearer objects occlude farther ones)
                      and stroked in black with round joins.
  * open strokes   -> centre-line splines turned into calligraphic ribbons
                      whose width swells and tapers like a dip-pen line.
"""
import math
import numpy as np

# ---------------------------------------------------------------- line weights
OUTER = 8.5     # strong silhouettes
MED = 5.0       # structural / anatomical lines
FINE = 2.8      # decorative detail

_out = []


def emit(s):
    _out.append(s)


def take():
    global _out
    r = _out
    _out = []
    return r


def f(v):
    return f"{v:.1f}".rstrip('0').rstrip('.') if abs(v - round(v)) > 1e-6 else str(int(round(v)))


# ---------------------------------------------------------------- geometry
def A(p):
    return np.asarray(p, dtype=float)


def rot(v, a):
    c, s = math.cos(a), math.sin(a)
    return np.array([c * v[0] - s * v[1], s * v[0] + c * v[1]])


def unit(a):
    return np.array([math.cos(a), math.sin(a)])


def wrap(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def xf(origin, angle=0.0, scale=1.0, sx=1.0):
    """Return a local->global transform function."""
    o = A(origin)
    c, s = math.cos(angle), math.sin(angle)

    def T(p):
        p = np.asarray(p, float)
        x = p[..., 0] * scale * sx
        y = p[..., 1] * scale
        return np.stack([o[0] + c * x - s * y, o[1] + s * x + c * y], axis=-1)
    return T


def _segments(P, closed):
    n = len(P)
    if closed:
        g = lambda i: P[i % n]
        rng = range(n)
    else:
        g = lambda i: P[min(max(i, 0), n - 1)]
        rng = range(n - 1)
    for i in rng:
        p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
        yield p1, p1 + (p2 - p0) / 6.0, p2 - (p3 - p1) / 6.0, p2


def bez_d(pts, closed=False):
    P = [A(p) for p in pts]
    d = [f"M{f(P[0][0])} {f(P[0][1])}"]
    for p1, c1, c2, p2 in _segments(P, closed):
        d.append(f"C{f(c1[0])} {f(c1[1])} {f(c2[0])} {f(c2[1])} {f(p2[0])} {f(p2[1])}")
    if closed:
        d.append("Z")
    return "".join(d)


def sample(pts, closed=False, step=3.0):
    P = [A(p) for p in pts]
    out = []
    for p1, c1, c2, p2 in _segments(P, closed):
        L = np.linalg.norm(c1 - p1) + np.linalg.norm(c2 - c1) + np.linalg.norm(p2 - c2)
        m = max(2, int(L / step))
        t = np.linspace(0, 1, m, endpoint=False)[:, None]
        out.append(((1 - t) ** 3) * p1 + 3 * ((1 - t) ** 2) * t * c1 + 3 * (1 - t) * t * t * c2 + t ** 3 * p2)
    if not closed:
        out.append(P[-1][None, :])
    return np.vstack(out)


def resample(P, step=3.0):
    P = np.asarray(P, float)
    seg = np.linalg.norm(np.diff(P, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    if s[-1] < 1e-6:
        return P[:1]
    n = max(2, int(s[-1] / step) + 1)
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, P[:, 0]), np.interp(t, s, P[:, 1])], axis=1)


def normals(P):
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    return np.stack([-T[:, 1], T[:, 0]], axis=1), T


def arclen01(P):
    seg = np.linalg.norm(np.diff(P, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    return s / max(s[-1], 1e-9), s[-1]


# ---------------------------------------------------------------- drawing
def shape(pts, sw=MED, fill="#fff", stroke="#000", dense=False, step=9.0, extra=""):
    """Closed region: white fill + black contour."""
    P = np.asarray(pts, float)
    if dense:
        P = resample(np.vstack([P, P[:1]]), step)[:-1]
    sw_attr = f' stroke="{stroke}" stroke-width="{f(sw)}" stroke-linejoin="round"' if sw > 0 else ""
    emit(f'<path d="{bez_d(P, True)}" fill="{fill}"{sw_attr}{extra}/>')


def fill_only(pts, fill="#fff", dense=False, step=9.0):
    shape(pts, sw=0, fill=fill, dense=dense, step=step)


def line(pts, sw=MED, closed=False, cap="round"):
    emit(f'<path d="{bez_d(pts, closed)}" fill="none" stroke="#000" stroke-width="{f(sw)}" '
         f'stroke-linecap="{cap}" stroke-linejoin="round"/>')


def ink(pts, w=FINE, taper=(0.25, 0.35), tmin=0.18, wobble=0.10, halo=0.0,
        closed=False, raw=False, phase=0.0, power=0.8):
    """Calligraphic stroke: filled ribbon that tapers at both ends."""
    P = np.asarray(pts, float) if raw else sample(pts, closed, 2.0)
    P = resample(P, 2.2)
    if len(P) < 3:
        return
    u, L = arclen01(P)
    a, b = taper
    prof = np.ones_like(u)
    if a > 0:
        prof *= tmin + (1 - tmin) * np.clip(u / a, 0, 1) ** power
    if b > 0:
        prof *= tmin + (1 - tmin) * np.clip((1 - u) / b, 0, 1) ** power
    prof *= 1 + wobble * np.sin(u * L / 37.0 + phase) * np.sin(u * L / 13.0 + 1.7 * phase)
    wd = w * prof
    if halo > 0:
        emit(f'<path d="{bez_d(P[::4].tolist() + [P[-1].tolist()])}" fill="none" stroke="#fff" '
             f'stroke-width="{f(w + halo)}" stroke-linecap="round"/>')
    Nn, _ = normals(P)
    Lp = P + Nn * (wd / 2)[:, None]
    Rp = P - Nn * (wd / 2)[:, None]
    poly = np.vstack([Lp, Rp[::-1]])
    d = "M" + "L".join(f"{f(x)} {f(y)}" for x, y in poly) + "Z"
    emit(f'<path d="{d}" fill="#000"/>')


def dot(p, r, fill="#000"):
    emit(f'<circle cx="{f(p[0])}" cy="{f(p[1])}" r="{f(r)}" fill="{fill}"/>')


def circle(p, r, sw=FINE, fill="#fff"):
    emit(f'<circle cx="{f(p[0])}" cy="{f(p[1])}" r="{f(r)}" fill="{fill}" stroke="#000" stroke-width="{f(sw)}"/>')


def ellipse_pts(c, rx, ry, ang=0.0, n=24, jitter=0.0, rng=None, a0=0.0):
    pts = []
    for i in range(n):
        t = a0 + 2 * math.pi * i / n
        r = 1 + (rng.uniform(-jitter, jitter) if rng is not None and jitter else 0)
        v = rot(np.array([math.cos(t) * rx * r, math.sin(t) * ry * r]), ang)
        pts.append(A(c) + v)
    return pts


def group_open(id_):
    emit(f'<g id="{id_}">')


def group_close():
    emit('</g>')
