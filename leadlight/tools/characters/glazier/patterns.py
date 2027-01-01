"""What is drawn on each paper. All lengths are pixels of the pattern, and lines are smoothed by the size of a texel."""
import functools
import numpy as np
from scipy.spatial import Delaunay
from lib import smooth
from hair import FRONT, MID, SIDE, UP
from palette import TINTS


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


T = {k: rgb(v) for k, v in TINTS.items()}


BOLD = [1.0]  # how much wider the lines are drawn, for small screens


def ink(d, half, px):
    """1 on a line whose middle is at distance 0."""
    return np.clip((half * BOLD[0] - np.abs(d)) / px + 0.5, 0, 1)


def blend(a, b, k):
    return a * (1 - np.asarray(k)[..., None]) + b * np.asarray(k)[..., None]


def tones(x, t):
    """Base colour going to the dark or the light tone for t from -1 to 1."""
    t = np.asarray(t, float)
    return blend(blend(np.broadcast_to(x["base"], (len(t), 3)), x["dark"], np.clip(-t, 0, 1)), x["light"], np.clip(t, 0, 1))


@functools.cache
def crumple(step, seed):
    """Uneven triangles over the plane."""
    rng = np.random.default_rng(seed)
    n = int(np.ceil(1500 / step))
    i, j = np.mgrid[0:n, 0:n]
    p = np.stack([(i + 0.5 * (j % 2)) * step, j * step * 0.87], -1).reshape(-1, 2) + rng.uniform(-.38, .38, (n * n, 2)) * step - 700
    p = p[rng.random(len(p)) > 0.16]  # where one is missing, bigger triangles meet
    d = Delaunay(p)
    return p, d, rng.uniform(-1, 1, len(d.simplices))


