"""Hair of folded paper, traced facet by facet from the front, the side and the back of the sheet."""
import functools
import bpy  # noqa: F401  brings mathutils
import numpy as np
from mathutils.bvhtree import BVHTree
from scipy.spatial import Delaunay
from lib import unit
from paper import Paper

MID = np.array([0.0, 8.0, 470.0])

# Corners of the front. Capitals are the long points.
FRONT = dict(
    a=(-33, 30, 565), b=(-51, 0, 547), c=(0, -26, 558), d=(18, 8, 561), E=(68, -48, 551), f=(23, -66, 539), g=(54, -62, 526), h=(63, -40, 531), i=(25, -88, 530), J=(9, -104, 515), k=(-13, -86, 535),
    l=(-32, -56, 549), m=(-48, -66, 541), N=(-25, -97, 534), o=(-50, -73, 520), p=(-32, -80, 523), q=(-16, -84, 508), r=(-46, -82, 502), s=(2, -86, 510), t=(20, -95, 520), u=(49, -84, 516), v=(32, -100, 501),
    w=(-20, -93, 505), x=(1, -101, 489), y=(17, -83, 477), Z=(2, -88, 471), aa=(-25, -82, 479), B=(49, -82, 463), dd=(53, -76, 465), e=(66, -74, 479), F=(82, -60, 447), gg=(72, -70, 495), hh=(58, -80, 514),
    ii=(83, -34, 454), JJ=(104, -34, 464), kk=(82, -54, 469), ll=(87, -24, 500), M=(100, -10, 517), nn=(78, -44, 511), oo=(68, -18, 535),
    P=(-76, -46, 533), qq=(-61, -66, 528), R=(-122, -10, 500), ss=(-88, -50, 512), tt=(-98, -40, 493), uu=(-104, -18, 480), vv=(-82, -64, 487), X=(-112, -38, 465), zz=(-95, -52, 472), A=(-81, -62, 453),
    bb=(-59, -86, 480), cc=(-83, -70, 471), xx=(-69, -68, 458), ee=(-51, -76, 478), ff=(-71, -80, 489))
FRONT_FOLDS = """a b l, a l c, a c d, d c E, c f E, E f g, E g h, c l k, c k i, c i f, k J i, l m k, b m l, m o p, m p N, m N k, k N p, k p J, p q J, o q p, q s J, i J t, J s t, o r q, r w q, q w s, s v t, w x s,
s x v, x y v, y B v, w r aa, w aa x, aa y x, aa Z y, f i u, f u g, i t u, t v u, u v hh, v gg hh, v e gg, v dd e, v B dd, dd F e, e kk gg, e F kk, F ii kk, kk ii JJ, kk JJ gg, gg JJ ll, gg ll nn, nn ll M, hh gg nn, u hh nn,
g u nn, g nn h, h nn M, h M oo, b qq m, b P qq, b R P, P R ss, ss R tt, tt R uu, P ss vv, P vv qq, ss tt vv, qq vv ff, m qq o, o qq r, r qq ff, r ff bb, r bb ee, ff vv cc, ff cc bb, tt zz vv, tt X zz, tt uu X, vv zz cc,
zz A cc, zz X A, cc xx bb, cc A xx, bb xx ee"""
FRONT_EDGE = "X A xx ee r aa Z y B dd F ii JJ"

# Corners of the side, for the left. The right is its mirror.
SIDE = dict(a=(50, 39, 549), b=(56, -6, 551), c=(56, -34, 550), d=(74, -40, 530), e=(90, 19, 507), f=(92, -1, 508), G=(99, -4, 493), h=(64, 48, 532), i=(78, 32, 519), j=(74, 51, 505), k=(86, 49, 468),
            l=(96, 8, 469), M=(99, 9, 456), n=(94, -7, 490), o=(90, -21, 476), p=(80, -44, 488), Q=(88, -29, 461), r=(85, -37, 473), s=(72, -53, 469), t=(70, -59, 500), u=(68, -59, 483))
SIDE_FOLDS = """a b e, a e i, a i h, b e f, b f d, b d c, e G f, f G d, h i j, i j k, i k e, e k l, e l n, e n G, G n o, G o d, d o p, d p t, k M l, l M n, n M Q, n Q o, o Q r, o r p, r s p, r Q s, p s u, p u t"""
SIDE_EDGE = "j k M Q s"

