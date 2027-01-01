"""Workshop for the scenery of the worlds: toys made of simple rounded pieces with a colour per face.

Every toy becomes one mesh with two materials: "paint" (lit) and "glow" (bulbs, windows).
Baked into the mesh:  colour = paint x soft shadow, alpha = how much of it takes the tint of the copy,
uv.x of paint = light that falls on it from its own bulbs, uv of glow = (moment in the blinking, kind of blinking).
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

TAU = math.tau
# The look of the show: strong plain colours, darker bands of the same colour instead of white stripes, navy for whatever
# carries weight. A script that builds obstacles sets SHOW["on"]; names in SHOW["keep"] (snow, clouds, animals) stay as painted.
SHOW = {"on": False, "keep": set()}
NAVY, STEEL, BAND = "272b5c", "4a5296", "8d88b4"
rng = np.random.default_rng(5)
STEADY, CHASE, TWINKLE = 0.0, 0.5, 1.0
CREAM, GOLD, INK, WHITE = "fff3dc", "ffc93a", "2a1f4d", "ffffff"
HOT, BLUE, MINT, PURPLE, ORANGE, RED = "ff3d8b", "3f9bff", "36d6a8", "8a5cf6", "ff8c33", "ff4757"


def rgb(c):
    if isinstance(c, str):
        return tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple(c[:3])


def mixc(a, b, k):
    a, b = rgb(a), rgb(b)
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


class Part:
    """verts, faces, and for each face: colour, tint share, glow (None or (phase, kind))."""

    def __init__(self, v, f, col="ffffff", dye=0.0, glow=None):
        self.v = np.asarray(v, float).reshape(-1, 3)
        self.f = [tuple(x) for x in f]
        n = len(self.f)
        self.c = [rgb(col)] * n if not isinstance(col, list) else [rgb(x) for x in col]
        self.d = [dye] * n if not isinstance(dye, list) else dye
        self.g = [glow] * n if not isinstance(glow, list) else glow
        self.vc = np.full((len(self.v), 3), np.nan)          # a colour of its own for a corner, where given
        self.va = np.full(len(self.v), np.nan)               # and a tint share of its own

    def move(self, x=0.0, y=0.0, z=0.0):
        self.v = self.v + (x, y, z)
        return self

    def size(self, x, y=None, z=None):
        self.v = self.v * ((x, x, x) if y is None else (x, y, z))
        if np.prod((x, x, x) if y is None else (x, y, z)) < 0:
            self.f = [f[::-1] for f in self.f]
        return self

    def turn(self, axis, a):
        c, s = math.cos(a), math.sin(a)
        i, j = {"x": (1, 2), "y": (2, 0), "z": (0, 1)}[axis]
        p, q = self.v[:, i].copy(), self.v[:, j].copy()
        self.v[:, i], self.v[:, j] = c * p - s * q, s * p + c * q
        return self

    def aim(self, d):
        """Turns +z into the direction d."""
        q = Vector((0, 0, 1)).rotation_difference(Vector(d)).to_matrix()
        self.v = self.v @ np.array(q).T
        return self

    def warp(self, fn):
        self.v = np.asarray(fn(self.v.copy()), float)
        return self

    def copy(self):
        p = Part(self.v.copy(), self.f)
        p.c, p.d, p.g, p.vc, p.va = list(self.c), list(self.d), list(self.g), self.vc.copy(), self.va.copy()
        return p


def join(parts):
    out = Part(np.zeros((0, 3)), [])
    for p in parts:
        k = len(out.v)
        out.v = np.vstack([out.v, p.v])
        out.vc = np.vstack([out.vc, p.vc])
        out.va = np.concatenate([out.va, p.va])
        out.f += [tuple(i + k for i in f) for f in p.f]
        out.c += p.c
        out.d += p.d
        out.g += p.g
    return out


# ------------------------------------------------------------------ pieces

def _per(fn, i, j, default):
    return fn(i, j) if callable(fn) else (fn if fn is not None else default)


def lathe(profile, seg=24, col="ffffff", dye=0.0, glow=None, turn=0.0):
    """A profile [(radius, height)] from bottom to top, turned around z. col, dye and glow may be functions of (step, segment)."""
    v, rows = [], []
    for r, z in profile:
        if r < 1e-6:
            rows.append([len(v)] * seg)
            v.append((0, 0, z))
        else:
            rows.append(list(range(len(v), len(v) + seg)))
            for j in range(seg):
                a = TAU * j / seg + turn
                v.append((r * math.cos(a), r * math.sin(a), z))
    f, c, d, g = [], [], [], []
    for i in range(len(profile) - 1):
        for j in range(seg):
            k = (j + 1) % seg
            q = [rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j]]
            q = [x for n, x in enumerate(q) if x not in q[:n]]
            if len(q) < 3:
                continue
            f.append(q)
            c.append(_per(col, i, j, "ffffff"))
            d.append(_per(dye, i, j, 0.0))
            g.append(_per(glow, i, j, None))
    return Part(v, f, c, d, g)


def ball(r=1.0, seg=16, rings=None, **kw):
    rings = rings or max(4, seg // 2)
    return lathe([(r * math.sin(math.pi * i / rings), -r * math.cos(math.pi * i / rings)) for i in range(rings + 1)], seg, **kw)


def tube(r0, r1, h, seg=14, bevel=0.0, **kw):
    """Standing cylinder or cone from z = 0 to h."""
    if bevel <= 0:
        return lathe([(0, 0), (r0, 0), (r1, h), (0, h)], seg, **kw)
    b = min(bevel, h * 0.45, max(r0, r1) * 0.9)
    p = [(0, 0), (max(r0 - b, 0), 0), (max(r0 - 0.3 * b, 0), 0.3 * b), (r0, b), (r1, h - b), (max(r1 - 0.3 * b, 0), h - 0.3 * b), (max(r1 - b, 0), h), (0, h)]
    return lathe(p, seg, **kw)


def ring(big, r, seg=40, sides=8, col="ffffff", dye=0.0, glow=None):
    v, f, c, d, g = [], [], [], [], []
    for i in range(seg):
        a = TAU * i / seg
        for j in range(sides):
            b = TAU * j / sides
            q = big + r * math.cos(b)
            v.append((q * math.cos(a), q * math.sin(a), r * math.sin(b)))
    for i in range(seg):
        for j in range(sides):
            i2, j2 = (i + 1) % seg, (j + 1) % sides
            f.append((i * sides + j, i2 * sides + j, i2 * sides + j2, i * sides + j2))
            c.append(_per(col, i, j, "ffffff"))
            d.append(_per(dye, i, j, 0.0))
            g.append(_per(glow, i, j, None))
    return Part(v, f, c, d, g)


def sweep(pts, r, seg=8, col="ffffff", dye=0.0, glow=None, closed=False, cap=True):
    """A pipe along points; r is one radius or one for each point."""
    P = np.asarray(pts, float)
    n = len(P)
    R = np.broadcast_to(np.asarray(r, float), (n,))
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0) if closed else np.gradient(P, axis=0)
    T = T / np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    side = np.cross(T[0], (0, 0, 1.0) if abs(T[0][2]) < 0.9 else (1.0, 0, 0))
    side /= np.linalg.norm(side)
    v, f, c, d, g = [], [], [], [], []
    for i in range(n):
        side = side - T[i] * side.dot(T[i])
        side /= np.linalg.norm(side)
        up = np.cross(T[i], side)
        for j in range(seg):
            a = TAU * j / seg
            v.append(P[i] + R[i] * (math.cos(a) * side + math.sin(a) * up))
    m = n if closed else n - 1
    for i in range(m):
        for j in range(seg):
            k, i2 = (j + 1) % seg, (i + 1) % n
            f.append((i * seg + j, i * seg + k, i2 * seg + k, i2 * seg + j))
            c.append(_per(col, i, j, "ffffff"))
            d.append(_per(dye, i, j, 0.0))
            g.append(_per(glow, i, j, None))
    if cap and not closed:
        for i, order in ((0, -1), (n - 1, 1)):
            f.append(tuple(range(i * seg, i * seg + seg))[::order])
            c.append(_per(col, min(i, m - 1), 0, "ffffff"))
            d.append(_per(dye, min(i, m - 1), 0, 0.0))
            g.append(_per(glow, min(i, m - 1), 0, None))
    p = Part(v, f, c, d, g)
    # ring order depends on the frame: faces must look outwards
    a, b, e = p.v[p.f[0][0]], p.v[p.f[0][1]], p.v[p.f[0][2]]
    if np.dot(np.cross(b - a, e - a), (a + e) / 2 - (P[0] + P[1]) / 2) < 0:
        p.f = [q[::-1] for q in p.f]
    return p


def _from_bm(bm, **kw):
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    v = [tuple(x.co) for x in bm.verts]
    f = [[q.index for q in x.verts] for x in bm.faces]
    bm.free()
    return Part(v, f, **kw)


def box(x, y, z, bevel=0.2, steps=2, **kw):
    """Rounded box around the origin."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(x, y, z), verts=bm.verts)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, 0.49 * min(x, y, z)), segments=steps, profile=0.6, affect="EDGES")
    return _from_bm(bm, **kw)