def cells(st, step, seed):
    """Tone of the triangle, distance to its nearest side, and how that side is turned to the light, for each place of the pattern."""
    p, d, tone = crumple(step, seed)
    k = np.concatenate([d.find_simplex(q) for q in np.array_split(st, max(1, len(st) // 200000))])
    t = p[d.simplices[k]]
    far, turn = np.full(len(st), 99.0), np.zeros(len(st))
    for i in range(3):
        a, e = t[:, i], t[:, (i + 1) % 3] - t[:, i]
        n = np.stack([e[:, 1], -e[:, 0]], -1) / np.maximum(np.linalg.norm(e, axis=1), 1e-9)[:, None]
        h = ((st - a) * n).sum(1)
        out = np.sign(((t[:, (i + 2) % 3] - a) * n).sum(1))  # the third corner lies inside
        near = np.abs(h) < far
        far = np.where(near, np.abs(h), far)
        turn = np.where(near, -out * (n @ [-0.6, 0.8]), turn)
    return tone[k], far, turn


def mosaic(x, step, seed, own=0.7, line=0.8, c=None, half=0.36):
    """Cut paper: every triangle has its own tone, a bevel toward its sides, and a thin pale line round it."""
    a, d, turn = cells(x["st"], step, seed)
    t = own * a + 0.25 * x["tone"] + 0.6 * turn * smooth(2.6, 0.3, d)
    c = tones(x, t) if c is None else c * (1 + 0.28 * np.clip(t, -1, 1))[:, None]
    return blend(c, x["line"], ink(d, half, x["px"]) * line)


def folds(x, c, strength=0.85):
    return blend(c, x["line"], ink(x["fold"], x["width"], x["px"]) * strength)


def facets(x, step=None, seed=0, own=0.75):
    """Each triangle has its own tone. With a step, smaller ones are drawn and the folds of the cloth stay quiet."""
    if step:
        return folds(x, mosaic(x, step, seed, own), 0.22)
    return folds(x, tones(x, x["tone"] * own))


def ear(x):
    """Skin that the light shines through: each facet has one tone by how it faces the sky."""
    c = tones(x, 1.3 * (x["nor"] @ [0, -0.35, 0.9]) + 0.1 + 0.15 * x["tone"])
    return blend(c, x["line"], ink(x["fold"], 0.5, x["px"]) * 0.25)


def hair(x):
    """Pale paper: each facet has a tone by how it faces the light, goes darker to its root, and has bright folds and a fine grain."""
    n = np.round(x["st"][:, 0] / 200)
    t = np.clip(x["st"][:, 1] / 100, 0, 1)
    own = np.random.default_rng(4).uniform(-1, 1, 200)[n.astype(int)]
    out = (x["at"] - MID) / [SIDE, FRONT, UP]
    out /= np.linalg.norm(out, axis=1)[:, None]
    left = np.stack([out[:, 1], -out[:, 0], 0 * t], -1)
    turn = ((x["nor"] - out) * (left * 0.30 + np.array([0, 0, 0.95]))).sum(1)
    a, d, _ = cells(x["st"] * [1, 0.7], 21, 8)
    c = tones(x, 1.5 * np.clip(turn, -0.8, 0.8) + 0.30 * smooth(0.0, 0.6, t) - 0.10 + 0.12 * own + 0.10 * a + 0.12 * x["tone"] + 0.22 * smooth(9, 0, x["fold"]))
    c = blend(c, x["line"], ink(d, 0.35, x["px"]) * 0.08)
    return blend(c, x["line"], ink(x["fold"], 0.55, x["px"]) * 0.6 * smooth(0.0, 0.25, t))


def hair_under(x):
    """The underside of the tufts, and what shows between them."""
    a, d, _ = cells(x["st"] * [1, 0.7], 21, 8)
    c = tones(x, 0.5 * np.clip(x["nor"][:, 2] + 0.5, -1, 1) + 0.2 * x["tone"] + 0.1 * a)
    return blend(c, x["line"], ink(x["fold"], 0.55, x["px"]) * 0.6)


def skin(x):
    p = x["at"]
    c = tones(x, x["tone"] * 0.25)
    # The hair shades the forehead.
    c = blend(c, rgb("de9a74"), 0.55 * smooth(456, 492, p[:, 2]) * (p[:, 1] < -20))
    return folds(x, c, 0.16)


def hood(x):
    p = x["at"]
    around = np.arctan2(p[:, 0], -p[:, 1])
    x = {**x, "st": np.stack([around * 62, np.hypot(p[:, 0], p[:, 1]) * 0.9 - p[:, 2] * 0.9 + 300], -1)}
    front = smooth(30, -30, p[:, 1])
    c = mosaic(x, 19, 5, 1.1, 0.85)
    return folds(x, blend(c, c * rgb("2f4a37") / x["base"], 0.85 * (1 - front) + 0.1), 0.2)


def mantle(x):
    return folds(x, mosaic(x, 22, 7, 1.2, 0.85), 0.2)


def band_of(d, low, high, px):
    return np.clip((d - low) / px + 0.5, 0, 1) * np.clip((high - d) / px + 0.5, 0, 1)


def zigzag(s, d, high, wide, px):
    """Triangles that stand on the lower edge of a strip."""
    k = np.abs((s / wide) % 1 - 0.5) * 2  # 1 between two triangles
    return np.clip((high * (1 - k) - d) / (px * 1.4) + 0.5, 0, 1)


def hem(x, c, wide=16.0, high=15.0):
    """The pale strip along the lower edge, with dark triangles."""
    d = x["edge"]
    s = x["st"][:, 0]
    px = x["px"]
    strip = np.clip((wide - d) / px + 0.5, 0, 1)
    pale = blend(np.broadcast_to(T["Hem"], c.shape), rgb("a9a578"), np.clip(-x["tone"], 0, 1) * 0.6)
    tri = zigzag(s, np.maximum(d - 2.2, 0), high - 5, 13.0, px) * (d > 2.0)
    small = zigzag(s + 6.5, np.maximum(wide - d - 1.5, 0), 5.0, 13.0, px) * (d < wide - 1.2)
    pale = blend(pale, T["Hem_Dark"], np.maximum(tri, small * 0.75) * 0.9)
    pale = blend(pale, x["line"], ink(x["fold"], 0.45, px) * 0.6)
    c = blend(c, pale, strip)
    c = blend(c, T["Hem_Dark"], ink(d - wide, 0.7, px) * 0.8)
    return blend(c, rgb("e9e3bd"), ink(d - 0.6, 0.6, px) * 0.6)


def edge_below(st, corners, wide):
    """Distance to the lower edge of a panel given by turn and height."""
    q = np.array([(np.radians(a) * wide, z) for a, z in corners], float)
    d = np.full(len(st), 999.0)
    for a, b in zip(q[:-1], q[1:]):
        e = b - a
        t = np.clip(((st - a) @ e) / (e @ e), 0, 1)
        d = np.minimum(d, np.linalg.norm(st - a - t[:, None] * e, axis=1))
    return d


def tunic(x):
    import cloth as K
    st = x["st"]
    # Tall narrow diamonds, like the sheet has them.
    u, v = np.arctan2(x["at"][:, 0], -x["at"][:, 1]) * 62 / 25, x["at"][:, 2] / 60 + 0.3
    a, b = (u + v) % 1, (u - v) % 1
    kite = (np.floor(u + v) + 3 * np.floor(u - v)).astype(int)
    t = np.sin(kite * 12.9898) * 0.9
    d = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b)) * 25 * 0.92
    # A cross fold halves every other diamond.
    half = (a + b < 1) & (kite % 2 == 0)
    d = np.where(kite % 2 == 0, np.minimum(d, np.abs(a + b - 1) * 22), d)
    bevel = np.where(np.minimum(a, b) < np.minimum(1 - a, 1 - b), 1, -1) * smooth(2.6, 0.3, d)
    c = blend(tones(x, x["tone"] * 0.15 + t * 1.0 + 0.35 * half + 0.35 * bevel), x["line"], ink(d, 0.36, x["px"]) * 0.7)
    c = folds(x, c, 0.14)
    x["edge"] = np.full(len(st), 99.0)
    for part, corners in (("Coat_Right", K.RIGHT[2:-1]), ("Coat_Left", K.LEFT[1:7]), ("Coat_Back", K.BACK[1:-1])):
        on = x["owner"] == part
        x["edge"][on] = edge_below(st[on], corners, K.WIDE)
    c = np.where((x["edge"] < 40)[:, None], hem(x, c), c)
    # The woven strip runs down the front edge of the left panel.
    on = x["owner"] == "Coat_Left"
    s = st[:, 0] - np.radians(np.interp(-st[:, 1], [-218, -112, -80], [10, 25, 31])) * K.WIDE
    strip = on & (np.abs(s) < 9.5) & (x["edge"] > 15)
    w = {**x, "st": np.stack([s + 9, st[:, 1]], -1), "base": rgb("7f9f90"), "dark": rgb("4b6d62"), "light": rgb("b9ccb4"), "line": rgb("e6ead6")}
    return np.where(strip[:, None], weave(w), c)


def slit(x):
    c = facets(x, 24, 13)
    d = x["st"][:, 1] - 114
    x["edge"] = d
    return np.where((d < 14)[:, None], hem(x, c, 11, 11), c)


def weave(x):
    """A strip of diamonds and arrowheads, 18 wide."""
    s, t = x["st"][:, 0] % 18 - 9, x["st"][:, 1]
    px = x["px"]
    v = t % 26
    diamond = np.abs(s) / 9 + np.abs(v - 13) / 13
    c = tones(x, np.where(diamond < 1, 0.8, -0.75) + x["tone"] * 0.2)
    c = np.where((diamond < 0.52)[:, None], tones(x, np.full(len(s), -0.9)), c)
    lines = np.minimum(np.abs(diamond - 1) * 7, np.abs(diamond - 0.52) * 7)
    lines = np.minimum(lines, np.where(diamond > 1, np.abs(np.abs(s) - np.abs(v - 13) * 0.35), 9))
    lines = np.minimum(lines, np.where(diamond < 1, np.abs(s), 9))
    c = blend(c, x["line"], ink(lines, 0.6, px) * 0.9)
    return blend(c, x["line"], ink(np.abs(s) - 8.6, 0.7, px) * 0.8)


def cape(x):
    """Red at the shoulder, flame orange toward the points, amber at their very ends."""
    p, st = x["at"], x["st"]
    import cloth as K
    low = np.array(K.STAR[2:8], float)
    d = np.full(len(st), 999.0)
    for a, b in zip(low[:-1], low[1:]):
        e = b - a
        t = np.clip(((st - a) @ e) / (e @ e), 0, 1)
        d = np.minimum(d, np.linalg.norm(st - a - t[:, None] * e, axis=1))
    tips = np.min([np.linalg.norm(st - np.array(q), axis=1) for q in ((194, 169), (116, 56), (36, 112))], 0)
    t, far, _ = cells(st, 34, 17)
    # One colour for each small triangle, so the places are averaged over it.
    k = np.unique(np.stack([x["face"], np.round(t * 1e6).astype(int)]), axis=1, return_inverse=True)[1].ravel()
    n = np.bincount(k)
    d, tips = (np.bincount(k, v)[k] / n[k] for v in (d, tips))
    c = tones(x, x["tone"] * 0.45 + t * 0.8)
    heat = smooth(66, 12, np.minimum(d * 2.0, tips * 0.95)) + 0.22 * x["tone"] + 0.08 * t
    c = np.where((heat > 0.36)[:, None], blend(np.broadcast_to(T["Flame"], c.shape), T["Orange"], np.clip(t * 0.5 + 0.5, 0, 1)), c)
    c = np.where((heat > 0.66)[:, None], blend(np.broadcast_to(T["Orange"], c.shape), T["Amber"], np.clip(t * 0.4 + 0.75, 0, 1)), c)
    c = np.where((tips < 36 + 6 * x["tone"])[:, None], blend(np.broadcast_to(T["Amber"], c.shape), rgb("d97a2e"), np.clip(0.5 - t * 0.5, 0, 1)), c)
    c = blend(c, x["line"], ink(far, 0.4, x["px"]) * 0.8)
    return folds(x, c, 0.5)


def cuff(x):
    """Woven cuffs: large crossed squares whose triangles are dark, middle and pale by turns."""
    s, t = x["st"][:, 0], x["st"][:, 1]
    px, w, h = x["px"], 37.0, 40.0
    i, j = np.floor(s / w), np.floor(t / h)
    u, v = (s / w - i - 0.5) * 2, (t / h - j - 0.5) * 2  # -1 to 1 in each square
    a = np.floor(np.arctan2(v, u) / (np.pi / 4)).astype(int) % 8
    inner = np.abs(u) + np.abs(v) < 0.92
    pick = (a * 3 + inner * 5 + (i + j).astype(int)) % 4
    c = tones(x, np.choose(pick, [0.75, 0.15, -0.45, 0.45]) + x["tone"] * 0.25)
    c = np.where((inner & (a % 4 == 1) | ~inner & (a % 4 == 2) & (np.abs(v) > 0.55))[:, None], rgb("4f6757"), c)
    lines = np.min([np.abs(u) * w / 2, np.abs(v) * h / 2, np.abs(np.abs(u) * w - np.abs(v) * h) / 2 * 0.72, np.abs(np.abs(u) + np.abs(v) - 0.92) * 14, (1 - np.abs(u)) * w / 2, (1 - np.abs(v)) * h / 2], 0)
    c = blend(c, x["line"], ink(lines, 0.55, px) * 0.85)
    return folds(x, c, 0.15)


def belt(x):
    """Dark red leather with small flames of triangles between two edges."""
    s, t = x["st"][:, 0], x["st"][:, 1]
    px = x["px"]
    c = tones(x, x["tone"] * 0.7)
    inner = (t > 4.5) & (t < 28.5)
    u = s % 30
    w = np.abs((u / 15) % 1 - 0.5) * 2
    up = np.where(u < 15, (t - 6) / 21, (27 - t) / 21)
    flame = inner & (w < up) & (np.floor(s / 30).astype(int) % 3 != 1)
    c = np.where(flame[:, None], np.where((u < 15)[:, None], rgb("cf3a24"), rgb("e0672f")), c)
    c = np.where((flame & (w < up - 0.45))[:, None], rgb("f08a3e"), c)
    # Behind him it is plain brown leather.
    behind = x["at"][:, 1] > 14
    brown = {**x, "base": rgb("6b3d25"), "dark": rgb("4c2917"), "light": rgb("85502f")}
    c = np.where(behind[:, None], tones(brown, x["tone"] * 0.8), c)
    lines = np.where(inner & ~behind, np.minimum(np.minimum(np.abs(u - 15), np.minimum(u, 30 - u)), np.abs(w - up) * 7), 99)
    lines = np.minimum(lines, np.minimum(np.abs(t - 4.5), np.abs(t - 28.5)))
    c = blend(c, x["line"], ink(lines, 0.42, px) * 0.75)
    return folds(x, c, 0.08)


def leather(x):
    """Straps carved with small triangles between two rims."""
    t, w = x["st"][:, 1], np.where(x["owner"] == "Chest_Strap", 23.0, 20.0)
    v = np.abs(t - w / 2)
    inner = v < w / 2 - 2.8
    c = np.where(inner[:, None], mosaic(x, 10.5, 23, 1.0, 0.75, half=0.32), tones(x, 0.25 + x["tone"] * 0.2))
    c = blend(c, x["dark"] * 0.8, ink(v - w / 2 + 2.8, 0.45, x["px"]) * 0.9)
    return folds(x, c, 0.12)


def sole(x):
    p = x["at"]
    c = tones(x, x["tone"] * 0.5)
    a, d, _ = cells(p[:, :2], 26, 4)
    u, v = p[:, 0] - 47, p[:, 1]
    cross = np.minimum(np.abs(u), np.minimum(np.abs(v + 20), np.abs(v - 12)))
    c = blend(c, x["line"], np.maximum(ink(cross, 0.9, x["px"]), ink(d, 0.5, x["px"]) * 0.6))
    return folds(x, c, 0.5)


PAINT = {
    "Hair": hair, "Hair_Under": hair_under, "Skin": skin, "Skin_Shade": skin, "Tunic": tunic, "Slit": slit, "Weave": weave, "Hood": hood, "Mantle": mantle, "Cape": cape, "Cuff": cuff, "Belt": belt, "Leather": leather, "Sole": sole,
    "Collar": lambda x: facets(x, 15, 2), "Trousers": lambda x: facets(x, 27, 6), "Boot": lambda x: facets(x, 17, 8), "Boot_Cuff": lambda x: facets(x, 16, 12), "Cape_Lining": cape,
    "Tunic_Lining": lambda x: facets(x), "Linen": lambda x: facets(x, own=0.45), "Ear": ear, "Ear_Deep": ear,
    "Ink": lambda x: np.broadcast_to(x["base"], (len(x["face"]), 3)), "Lip": lambda x: np.broadcast_to(x["base"], (len(x["face"]), 3)),
}