# Corners of the back, as they stand on the sheet, where that view is a little smaller than the front.
BACK = dict(P=(66, 62, 409), Q=(-66, 62, 408), a=(0, 50, 533), B=(64, 48, 526), c=(44, 90, 518), D=(-46, 48, 527), e=(-48, 98, 520), f=(1, 103, 511), G=(-34, 122, 501), h=(-50, 98, 497), i=(25, 104, 502), j=(56, 86, 502), K=(93, 56, 490), ab=(84, 62, 467), l=(80, 80, 487),
            m=(60, 76, 516), O=(35, 125, 471), p=(45, 108, 460), q=(35, 109, 450), r=(2, 114, 460), s=(-33, 120, 472), T=(-46, 122, 475), u=(-35, 108, 449), W=(99, 62, 442), x=(67, 90, 450), Y=(74, 94, 420), z=(42, 104, 420),
            b=(12, 113, 447), C=(8, 119, 407), d=(0, 110, 437), g=(0, 106, 418), F=(-22, 118, 403), k=(-38, 103, 417), n=(-39, 107, 440), I=(-57, 100, 418), o=(-60, 98, 480), t=(-63, 90, 494), v=(-72, 86, 452),
            M=(-93, 66, 437), N=(-101, 54, 480), w=(-88, 74, 481), y=(-84, 64, 466), J=(-60, 74, 519), S=(0, 96, 362), aa=(24, 94, 390), bb=(-28, 94, 390), V=(44, 80, 372), X=(-46, 80, 372), cc=(57, 80, 415), dd=(-62, 76, 414))
BACK_FOLDS = """a B c, B m c, a c f, a f e, a e D, f G e, e G h, c i f, c j i, m j c, j O i, i O r, j p O, O p q, O q r, f i s, f s T, f T G, G T h, i r s, r u s, s u T, h T o, h o t, h t e, e t J, e J D, T u o, u I o, u n I,
n k I, o I v, o v t, t v M, t M w, w y N, t w J, J w N, w M y, m K l, m l j, j l W, j W x, j x Y, j Y p, p Y z, p z q, q z C, q C b, r q b, b C d, r b d, r d F, r F u, u F n, n F k, d C g, d g F, z aa C, C aa g, g aa S,
g S bb, g bb F, F bb k, k bb X, k X dd, k dd I, z cc V, z V aa, Y cc z, l K ab, l ab W, W x P, x Y P, Y cc P, v M Q, v Q I, I Q dd"""
BACK_EDGE = "W P cc V aa S bb X dd Q M"

# The crown between them: names of corners by their view.
TOP = dict(front="a b c d E h oo", side="a b h", back="a B D m J")
TOP_FOLDS = [(-4, 12, 562), (40, 16, 554), (-48, 26, 552), (4, 36, 560), (-28, 40, 559), (36, 38, 553)]
DEEP = "o p q s x f tt dd ii nn xx ff"  # corners of the front that lie in shade
# Where the views meet: corners of the side with s, of the front with f and of the back with b.
SEAM = {1: "s.h b.m b.K, s.h b.K s.j, s.j b.K b.ab, s.j b.ab b.W, s.j b.W s.k, f.oo f.M s.d, s.b f.oo s.d, f.M f.ll s.d, f.ll f.JJ s.p, f.ll s.p s.d",
        -1: "s.h b.J b.N, s.h b.N s.j, s.j b.N b.y, s.j b.y b.M, s.j b.M s.k, f.P f.R s.d, f.b f.P s.d, s.b f.b s.d, f.R f.uu s.d, f.uu f.X s.p, f.uu s.p s.d"}


def lock(root, one, other, tip, rise, seed, deep=0.24):
    """One folded lock: a ridge between two corners, a long point, and a darker fold under it."""
    rng = np.random.default_rng(seed)
    root, one, other, tip = (np.array(p, float) for p in (root, one, other, tip))
    out = lambda p: unit((p - MID) * [1, 1, 0.8])
    mid = (one + other) / 2
    top = root * 0.10 + mid * 0.72 + tip * 0.18 + rng.uniform(-1, 1, 3) * 2
    top = top + out(top) * (rise + 3)
    high = root * 0.62 + mid * 0.38 + (other - one) * rng.uniform(-0.14, 0.14)
    high = high + out(high) * (rise * 0.7 + 3)
    under = mid * 0.42 + tip * 0.58
    under = under - out(under) * np.linalg.norm(under - MID) * deep
    inside = mid - out(mid) * 16
    p = np.array([root, one, other, tip, top, high, under, inside])
    f = [(0, 1, 5), (0, 5, 2), (1, 4, 5), (5, 4, 2), (1, 3, 4), (4, 3, 2), (1, 6, 3), (6, 2, 3), (1, 7, 6), (7, 2, 6), (0, 7, 1), (0, 2, 7)]
    if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), out(mid)) < 0:
        f = [t[::-1] for t in f]
    m = Paper()
    m.solid(p, f, [0] * 6 + [1] * 6, tag=np.array([0, .4, .4, 1, .5, .15, .6, .3]))
    return m


