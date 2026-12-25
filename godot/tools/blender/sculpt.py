"""Modelling in clay for the scenery: shapes are volumes that melt into each other, then become one skin.

A shape is a function f(x, y, z) that is negative inside. clay() turns it into a mesh with the volume library that
comes with Blender, thin() takes away the triangles that nobody sees, tint() paints the corners.
"""
import math

import bmesh
import bpy
import numpy as np
import openvdb

from world_kit import Part, rgb

TAU = math.tau


def smin(a, b, k):
    """Union with a soft seam, k wide."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def melt(shapes, k):
    out = shapes[0]
    for s in shapes[1:]:
        out = smin(out, s, k)
    return out


def orb(x, y, z, c, r):
    """Ball, or an egg with r = (rx, ry, rz)."""
    if np.isscalar(r):
        return np.sqrt((x - c[0]) ** 2 + (y - c[1]) ** 2 + (z - c[2]) ** 2) - r
    q = np.sqrt(((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2)
    return (q - 1) * min(r)


def stick(x, y, z, a, b, r0, r1=None):
    """Rounded stick from a to b, r0 thick at a and r1 at b."""
    r1 = r0 if r1 is None else r1
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / d.dot(d), 0, 1)
    return np.sqrt((x - a[0] - d[0] * t) ** 2 + (y - a[1] - d[1] * t) ** 2 + (z - a[2] - d[2] * t) ** 2) - (r0 + (r1 - r0) * t)


def brick(x, y, z, c, half, r=0.2):
    a, b, d = [np.abs(v - m) - h + r for v, m, h in zip((x, y, z), c, half)]
    return np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2 + np.maximum(d, 0) ** 2) + np.minimum(np.maximum(np.maximum(a, b), d), 0) - r


def waves(x, y, z, size, seed=0, n=7):
    """Soft noise between about -1 and 1; size = metres from one hump to the next."""
    g = np.random.default_rng(seed)
    out = np.zeros(np.broadcast(x, y, z).shape)
    for k in range(n):
        d = g.normal(size=3)
        d /= np.linalg.norm(d)
        f = TAU * (0.7 + 0.3 * k) / size
        out = out + np.sin((x * d[0] + y * d[1] + z * d[2]) * f + g.uniform(0, TAU)) / (1 + 0.4 * k)
    return out / 2.1


def clay(fn, lo, hi, step):
    """The skin of the shape inside the box lo..hi, looked at every `step` metres."""
    axes = [np.arange(a - step * 2, b + step * 2.5, step, dtype=np.float32) for a, b in zip(lo, hi)]
    n = [len(a) for a in axes]
    x, y, z = axes[0][:, None, None], axes[1][None, :, None], axes[2][None, None, :]
    field = np.ascontiguousarray(np.broadcast_to(np.clip(fn(x, y, z), -4 * step, 4 * step), n).astype(np.float32))
    grid = openvdb.FloatGrid(4 * step)
    grid.copyFromArray(field)
    pts, tris, quads = grid.convertToPolygons(0.0, 0.0)
    v = np.array([axes[0][0], axes[1][0], axes[2][0]]) + pts * step
    f = [tuple(q) for q in quads.tolist()] + [tuple(t) for t in tris.tolist()]
    p = Part(v, f)
    # the skin has to look outwards
    q = np.array(f[len(f) // 2][:3])
    e = step * 0.5
    a, b, c = v[q]
    no = np.cross(b - a, c - a)
    no = no / max(np.linalg.norm(no), 1e-9)
    m = v[q].mean(0)
    if float(np.ravel(fn(*[np.array([m[i] + no[i] * e]) for i in range(3)]))[0]) < float(np.ravel(fn(*[np.array([m[i] - no[i] * e]) for i in range(3)]))[0]):
        p.f = [t[::-1] for t in p.f]
    return p


def thin(p, triangles):
    """Fewer triangles, most where the shape bends."""
    me = bpy.data.meshes.new("thin")
    me.from_pydata([tuple(x) for x in p.v], [], p.f)
    ob = bpy.data.objects.new("thin", me)
    bpy.context.scene.collection.objects.link(ob)
    now = sum(len(f) - 2 for f in p.f)
    if now > triangles:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = triangles / now
        m.use_collapse_triangulate = True
    made = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    faces = {tuple(sorted(q.vertices)): tuple(q.vertices) for q in made.polygons}                       # no folded doubles
    out = Part([tuple(x.co) for x in made.vertices], list(faces.values()))
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return out


def normals(p):
    n = np.zeros_like(p.v)
    for f in p.f:
        a, b, c = p.v[f[0]], p.v[f[1]], p.v[f[2]]
        no = np.cross(b - a, c - a)
        for i in f:
            n[i] += no
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def tint(p, fn):
    """fn(places, directions) gives a colour (0..1) for every corner, or (colour, share)."""
    got = fn(p.v, normals(p))
    if isinstance(got, tuple):
        p.vc = np.asarray(got[0], float)
        p.va = np.asarray(got[1], float)
    else:
        p.vc = np.asarray(got, float)
    return p


def ramp(t, stops):
    """Colours along t: [(0.0, "ff0000"), (1.0, "00ff00")]."""
    k = [s[0] for s in stops]
    c = np.array([rgb(s[1]) for s in stops])
    return np.stack([np.interp(t, k, c[:, i]) for i in range(3)], -1)


def pick(mask, a, b):
    return np.where(np.asarray(mask)[:, None], a, b)


def paint(col, n):
    return np.repeat(np.array([rgb(col)]), n, 0)


# ------------------------------------------------------------------ land

def outline(x, y, c, r, seed, rough=1.0):
    """How far outside of a wavy round coast line; also the angle."""
    g = np.random.default_rng(seed)
    a = np.arctan2(y - c[1], x - c[0])
    p = g.uniform(0, TAU, 4)
    wave = 1 + rough * (0.10 * np.sin(2 * a + p[0]) + 0.075 * np.sin(3 * a + p[1]) + 0.035 * np.sin(5 * a + p[2]))
    return np.sqrt((x - c[0]) ** 2 + (y - c[1]) ** 2) - r * wave, a, p


def crag(x, y, z, c, r, top, low, seed, foot=0.12, ledge=0.55, rough=1.0):
    """A block of layered rock: ledges run around it, soft columns run down."""
    d, a, p = outline(x, y, c, r, seed, rough)
    lift = z + 0.5 * np.sin(2 * a + p[3])
    step = np.abs(((lift / 3.4) % 1.0) * 2 - 1)                         # 0 in a groove, 1 on a ledge
    shape = d - (top - z) * foot - ledge * (np.clip(step * 1.5, 0, 1) - 0.6) + 0.30 * np.abs(np.sin(a * max(3, round(r * 0.55)) + p[1] + 0.12 * z))
    return smax(smax(shape, z - top, 0.9), low - z, 0.5)


def turf(x, y, z, c, r, top, seed, lip=0.8, thick=1.5, drip=1.7, dome=0.35, rough=1.0):
    """The thick lawn on a rock: rolls over the edge and hangs down in tongues."""
    d, a, p = outline(x, y, c, r, seed, rough)
    n = max(5, round(r * 1.05))
    tongue = np.abs(np.sin(a * n / 2 + p[0] + 0.6 * np.sin(a * 3 + p[2]))) ** 1.4 * (0.6 + 0.4 * np.sin(a * 2 + p[1]))
    low = top - thick - drip * tongue
    hump = top + dome * np.clip(-d / max(r, 1) * 2.2, 0, 1.4)
    return smax(smax(d - lip, z - hump, 1.3), low - z, 0.5)


def sand(x, y, z, c, r, high, seed, rough=1.0):
    d, a, p = outline(x, y, c, r, seed, rough)
    # a gentle rise on land, a steeper fall under water
    return z - np.where(d < 0, high * np.clip(-d / (r * 0.28), 0, 1) ** 0.8, -0.8 * d) - 0.08 * np.sin(a * 5 + p[0])


def land(spots, beach, lo, hi, step, triangles, extra=None, cut=None, seam=0.7):
    """An island: spots = [(c, r, top, seed, {...})]. Rock, lawn and beach become one skin with the right paint."""
    def rock(x, y, z):
        s = [crag(x, y, z, c, r, top - 0.7, -3.0, seed, **{k: v for k, v in o.items() if k in ("foot", "ledge", "rough")}) for c, r, top, seed, o in spots]
        if extra is not None:
            s.append(extra(x, y, z))
        return melt(s, seam) if s else np.full(np.broadcast(x, y, z).shape, 9.0)

    def lawn(x, y, z):
        s = [turf(x, y, z, c, r, top, seed, **{k: v for k, v in o.items() if k in ("lip", "thick", "drip", "dome", "rough")}) for c, r, top, seed, o in spots if o.get("lawn", True)]
        return melt(s, 0.5) if s else np.full(np.broadcast(x, y, z).shape, 9.0)

    def shore(x, y, z):
        if beach is None:
            return np.full(np.broadcast(x, y, z).shape, 9.0)
        return smax(melt([sand(x, y, z, *b) for b in beach], 0.8), -2.5 - z, 0.3)

    def all_of(x, y, z):
        s = smin(rock(x, y, z), shore(x, y, z), 0.9)
        s = np.minimum(s, lawn(x, y, z))
        return s if cut is None else smax(s, -cut(x, y, z), 0.8)

    p = thin(clay(all_of, lo, hi, step), triangles)

    def look(v, n):
        x, y, z = v.T
        r, l, s = rock(x, y, z), lawn(x, y, z), shore(x, y, z)
        green = (l <= np.minimum(r, s) + 0.02)
        sandy = (s < r) & ~green
        up = n[:, 2]
        g = ramp(0.5 + 0.5 * waves(x, y, z * 0, 11.0, 3), [(0, "5fc94f"), (0.5, "7bd955"), (1, "98e55d")])
        g = pick(up < 0.55, ramp(np.clip((up + 0.2) / 0.75, 0, 1), [(0, "3fae52"), (1, "a6ec62")]), g)
        c = pick(green, g, pick(sandy, ramp(np.clip(z / 2.0, -0.3, 1), [(-0.3, "e9c98c"), (0.15, "ffe2a6"), (1, "fff0c4")]), paint("f3a070", len(v))))
        return c, np.where(green | sandy, 0.0, 1.0)

    return tint(p, look)
