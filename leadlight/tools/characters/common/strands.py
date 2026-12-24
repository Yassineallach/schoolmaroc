"""Locks of hair that follow the volume of the hair or lie on the skull."""
import numpy as np
from lib import smooth, spline, unit, frames
from looks import HAIR_AT, HAIR_R, STRANDS as PROFILE
import head

C = HAIR_AT  # middle of the hair


def shell(d, lift=0.0):
    """The point of the hair's volume in direction d."""
    d = unit(d)
    up = d[..., 2]
    fr = np.clip(-d[..., 1], 0, 1)
    r = np.stack([np.full(up.shape, HAIR_R[0]), np.where(d[..., 1] < 0, HAIR_R[1], HAIR_R[2]), np.where(up > 0, HAIR_R[3], HAIR_R[4])], -1)
    k = 1 / np.sqrt(np.sum((d / r) ** 2, -1))
    k = k * (1 - 0.10 * smooth(0.0, -0.9, up) * (1 - fr))
    return C + d * (k + lift)[..., None]


def slerp(a, b, t):
    a, b = unit(a), unit(b)
    w = np.arccos(np.clip(np.dot(a, b), -1, 1))
    t = np.asarray(t)[:, None]
    return (np.sin((1 - t) * w) * a + np.sin(t * w) * b) / max(np.sin(w), 1e-6)


def section(m, path, width, thick, up, grooves, tag, roll=0.0):
    """One lock round a path. Its outer side has soft ridges, like combed strands."""
    t, side, nrm = frames(path, up)
    if np.any(roll):
        c, s = np.cos(roll)[:, None], np.sin(roll)[:, None]
        side, nrm = side * c + nrm * s, nrm * c - side * s
    a, top, ridge = np.array(PROFILE).T
    ridge, n = ridge * grooves, len(a)
    p = path[:, None] + side[:, None] * (a[None] * width[:, None])[..., None] \
        + nrm[:, None] * ((top + ridge)[None] * thick[:, None])[..., None]
    m.rod(p[:, ::-1], dome=0.3, tag=np.repeat(np.linspace(0, 1, len(path)), n))


def lock(m, root, tip, width, thick=5.5, lift=2.0, flick=(0, 0, 0), bow=(0, 0, 0), n=11, hold=0.72, grooves=1.0, taper=0.55, power=1.15):
    """root and tip are points. The lock follows the hair's volume and leaves it at `hold` on the
    way to its tip. flick is the way the tip points, bow pulls the middle aside."""
    root, tip = np.asarray(root, float), np.asarray(tip, float)
    d = slerp(root - C, tip - C, [0.0, 0.22, 0.48, hold])
    on = shell(d, np.array([lift * 0.3, lift, lift, lift * 0.9]))
    on[0] = root
    on[1:] += np.outer([0.5, 1.0, 0.7], bow)
    fl = np.asarray(flick, float)
    pts = np.vstack([on, tip - fl * 0.5, tip]) if np.any(fl) else np.vstack([on, tip])
    path = spline(pts, n, kind="cubic")
    t = np.linspace(0, 1, n)
    w = width * (0.30 + 0.70 * smooth(0, 0.42, t)) * (1 - 0.97 * smooth(taper, 1.02, t) ** power)
    th = thick * (0.45 + 0.55 * smooth(0, 0.3, t)) * (1 - 0.9 * smooth(0.5, 1.0, t))
    section(m, path, w, th, unit(path - (C - [0, 0, 6])), grooves, 0)


def on_side(s, y, z, lift=0.0):
    """The point of the hair's volume at the side of the head, seen from there."""
    x = np.linspace(0, 80, 161)
    p = np.stack([x, np.full(161, y), np.full(161, z)], -1)
    d = p - C
    out = np.linalg.norm(d, axis=1) - np.linalg.norm(shell(d) - C, axis=1)
    return np.array([s * np.interp(lift, out, x), y, z])


def on_back(x, z, lift=0.0):
    """And at the back of the head."""
    y = np.linspace(0, 90, 181)
    d = np.stack([np.full(181, x), y, np.full(181, z)], -1) - C
    out = np.linalg.norm(d, axis=1) - np.linalg.norm(shell(d) - C, axis=1)
    return np.array([x, np.interp(lift, out, y), z])


def on_skull(a, z, out):
    """The point over the skull at angle a from the front and height z."""
    s = np.linspace(0.7, 12, 460)
    p = head.shell(np.full(460, a), s)
    i = np.argmin(np.abs(p[:, 2] - z))
    d = unit(p[i] - [0, 2, p[i, 2] + 12])
    return p[i] + d * out


def short(m, a, z0, z1, width, out, thick=4.0, turn=0.0, end=1.5):
    """A short lock that lies on the skull, for the nape."""
    z = np.linspace(z0, z1, 4)
    pts = [on_skull(a + turn * k / 3, z[k], [out - 11, out - 1.0, out, end][k]) for k in range(4)]
    path = spline(pts, 9)
    t = np.linspace(0, 1, 9)
    w = width * (0.6 + 0.4 * smooth(0, 0.4, t)) * (1 - 0.97 * smooth(0.4, 1.02, t))
    section(m, path, w, thick * (1 - 0.88 * smooth(0.4, 1, t)), unit(path - np.stack([0 * t, 2 + 0 * t, path[:, 2] + 12], -1)), 1.0, 0)
