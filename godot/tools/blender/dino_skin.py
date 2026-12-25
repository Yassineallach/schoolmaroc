"""Dinosaur skin for the orange mascot: same bone names and the same clips, so it drops into the game as is.

blender -b --factory-startup --python tools/blender/dino_skin.py -- --out <file.blend> [--render <dir>]

Everything is placed from the four-view reference in reference pixels: X = the character's left, D = forward,
Z = height above the floor, 470 px = 1 m. The hood is one all-quad shell whose loops run round the mouth.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mascot_rig as rig
import orange_mascot as om

S = 1.0 / 470.0
GREEN, DARK = (0.090, 0.395, 0.026), (0.006, 0.240, 0.040)           # linear
CREAM, SPIKE, WHITE = (0.720, 0.500, 0.230), (0.880, 0.185, 0.003), (0.800, 0.785, 0.740)
NOSTRIL = (0.020, 0.105, 0.015)
IVORY = (0.800, 0.650, 0.420)
TEX = 2048


def W(q):
    q = np.asarray(q, float)
    return np.stack([q[:, 0] * S, -q[:, 1] * S, q[:, 2] * S], 1)


def side_px(x, y):                  # side view image -> (D, Z)
    return 1088.0 - x, (686.0 - y) * 1.014


# ------------------------------------------------------------------ measured torso (without snout)
#        Z    half width, depth to the front, depth to the back
TORSO = np.array([
    (510, 58, 50, 66), (495, 84, 72, 86), (480, 99, 84, 98), (465, 111, 93, 106), (450, 121, 99, 112),
    (435, 130, 104, 118), (420, 135.5, 107, 122), (405, 139.5, 109, 125), (390, 143, 111, 128), (360, 148, 115, 132),
    (330, 151.5, 119, 135), (300, 155, 123, 137), (270, 158, 126, 138), (240, 160, 129, 139), (210, 161, 133, 140),
    (180, 161, 136, 140), (150, 159.5, 135, 138), (120, 155, 125, 134), (105, 149, 117, 130), (90, 140.5, 106, 121),
    (75, 128, 92, 109), (60, 106, 74, 90), (52, 80, 55, 68)], float)
TORSO[:, 2:] *= 1.018                   # the side view is drawn slightly smaller than the front view
TOP, BOTTOM = 526.0, 46.0
_z = np.arange(-60.0, 660.0)


def _dense(col, square):
    z = np.r_[BOTTOM, TORSO[::-1, 0], TOP]
    if square:                      # hw^2 runs straight through zero at both poles: no singular points
        v = np.r_[0, TORSO[::-1, col] ** 2, 0]
        out = np.interp(_z, z, v)
        out = np.where(_z > TOP, (v[-2] / (z[-2] - TOP)) * (_z - TOP), out)
        out = np.where(_z < BOTTOM, (v[1] / (z[1] - BOTTOM)) * (_z - BOTTOM), out)
    else:
        r = TORSO[::-1, col] / TORSO[::-1, 1]
        out = np.interp(_z, z[1:-1], r)
    w = np.exp(-0.5 * (np.arange(-30, 31) / 9.0) ** 2)
    return np.convolve(np.pad(out, 30, mode="reflect", reflect_type="odd"), w / w.sum(), "valid")


_A, _QF, _QB = _dense(1, True), _dense(2, False), _dense(3, False)


def grad(f, p, h=0.5):
    g = np.empty_like(p)
    for i in range(3):
        e = np.zeros(3)
        e[i] = h
        g[:, i] = (f(p + e) - f(p - e)) / (2 * h)
    return g


def _g(p):
    q = np.where(p[:, 1] >= 0, np.interp(p[:, 2], _z, _QF), np.interp(p[:, 2], _z, _QB))
    return p[:, 0] ** 2 + (p[:, 1] / q) ** 2 - np.interp(p[:, 2], _z, _A)


def torso(p):
    return _g(p) / np.maximum(np.linalg.norm(grad(_g, p), axis=1), 25.0)


def ellipsoid(p, c, r, R=None):
    q = p - np.asarray(c, float)
    if R is not None:
        q = q @ R                   # columns of R are the ellipsoid's axes
    r = np.asarray(r, float)
    k0 = np.linalg.norm(q / r, axis=1)
    return k0 * (k0 - 1) / np.maximum(np.linalg.norm(q / r ** 2, axis=1), 1e-6)


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4


EYE_C, EYE_R, GAZE = np.array([77.5, 24.0, 488.0]), 33.5, math.radians(26)
SNOUT_C, SNOUT_R, SNOUT_E = np.array([0.0, 24.0, 462.0]), np.array([98.0, 118.0, 61.0]), 2.3


def snout(p):                       # superellipsoid: blunt muzzle, narrower on top so the eyes have room
    def g(q):
        q = q.copy()
        q[:, 0] /= 1 - 0.30 * rig._smooth(446, 505, q[:, 2])
        return (np.abs((q - SNOUT_C) / SNOUT_R) ** SNOUT_E).sum(1) ** (1 / SNOUT_E) - 1
    return g(p) / np.maximum(np.linalg.norm(grad(g, p), axis=1), 0.004)


def hood(p):
    f = smin(torso(p), snout(p), 26.0)
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    f = smin(f, ellipsoid(q, EYE_C + [-7.0, -8.0, -9.0], np.full(3, EYE_R + 0.5)), 14.0)         # lower lid
    return smin(f, ellipsoid(q, EYE_C + [-10.0, -18.0, -8.0], np.full(3, EYE_R + 3.0)), 14.0)    # the head swells behind the eye


def project(p, f, steps=8):
    for _ in range(steps):
        g = grad(f, p)
        p = p - (f(p) / np.maximum((g * g).sum(1), 1e-3))[:, None] * g
    return p


def ray(c, d, f, far=420.0):
    """First crossing coming from outside towards the centre."""
    d = d / np.linalg.norm(d, axis=1)[:, None]
    lo, hi = np.zeros(len(d)), np.full(len(d), far)
    for _ in range(32):
        m = (lo + hi) / 2
        ins = f(c + d * m[:, None]) < 0
        lo, hi = np.where(ins, m, lo), np.where(ins, hi, m)
    return c + d * lo[:, None]


def lift(x, z, f):
    """Front-most point of a surface seen from the front at (x, z)."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    d = np.full(len(x), 180.0)
    done = np.zeros(len(x), bool)
    for _ in range(180):
        done |= f(np.stack([x, d, z], 1)) < 0
        d = np.where(done, d, d - 1.0)
    lo, hi = d.copy(), d + 1.0
    for _ in range(20):
        m = (lo + hi) / 2
        ins = f(np.stack([x, m, z], 1)) < 0
        lo, hi = np.where(ins, m, lo), np.where(ins, hi, m)
    return np.stack([x, lo, z], 1)


def normals(p, f):
    g = grad(f, p)
    return g / np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]


# ------------------------------------------------------------------ mesh helpers
def closed_curve(pts, n):
    """Symmetric closed curve through half a contour (top centre -> bottom centre), n even samples."""
    h = np.array(pts, float)
    full = np.r_[h, (h * [-1, 1])[-2:0:-1]]
    c = np.fft.fft((full[:, 0] + 1j * full[:, 1]))
    del c
    ext = np.r_[full[-6:], full, full[:7]]
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(ext, axis=0).T))]
    t = np.linspace(s[6], s[6 + len(full)], 2049)
    m = np.gradient(ext, s, axis=0)                     # cubic Hermite
    i = np.clip(np.searchsorted(s, t, "right") - 1, 0, len(s) - 2)
    w = s[i + 1] - s[i]
    u = ((t - s[i]) / w)[:, None]
    w = w[:, None]
    c = ((1 + 2 * u) * (1 - u) ** 2 * ext[i] + u * (1 - u) ** 2 * w * m[i]
         + u * u * (3 - 2 * u) * ext[i + 1] + u * u * (u - 1) * w * m[i + 1])
    a = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
    q = np.linspace(0, a[-1], n + 1)[:-1]
    out = np.stack([np.interp(q, a, c[:, 0]), np.interp(q, a, c[:, 1])], 1)
    mir = np.roll(out[::-1], 1, axis=0) * [-1, 1]
    return (out + mir) / 2


