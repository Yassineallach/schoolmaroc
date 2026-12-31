"""Belt, straps, buckle and boots."""
import numpy as np
from lib import unit
from looks import tunic, ANKLE
from paper import Paper

PI = np.pi


def band(turns, height, width, out, thick=2.4, seed=0, ends=False):
    """A strap round him. height gives its middle for each turn; its edge follows its own way."""
    m = Paper()
    t = np.asarray(turns, float)
    z = height(t)
    mid = tunic(t, z, out)
    way = unit(np.gradient(mid, axis=0))
    n = tunic(t, z, out + 5) - tunic(t, z, out)
    up = unit(np.cross(way, unit(n)))
    up = up * np.where(up[:, 2:] < 0, -1, 1)
    a, b = z + up[:, 2] * width / 2, z - up[:, 2] * width / 2
    ta = t + up[:, 0] * 0 + (up * unit(way * [1, 1, 0])).sum(1) * width / 2 / np.linalg.norm(mid[:, :2], axis=1)
    tb = 2 * t - ta
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(mid, axis=0), axis=1))]
    outer = [tunic(ta, a, out + thick), tunic(tb, b, out + thick)]
    inner = [tunic(tb, b, out - 1.5), tunic(ta, a, out - 1.5)]
    p = np.array([*outer, *inner, outer[0]])
    st = np.stack([np.stack([s, np.full(len(s), v)], -1) for v in (0, width, width + 3, 2 * width + 3, 2 * width + 6)])
    m.rings(p, [0, 1, 1, 1], closed=False, seed=seed, st=st)
    return m


def full(n):
    return np.arange(n + 1) * 2 * PI / n


def belt():
    return band(full(16), lambda t: np.full(len(t), 239.0), 33, 3.0, 3.0, 1)


def chest_strap():
    """From his left shoulder across the chest and under the right arm."""
    return band(full(18), lambda t: 306 + 0.62 * 54 * np.sin(t) - 4 * np.cos(t), 23, 3.4, 2.4, 2)


def hip_straps():
    """Two straps that hang from the buckle over the hips and cross behind him."""
    keys = np.array([[0, 212], [25, 190], [55, 163], [90, 152], [130, 160], [180, 181], [215, 206], [236, 226]], float)
    t = np.radians(np.r_[np.arange(0, 232, 16.0), 236])
    f = lambda a: np.interp(np.degrees(a), keys[:, 0], keys[:, 1])
    under = np.interp(t, np.radians([190, 225]), [0, 3.4])  # the ends go up behind the belt
    a = band(t, f, 20, 3.8 - under, 2.4, 3)
    b = band(t, f, 20, 4.6 - under, 2.4, 4).mirror()
    return Paper().add(a).add(b)


def buckle():
    m = Paper()
    at = np.array([12.0, 0, 239.0])
    at[1] = tunic(np.array(0.2), 239.0, 7.5)[1]
    n = 10
    t = np.arange(n) * 2 * PI / n
    x, z = np.array([1.0, 0.24, 0]), np.array([0, 0, 1.0])
    y = unit(np.cross(x, z))
    rows = [at + r * (np.cos(t)[:, None] * x + np.sin(t)[:, None] * z) + y * o for r, o in ((10.5, -2), (10.0, 2.6), (7.4, 3.6), (4.4, 2.4), (4.0, -2))]
    m.rings(np.array(rows), 0, seed=1, flip=True)
    m.fan(m.points(rows[3] - y * 1.6), 1, True)
    return m


def boot():
    """Shoe, shaft and a wide folded cuff, in planes."""
    m = Paper()
    n = 9
    x0, y0 = 45.5, ANKLE[1]

    def row(z, rx, front, back, dx=0.0, lift=0.0):
        t = np.arange(n) * 2 * PI / n
        c = np.cos(t)
        return np.stack([x0 + dx + rx * np.sin(t), y0 - np.where(c > 0, front, back) * c, z + lift * np.maximum(c, 0)], -1)
    shoe = [row(0, 23.5, 53, 26, 1.5), row(4, 25.5, 56, 28, 1.5), row(15, 25, 52, 28, 1), row(27, 23, 35, 27, 0, -3), row(38, 22.5, 26, 25), row(58, 21, 23, 24)]  # the shaft goes up into the cuff
    m.rings(np.array(shoe[::-1]), 0, seed=3, low=2.0)
    s = shoe[0]
    sole = m.points(s)
    c = m.points([s.mean(0)])[0]
    for i in range(n):
        j = (i + 1) % n
        m.tri([sole[j], sole[i], c], [s[j, :2], s[i, :2], s.mean(0)[:2]], 1)
    cuff = [row(66, 25, 27, 28), row(65, 28.5, 30, 32), row(51, 28, 30, 31), row(36, 29.5, 32, 33), row(36.5, 24, 27, 27)]
    m.rings(np.array(cuff), 2, seed=4, tag=1.0, low=-2.0, st=np.stack([np.stack([np.arange(n + 1) * 22.0, np.full(n + 1, v)], -1) for v in (0, 4, 19, 34, 39)]))
    return m