def tight(name, p):
    """How loosely a corner hangs: a long point swings, the rest follows a little."""
    return 1.0 if name[0].isupper() else 0.18 + 0.12 * np.clip((500 - p[2]) / 60, 0, 1)


def traced(corners, folds, edge, eye, inward):
    """The facets of one view. eye: where it is seen from. Along the edge the paper turns in under the hair, by so much each way."""
    names = list(corners)
    p = [np.array(corners[k], float) for k in names]
    loose = [tight(k, corners[k]) for k in names]
    f = []

    def put(tri, way):
        a, b, c = (p[k] for k in tri)
        f.append(tri if np.dot(np.cross(b - a, c - a), way) > 0 else tri[::-1])
    for t in folds.replace("\n", " ").split(","):
        put([names.index(k) for k in t.split()], np.array(eye, float))
    row = [names.index(k) for k in edge.split()]
    low = []
    for k in row:
        low.append(len(p))
        # Beside the parting it turns away from the brow.
        aside = [1.2, 1, 1] if eye[1] < 0 and names[k] in ("r", "ee", "xx") else [1.4, 1, 1] if eye[0] and names[k] == "s" else 1
        p.append(MID + (p[k] - MID) * inward * aside + [0, 0, 5])
        loose.append(loose[k] * 0.4)
    first = len(f)
    for (a, b), (c, d) in zip(zip(row, row[1:]), zip(low, low[1:])):
        way = -unit((p[a] + p[b] - 2 * MID) * [1, 1, 0]) * 0.3 - np.array([0, 0, 1.0])
        put([a, b, d], way), put([a, d, c], way)
    q = np.array(p)[np.array(f)]
    n = unit(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]))
    return np.array(p), f, [1 if (k >= first and eye[1] < 0) or v[2] < -0.42 else 0 for k, v in enumerate(n)], np.array(loose)


def crown(back):
    p = [FRONT[k] for k in TOP["front"].split()] + [back[k] for k in TOP["back"].split()]
    p += [(s * SIDE[k][0], *SIDE[k][1:]) for k in TOP["side"].split() for s in (1, -1)] + TOP_FOLDS
    p = np.array(p, float)
    f = []
    for t in Delaunay(p[:, :2]).simplices:
        a, b, c = p[t]
        if max(np.linalg.norm(a - b), np.linalg.norm(b - c), np.linalg.norm(c - a)) > 90:
            continue  # it would span a hollow at the rim
        f.append(list(t) if np.cross(b - a, c - a)[2] > 0 else list(t)[::-1])
    return p, f, [0] * len(f), np.full(len(p), 0.18)


def seam(front, side, back, s):
    views = dict(f=front, s=side, b=back)
    p, f, loose = [], [], []
    for t in SEAM[s].split(","):
        names = [k.split(".") for k in t.split()]
        a, b, c = q = [np.array(views[v][k], float) for v, k in names]
        # The seam behind the ears looks forward and the one behind the fringe looks back.
        way = np.array([s, -0.7 if "b." in t and "f." not in t else 0.5, 0.2])
        k = len(p)
        f.append([k, k + 1, k + 2] if np.dot(np.cross(b - a, c - a), way) > 0 else [k, k + 2, k + 1])
        p += q
        loose += [tight(n, r) for (_, n), r in zip(names, q)]
    return np.array(p), f, [0] * len(f), np.array(loose)


def backs(p, f):
    """Facets whose back shows from somewhere, above all where nothing stands behind them."""
    tree = BVHTree.FromPolygons(p.tolist(), [[int(k) for k in t] for t in f])
    r = np.random.default_rng(0)
    seen = np.zeros(len(f), int)
    for d in unit(r.normal(size=(6000, 3))):
        if d[2] < -0.35:
            continue
        a = unit(np.cross(d, [0, 0, 1]))
        b = np.cross(d, a)
        way = (-d).tolist()
        for u, v in r.uniform(-120, 120, (300, 2)):
            at, n, first, _ = tree.ray_cast((MID + d * 400 + a * u + b * v).tolist(), way)
            if first is None or np.dot(n, d) >= 0:
                continue
            k = first
            while k is not None and np.dot(n, d) < 0:
                at, n, k, _ = tree.ray_cast([x + y * 0.01 for x, y in zip(at, way)], way)
            seen[first] += 9 if k is None else 1
    return np.nonzero(seen > 8)[0]