def ring_cap(ring, base, verts, flip=False):
    """Fill a ring of 4k vertices with a k x k grid (Coons patch). Returns the new quads."""
    n = len(ring)
    k = n // 4
    P = np.array([verts[v] for v in ring])
    a, b, c, d = [np.array([P[(s * k + i) % n] for i in range(k + 1)]) for s in range(4)]
    c, d = c[::-1], d[::-1]
    ids = {}
    for i in range(k + 1):
        ids[(i, 0)], ids[(k, i)] = ring[i], ring[(k + i) % n]
        ids[(k - i, k)], ids[(0, k - i)] = ring[(2 * k + i) % n], ring[(3 * k + i) % n]
    for j in range(1, k):
        for i in range(1, k):
            u, v = i / k, j / k
            p = (1 - v) * a[i] + v * c[i] + (1 - u) * d[j] + u * b[j] - (
                (1 - u) * (1 - v) * a[0] + u * (1 - v) * a[k] + (1 - u) * v * c[0] + u * v * c[k])
            ids[(i, j)] = len(verts)
            verts.append(p)
    q = [[ids[(i, j)], ids[(i + 1, j)], ids[(i + 1, j + 1)], ids[(i, j + 1)]] for j in range(k) for i in range(k)]
    return [f[::-1] for f in q] if flip else q


def bands(rings, flip=False):
    q = []
    for a, b in zip(rings[:-1], rings[1:]):
        n = len(a)
        for i in range(n):
            j = (i + 1) % n
            f = [a[i], a[j], b[j], b[i]]
            q.append(f[::-1] if flip else f)
    return q


def neighbours(n, faces):
    nb = [set() for _ in range(n)]
    for f in faces:
        for a, b in zip(f, f[1:] + f[:1]):
            nb[a].add(b)
            nb[b].add(a)
    return nb


def averager(nb):
    """Fast mean of the neighbours of every vertex."""
    m = max(len(x) for x in nb)
    ix = np.array([list(x) + [0] * (m - len(x)) for x in nb])
    w = np.array([[1.0 / len(x)] * len(x) + [0.0] * (m - len(x)) for x in nb])[..., None]
    return lambda P: (P[ix] * w).sum(1)


def outward(px, faces):
    """Make the winding agree with the outward side, judged at the point furthest from the centre."""
    c = px.mean(0)
    s = 0.0
    for f in faces:
        a, b, d = px[f[0]], px[f[1]], px[f[2]]
        s += np.dot(np.cross(b - a, d - a) * [1, -1, 1] @ np.eye(3), (a - c) * [1, 1, 1]) if False else \
            np.linalg.det(np.array([a - c, b - c, d - c]))
    return [f[::-1] for f in faces] if s > 0 else faces   # (X, D, Z) is left handed: D = -Y


class Part:
    """A finished object plus what the rig and the exporter need to know about it."""
    all = []

    def __init__(self, name, px, faces, coll, mat, bone=None, weights=None, fixed=None, uv=None, closed=True, subsurf=2):
        px = np.asarray(px, float)
        if closed:
            faces = outward(px, faces)
        self.ob = om.mesh_object(name, W(px), faces, coll, subsurf)
        if not closed:
            self.ob.modifiers["Subdivision"].boundary_smooth = "ALL"
        for _ in om.fit_limit(self.ob, W(px), np.ones(len(px), bool) if fixed is None else fixed, 6):
            pass
        for m in mat if isinstance(mat, (list, tuple)) else [mat]:
            self.ob.data.materials.append(m)
        self.px, self.bone, self.weights = px, bone, weights
        if uv is not None:
            lay = self.ob.data.uv_layers.new(name="UVMap")
            for poly in self.ob.data.polygons:
                q = np.array([uv[v] for v in poly.vertices], float)
                if np.ptp(q[:, 0]) > 0.5 * uv.span:                   # face across the seam
                    q[:, 0] = np.where(q[:, 0] < uv.lo + 0.5 * uv.span, q[:, 0] + uv.span, q[:, 0])
                for li, c in zip(poly.loop_indices, q):
                    lay.data[li].uv = c
        Part.all.append(self)


class UV(np.ndarray):
    def __new__(cls, a, lo=0.0, span=1.0):
        o = np.asarray(a, float).view(cls)
        o.lo, o.span = lo, span
        return o

    def __array_finalize__(self, o):
        self.lo, self.span = getattr(o, "lo", 0.0), getattr(o, "span", 1.0)


# ------------------------------------------------------------------ hood
MOUTH = [(0, 446), (40, 444.5), (66, 439), (88, 430), (106, 415), (118.5, 392), (126, 360), (127, 330), (121, 302),
         (107, 280), (84, 265), (48, 257), (0, 255)]
N_RING, HOOD_RINGS = 72, 28


def hood_uv(p):
    th = np.arctan2(p[:, 0], -p[:, 1])                  # 0 at the spine, seam in front where the mouth is
    return UV(np.stack([th / (2 * math.pi) + 0.5, 0.51 + 0.48 * np.clip(p[:, 2] / 540, 0, 1)], 1))


def make_hood(coll, mats):
    c2 = closed_curve(MOUTH, N_RING)
    rim = lift(c2[:, 0], c2[:, 1], hood)
    ctr = np.array([0.0, 0.0, 330.0])
    verts, rings = [], []

    def add(P):
        rings.append(list(range(len(verts), len(verts) + len(P))))
        verts.extend(P)
    d0 = rim - ctr
    d0 /= np.linalg.norm(d0, axis=1)[:, None]
    pole = np.array([0.0, -1.0, -0.12])
    pole /= np.linalg.norm(pole)
    om_ = np.arccos(np.clip(d0 @ pole, -1, 1))[:, None]
    add(rim)
    for i in range(1, HOOD_RINGS):
        t = 0.84 * i / (HOOD_RINGS - 1)
        add(ray(ctr, (np.sin((1 - t) * om_) * d0 + np.sin(t * om_) * pole) / np.sin(om_), hood))
    faces = bands(rings)
    n_grid = len(verts)
    faces += ring_cap(rings[-1], None, verts)
    P = np.array(verts)
    P[n_grid:] = ray(ctr, P[n_grid:] - ctr, hood)
    mean = averager(neighbours(len(P), faces))
    free = np.arange(len(P)) >= N_RING
    for it in range(260):                               # even out the loops while staying on the surface
        P[free] += 0.6 * (mean(P) - P)[free]
        P[free] = project(P[free], hood, 2)
    P[free] = project(P[free], hood, 6)
    verts = list(P)
    n_surface = len(P)
    # the lip turns inward and runs back into the mouth
    nxt, prv = np.roll(c2, -1, 0), np.roll(c2, 1, 0)
    tan = nxt - prv
    nrm = np.stack([tan[:, 1], -tan[:, 0]], 1) / np.linalg.norm(tan, axis=1)[:, None]
    nrm *= np.sign((nrm * (np.array([0, 345.0]) - c2)).sum(1))[:, None]
    prev = rings[0]
    for inn, back in ((4.0, 3.5), (6.0, 11.0), (5.0, 42.0)):
        r = list(range(len(verts), len(verts) + N_RING))
        verts.extend(np.stack([rim[:, 0] + nrm[:, 0] * inn, rim[:, 1] - back, rim[:, 2] + nrm[:, 1] * inn], 1))
        faces += bands([r, prev])
        prev = r
    P = np.array(verts)
    slots = np.zeros(len(faces), int)
    P, faces, slots = nostrils(P, faces, slots)
    mean = averager(neighbours(len(P), faces))
    near = np.zeros(len(P), bool)
    near[N_RING:n_surface] = np.abs(P[N_RING:n_surface] - [0, 100, 480]).max(1) < 75
    near[slots_vertices(faces, slots)] = False
    for _ in range(60):
        P[near] += 0.5 * (mean(P) - P)[near]
        P[near] = project(P[near], hood, 2)
    part = Part("Hood", P, faces, coll, mats, uv=hood_uv(P))
    part.ob.data.polygons.foreach_set("material_index", slots.astype(np.int32))
    part.ob["lip"] = [n_surface, N_RING]                # first vertex of the inner lip, loop length (for the atlas)
    return part