def slab(outline, depth, bevel=0.0, steps=2, **kw):
    """A flat shape in the x-z plane, `depth` thick along y, with soft edges."""
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((p[0], -depth / 2, p[1])) for p in outline])
    face.normal_update()
    if face.normal.y > 0:
        face.normal_flip()
    out = bmesh.ops.extrude_face_region(bm, geom=[face])
    bmesh.ops.translate(bm, vec=(0, depth, 0), verts=[e for e in out["geom"] if isinstance(e, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel > 0:
        rim = [e for e in bm.edges if len(e.link_faces) == 2 and any(abs(f.normal.y) > 0.9 for f in e.link_faces) and any(abs(f.normal.y) < 0.5 for f in e.link_faces)]
        bmesh.ops.bevel(bm, geom=rim, offset=bevel, segments=steps, profile=0.6, affect="EDGES")
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    return _from_bm(bm, **kw)


def star(r, inner=0.5, points=5, turn=0.0):
    if SHOW["on"]:                                       # a six-sided plate
        return [(r * 0.86 * math.sin(TAU * (i + 0.5) / 6), r * 0.86 * math.cos(TAU * (i + 0.5) / 6)) for i in range(6)]
    return [((r if i % 2 == 0 else r * inner) * math.sin(TAU * i / (2 * points) + turn), (r if i % 2 == 0 else r * inner) * math.cos(TAU * i / (2 * points) + turn)) for i in range(2 * points)]


def pillow_star(r, thick, inner=0.55, points=5, **kw):
    """A foil balloon in the shape of a star, in the x-z plane."""
    if SHOW["on"]:
        return slab(star(r), thick, thick * 0.3, 2, **kw)
    n, rings = points * 8, 5
    v, f = [(0, -thick / 2, 0), (0, thick / 2, 0)], []
    for s in (-1, 1):
        for k in range(1, rings + (0 if s > 0 else 1)):
            u = k / rings
            for i in range(n):
                a = TAU * i / n
                tip = abs(((i / n * points) % 1) * 2 - 1)
                q = r * (inner + (1 - inner) * tip ** 1.35) * u
                v.append((q * math.sin(a), s * thick / 2 * math.sqrt(max(0, 1 - u ** 2.6)), q * math.cos(a)))
    at = lambda s, k, i: 2 + (k - 1) * n + i % n if s < 0 or k == rings else 2 + (rings + k - 1) * n + i % n
    for s in (-1, 1):
        for i in range(n):
            t = (0 if s < 0 else 1, at(s, 1, i), at(s, 1, i + 1))
            f.append(t if s > 0 else t[::-1])
            for k in range(1, rings):
                q = (at(s, k, i), at(s, k + 1, i), at(s, k + 1, i + 1), at(s, k, i + 1))
                f.append(q if s > 0 else q[::-1])
    return Part(v, f, **kw)


def scallop(r, ribs=9, spread=1.22, depth=0.30, rows=9, fine=4, thin=0.05, **kw):
    """A fan shell that stands on its hinge at the origin, in the x-z plane, with its round side to the front (-y)."""
    n = ribs * fine
    v, f = [], []
    for side in (0, 1):
        for i in range(rows + 1):
            t = i / rows
            for j in range(n + 1):
                u = 2 * j / n - 1
                rib = abs(math.cos(u * ribs * math.pi / 2)) ** 0.7
                out = r * (1 - 0.13 * u * u) * (0.965 + 0.06 * rib * t)
                q = out * (0.06 + 0.94 * t)
                y = -depth * r * math.sin(math.pi * min(1, t * 0.93 + 0.05)) ** 0.75 * (1 - 0.72 * abs(u) ** 2.6) - 0.055 * r * rib * t ** 0.7 * (1 - 0.35 * t)
                if side:
                    y = y * 0.35 + thin * r * (1 if 0 < i < rows and 0 < j < n else 0.4)
                v.append((q * math.sin(u * spread), y, q * math.cos(u * spread)))
    k = (rows + 1) * (n + 1)
    at = lambda s, i, j: s * k + i * (n + 1) + j
    for i in range(rows):
        for j in range(n):
            q = (at(0, i, j), at(0, i, j + 1), at(0, i + 1, j + 1), at(0, i + 1, j))
            f += [q, tuple(x + k for x in q[::-1])]
    edge = [(0, j) for j in range(n + 1)] + [(i, n) for i in range(1, rows + 1)] + [(rows, j) for j in range(n - 1, -1, -1)] + [(i, 0) for i in range(rows - 1, 0, -1)]
    for a, b in zip(edge, edge[1:] + edge[:1]):
        f.append((at(0, *b), at(0, *a), at(1, *a), at(1, *b)))
    return Part(v, f, **kw)


def bulbs(points, r=0.35, col="fff0b8", kind=CHASE, phase=None, seg=6):
    """Light bulbs; phase(i, n) says when each one blinks."""
    out = []
    n = len(points)
    for i, p in enumerate(points):
        c = col[i % len(col)] if isinstance(col, (list, tuple)) else col
        ph = phase(i, n) if phase else (i % 4) / 4.0
        out.append(ball(r, seg, 4, col=c, glow=(ph % 1.0, kind)).move(*p))
    return join(out)


def curve(pts, n=24):
    """A smooth line through the points."""
    P = np.asarray(pts, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for u in np.linspace(0, len(P) - 3 - 1e-6, n):
        i, t = int(u), u - int(u)
        a, b, c, d = P[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def circle(r, n, z=0.0, turn=0.0):
    return [(r * math.cos(TAU * i / n + turn), r * math.sin(TAU * i / n + turn), z) for i in range(n)]


def line(a, b, n):
    a, b = np.array(a, float), np.array(b, float)
    return [tuple(a + (b - a) * i / (n - 1)) for i in range(n)]


def capsule(a, b, r, seg=10, r1=None, **kw):
    """Rounded stick from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    h = np.linalg.norm(b - a)
    r1 = r if r1 is None else r1
    n = 4 if seg > 8 else (3 if seg > 5 else 2)
    prof = [(r * math.sin(t), -r * math.cos(t)) for t in np.linspace(0, math.pi / 2, n)] + [(r1 * math.cos(t), h + r1 * math.sin(t)) for t in np.linspace(0, math.pi / 2, n)]
    return lathe(prof, seg, **kw).aim((b - a) / h).move(*a)


def lumps(centres, radii, seg=12, col="ffffff", **kw):
    """Fluffy heap: overlapping balls. col may be a list."""
    out = []
    for i, (c, r) in enumerate(zip(centres, radii)):
        b = ball(r, seg, col=col[i % len(col)] if isinstance(col, (list, tuple)) else col, **kw).move(*c)
        hidden = np.zeros(len(b.v), bool)                      # what lies inside a neighbour is never seen
        for k, (o, q) in enumerate(zip(centres, radii)):
            if k != i:
                hidden |= np.linalg.norm(b.v - np.array(o), axis=1) < q * 0.97
        keep = [k for k, f in enumerate(b.f) if not all(hidden[j] for j in f)]
        b.f, b.c, b.d, b.g = [[x[k] for k in keep] for x in (b.f, b.c, b.d, b.g)]
        out.append(b)
    return join(out)


def wobble(P, size, scale, seed=0):
    """Soft noise: a handful of sine waves in random directions."""
    g = np.random.default_rng(seed)
    out = np.zeros(len(P))
    for k in range(9):
        d = g.normal(size=3)
        d /= np.linalg.norm(d)
        f = (0.7 + 0.35 * k) / scale
        out += np.sin(P @ d * f * TAU + g.uniform(0, TAU)) / (1 + 0.45 * k)
    return out * size / 2.6


# ------------------------------------------------------------------ blown-up things

def fat(r0, z0, r1, z1, bulge, n=6):
    """The side of one blown-up link between two seams, as a piece of a lathe profile."""
    if SHOW["on"]:
        bulge *= 0.2
    return [(r0 + (r1 - r0) * t + bulge * math.sqrt(max(0.0, math.sin(math.pi * t))), z0 + (z1 - z0) * t) for t in np.linspace(0, 1, n)]


def puffs(centres, r, up=(0, 0, 1), cols=(WHITE,), dyes=(0.0,), sides=10, steps=5, thin=0.80, closed=True, squash=1.0):
    """A chain of blown-up links along a closed or open line of points; colours take turns."""
    if SHOW["on"]:
        thin = max(thin, 0.96)
    P = np.asarray(centres, float)
    n = len(P) if closed else len(P) - 1
    out = []
    for i in range(n):
        a, b = P[i], P[(i + 1) % len(P)]
        before, after = P[i - 1] if closed or i else a - (b - a), P[(i + 2) % len(P)] if closed or i < n - 1 else b + (b - a)
        ta, tb = (b - before), (after - a)
        v, f = [], []
        for k in range(steps + 1):
            t = k / steps
            d = ta / np.linalg.norm(ta) * (1 - t) + tb / np.linalg.norm(tb) * t
            d /= np.linalg.norm(d)
            side = np.cross(d, up)
            side /= np.linalg.norm(side)
            top = np.cross(side, d)
            h = np.linalg.norm(b - a)
            q = a + (b - a) * t + (ta / np.linalg.norm(ta) - tb / np.linalg.norm(tb)) * h * 0.125 * 4 * t * (1 - t)
            w = r * (thin + (1 - thin) * math.sqrt(max(0.0, math.sin(math.pi * t))))
            for j in range(sides):
                u = TAU * j / sides
                v.append(q + side * math.cos(u) * w + top * math.sin(u) * w * squash)
        for k in range(steps):
            for j in range(sides):
                m = (j + 1) % sides
                f.append((k * sides + j, k * sides + m, (k + 1) * sides + m, (k + 1) * sides + j))
        p = Part(v, f, cols[i % len(cols)], dyes[i % len(dyes)])
        mid = np.mean(p.v[:sides], 0)
        x, y, z = p.v[list(f[0][:3])]
        if np.dot(np.cross(y - x, z - x), (x + z) / 2 - mid) < 0:
            p.f = [q[::-1] for q in p.f]
        out.append(p)
    return out


def button(r, thick, col=GOLD, dye=0.0, star_col=WHITE):
    """A round cushion with a star on it, lying in the x-y plane."""
    return [lathe([(0, 0), (r * 0.86, 0), (r, thick * 0.3), (r, thick * 0.6), (r * 0.86, thick), (r * 0.70, thick * 0.92), (0, thick * 0.92)], 24, col=col, dye=dye),
            slab(star(r * 0.56, 0.5), thick * 0.5, thick * 0.12, 1, col=star_col).turn("x", -math.pi / 2).move(0, 0, thick * 0.95)]


# ------------------------------------------------------------------ hardware of the arena: lamps, bolts, frames, loudspeakers

RIM = "3a4384"


def lamp(r, deep=None, light="fff2c0", rim=NAVY, phase=0.0, kind=None):
    """A floodlight at the origin that shines towards -y: housing, ring and a glowing lens."""
    deep = deep or r * 0.9
    return [lathe([(0, 0), (r * 0.55, 0), (r * 0.78, deep * 0.25), (r * 0.98, deep * 0.80), (r * 1.06, deep * 0.84), (r * 1.06, deep), (r * 0.88, deep), (r * 0.84, deep * 0.90)], 24, col=rim).turn("x", math.pi / 2),
            lathe([(r * 0.85, deep * 0.90), (r * 0.55, deep * 1.00), (0, deep * 1.04)], 24, col=light, glow=(phase, STEADY if kind is None else kind)).turn("x", math.pi / 2)]


def bolts(r, n, z, size=0.10, col=GOLD, up=True, turn=0.0):
    """Hexagon bolts on a circle; up: heads look upwards, otherwise outwards."""
    out = []
    for i in range(n):
        a = TAU * i / n + turn
        b = lathe([(size, 0), (size, size * 0.7), (size * 0.82, size * 0.9), (0, size * 0.9)], 6, col=col)
        b = b if up else b.turn("y", math.pi / 2).turn("z", a)
        out.append(b.move(r * math.cos(a), r * math.sin(a), z))
    return join(out)


def truss(a, b, w, r=0.07, n=None, col=STEEL, up=(0, 0, 1)):
    """A square lattice girder from a to b, w wide."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    long = np.linalg.norm(d)
    d /= long
    s = np.cross(d, up)
    s = s / np.linalg.norm(s) if np.linalg.norm(s) > 1e-6 else np.array((1.0, 0, 0))
    t = np.cross(s, d)
    c = [(s * x + t * y) * w / 2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    n = n or max(1, round(long / (w * 1.25)))
    p = [sweep([a + q, b + q], r, 6, col=col) for q in c]
    for k in range(4):
        for i in range(n):
            u0, u1 = i / n, (i + 1) / n
            q0, q1 = (c[k], c[(k + 1) % 4]) if i % 2 else (c[(k + 1) % 4], c[k])
            p.append(sweep([a + d * long * u0 + q0, a + d * long * u1 + q1], r * 0.62, 5, col=col))
    return join(p)


def speaker(r, cone="1c2147", edge=RIM, cap=GOLD):
    """A loudspeaker chassis at the origin that looks towards -y."""
    return [lathe([(r, 0), (r, r * 0.10), (r * 0.90, r * 0.14), (r * 0.80, r * 0.08), (r * 0.72, 0.02), (r * 0.34, -r * 0.20), (r * 0.30, -r * 0.16), (r * 0.18, -r * 0.05), (0, -r * 0.02)], 26,
                  col=lambda i, j: edge if i < 3 else (cone if i < 6 else cap)).turn("x", math.pi / 2)]


def stripes(x, y, z, bevel=0.05, n=6, cols=(GOLD, "20244c"), lean=0.5):
    """A block with slanted warning stripes on its long sides (-y and y)."""
    p = [box(x, y, z, bevel, 1, col=cols[1])]
    w = x / n
    for s in (-1, 1):
        for i in range(n):
            x0 = -x / 2 + i * w
            q = [(x0, -z / 2), (x0 + w / 2, -z / 2), (x0 + w / 2 + z * lean, z / 2), (x0 + z * lean, z / 2)]
            q = [(min(max(a, -x / 2 + bevel), x / 2 - bevel), b * 0.94) for a, b in q]
            if q[1][0] - q[0][0] > 0.01 or q[2][0] - q[3][0] > 0.01:
                p.append(slab(q, 0.012, 0.0, 1, col=cols[0]).move(0, s * (y / 2 + 0.002), 0))
    return p


def plate(r, thick, sides=6, col=WHITE, dye=0.0, bevel=0.06):
    """A flat plate with six sides lying in the x-y plane, its middle at z = 0."""
    return slab([(r * math.cos(TAU * i / sides), r * math.sin(TAU * i / sides)) for i in range(sides)], thick, bevel, 1, col=col, dye=dye).turn("x", -math.pi / 2)


# ------------------------------------------------------------------ finishing

def _hemi(n=20):
    out = []
    for i in range(n):
        z = 1 - (i + 0.5) / n
        a = i * 2.399963
        out.append((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z))
    return out


def grown_up(p):
    """White stripes become darker bands of the model's own colour, violet frames become navy."""
    tinted = any(d > 0.9 for d in p.d)
    for i, c in enumerate(p.c):
        if p.g[i] is not None:
            continue
        hi, lo = max(c), min(c)
        if hi > 0.84 and hi - lo < 0.20 and p.d[i] < 0.6:
            p.c[i], p.d[i] = (rgb(BAND), 1.0) if tinted else (rgb(NAVY), 0.0)
        elif hi < 0.62 and c[2] >= hi - 0.02 and hi - lo > 0.12 and c[0] > c[1] + 0.02:
            p.c[i] = rgb(NAVY)


def finish(name, parts, reach=None, shade="4a2f86", ground=None, spill=7.0, sharp=38, dark=0.62, skin="paint"):
    """Joins the parts, bakes soft shadows and the light of the bulbs, and makes the Blender object."""
    p = join(parts)
    if SHOW["on"] and name not in SHOW["keep"]:
        grown_up(p)
    v = p.v
    size = np.ptp(v, 0).max()
    reach = reach or size * 0.22
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(x) for x in v], [], p.f)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for m in (skin, "glow"):
        me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(sharp))
    solid = [f for f, g in zip(p.f, p.g) if g is None]
    faces = list(solid)
    pts = [tuple(x) for x in v]
    if ground is not None:
        k = len(pts)
        s = size * 2
        pts += [(-s, -s, ground), (s, -s, ground), (s, s, ground), (-s, s, ground)]
        faces.append((k, k + 1, k + 2, k + 3))
    tree = BVHTree.FromPolygons(pts, faces)
    lamps = KDTree(max(1, len(p.f)))
    many = 0
    colour = {}
    for f, g, c in zip(p.f, p.g, p.c):
        if g is not None:
            lamps.insert(v[list(f)].mean(0), many)
            colour[many] = c
            many += 1
    lamps.balance()
    dirs = _hemi()
    lit = {}

    def light(i, no):
        key = (i, round(no.x, 1), round(no.y, 1), round(no.z, 1))
        if key in lit:
            return lit[key]
        at = Vector(v[i]) + no * (size * 0.0008 + 0.004)
        q = Vector((0, 0, 1)).rotation_difference(no)
        got = 0.0
        for d in dirs:
            hit = tree.ray_cast(at, q @ Vector(d), reach)
            got += 1.0 if hit[0] is None else (hit[3] / reach) ** 0.7
        ao = got / len(dirs)
        warm = 0.0
        if many:
            for co, _k, dist in lamps.find_n(at, 10):
                to = co - at
                warm += max(0.15, no.dot(to.normalized())) / (1.0 + (dist * 9.0 / spill) ** 2)
        lit[key] = (ao, min(warm * 0.32, 1.0))
        return lit[key]

    col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    uv = me.uv_layers.new(name="UV")
    norms = me.corner_normals
    dim = np.array(rgb(shade))
    for fi, poly in enumerate(me.polygons):
        glow = p.g[fi]
        poly.material_index = 0 if glow is None else 1
        c = np.array(p.c[fi])
        for li in poly.loop_indices:
            if glow is not None:
                col.data[li].color = (*c, p.d[fi])
                uv.data[li].uv = (glow[0], 1.0 - glow[1])                  # glTF turns v upside down
            else:
                ao, warm = light(me.loops[li].vertex_index, norms[li].vector)
                k = (1 - ao) * dark
                own = p.vc[me.loops[li].vertex_index]
                q = c if np.isnan(own[0]) else own
                own = p.va[me.loops[li].vertex_index]
                if skin == "paint":
                    q = q * (1 - k) + q * dim * k
                # land and peaks are shaded by their own shader, which needs to know how deep a corner lies
                col.data[li].color = (*q, p.d[fi] if np.isnan(own) else own)
                uv.data[li].uv = (warm, 1.0 - ao)
    me.color_attributes.active_color = col
    tris = sum(len(f) - 2 for f in p.f)
    print("TOY %-14s %6d triangles  %.1f x %.1f x %.1f m" % (name, tris, *np.ptp(v, 0)))
    return tris


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True, export_animations=False, export_materials="EXPORT", export_texcoords=True, export_normals=True)
    print("EXPORT", path)
