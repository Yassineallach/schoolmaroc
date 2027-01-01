"""What is drawn on each paper. All lengths are pixels of the pattern, and lines are smoothed by the size of a texel."""
import functools
import numpy as np
from scipy.spatial import Delaunay
from lib import smooth
from hair import FRONT, MID, SHORT, SIDE, UP, WIDTH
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
    d = Delaunay(p)
    return p, d, rng.uniform(-1, 1, len(d.simplices))


def cells(st, step, seed):
    """Triangle and distance to its nearest side for each place of the pattern."""
    p, d, tone = crumple(step, seed)
    k = np.concatenate([d.find_simplex(q) for q in np.array_split(st, max(1, len(st) // 200000))])
    t = p[d.simplices[k]]
    far = np.full(len(st), 99.0)
    for i in range(3):
        a, b = t[:, i], t[:, (i + 1) % 3]
        e = b - a
        far = np.minimum(far, np.abs((st[:, 1] - a[:, 1]) * e[:, 0] - (st[:, 0] - a[:, 0]) * e[:, 1]) / np.maximum(np.linalg.norm(e, axis=1), 1e-9))
    return tone[k], far


def folds(x, c, strength=0.85):
    return blend(c, x["line"], ink(x["fold"], x["width"], x["px"]) * strength)


def facets(x, step=None, seed=0, own=0.75, fine=0.5):
    """Each triangle has its own tone, and finer folds are drawn over it."""
    t = x["tone"] * own
    if step:
        a, d = cells(x["st"], step, seed)
        t = t * 0.6 + a * fine
        c = blend(tones(x, t), x["line"], ink(d, x["width"] * 0.7, x["px"]) * 0.7)
    else:
        c = tones(x, t)
    return folds(x, c)


INNER = SHORT + 5  # so many locks of hair lie under the others


def hair(x):
    """Locks with a lit and a shaded side, deep at the root and in the grooves between them, and a shine round the crown."""
    n = np.round(x["st"][:, 0] / 200)
    u, t = x["st"][:, 0] - 200 * n, np.clip(x["st"][:, 1] / 100, 0, 1)
    own = np.random.default_rng(4).uniform(-1, 1, 200)[n.astype(int)]
    out = (x["at"] - MID) / [SIDE, FRONT, UP]
    out /= np.linalg.norm(out, axis=1)[:, None]
    # Each facet is lit by how it turns from the round of the head, so that no side of the head goes flat.
    left = np.stack([out[:, 1], -out[:, 0], 0 * u], -1)
    turn = ((x["nor"] - out) * (left * 0.75 + np.array([0, 0, 0.65]))).sum(1)
    inner = n <= INNER
    k = -0.75 + 1.25 * smooth(0, 0.75, t) + 0.35 * smooth(0.7, 1, t) + 1.5 * np.clip(turn, -0.7, 0.7) + 0.35 * out[:, 2] + 0.10 * own
    k -= 0.55 * inner + 0.55 * smooth(7, 0, x["rim"]) * smooth(0.95, 0.5, t)
    shine = smooth(0.16, 0, np.abs(out[:, 2] - 0.50 - 0.05 * own - 0.02 * np.sin(u * 0.55 + 7 * own))) * ~inner  # broken from lock to lock
    c = tones(x, k)
    c = blend(c, rgb("7a4016"), 0.75 * np.clip(-k - 1, 0, 1))
    c = blend(c, x["line"], 0.5 * shine * smooth(-0.35, 0.25, turn))
    narrow = np.maximum(np.interp(t, *WIDTH), 0.05)
    v = u / narrow + 3 * own + 1.2 * np.sin(3 * t + 9 * own)
    step = np.floor(v / 9)
    seen = smooth(0.05, 0.3, t) * smooth(0.97, 0.6, t) * (np.sin(step * 2.4 + 6 * own) > 0.1)
    c = blend(c, x["dark"], ink((v - 9 * step - 4.5) * narrow, 0.45, x["px"]) * 0.24 * seen)
    c = blend(c, x["line"], ink(u, 0.5, x["px"]) * 0.6 * smooth(0.1, 0.4, t))
    return blend(c, x["line"], ink(x["rim"], 0.5, x["px"]) * 0.4 * smooth(0.3, 0.7, t))


def hair_under(x):
    t = np.clip(x["st"][:, 1] / 100, 0, 1)
    return tones(x, -0.8 + 1.4 * t + 0.1 * x["tone"])


def skin(x):
    p = x["at"]
    c = tones(x, x["tone"] * 0.25)
    # The hair shades the forehead.
    c = blend(c, rgb("de9a74"), 0.55 * smooth(456, 492, p[:, 2]) * (p[:, 1] < -20))
    return folds(x, c, 0.16)


def deep(z):
    """Height above the lowest edge of the tunic, along its hem."""
    return z


def leaves(x, step, seed, green):
    """Crossing sprays of pale leaf veins on a folded ground."""
    st = x["st"]
    t, d = cells(st, step, seed)
    c = tones(x, x["tone"] * 0.5 + t * 0.45)
    if green is not None:
        c = blend(c, green[0], green[1])
    big = np.stack([st[:, 0] % 34 - 17, st[:, 1] % 30 - 15], -1)
    k = (np.floor(st[:, 0] / 34) + np.floor(st[:, 1] / 30)).astype(int)
    a = np.where(k % 2, 0.9, -0.7) + 0.35 * np.sin(k * 2.3)
    u, v = big[:, 0] * np.cos(a) + big[:, 1] * np.sin(a), -big[:, 0] * np.sin(a) + big[:, 1] * np.cos(a)
    leaf = np.abs(u) < 12
    veins = np.minimum(np.abs(v), np.abs((np.abs(v) - 0.75 * ((u + 40) % 6)) * 0.8) + 9 * (np.abs(v) > 5.5 * (1 - (u / 12) ** 2)))
    show = (np.sin(k * 5.1) > -0.35) & leaf
    c = blend(c, x["line"], ink(np.where(show, veins, 99), 0.55, x["px"]) * 0.6)
    c = blend(c, x["line"], ink(d, 0.5, x["px"]) * 0.75)
    return folds(x, c, 0.95)


def hood(x):
    z = x["at"][:, 2]
    front = smooth(30, -30, x["at"][:, 1])
    return leaves(x, 17, 5, (rgb("2f4a37"), 0.85 * (1 - front) + 0.1))


def mantle(x):
    return leaves(x, 21, 7, None)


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
    u, v = st[:, 0] / 17, st[:, 1] / 62
    a, b = (u + v) % 1, (u - v) % 1
    kite = (np.floor(u + v) + 3 * np.floor(u - v)).astype(int)
    t = np.sin(kite * 12.9898) * 0.9
    d = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b)) * 17 * 0.96
    _, near = cells(st, 40, 9)
    c = blend(tones(x, x["tone"] * 0.35 + t * 0.6), x["line"], np.maximum(ink(d, 0.42, x["px"]) * 0.55, ink(near, 0.35, x["px"]) * 0.25))
    c = folds(x, c, 0.5)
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
    t, far = cells(st, 34, 17)
    # One colour for each small triangle, so the places are averaged over it.
    k = np.unique(np.stack([x["face"], np.round(t * 1e6).astype(int)]), axis=1, return_inverse=True)[1].ravel()
    n = np.bincount(k)
    d, tips = (np.bincount(k, v)[k] / n[k] for v in (d, tips))
    c = tones(x, x["tone"] * 0.6 + t * 0.4)
    heat = smooth(66, 12, np.minimum(d * 2.0, tips * 0.95)) + 0.22 * x["tone"] + 0.08 * t
    c = np.where((heat > 0.36)[:, None], blend(np.broadcast_to(T["Flame"], c.shape), T["Orange"], np.clip(t * 0.5 + 0.5, 0, 1)), c)
    c = np.where((heat > 0.66)[:, None], blend(np.broadcast_to(T["Orange"], c.shape), T["Amber"], np.clip(t * 0.4 + 0.75, 0, 1)), c)
    c = np.where((tips < 36 + 6 * x["tone"])[:, None], blend(np.broadcast_to(T["Amber"], c.shape), rgb("d97a2e"), np.clip(0.5 - t * 0.5, 0, 1)), c)
    c = blend(c, x["line"], ink(far, 0.42, x["px"]) * 0.6)
    return folds(x, c, 0.85)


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
    return folds(x, c, 0.6)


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
    c = blend(c, x["line"], ink(lines, 0.5, px) * 0.6)
    return folds(x, c, 0.5)


def leather(x):
    """Straps with a carved run of leaves between two rims."""
    s, t = x["st"][:, 0], x["st"][:, 1]
    px, w = x["px"], np.where(x["owner"] == "Chest_Strap", 23.0, 20.0)
    c = tones(x, x["tone"] * 0.55)
    v = t - w / 2
    u = s % 26
    turn = np.where(np.floor(s / 26).astype(int) % 2, 1, -1)
    y = v * turn
    stem = np.abs(y - 5.0 * np.sin(u / 26 * 2 * np.pi))
    veins = np.abs(((u + np.abs(y) * 0.9) % 6.5) - 3.2) * 0.75
    inner = np.abs(v) < w / 2 - 3.2
    _, d = cells(x["st"], 13, 23)
    c = np.where((inner & (np.sin(u * 0.48 + y * 0.35) > 0.25))[:, None], c * 0.80, c)
    lines = np.where(inner, np.minimum(np.minimum(stem, veins + 0.25), d), np.abs(np.abs(v) - w / 2 + 2.6))
    c = blend(c, x["line"], ink(lines, 0.5, px) * 0.62)
    return folds(x, c, 0.55)


def sole(x):
    p = x["at"]
    c = tones(x, x["tone"] * 0.5)
    a, d = cells(p[:, :2], 26, 4)
    u, v = p[:, 0] - 47, p[:, 1]
    cross = np.minimum(np.abs(u), np.minimum(np.abs(v + 20), np.abs(v - 12)))
    c = blend(c, x["line"], np.maximum(ink(cross, 0.9, x["px"]), ink(d, 0.5, x["px"]) * 0.6))
    return folds(x, c, 0.5)


PAINT = {
    "Hair": hair, "Hair_Under": hair_under, "Skin": skin, "Skin_Shade": skin, "Tunic": tunic, "Slit": slit, "Weave": weave, "Hood": hood, "Mantle": mantle, "Cape": cape, "Cuff": cuff, "Belt": belt, "Leather": leather, "Sole": sole,
    "Collar": lambda x: facets(x, 15, 2), "Trousers": lambda x: facets(x, 30, 6), "Boot": lambda x: facets(x, 15, 8), "Boot_Cuff": lambda x: facets(x, 15, 12), "Cape_Lining": cape,
    "Tunic_Lining": lambda x: facets(x), "Linen": lambda x: facets(x, own=0.45), "Ear": lambda x: facets(x, own=0.5), "Ear_Deep": lambda x: facets(x, own=0.5),
    "Ink": lambda x: np.broadcast_to(x["base"], (len(x["face"]), 3)), "Lip": lambda x: np.broadcast_to(x["base"], (len(x["face"]), 3)),
}