def slots_vertices(faces, slots):
    return sorted({v for f, k in zip(faces, slots) if k for v in f})


def nostrils(P, faces, slots, r=8.3, depth=9.0):
    """Dish a small pit into the 2x2 block of quads round the vertex nearest to each nostril."""
    P = [p for p in P]
    slots = list(slots)
    for sx in (1, -1):
        c = lift([36.0 * sx], [487.0], hood)[0]
        A = np.array(P)
        val = {}
        for f in faces:
            for v in f:
                val[v] = val.get(v, 0) + 1
        v0 = min((v for v in val if val[v] == 4 and v >= N_RING), key=lambda v: np.linalg.norm(A[v] - c))
        P[v0] = c
        fs = [i for i, f in enumerate(faces) if v0 in f]
        nx = {}
        for i in fs:
            f = faces[i]
            k = f.index(v0)
            nx[f[(k + 1) % 4]] = f[(k + 2) % 4]
            nx[f[(k + 2) % 4]] = f[(k + 3) % 4]
        loop = [next(iter(nx))]
        while len(loop) < 8:
            loop.append(nx[loop[-1]])
        n = normals(c[None], hood)[0]
        up = np.array([0, 0, 1.0]) - n * n[2]
        up /= np.linalg.norm(up)
        rt = np.cross(up, n)
        ang = np.array([math.atan2((A[v] - c) @ up, (A[v] - c) @ rt) for v in loop])
        ang = np.unwrap(ang)
        ev = np.linspace(ang[0], ang[0] + math.copysign(2 * math.pi, ang[-1] - ang[0]), 9)[:8]
        ev += (ang - ev).mean()
        prev = loop
        keep = [i for i in range(len(faces)) if i not in fs]
        faces, slots = [faces[i] for i in keep], [slots[i] for i in keep]
        for scale, dep, slot in ((1.28, 0.0, 0), (1.0, 1.4, 0), (0.80, 0.65 * depth, 1)):
            ring = []
            for a in ev:
                q = c + (rt * math.cos(a) * 1.05 + up * math.sin(a) * 0.95) * r * scale
                q = project(q[None], hood, 6)[0] - n * dep
                ring.append(len(P))
                P.append(q)
            for i in range(8):
                j = (i + 1) % 8
                faces.append([prev[i], prev[j], ring[j], ring[i]])
                slots.append(slot)
            prev = ring
        P[v0] = c - n * depth
        for i in range(0, 8, 2):
            faces.append([prev[i], prev[i + 1], prev[(i + 2) % 8], v0])
            slots.append(1)
    return np.array(P), faces, np.array(slots)


# ------------------------------------------------------------------ cream mouth rim + belly panel
def superellipse(n, hw, hh, zc, e):
    t = np.linspace(0, 2 * math.pi, 4097)
    x = hw * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** (2 / e)
    z = zc + hh * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / e)
    a = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(z)))]
    q = np.linspace(0, a[-1], n + 1)[:-1]
    return np.stack([np.interp(q, a, x), np.interp(q, a, z)], 1)


FACE_Z, RIM_N = 348.0, 48
PANEL_HW = np.array([(424, 90), (434, 87.5), (445, 87.5), (463, 90), (490, 95), (526, 100), (546, 103), (567, 105.5), (586, 105),
                     (604, 101.5), (612, 98.5), (620, 94), (627, 88), (632, 83)], float)
_G = [(-7, 5.7, 0), (-2.3, 5.1, 0), (0, 2.5, -1.0), (2.3, 5.1, 0), (7, 5.7, 0)]        # one groove: offset, height, nick in the edge
PANEL_ROWS = [(436, 5.4, 0), (446, 5.6, 0)] + [(463 + a, h, e) for a, h, e in _G] + [(494, 6.4, 0)] + [
    (526 + a, h, e) for a, h, e in _G] + [(556, 6.4, 0)] + [(586 + a, h, e) for a, h, e in _G] + [
    (606, 5.2, 0), (618, 4.6, 0), (627, 1.6, 0)]                                       # nominal y, puff height, edge nick


def make_cream(coll, mat):
    inner = superellipse(RIM_N, 120.5, 84.0, FACE_Z, 2.6)
    outer = superellipse(RIM_N, 133.5, 93.0, FACE_Z, 2.6)
    verts, h, faces, rows = [], [], [], []
    bottom = RIM_N // 2
    span = int(np.argmin(np.abs(outer[:bottom + 1, 0][::-1][:14] - 93.0)))     # samples from the centre to the corner

    def add(q, height):
        ids = list(range(len(verts), len(verts) + len(q)))
        verts.extend(q)
        h.extend(np.broadcast_to(height, len(q)))
        return ids
    for w, ht in ((-0.06, -9.0), (0.04, 1.5), (0.32, 5.2), (0.70, 5.0), (0.96, 1.6), (1.12, -7.0)):
        rows.append(add(inner + (outer - inner) * w, ht))
    lo, hi = bottom - span, bottom + span
    in_span = lambda i: lo <= i < hi
    for k in range(5):
        for i in range(RIM_N):
            if k == 4 and in_span(i):
                continue
            j = (i + 1) % RIM_N
            faces.append([rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]])
    top = [rows[4][i] for i in range(lo, hi + 1)]
    sk = (rows[5][lo], rows[5][hi])
    for v in top[1:-1]:
        h[v] = 5.2
    s = np.array([verts[v][0] for v in top])
    s = s / abs(s[0])
    s = np.sign(s) * np.abs(s) ** 0.96
    y0 = 680 - np.array([verts[v][1] for v in top])
    prev, psk = top, sk
    for r, (y, ht, nick) in enumerate(PANEL_ROWS + [(632, -7.0, 0)]):
        hw = np.interp(y, PANEL_HW[:, 0], PANEL_HW[:, 1]) + nick
        sag = np.interp(y, [424, 463, 526, 586, 604, 618, 627, 632], [0, 4, 7, 11.5, 14.5, 20, 26, 30])
        yy = y - sag * (s ** 2 if y < 600 else 0.55 * s ** 2 + 0.45 * s ** 4)
        if r == 0:
            yy = np.maximum(yy, y0 + 6)
        last = r == len(PANEL_ROWS)
        ht_c = np.full(len(s), ht)
        ht_c[[0, -1]] = min(ht, 1.8)
        ht_c[[1, -2]] = min(ht, 4.6)
        if last:
            ht_c[:] = ht
        cur = add(np.stack([hw * s, 680 - yy], 1), ht_c)
        e = hw + 5.0
        csk = [add(np.array([[e * k, 680 - yy[0]]]), -6.0 if not last else ht)[0] for k in (s[0], s[-1])]
        for i in range(len(prev) - 1):
            faces.append([prev[i], prev[i + 1], cur[i + 1], cur[i]])
        faces.append([psk[0], prev[0], cur[0], csk[0]])
        faces.append([prev[-1], psk[1], csk[1], cur[-1]])
        prev, psk = cur, csk
    q = np.array(verts)
    drop = [i for i in range(lo + 1, hi)]                       # outer skirt under the panel is not used
    used = np.ones(len(q), bool)
    used[[rows[5][i] for i in drop]] = False
    remap = np.cumsum(used) - 1
    q, h = q[used], np.array(h, float)[used]
    faces = [[int(remap[v]) for v in f] for f in faces]
    base = lift(q[:, 0], q[:, 1], torso)
    P = base + normals(base, torso) * h[:, None]
    if np.linalg.det(np.array([P[faces[0][0]], P[faces[0][1]], P[faces[0][2]]]) - [0, 0, FACE_Z]) > 0:
        faces = [f[::-1] for f in faces]
    f = faces[len(faces) // 2]                                  # front faces must look forward (+D)
    if np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])[1] < 0:
        faces = [g[::-1] for g in faces]
    faces = [g[::-1] for g in faces]                            # left-handed pixel space
    return Part("Belly", P, faces, coll, mat, closed=False)


