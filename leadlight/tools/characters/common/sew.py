"""Helpers for clothes."""
import numpy as np
from lib import unit, normals

TAU = 2 * np.pi


def ring(z, w, yf, yb, n, sq=2.0, a0=0.0):
    """A closed loop round the body, from the front over the character's left side."""
    a = np.linspace(0, TAU, n, endpoint=False) + a0
    s, c = np.sin(a), np.cos(a)
    r = (np.abs(s) ** sq + np.abs(c) ** sq) ** (-1 / sq)
    return np.stack([w * r * s, (yf + yb) / 2 + (yf - yb) / 2 * r * c, np.full(n, float(z))], -1)


def strip_on(path, widths, across, lift, thick=1.4, prof=None):
    """A band of cloth along a path. across is the way its width runs, lift the bulge of its middle."""
    path = np.asarray(path, float)
    t = unit(np.gradient(path, axis=0))
    s = np.broadcast_to(np.asarray(across, float), path.shape)
    s = unit(s - t * np.sum(s * t, -1, keepdims=True))
    n = np.cross(t, s)
    w = np.broadcast_to(np.asarray(widths, float), len(path))
    u = np.linspace(-1, 1, 5) if prof is None else np.asarray(prof)[:, 0]
    h = (1 - u ** 2) * lift if prof is None else np.asarray(prof)[:, 1] * lift
    return path[:, None] + s[:, None] * (u[None] * w[:, None] / 2)[..., None] + n[:, None] * h[None, :, None]


def panel(x0, x1, z0, z1, y0, y1, pleats, nu=13, nv=12, point=0.0, slant=0.0, bow=1.0, back=False):
    """A hanging panel, given its left and right edges at the top (x0) and bottom (x1)."""
    u, v = np.linspace(0, 1, nu), np.linspace(0, 1, nv)
    p = np.zeros((nv, nu, 3))
    for i, vv in enumerate(v):
        a = x0[0] + (x1[0] - x0[0]) * vv, x0[1] + (x1[1] - x0[1]) * vv
        x = a[0] + (a[1] - a[0]) * u
        z = z0 + (z1 - z0) * vv - point * vv * (1 - np.abs(2 * u - 1)) - slant * vv * (u - 0.5)
        d = 0
        for c, depth, wide in pleats:
            d = d + depth * np.exp(-((u - c) / wide) ** 2) * (0.35 + 0.65 * vv)
        y = y0(x) * (1 - vv) + y1(x) * vv
        y = y - bow * np.sin(vv * np.pi) * (1 if not back else -1) * 2.0 + d * (1 if not back else -1)
        p[i] = np.stack([x, y, z], -1)
    return p


def triangles(*shapes):
    out = []
    for m in shapes:
        p = m.all()
        out += [p[[f[0], f[i], f[i + 1]]] for f in m.f for i in range(1, len(f) - 1)]
    return np.array(out)


def cast(tri, o, d, far=True):
    """Where rays from o along d leave a set of triangles. Rays that miss give their origin."""
    o, d = np.broadcast_arrays(np.asarray(o, float), np.asarray(d, float))
    shape = o.shape
    o, d = o.reshape(-1, 3), unit(d.reshape(-1, 3))
    a, e1, e2 = tri[:, 0], tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    out = o.copy()
    for i in range(len(o)):
        h = np.cross(d[i], e2)
        det = np.sum(e1 * h, -1)
        det = np.where(np.abs(det) < 1e-9, 1e-9, det)
        s = o[i] - a
        u = np.sum(s * h, -1) / det
        q = np.cross(s, e1)
        v = q @ d[i] / det
        t = np.sum(e2 * q, -1) / det
        on = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 0)
        if on.any():
            out[i] = o[i] + d[i] * (t[on].max() if far else t[on].min())
    return out.reshape(shape)


def around(tri, at, axis, front, angles, widths, smooth_by=1):
    """Rows of points on a body, one ring for each place along the axis. Angle 0 is `front`."""
    axis = unit(np.asarray(axis, float))
    f = unit(np.asarray(front, float) - axis * np.dot(front, axis))
    s = np.cross(axis, f)
    d = np.cos(angles)[:, None] * f + np.sin(angles)[:, None] * s
    rows = np.array([cast(tri, np.asarray(at) + axis * w, d) for w in widths])
    r = np.linalg.norm(rows - (np.asarray(at) + axis * np.asarray(widths)[:, None])[:, None], axis=-1)
    # Leather bridges the hollows between folds.
    for _ in range(smooth_by):
        r = np.maximum(r, (np.roll(r, 2, 1) + np.roll(r, -2, 1)) / 2) if np.isclose(np.ptp(angles), TAU, atol=0.5) else r
    r = np.broadcast_to(r.max(0) * 0.6 + r * 0.4, r.shape)
    return (np.asarray(at) + axis * np.asarray(widths)[:, None])[:, None] + d[None] * r[..., None], d