def hair():
    # From the side the back of the head is rounder than the corners were set at first, most of all at the nape.
    flat = lambda y, z: 50 + (y - 50) * np.interp(z, [369, 400, 430, 470, 500, 522], [.35, .62, .84, .90, .70, .42]) - np.interp(z, [522, 534], [0, 9])
    back = {k: (x * 1.03, flat(y, z) + (3 if k[0].isupper() else -5), z * 1.047) for k, (x, y, z) in BACK.items()}
    right = {k: (-x, y, z - 6 if k in "bc" else z) for k, (x, y, z) in SIDE.items()}
    front = {k: (x, y - 5 if k[0].isupper() and y < -60 else y + 7 if k in DEEP.split() else y, z) for k, (x, y, z) in FRONT.items()}
    m = cap()
    views = [traced(front, FRONT_FOLDS, FRONT_EDGE, (0, -1, 0.15), [.94, .55, 1]), traced(SIDE, SIDE_FOLDS, SIDE_EDGE, (1, 0, 0.1), [.62, .97, 1]), traced(right, SIDE_FOLDS, SIDE_EDGE, (-1, 0, 0.1), [.62, .97, 1]),
             traced(back, BACK_FOLDS, BACK_EDGE, (0, 1, 0.1), [.86, .62, 1]), crown(back), seam(front, SIDE, back, 1), seam(front, right, back, -1)]
    p, f, mats, loose = [], [], [], []
    for q, g, w, t in views:
        f += [[k + sum(map(len, p)) for k in tri] for tri in g]
        p.append(q), mats.extend(w), loose.append(t)
    p, loose = np.concatenate(p), np.concatenate(loose)
    n = unit(np.cross(p[[t[1] for t in f]] - p[[t[0] for t in f]], p[[t[2] for t in f]] - p[[t[0] for t in f]]))
    # Facets that show their back somewhere between the views get one.
    for k in backs(p, f):
        t = f[k]
        f.append([len(p), len(p) + 2, len(p) + 1])
        mats.append(0)
        p, loose = np.concatenate([p, p[t] - n[k] * 0.6]), np.concatenate([loose, loose[t]])
    first = len(m.f)
    m.solid(p, f, mats, tag=loose)
    # Each facet keeps the view it was traced from, for the painting.
    m.view = {first + k: v for k, v in enumerate(np.repeat(["f", "s", "m", "b"], [len(v[1]) for v in views[:4]]))}
    for s in (1, -1):
        m.add(lock((66 * s, 4, 482), (68 * s, -8, 458), (71 * s, 21, 458), (64 * s, 1, 424), 4, 7))
        m.add(lock((82 * s, 60, 474), (78 * s, 46, 440), (66 * s, 84, 444), (57 * s, 66, 403), 5, 8))
        m.add(lock((62 * s, 48, 446), (57 * s, 34, 418), (53 * s, 62, 414), (53 * s, 46, 400), 2, 9))
    return m


def settle(shape):
    """Lays the painted front of the hair back onto the forehead and the temples. Seen from the front nothing moves."""
    for p in shape.v:
        x, y, z = p.T
        low = np.interp(np.abs(x), [0, 20, 45, 85], [0.75, 0.67, 0.47, 0.32])
        k = low + (0.86 - low) * np.interp(z, [500, 550], [0, 1])
        p[:, 1] = np.where(y < -20, -20 + (y + 20) * k, y)


def cap():
    """Closes what lies between the traced views, down to the nape."""
    m = Paper()
    n = 12
    rows = []
    for z, r in ((556, .38), (536, .74), (505, 1.0), (470, 1.05), (436, .97), (392, .70)):
        t = np.arange(n) * 2 * np.pi / n + np.pi / n
        x, y = 80 * r * np.sin(t), -76 * r * np.cos(t)
        low = np.full(n, float(z))
        front = np.cos(t) > 0.62
        # In front it ends at the hairline.
        temple = (np.cos(t) > -0.05) & ~front
        behind = (np.cos(t) > -0.55) & ~temple & ~front
        low = np.where(front & (low < 505), 505, np.where(temple & (low < 466), 466, np.where(behind & (low < 428), 428, low)))
        k = np.where(front & (z < 500), .94 / r, np.where(temple & (z < 456), 0.86 / r, np.where(behind & (z < 460), 0.81 / r, 1.0)))
        rows.append(np.stack([x * k, y * k + 10, low], -1))
    m.rings(np.array(rows), 0, high=False, low=6.0, seed=3)
    return m