def disc_grid(n):
    pts, quads = [], []
    for j in range(n + 1):
        for i in range(n + 1):
            a, b = 2 * i / n - 1, 2 * j / n - 1
            pts.append((a * math.sqrt(1 - b * b / 2), b * math.sqrt(1 - a * a / 2)))
    for j in range(n):
        for i in range(n):
            v = j * (n + 1) + i
            quads.append([v, v + 1, v + n + 2, v + n + 1])
    return np.array(pts), quads


def make_face(coll, mat):
    q, faces = disc_grid(8)
    r = np.linalg.norm(q, axis=1)
    t = np.arctan2(q[:, 0], q[:, 1])
    e = 2 / 2.6
    x = 127 * r * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** e
    z = FACE_Z + 91 * r * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** e
    b = lift(x, z, torso)
    P = b - normals(b, torso) * 4.5
    return Part("Face", P, faces, coll, mat, bone="head", closed=False)


# ------------------------------------------------------------------ rounded parts
def basis(axis, up=(0, 0, 1)):
    a = np.asarray(axis, float)
    a = a / np.linalg.norm(a)
    s = np.cross(np.asarray(up, float), a)
    if np.linalg.norm(s) < 1e-6:
        s = np.array([1.0, 0, 0])
    s /= np.linalg.norm(s)
    return np.stack([s, np.cross(a, s), a], 1)


def egg(name, c, r, coll, mat, bone=None, weights=None, axis=None, n=4, taper=0.0, **kw):
    """Ellipsoid; `axis` is the direction of its third radius, taper > 0 narrows that end."""
    p, q, _ = om.cube_sphere(n)
    p = p / np.linalg.norm(p, axis=1)[:, None]
    w = 1 - taper * p[:, 2:3]
    v = np.c_[p[:, :2] * w, p[:, 2:]] * np.asarray(r, float)
    if axis is not None:
        v = v @ basis(axis).T
    return Part(name, v + np.asarray(c, float), q, coll, mat, bone, weights, **kw)


SPIKES = [  # tip and base chord in the side view, half width seen from behind
    ((1101, 121), (1068, 168), (1134, 172), 29), ((1196, 155), (1138, 172), (1191, 214), 25),
    ((1246, 236), (1189, 214), (1215, 284), 26), ((1258, 314), (1215, 287), (1223, 358), 26),
    ((1267, 397), (1223, 362), (1226, 440), 25), ((1261, 478), (1225, 446), (1229, 513), 23),
    ((1277, 519), (1231, 516), (1273, 554), 20), ((1307, 545), (1272, 554), (1304, 567), 14)]


def make_spike(i, coll, mat, bone=None, weights=None):
    tip, a, b, w = SPIKES[i]
    tip, a, b = (np.array([0.0, *side_px(*p)]) for p in (tip, a, b))
    mid = (a + b) / 2
    ax = tip - mid
    h = np.linalg.norm(ax)
    ax /= h
    along = (b - a) / 2
    along = along - ax * (along @ ax)
    ln = np.linalg.norm(along)
    p, q, _ = om.cube_sphere(5)
    p = p / np.linalg.norm(p, axis=1)[:, None]
    t = p[:, 2]
    rho = np.maximum(np.hypot(p[:, 0], p[:, 1]), 1e-9)
    prof = np.where(t > 0, (1 - np.clip(t, 0, 1) ** 1.9) ** 0.60, np.sqrt(np.clip(1 - t * t, 0, 1)))
    P = (mid + np.outer(np.where(t > 0, t * h, t * 14.0), ax)
         + np.outer(p[:, 0] / rho * prof * w, [1.0, 0, 0]) + np.outer(p[:, 1] / rho * prof * ln * 1.02, along / ln))
    if weights:
        weights = weights(np.repeat(mid[None], len(P), 0))
    return Part("Spike.%d" % (i + 1), P, q, coll, mat, bone, weights)


TEETH = [  # x, half width, length below the lip, depth, set back, squareness
    (77.5, 16.0, 34.0, 12.0, 2.0, 0.92), (45.5, 20.0, 35.0, 13.0, 3.5, 0.92), (15.0, 15.6, 22.0, 7.5, 5.5, 0.55)]


def make_teeth(coll, white, ivory):
    """Plump fangs pushed up under the lip, with two broad flat teeth between them."""
    lip = np.array(MOUTH, float)
    for x, hw, ln, depth, back, e in TEETH:
        z = np.interp(x, lip[:7, 0], lip[:7, 1])
        c = lift([x], [z + 1.0], hood)[0]
        n = normals(c[None], hood)[0]
        n[2] = 0
        n /= np.linalg.norm(n)
        for k in (1, -1):
            m = np.array([k, 1, 1])
            p, q, _ = om.cube_sphere(5)
            p = p / np.linalg.norm(p, axis=1)[:, None]
            v = np.sign(p) * np.abs(p) ** e
            low = np.clip(-v[:, 2], 0, 1)
            wd = 1 - (0.10 * low if e > 0.8 else 0.0)
            h = np.where(v[:, 2] < 0, v[:, 2] * (ln - 9.0), v[:, 2] * 15.0) - 9.0       # widest just below the lip
            tv, nv = np.array([-n[1], n[0], 0]) * m, n * m              # along the lip, outwards
            cc = (c - n * (depth + back)) * m
            P = cc + np.outer(v[:, 0] * wd * hw, tv) + np.outer(v[:, 1] * wd * depth, nv) + np.outer(h, [0, 0, 1.0])
            Part("Tooth.%d.%s" % (int(x), "L" if k > 0 else "R"), P, q, coll, white if e > 0.8 else ivory, "head")


def cap(name, c, axis, R, ang, lift_, coll, mat, bone, sx=1.0, n=6):
    """A round patch lying on a ball."""
    q, faces = disc_grid(n)
    loop = [i for i in range(n)] + [(n + 1) * j + n for j in range(n)] + [n * (n + 1) + i for i in range(n, 0, -1)] + \
        [(n + 1) * j for j in range(n, 0, -1)]
    k = len(q)
    q = np.r_[q, q[loop] * 1.05]
    faces += [[loop[i], k + i, k + (i + 1) % len(loop), loop[(i + 1) % len(loop)]] for i in range(len(loop))]
    r = np.linalg.norm(q, axis=1)
    B = basis(axis)
    a = r * ang
    u = q / np.maximum(np.linalg.norm(q, axis=1), 1e-9)[:, None]
    dirs = np.outer(np.cos(a), B[:, 2]) + (np.sin(a) * u[:, 0] * sx)[:, None] * B[:, 0] + (np.sin(a) * u[:, 1])[:, None] * B[:, 1]
    dirs /= np.linalg.norm(dirs, axis=1)[:, None]
    P = c + dirs * (R + np.where(r > 1.01, -1.5, lift_))[:, None]
    f = faces[0]
    if np.dot(np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]]), axis) > 0:
        faces = [g[::-1] for g in faces]
    return Part(name, P, faces, coll, mat, bone, closed=False)


def make_lid(name, c, k, coll, mat):
    """A cup of even thickness round the back of the eyeball with a rolled edge; it opens forward and outward."""
    g = np.array([0.42 * k, 0.89, -0.20])
    g /= np.linalg.norm(g)
    n = 8
    q, faces = disc_grid(n)
    loop = [i for i in range(n)] + [(n + 1) * j + n for j in range(n)] + [n * (n + 1) + i for i in range(n, 0, -1)] + \
        [(n + 1) * j for j in range(n, 0, -1)]
    B = basis(-g)
    reach = math.pi - math.acos(0.06)
    rows = [(q, 0.0, 2.6)] + [(q[loop], da, dr) for da, dr in ((0.04, 2.2), (0.06, 1.0), (0.02, -2.0))]
    P = []
    for pts, da, dr in rows:
        rr = np.linalg.norm(pts, axis=1)
        a = rr * reach + da
        u = pts / np.maximum(rr, 1e-9)[:, None]
        P.append(c + (np.outer(np.cos(a), B[:, 2]) + np.outer(np.sin(a) * u[:, 0], B[:, 0]) + np.outer(np.sin(a) * u[:, 1], B[:, 1]))
                 * (EYE_R + dr))
    m = len(loop)
    prev = loop
    for r in range(3):
        cur = [len(q) + r * m + i for i in range(m)]
        faces += [[prev[i], cur[i], cur[(i + 1) % m], prev[(i + 1) % m]] for i in range(m)]
        prev = cur
    P = np.concatenate(P)
    f = faces[0]
    if np.dot(np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]]), -g) > 0:
        faces = [x[::-1] for x in faces]
    return Part(name, P, faces, coll, mat, "head", closed=False)


def make_dino_eyes(coll, white, dark, black):
    for k, s in ((1, "L"), (-1, "R")):
        c = EYE_C * [k, 1, 1]
        make_lid("DinoSocket." + s, c, k, coll, dark)
        egg("DinoEye." + s, c, (EYE_R, EYE_R, EYE_R), coll, white, "head", n=6)
        g = np.array([math.sin(GAZE) * k, math.cos(GAZE), 0.06])
        cap("DinoPupil." + s, c, g, EYE_R, math.radians(38.5), 0.9, coll, black, "head")
        a = GAZE * k - 0.22 * k                                 # the glints lean towards the nose
        hl = np.array([math.sin(a), math.cos(a), 0.40])
        cap("DinoGlint." + s, c, hl, EYE_R + 0.6, math.radians(9.5), 1.2, coll, white, "head", n=4)


# ------------------------------------------------------------------ arms
ARM_A, ARM_E, ARM_F, ARM_H = (np.array(v, float) for v in (       # shoulder, elbow, top of the forearm, hand
    (150, -12, 249), (161, 6, 229), (165, 12, 224), (177, 50, 202)))
ARM_RA, ARM_RE, ARM_RF, ARM_RH = 49.5, 50.0, 49.0, 45.0
ARM_C = np.array([164.0, 18.0, 218.0])
_n = np.array([0.90, 0.43, 0.0]) / np.linalg.norm([0.90, 0.43, 0.0])
CLAWS = [((153.0, 95.0, 181.0), 17.5), ((177.0, 72.0, 164.0), 18.5), ((191.0, 36.0, 163.0), 17.5)]
HAND_DIR = np.array([0.02, 0.50, -0.86])


def _limb(p, a, b, ra, rb, flat0, flat1):
    ab = b - a
    u = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    q = p - a - u[:, None] * ab
    d, fl = q @ _n, flat0 + (flat1 - flat0) * u
    q = q + np.outer(np.where(d < 0, d * (1 / (1 - fl) - 1), 0.0), _n)     # flatter towards the belly
    return np.linalg.norm(q, axis=1) - (ra + (rb - ra) * u)


def arm_f(p):
    """A round shoulder and a forearm that comes forward out of it, with a soft crease inside the elbow."""
    return smin(_limb(p, ARM_A, ARM_E, ARM_RA, ARM_RE, 0.0, 0.25), _limb(p, ARM_F, ARM_H, ARM_RF, ARM_RH, 0.40, 0.76), 22.0)


def arm_uv(p):                                          # both arms share one picture, drawn for the left one
    d = p - ARM_C
    d = d / np.linalg.norm(d, axis=1)[:, None]
    u = np.arctan2(d[:, 2], d[:, 0]) / (2 * math.pi) + 0.5      # poles in front and behind, seam against the body
    v = np.arcsin(np.clip(d[:, 1], -1, 1)) / math.pi + 0.5
    return UV(np.stack([0.005 + 0.49 * u, 0.26 + 0.23 * v], 1), 0.005, 0.49)


def arm_weights(p):
    ab = ARM_H - ARM_A
    u = (p - ARM_A) @ ab / (ab @ ab)
    fore, hand = rig._smooth(0.12, 0.70, u), rig._smooth(0.62, 1.12, u)
    return {"upper_arm": 1 - fore, "forearm": fore * (1 - hand), "hand": fore * hand}


def make_arm(k, coll, green, cream):
    s = "L" if k > 0 else "R"
    m = np.array([k, 1, 1])
    p, q, _ = om.cube_sphere(10)
    P = ray(ARM_C, p, arm_f, 160.0)
    mean = averager(neighbours(len(P), q))
    for _ in range(14):
        P = project(P + 0.5 * (mean(P) - P), arm_f, 3)
    w = {b + "." + s: v for b, v in arm_weights(P).items()}
    Part("Arm." + s, P * m, q, coll, green, weights=w, uv=arm_uv(P))
    for i, (c, r) in enumerate(CLAWS):
        egg("Claw.%d.%s" % (i + 1, s), np.array(c) * m, (r, r, r * 1.32), coll, cream, "hand." + s,
            axis=HAND_DIR * m, n=5, taper=-0.06)


# ------------------------------------------------------------------ tail
TAIL = np.array([  # side image x, centre y, vertical radius, lateral radius
    (1166, 573, 56, 66), (1190, 575, 57.5, 70), (1214, 577.5, 55, 69), (1238, 581, 48.5, 63.5), (1260, 583.5, 40.5, 55),
    (1279, 584, 32, 45), (1293, 582, 24, 35), (1303, 579.5, 16.5, 24.5)], float)


def tail_point(t, a):
    """t in 0..1 along the tail, a round it (0 = top)."""
    i = np.linspace(0, 1, len(TAIL))
    x, y, rv, rl = (np.interp(t, i, TAIL[:, c]) for c in range(4))
    d, z = side_px(x, y)
    return np.stack([rl * np.sin(a), np.broadcast_to(d, np.shape(rl * np.sin(a))), z + rv * np.cos(a)], -1)


def tail_uv(t, a):
    return np.stack([0.505 + 0.49 * (np.asarray(a) / (2 * math.pi) % 1.0), 0.26 + 0.23 * np.asarray(t)], -1)


def tail_weights(p):
    d = -p[:, 1]
    a, b = rig._smooth(104, 150, d), rig._smooth(150, 205, d)
    return {"torso": 1 - a, "tail.1": a * (1 - b), "tail.2": a * b}


def make_tail(coll, green):
    n, verts, rings, uv = 16, [], [], []
    ts = np.linspace(0, 1, len(TAIL))
    for t in ts:
        a = np.arange(n) * 2 * math.pi / n
        rings.append(list(range(len(verts), len(verts) + n)))
        verts.extend(tail_point(t, a))
        uv.extend(tail_uv(np.full(n, t), a))
    faces = bands(rings)
    k = len(verts)
    faces += ring_cap(rings[-1], None, verts)
    P = np.array(verts)
    q = P[k:] - P[rings[-1]].mean(0)
    P[k:, 1] -= 6.0 * np.sqrt(np.clip(1 - (q[:, 0] / 24.5) ** 2 - (q[:, 2] / 16.5) ** 2, 0.05, 1))
    faces += [f[::-1] for f in ring_cap(rings[0], None, verts)]
    P = np.r_[P, np.array(verts)[len(P):]]
    uv.extend([(0.75, 0.488)] * (len(P) - len(uv)))
    return Part("Tail", P, faces, coll, green, weights=tail_weights(P), uv=UV(uv, 0.505, 0.49))


# ------------------------------------------------------------------ feet
TOES = [((113.5, 38.0, 15.0), (14.8, 16.5, 15.0)), ((86.0, 59.0, 16.2), (16.4, 17.5, 16.2)), ((56.5, 58.0, 15.0), (14.8, 16.5, 15.0))]


def make_feet(coll, green, cream):
    keep = {k: getattr(om, k) for k in ("S", "PX_GROUND", "FOOT_C", "FOOT_HW", "FOOT_HL", "FOOT_UP", "FOOT_LO", "FOOT_YAW")}
    om.S, om.PX_GROUND, om.FOOT_C = S, 680.0, (77.0, 657.0, -7.0)
    om.FOOT_HW, om.FOOT_HL, om.FOOT_UP, om.FOOT_LO, om.FOOT_YAW = 51.0, 63.0, 38.0, 23.0, 5.0
    for k, s in ((1, "L"), (-1, "R")):
        ob = om.make_foot(k, coll)
        ob.data.materials.append(green)
        p = Part.__new__(Part)
        co = np.empty(len(ob.data.vertices) * 3)
        ob.data.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        p.ob, p.px, p.bone, p.weights = ob, np.stack([co[:, 0] / S, -co[:, 1] / S, co[:, 2] / S], 1), "foot." + s, None
        Part.all.append(p)
        for i, (c, r) in enumerate(TOES):
            egg("Toe.%d.%s" % (i + 1, s), np.array(c) * [k, 1, 1], r, coll, cream, "foot." + s, n=4)
    for k, v in keep.items():
        setattr(om, k, v)


def make_face_eyes(face, coll, black):
    names = ("S", "PX_GROUND", "EYE_X", "EYE_Y", "EYE_HW", "EYE_HH", "EYE_TILT")
    keep = {k: getattr(om, k) for k in names}
    for k, v in zip(names, (S, 680.0, 38.5, 335.0, 24.2, 36.4, 1.5)):
        setattr(om, k, v)
    out = []
    for k, s in ((1, "L"), (-1, "R")):
        ob = om.make_eye(k, face, coll, bulge=9.0)
        ob.data.materials.append(black)
        p = Part.__new__(Part)
        p.ob, p.bone, p.weights, p.px = ob, "eye." + s, None, np.zeros((len(ob.data.vertices), 3))
        Part.all.append(p)
        out.append(ob)
    for k, v in keep.items():
        setattr(om, k, v)
    return out


# ------------------------------------------------------------------ painted spots
# left side: Z, D (behind the centre), half width, half height, tilt; right side: Z, X (seen from behind), the same
SPOTS = {1: [(425, -80, 30, 34, 20), (356, -76, 24, 25, 0), (241, -99, 22, 22, 0), (161, -101, 21, 19, 0), (113, -36, 18, 14, 0)],
         -1: [(397, 104, 11, 14, 10), (347, 110, 25, 31, -8), (298, 98, 15, 18, 12), (217, 107, 20, 23, 0), (128, 118, 15, 17, 0)]}
ARM_SPOTS = [((184, 8, 278), 16, 21, -28), ((203, 12, 240), 9, 12, -10)]
TAIL_SPOTS = [(0.40, 0.26, 13), (0.40, 0.74, 13)]


def srgb(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.0031308, 12.92 * c, 1.055 * np.clip(c, 0, 1) ** (1 / 2.4) - 0.055)


def spot_mask(P, c, n, ra, rb, tilt, px):
    up = np.array([0, 0, 1.0]) - n * n[2]
    up /= np.linalg.norm(up)
    rt = np.cross(up, n)
    t = math.radians(tilt)
    d = P - c
    a, b = d @ rt, d @ up
    a, b = a * math.cos(t) + b * math.sin(t), -a * math.sin(t) + b * math.cos(t)
    r = np.sqrt((a / ra) ** 2 + (b / rb) ** 2)
    near = np.linalg.norm(d, axis=-1) < 2.2 * max(ra, rb)
    return np.clip((1 - r) * min(ra, rb) / px + 0.5, 0, 1) * near


SWATCH = {"MAT_DinoGreen": 0, "MAT_DinoDark": 1, "MAT_DinoCream": 2, "MAT_DinoSpike": 3, "MAT_DinoWhite": 4,
          "MAT_DinoNostril": 5, "MAT_Orange": 6, "MAT_EyeBlack": 7, "MAT_DinoIvory": 8}
N_SWATCH = 16


def paint():
    """One 2k picture for the whole skin: hood on top, arm and tail below, plain colours at the bottom."""
    T = np.empty((TEX, TEX, 3))
    T[:] = GREEN
    ys, xs = np.mgrid[0:TEX, 0:TEX]
    u, v = (xs + 0.5) / TEX, (ys + 0.5) / TEX

    def blend(sel, m):
        T[sel] = T[sel] * (1 - m[..., None]) + np.array(DARK) * m[..., None]
    sel = np.s_[TEX // 2:, :]
    th, z = (u[sel] - 0.5) * 2 * math.pi, (v[sel] - 0.51) / 0.48 * 540
    A = np.maximum(np.interp(z, _z, _A), 0)
    qb = np.where(np.cos(th) > 0, np.interp(z, _z, _QB), np.interp(z, _z, _QF))
    r = np.sqrt(A / (np.sin(th) ** 2 + (np.cos(th) / qb) ** 2))
    P = np.stack([r * np.sin(th), -r * np.cos(th), z], -1)
    for k in (1, -1):
        for zz, d, ra, rb, tl in SPOTS[k]:
            hw2, qb_ = np.interp(zz, _z, _A), np.interp(zz, _z, _QB)
            if k > 0:
                x = math.sqrt(max(0.0, hw2 - (d / qb_) ** 2))
            else:
                x, d = -d, -qb_ * math.sqrt(max(0.0, hw2 - d * d))
            c = np.array([x, d, zz], float)
            blend(sel, spot_mask(P, c, normals(c[None], torso)[0], ra, rb, tl * k, 0.55))
    c = lift([-1.0], [300.0], torso)[0]
    # arm
    h, w = TEX // 4, TEX // 2
    g = 8
    uu, vv = np.meshgrid((np.arange(w // g + 1) * g) / TEX, 0.25 + (np.arange(h // g + 1) * g) / TEX)
    th, la = ((uu - 0.005) / 0.49 - 0.5) * 2 * math.pi, (np.clip((vv - 0.26) / 0.23, 0, 1) - 0.5) * math.pi
    d = np.stack([np.cos(la) * np.cos(th), np.sin(la), np.cos(la) * np.sin(th)], -1)
    Q = ray(ARM_C, d.reshape(-1, 3), arm_f, 160.0).reshape(d.shape)
    fy, fx = (np.arange(h) + 0.5) / g, (np.arange(w) + 0.5) / g
    iy, ix = fy.astype(int), fx.astype(int)
    ty, tx = (fy - iy)[:, None, None], (fx - ix)[None, :, None]
    P = (Q[iy][:, ix] * (1 - ty) * (1 - tx) + Q[iy][:, ix + 1] * (1 - ty) * tx + Q[iy + 1][:, ix] * ty * (1 - tx) + Q[iy + 1][:, ix + 1] * ty * tx)
    sel = np.s_[TEX // 4:TEX // 2, :w]
    for c, ra, rb, tl in ARM_SPOTS:
        c = project(np.array([c], float), arm_f)[0]
        blend(sel, spot_mask(P, c, normals(c[None], arm_f)[0], ra, rb, tl, 0.6))
    # tail
    sel = np.s_[TEX // 4:TEX // 2, w:]
    t, a = np.clip((v[sel] - 0.26) / 0.23, 0, 1), (u[sel] - 0.505) / 0.49 * 2 * math.pi
    P = tail_point(t, a)
    for ts, as_, rr in TAIL_SPOTS:
        c = tail_point(np.array([ts]), np.array([as_ * 2 * math.pi]))[0]
        n = np.array([math.copysign(1.0, c[0]), 0, 0.0])
        blend(sel, spot_mask(P, c, n, rr, rr * 1.05, 0, 0.6) * (np.sign(P[..., 0]) == np.sign(c[0])))
    # swatches
    for name, i in SWATCH.items():
        col = dict(MAT_DinoGreen=GREEN, MAT_DinoDark=DARK, MAT_DinoCream=CREAM, MAT_DinoSpike=SPIKE, MAT_DinoWhite=WHITE,
                   MAT_DinoNostril=NOSTRIL, MAT_DinoIvory=IVORY, MAT_Orange=om.ORANGE, MAT_EyeBlack=om.EYE_BLACK)[name]
        T[:TEX // 4 - 8, i * TEX // N_SWATCH:(i + 1) * TEX // N_SWATCH] = col
    img = bpy.data.images.new("dino_skin", TEX, TEX, alpha=False)
    px = np.ones((TEX, TEX, 4), np.float32)
    px[..., :3] = srgb(T)
    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()
    return img


def contact_shade(m, near=1.15, wide=0.55):
    """Deepens the colour where parts meet: a tight line from a short ambient occlusion, a soft fall-off from a wide one.
    A gamma keeps the shade saturated, the way soft vinyl looks, instead of greying it."""
    nt = m.node_tree
    base = nt.nodes["Principled BSDF"].inputs["Base Color"]
    acc = None
    for i, (dist, k) in enumerate(((0.045, near), (0.26, wide))):
        ao, mul = nt.nodes.new("ShaderNodeAmbientOcclusion"), nt.nodes.new("ShaderNodeMath")
        ao.samples, ao.location, mul.location = 8, (-900, -200 * i), (-700, -200 * i)
        ao.inputs["Distance"].default_value = dist
        mul.operation = "MULTIPLY_ADD"                       # -k * ao + (1 + k) or + previous + k
        mul.inputs[1].default_value = -k
        mul.inputs[2].default_value = 1 + k
        nt.links.new(ao.outputs["AO"], mul.inputs[0])
        if acc:
            add = nt.nodes.new("ShaderNodeMath")
            add.inputs[1].default_value = k
            nt.links.new(acc.outputs[0], add.inputs[0])
            nt.links.new(add.outputs[0], mul.inputs[2])
        acc = mul
    g = nt.nodes.new("ShaderNodeGamma")
    g.location = (-160, 120)
    if base.is_linked:
        nt.links.new(base.links[0].from_socket, g.inputs["Color"])
    else:
        g.inputs["Color"].default_value = base.default_value
    nt.links.new(acc.outputs[0], g.inputs["Gamma"])
    nt.links.new(g.outputs["Color"], base)


def material(name, color, img=None, sss=0.05, spec=0.12, rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    for k, v in {"Base Color": (*color, 1), "Roughness": rough, "Specular IOR Level": spec, "Subsurface Weight": sss,
                 "Subsurface Radius": (0.6, 0.6, 0.3), "Subsurface Scale": 0.015}.items():
        b.inputs[k].default_value = v
    if img:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = img
        t.interpolation = "Cubic"
        t.location = (-320, 300)
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    m.diffuse_color = (*color, 1)
    return m


# ------------------------------------------------------------------ rig
RIG_TORSO = [("torso", 0.20), ("spine", 0.35), ("chest", 0.47), ("head", 0.62)]


def column_weights(px):
    return rig.torso_weights(np.asarray(px)[:, 2] * S)


def bones(eyes):
    M = lambda x, d, z: tuple(W([[x, d, z]])[0])
    out = [("root", (0, 0, 0), (0, 0, 0.12), None), ("hips", (0, 0, 0.09), (0, 0, 0.20), "root"),
           ("torso", (0, 0, 0.09), (0, 0, 0.29), "hips"), ("spine", (0, 0, 0.29), (0, 0, 0.42), "torso"),
           ("chest", (0, 0, 0.42), (0, 0, 0.54), "spine"), ("head", (0, 0, 0.54), (0, 0, 1.10), "chest"),
           ("tail.1", M(0, -108, 112), M(0, -165, 110), "torso"), ("tail.2", M(0, -165, 110), M(0, -216, 116), "tail.1")]
    for s, k in (("L", 1), ("R", -1)):
        c, n = Vector(eyes[s]["centre"]), Vector(eyes[s]["normal"])
        up = (Vector((0, 0, 1)) - n * n.z).normalized()
        sh, el, wr = M(150 * k, -14, 250), M(163 * k, 10, 228), M(172 * k, 40, 207)
        out += [("shoulder." + s, M(58 * k, -10, 240), sh, "chest"), ("upper_arm." + s, sh, el, "shoulder." + s),
                ("forearm." + s, el, wr, "upper_arm." + s), ("hand." + s, wr, M(178 * k, 84, 168), "forearm." + s),
                ("eye." + s, c, c + up * 0.07, "head"),
                ("foot." + s, M(77 * k, -14, 32), M(77 * k, 52, 18), "hips")]
    return out


WAG = {"Idle": (1, 9), "LookAround": (2, 8), "Walk": (1, 15), "Run": (1, 13), "Wave": (3, 14), "Victory": (2, 16),
       "Dance": (2, 20), "Hold": (1, 7), "Fall": (2, 10), "Tumble": (1, 14)}


def with_tail(name, dur, loop, fn):
    """The tail trails the body by a few frames and wags on top of it."""
    lag = 0.11 / dur
    cyc, amp = WAG.get(name, (0, 0))

    def go(u):
        p = fn(u)
        for i, (bone, k) in enumerate((("tail.1", 1.0), ("tail.2", 1.3))):
            v = u - lag * (i + 1)
            q = fn(v % 1.0 if loop else max(0.0, v))
            rot = lambda o, b, ax: o.rot.get(b, (0, 0, 0))[ax]
            near = lambda a: (a + 180.0) % 360.0 - 180.0                 # a full turn counts as none
            sway = max(-34.0, min(34.0, near(sum(rot(q, b, 2) - rot(p, b, 2) for b in ("hips", "torso"))))) - 0.5 * rot(p, "torso", 1)
            lean = near(sum(rot(p, b, 0) for b in ("hips", "torso"))) if p.air < 0.05 else 0.0
            drop = (p.air - q.air) * 95.0                           # rising bends it down, falling lifts it
            keep_up = 1.15 * max(0.0, -lean) + 0.25 * min(0.0, -lean)
            p.r(bone, k * (0.55 * keep_up - max(-26.0, min(26.0, drop))) * -1.0 * -1.0, 0,
                k * (0.8 * sway + amp * rig.S(cyc * (u - lag * i) + 0.1)))
        return p
    return dur, loop, go


def on_edge(ob, p, cache={}):
    """True for the hidden skirt of the belly panel (it faces inwards and would confuse inside/outside tests)."""
    if ob.name != "Belly":
        return False
    if ob.name not in cache:
        n = {}
        for q in ob.data.polygons:
            for e in q.edge_keys:
                n[e] = n.get(e, 0) + 1
        cache[ob.name] = {v for e, c in n.items() if c == 1 for v in e}
    return any(v in cache[ob.name] for v in p.vertices)


def keep_hands_clear(arm, skin, name, dur, loop, fn, gap=0.002):
    """The costume is wider than the bare mascot: find, frame by frame, how far each arm has to swing towards
    the horizontal so that the hand never cuts into the body, and blend that in smoothly."""
    n = max(2, round(dur * rig.FPS))
    polys, off = [], 0
    for tag in ("Hood", "Belly"):
        ob = bpy.data.objects[tag]
        polys += [tuple(v + off for v in p.vertices) for p in ob.data.polygons if not on_edge(ob, p)]
        off += len(ob.data.vertices)
    need = np.zeros((2, n + 1))
    hands = []
    for s in "LR":
        rows = []
        for co, names, Wt, tag in skin.parts:
            if tag.endswith("." + s) and tag.startswith(("Arm.", "Claw.")):
                m = Wt[:, names.index("hand." + s)] > 0.5 if "hand." + s in names else np.zeros(len(co), bool)
                rows.append((co[m], names, Wt[m]))
        hands.append(rows)
    for f in range(n + 1):
        rig.apply_pose(arm, fn(0.0 if loop and f == n else f / n))
        bpy.context.view_layer.update()
        shell = np.concatenate([skin.deform(t) for t in ("Hood", "Belly")])
        bvh = BVHTree.FromPolygons([tuple(c) for c in shell], polys)
        for i, s in enumerate("LR"):
            k = 1 if s == "L" else -1
            for step in range(16):
                d = step * 3.0
                p = fn(0.0 if loop and f == n else f / n)
                up = need_sign(arm, s, step == 0)
                p.r("upper_arm." + s, 0, -d * up * k, 0)
                rig.apply_pose(arm, p)
                bpy.context.view_layer.update()
                worst = 9.0
                for co, names, Wt in hands[i]:
                    M = np.stack([np.array(arm.pose.bones[b].matrix) @ skin.inv[b] for b in names])
                    for q in np.einsum("vb,bij,vj->vi", Wt, M, co)[:, :3]:
                        loc, nrm, _, dist = bvh.find_nearest(q, 0.15)
                        if loc is not None:
                            worst = min(worst, dist if (Vector(q) - loc).dot(nrm) >= 0 else -dist)
                if worst > -gap:
                    break
            need[i, f] = d * up
    out = []
    for row in need:                                    # widen, then smooth in time
        pad = np.r_[row[-7:-1], row, row[1:7]] if loop else np.pad(row, 6, mode="edge")
        hi = np.array([pad[max(0, j - 2):j + 3][np.argmax(np.abs(pad[max(0, j - 2):j + 3]))] for j in range(len(pad))])
        w = np.exp(-0.5 * (np.arange(-4, 5) / 1.6) ** 2)
        out.append(np.convolve(hi, w / w.sum(), "same")[6:-6])
    if loop:
        for o in out:
            o[-1] = o[0]
    t = np.linspace(0, 1, n + 1)

    def go(u):
        p = fn(u)
        for o, s, k in zip(out, "LR", (1, -1)):
            p.r("upper_arm." + s, 0, -float(np.interp(u, t, o)) * k, 0)
        return p
    return (dur, loop, go), max(abs(o).max() for o in out)


_side = {}


def need_sign(arm, s, fresh):
    """+1: the hand hangs below the shoulder, lift it; -1: it is raised beside the head, lower it."""
    if fresh:
        a, b = arm.pose.bones["upper_arm." + s], arm.pose.bones["hand." + s]
        ch = arm.pose.bones["chest"].matrix.to_3x3()
        _side[s] = 1 if (b.tail - a.head).dot(ch @ Vector((0, 1, 0))) < 0 else -1
    return _side[s]


def make_rig(eyes, coll):
    rig.TORSO[:] = RIG_TORSO
    arm = rig.build_armature(bones({"L": eyes[0], "R": eyes[1]}), coll)
    skin = rig.Skin(arm)
    for p in Part.all:
        n = len(p.ob.data.vertices)
        co = np.empty(n * 3)
        p.ob.data.vertices.foreach_get("co", co)
        w = p.weights if p.weights is not None else ({p.bone: np.ones(n)} if p.bone else column_weights(p.px))
        nm, Wt = rig.assign(p.ob, w)
        skin.add(co.reshape(-1, 3), nm, Wt, p.ob.name)
        rig.bind(p.ob, arm)
    bpy.context.view_layer.update()
    keep = dict(rig.ANIMS)
    for k, (dur, loop, fn) in keep.items():
        rig.ANIMS[k], most = keep_hands_clear(arm, skin, k, *with_tail(k, dur, loop, fn))
        if most > 0.5:
            print("ARMS %-11s moved clear by up to %.0f degrees" % (k, most))
    acts = rig.bake(arm, skin)
    rig.ANIMS.update(keep)
    print("RIG bones %d, clips %d" % (len(arm.data.bones), len(acts)))
    return arm


# ------------------------------------------------------------------ build and render
def build(with_rig=True):
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    Part.all.clear()
    C = {}
    for n in ("BODY", "HEAD", "ARMS", "TAIL", "FEET", "FACE", "RIG", "MATERIALS", "CAMERAS", "LIGHTING"):
        C[n] = bpy.data.collections.new(n)
        bpy.context.scene.collection.children.link(C[n])
    img = paint()
    green = material("MAT_DinoGreen", GREEN, img)
    dark, cream = material("MAT_DinoDark", DARK), material("MAT_DinoCream", CREAM)
    spike, white = material("MAT_DinoSpike", SPIKE), material("MAT_DinoWhite", WHITE, spec=0.25, rough=0.45)
    pit, ivory = material("MAT_DinoNostril", NOSTRIL), material("MAT_DinoIvory", IVORY, spec=0.25, rough=0.45)
    orange, black = om.material_orange(), om.material_eye()
    for m in (green, dark, white):
        contact_shade(m)
    for m in (cream, ivory):
        contact_shade(m, 0.60, 0.45)
    contact_shade(spike, 0.55, 0.30)                        # a full dose would turn the orange red
    contact_shade(orange, 0.28, 0.30)
    make_hood(C["BODY"], [green, pit])
    make_cream(C["BODY"], cream)
    face = make_face(C["FACE"], orange)
    bpy.context.view_layer.update()
    eyes = make_face_eyes(face.ob, C["FACE"], black)
    make_teeth(C["HEAD"], white, ivory)
    make_dino_eyes(C["HEAD"], white, dark, black)
    for i in range(6):
        make_spike(i, C["BODY"], spike, weights=column_weights)
    make_spike(6, C["TAIL"], spike, weights=tail_weights)
    make_spike(7, C["TAIL"], spike, bone="tail.2")
    make_tail(C["TAIL"], green)
    for k in (1, -1):
        make_arm(k, C["ARMS"], green, cream)
    make_feet(C["FEET"], green, cream)
    for i, m in enumerate((green, dark, cream, spike, white, ivory, orange, black)):
        pts, quads, _ = om.cube_sphere(4)
        sw = om.mesh_object("Swatch_" + m.name, pts * 0.08 + np.array([1.2 + 0.25 * i, 0.8, 0.1]), quads, C["MATERIALS"])
        sw.data.materials.append(m)
    C["MATERIALS"].hide_render = True
    cams = om.build_studio(C)
    cams[0].location.z, cams[0].data.ortho_scale = 0.60, 1.42
    low = om.area("Light_Feet", C["LIGHTING"], (0, -1.9, 0.55), 16, 1.2, (0, 0, 0.08))      # lifts the feet out of the shade
    low.visible_glossy = False
    only = bpy.data.collections.new("Feet light only")
    for o in C["FEET"].objects:
        only.objects.link(o)
    low.light_linking.receiver_collection = only
    if with_rig:
        make_rig(eyes, C["RIG"])
    n = sum(len(p.ob.data.polygons) for p in Part.all)
    print("BUILT %d parts, %d quads" % (len(Part.all), n))
    return cams


VIEWS = dict(om.VIEWS, threequarter=(-0.62, -1.0, 0.06), back=(0.0, 1.0, 0.17))


def render(out, cams, res, samples, views):
    sc = om.render_setup(res, samples)
    os.makedirs(out, exist_ok=True)
    for v in views or ["ortho_front", "front", "threequarter", "side", "back", "top"]:
        d = VIEWS["front" if v == "ortho_front" else v]
        om.orient_studio(d)
        sc.camera = cams[0] if v == "ortho_front" else cams[1]
        if v != "ortho_front":
            om.aim(cams[1], d, dist=6.5, target=(0, 0, 0.59))
        sc.render.filepath = os.path.join(out, v + ".png")
        bpy.ops.render.render(write_still=True)
    om.orient_studio(VIEWS["front"])
    om.aim(cams[1], VIEWS["threequarter"], dist=6.5, target=(0, 0, 0.59))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    get = lambda k: argv[argv.index(k) + 1] if k in argv else None
    cams = build(with_rig="--norig" not in argv)
    if get("--render"):
        render(get("--render"), cams, int(os.environ.get("RES", "1100")), int(os.environ.get("SAMPLES", "128")),
               os.environ.get("VIEWS", "").split())
    if get("--out"):
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(get("--out")))
        print("SAVED", get("--out"))
