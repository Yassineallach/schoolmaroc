"""Mabiki, act 4 « Devenir une personne » (clips 30-38) in charcoal.   python3 act4.py [still t t ... | part numbers]"""
from charcoal import *
from scipy.ndimage import gaussian_filter1d
from act1 import calm, dull, glow, sew
from act2 import mend, low, sides, move, spark, mist, draw, wipe, order, CHALK
from act3 import ease, spot
A, END = clock(30, 38, .5)
def at(c, s): return A[c] + s
def curve(p, n=14):
    """A smooth line through the points (picture pixels)."""
    p = np.float32(p); q = np.vstack([p[0], p, p[-1]]); o = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]; f = np.linspace(0, 1, n, endpoint=False)[:, None]; o.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.vstack(o + [p[-1:]])
def sketch(lines, w=3.2, seed=1, wob=1.2):
    """Lines drawn by hand: (how strong, the moment 0..1 each point is drawn) over the picture."""
    m, T = np.zeros((H, W), np.float32), np.full((H, W), 9., np.float32); r = np.random.default_rng(seed); G = []
    for l in lines:
        l = curve(l); l = l * K + gaussian_filter1d(r.standard_normal((len(l), 2)).astype(np.float32), 2.5, 0) * wob * 2.4; G += [[tuple(int(v * 16) for v in z) for z in (l[j], l[j + 1])] for j in range(len(l) - 1)]
    for k in range(len(G) - 1, -1, -1): cv2.line(m, *G[k], 1., max(1, int(round(w * r.uniform(.8, 1.2)))), cv2.LINE_AA, 4); cv2.line(T, *G[k], float(k / len(G)), int(w * 5), 8, 4)          # what is drawn first keeps its moment where lines cross
    return blur(m, .8) * np.clip(.90 + .26 * noise(seed + 400, 1.6), .30, 1.1), T
def lay(a, m, ink, g=1.): m = (np.clip(m, 0, 1) * g)[..., None]; return a * (1 - m) + rgb(*ink) * m
def smokes(a, t, pts, seed=0., g=.8, rise=1., wide=9.):
    """A thread of incense along the points, that climbs and wavers."""
    c = curve(pts, 16) * K; n = len(c); u = np.linspace(0, 1, n); ov = np.zeros((H, W), np.float32)
    for q, off in ((1., 0.), (.6, 1.9)):
        x = c[:, 0] + (3 + wide * K * u) * u ** .5 * np.sin(u * 9 - t * 2.2 + seed + off) * .8; y = c[:, 1]; k = int(n * min(1, rise)); al = np.sin(np.pi * np.clip(u * .93 + .05, 0, 1)) ** .6 * (.75 + .25 * np.sin(u * 23 - t * 3.1 + off))
        for j in range(k - 1): cv2.line(ov, (int(x[j] * 16), int(y[j] * 16)), (int(x[j + 1] * 16), int(y[j + 1] * 16)), float(max(0, al[j]) * q), max(2, int(2 + 5 * u[j])), cv2.LINE_AA, 4)
    return lay(a, blur(ov, 2.2) * np.clip(.72 + .3 * GR1, .2, 1.1), (206, 194, 184), g)
GR1 = noise(441, 1.6)
def dust(a, t, src, n, seed, ink, wind=(120, -40), life=1.2, size=1.5, g=.9):
    """Chalk that leaves a line and blows away: t seconds after it let go; src is a map of where the line stood."""
    if t <= 0: return a
    r = np.random.default_rng(seed); Y, X = np.nonzero(src > .35); i = r.integers(0, len(X), n); o = np.zeros((H, W), np.float32)
    for j in range(n):
        v = t - r.uniform(0, .5); q = r.uniform(.5, 1.4); sw = r.uniform(0, 6); z = r.uniform(.6, 1.3)
        if 0 < v < life * q: cv2.circle(o, (int((X[i[j]] + wind[0] * K * q * v * (.35 + v) + 7 * math.sin(v * 5 + sw)) * 16), int((Y[i[j]] + wind[1] * K * q * v * (.5 + .5 * v) + 6 * math.cos(v * 4 + sw)) * 16)), int(size * z * 16), float(1 - (v / (life * q)) ** 2), -1, cv2.LINE_AA, 4)
    return lay(a, blur(o, .9) * 1.15, ink, g)
def blink(a, u, eyes, skin):
    """The eyes close and open again (u: 0..1): the lid takes the colour of the cheek."""
    k = math.sin(math.pi * min(1, max(0, u))) ** .6 if 0 < u < 1 else 0
    if k < .05: return a
    a = a.astype(np.float32); sx, sy = [int(v * K) for v in skin]; c = a[sy - 5:sy + 6, sx - 5:sx + 6].mean((0, 1))
    for x, y, w, h, tl in eyes:
        X, Y = (xx / K - x), (yy / K - y); X, Y = X * math.cos(tl) + Y * math.sin(tl), -X * math.sin(tl) + Y * math.cos(tl); e = sm(1.25 - (X / w) ** 2 - (Y / h) ** 2, 0, .5) * sm(-h + 2 * h * k - Y, -1.2, 1.2); a = a * (1 - e[..., None]) + c * e[..., None]; ed = np.exp(-((Y - (-h + 2 * h * k) * (1 - .35 * (X / w) ** 2) + .8) / 1.3) ** 2) * sm(1.1 - (X / w) ** 2, 0, .3); a = lay(a, ed, (52, 32, 24), .9)
    return a
# ---------------------------------------------------------------- 30. three doors in chalk; a small light goes from one to the next and does not know where to stop
class S30:
    on = 0.; X = (305, 838, 1368)
    def __init__(s):
        a = s.a = load('M30'); s.w = [sm(xx, (x0 - 40) * K, (x0 + 40) * K) * sm((x1 + 40) * K - xx, 0, 80 * K) for x0, x1 in ((-90, 568), (568, 1112), (1112, 1770))]; l = blur(a, .4) @ GREY; s.in_ = [poly([(x - 172, 112), (x + 172, 112), (x + 172, 770), (x + 260, 900), (x - 260, 900), (x - 172, 770)], 22) for x in s.X]; z = np.maximum.reduce([np.maximum(poly([(x - 200, 96), (x + 200, 96), (x + 200, 776), (x - 200, 776)], 9), ell(x, 800, 330, 120, .6) * sm(yy, 765 * K, 785 * K)) for x in s.X])[..., None]; s.off = a * (1 - z) + (l * .70)[..., None] * rgb(1.03, 1., .95) * z
        an = angles(a); s.T = strokes(lambda x, y: np.minimum.reduce([.28 * i + np.hypot((x / K - q) / 330, (y / K - 440) / 560) * .75 for i, q in enumerate(s.X)]), an, seed=30, jit=.05); s.d = [dist(q, 420) for q in s.X]
    def doors(s, t, k):
        a = s.off
        for i in range(3): m = (s.w[i] * min(1, k[i]))[..., None]; a = a * (1 - m) + s.a * m; a = a * (1 + (s.in_[i] * (.10 * math.sin(t * 2.1 + 2 * i) * .5 * k[i] + .42 * max(0, k[i] - 1)))[..., None])
        return a
    def __call__(s, t):
        x = ease(t, [(1.7, 60), (2.7, 305), (3.3, 305), (4.2, 838), (4.75, 838), (5.6, 1368), (6.05, 1368), (6.75, 838), (7.2, 700)]); y = 812 + 9 * math.sin(t * 1.9); g = ramp(t, 1.7, 2.3); k = [.62 * g * math.exp(-((x - q) / 175) ** 2) for q in s.X]; a = s.doors(t, k); r = sm(ramp(t, .1, 2.4) * 1.9 - s.T, 0, .25)[..., None]
        a = PAPER * (1 - r) + a * r; return spark(a, x, y, 7.5 * (1 + .08 * math.sin(t * 5)), g)
class S30b(S30):
    on = at(31, 3.86); W = (6.20, 7.12, 7.66)
    def __call__(s, t): u = t - at(31, 0); k = [ramp(u, w - .06, w + .22) * (1 + .55 * math.exp(-((u - w - .22) / .16) ** 2)) for w in s.W]; return s.doors(t, k)
# ---------------------------------------------------------------- 31. the firelight goes round the faces and stops on the empty mat, where a person is sketched
FACES = [(215, 430), (355, 435), (408, 315), (560, 345), (1140, 355), (1300, 355), (1398, 515), (1490, 395)]
OUT = [[(738, 612), (722, 585), (726, 556), (752, 538), (738, 520), (716, 482), (722, 440), (738, 392), (768, 358), (800, 334)], [(800, 334), (782, 312), (766, 300), (770, 278), (786, 268), (800, 242), (828, 230), (858, 240), (880, 266), (888, 300), (876, 322)], [(876, 322), (870, 344), (850, 354), (826, 346)], [(876, 338), (905, 352), (936, 392), (956, 440), (954, 486), (938, 530)], [(938, 530), (958, 562), (968, 594), (950, 612), (900, 622), (840, 624), (780, 620), (738, 612)], [(806, 340), (822, 368), (838, 384), (866, 346)]]
class S31:
    on = at(31, -.12)
    def __init__(s):
        s.a = load('M31'); s.f = ell(836, 762, 78, 52, .6); s.fire = dist(836, 775); s.fc = [ell(x, y, 92, 92, .8) for x, y in FACES]; s.mat = ell(838, 611, 178, 38, .5); s.sk = sketch(OUT, 3.4, 31); s.sh = blob(840, 470, 100, 190)
    def fires(s, t, a, d=None): dx, dy = fire(t, s.f, 5.5); return bend(a, dx, dy) * glow(t, s.fire, 620, 31, 3.0)
    def __call__(s, t):
        u = t - at(31, 0); a = s.fires(t, s.a); q = u * 4.6 - .1; g = sum(m * math.exp(-((q - j) / .85) ** 2) for j, m in zip((0, 1, 2, 3, 7, 6, 5, 4), s.fc)); p = ramp(u, 1.75, 2.6); a = a * (1 + .50 * g + .55 * s.mat * p * (1 + .08 * math.sin(t * 5)))[..., None]
        m, T = s.sk; k = np.clip(m, 0, 1) * sm(1.12 * ramp(u, 2.05, 3.15) - T, 0, .10); a = lay(a, blur(k, 7) * .5, (250, 170, 100), .5); a = lay(a, k, (240, 214, 178), .80); a = sparks(a, t, 836, 745, 14, 60, 190, .8); return a
# ---------------------------------------------------------------- 32. the mat is taken; the cloth opens on the first face; one after another, the villagers smile
class S32:
    on = at(32, -.12)
    H8 = [((90, 255, 265, 520), [[.997, .004, 91.314], [-.007, 1.004, 275.689]], [(205, 365, 78, 110)]), ((245, 330, 400, 520), [[.981, .030, 247.379], [.025, 1.009, 343.246]], [(325, 415, 66, 72)]), ((335, 205, 470, 400), [[1.015, .088, 315.5155], [-.020, 1.021, 217.695]], [(400, 295, 62, 88)]), ((480, 240, 625, 430), [[1.004, .081, 465.208], [-.026, .997, 258.582]], [(555, 320, 62, 78)]),
          ((1070, 215, 1230, 410), [[.968, -.127, 1083.926], [.045, 1.116, 210.109]], [(1145, 312, 64, 80)]), ((1240, 205, 1410, 420), [[1.047, -.082, 1237.148], [-.021, 1.081, 212.117]], [(1315, 315, 68, 90)]), ((1350, 405, 1500, 570), [[.993, .041, 1344.117], [.009, .993, 424.495]], [(1410, 500, 58, 72)]), ((1430, 235, 1620, 480), [[1.014, -.021, 1428.124], [.014, .995, 254.945]], [(1520, 360, 78, 108)])]
    ORD = (3, 4, 2, 5, 1, 6, 0, 7); HOOD = [(843, 342), (848, 330), (860, 318), (872, 310), (880, 306), (890, 304), (900, 309), (908, 320), (911, 331), (908, 340), (900, 343), (888, 345), (870, 343), (858, 341)]
    def __init__(s):
        s.a = load('M32'); s.f = ell(838, 742, 76, 58, .6); s.fire = dist(838, 755); s.bb = dist(900, 390); old = load('M31'); s.P = []; an = angles(s.a)
        for (x0, y0, x1, y1), M, (e,) in s.H8:
            M = np.float64(M); F = np.float32([[M[0, 0], M[0, 1], (M[0, 2] - M[0, 0] * x0 - M[0, 1] * y0) * K], [M[1, 0], M[1, 1], (M[1, 2] - M[1, 0] * x0 - M[1, 1] * y0) * K]]); w = cv2.warpAffine(old, F, (W, H), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP); m = ell(*e, .28) * (sm(xx, x0 * K, (x0 + 8) * K) * sm(x1 * K - xx, 0, 8 * K) * sm(yy, y0 * K, (y0 + 8) * K) * sm(y1 * K - yy, 0, 8 * K)); X0, X1, Y0, Y1 = int(x0 * K), int(x1 * K), int(y0 * K), int(y1 * K); s.P.append((slice(Y0, Y1), slice(X0, X1), w[Y0:Y1, X0:X1], m[Y0:Y1, X0:X1, None], e))
        s.T = order(an, 32, .16, n=26000, L=34, wd=9); b = load('M30'); s.k = (1.54, 1.68); F = np.float32([[s.k[0], 0, (838 - 843 * s.k[0]) * K], [0, s.k[1], (413 - 343 * s.k[1]) * K]]); s.h = cv2.warpAffine(b, F, (W, H), flags=cv2.INTER_CUBIC); s.hm = np.clip(cv2.warpAffine(poly(s.HOOD, .8, 1), F, (W, H)), 0, 1); r = s.a[int(424 * K):int(436 * K), int(850 * K):int(900 * K)].mean((0, 1)) / b[int(325 * K):int(337 * K), int(870 * K):int(895 * K)].mean((0, 1)); s.h = (s.h * r).clip(0, 255)
        s.top = lambda x: 413 + (np.interp((x - 838) / s.k[0] + 843, [842, 848, 860, 872, 890, 900, 908, 912], [341, 329, 317, 309, 303.5, 308, 319, 331]) - 343) * s.k[1]; s.lo = lambda x: np.interp(x, [838, 868, 900, 925, 942], [415, 411, 415, 414, 405])
    def cloth(s, a, v):
        """The cloth over the face, pulled down by v (0 closed, 1 open): it gathers on the fold under the chin."""
        if v >= 1: return a
        X = xx / K; Y = yy / K; e0, lo = s.top(X), s.lo(X); e = e0 + (lo - e0) * np.clip(v * (1.12 - .24 * ((X - 890) / 55) ** 2), 0, 1); w = (Y - e) / np.maximum(lo - e, 1.2); Q = e0 + w * (lo - e0) - (0 if v == 0 else 0); q = cv2.remap(s.h, xx, np.float32(Q * K), cv2.INTER_LINEAR); m = cv2.remap(s.hm, xx, np.float32(Q * K), cv2.INTER_LINEAR); m = m * sm(X, 834, 838) * sm(948 - X, 0, 3) * sm(Y - e, -3.2, -1.6) * sm(lo + 3 - Y, 0, 2) * (1 - ramp(v, .93, 1.)); m = m[..., None]; return a * (1 - m) + q * m
    def __call__(s, t):
        u = t - at(32, 0); dx, dy = fire(t, s.f, 5.5); a = s.a.copy(); v = ramp(u, 6.28, 7.25)
        for n, i in enumerate(s.ORD):
            k = (u - 7.55 - .27 * n) / .55; Y, X, w, m, e = s.P[i]
            if k < 1.4: q = 1 - sm(k * 1.35 - s.T[Y, X] * .9, 0, .25)[..., None]; a[Y, X] = a[Y, X] * (1 - m * q) + w * m * q
        a = s.cloth(a, v); a = blink(a, (u - 8.35) / .26, [(881, 383, 8.5, 6.5, .2), (900.5, 392, 8.5, 6.5, .35)], (880, 397)) if v >= 1 else a; a = bend(a, dx, dy) * glow(t, s.fire, 640, 32, 3.0); g = .26 * ramp(u, 6.6, 7.6) * np.exp(-(s.bb / (105 * K)) ** 2) + .10 * ramp(u, 8.6, 10.) * np.exp(-(s.bb / (620 * K)) ** 2)
        for n, i in enumerate(s.ORD): z = u - 7.75 - .27 * n; q = ramp(z, 0, .35) * (.16 + .22 * math.exp(-max(0, z - .35) * 2.2)); Y, X, w, m, e = s.P[i]; g[Y, X] += q * m[..., 0] if q > .01 else 0
        return sparks(a * (1 + g)[..., None], t, 838, 722, 14, 60, 190, .8)
# ---------------------------------------------------------------- 34. a stone for the silkworms: white moths leave the cocoons
def moth(F, x, y, r, rot, flap, g, seed=0):
    """A silk moth in white chalk, seen from above; flap 0..1."""
    q = int(r * K * 1.5) + 4; X, Y = int(x * K), int(y * K); x0, y0, x1, y1 = X - q, Y - q, X + q, Y + q
    if x0 < 0 or y0 < 0 or x1 >= W or y1 >= H or g <= .01: return
    o, ln = np.zeros((2 * q, 2 * q), np.float32), np.zeros((2 * q, 2 * q), np.float32); c, s_ = math.cos(rot), math.sin(rot); w = .30 + .70 * flap
    def P2(p, sd): p = np.float32(p) * (sd * w, 1) * r * K; return np.int32((np.stack([p[:, 0] * c - p[:, 1] * s_, p[:, 0] * s_ + p[:, 1] * c], 1) + q) * 16)
    for sd in (-1, 1):
        fw = curve([(.06, -.18), (.45, -.62), (.98, -.66), (.86, -.30), (.52, .06), (.08, .08)], 6); hw = curve([(.06, .02), (.50, .04), (.66, .36), (.36, .60), (.06, .30)], 6)
        cv2.fillPoly(o, [P2(hw, sd)], .62, cv2.LINE_AA, 4); cv2.fillPoly(o, [P2(fw, sd)], .92, cv2.LINE_AA, 4); cv2.polylines(ln, [P2(fw, sd)], True, .8, 1, cv2.LINE_AA, 4)
        for e in ((.9, -.55), (.78, -.25), (.45, .02)): cv2.polylines(ln, [P2([(.08, -.10), e], sd)], False, .55, 1, cv2.LINE_AA, 4)
        cv2.polylines(o, [P2(curve([(.03, -.30), (.16, -.52), (.30, -.60)], 5), sd / max(w, .5))], False, .7, max(1, int(r * K * .05)), cv2.LINE_AA, 4)
    cv2.ellipse(o, (q * 16, q * 16), (int(.10 * r * K * 16), int(.34 * r * K * 16)), math.degrees(rot), 0, 360, 1., -1, cv2.LINE_AA, 4); al = (blur(o, .7) * np.clip(.86 + .30 * GR1[y0:y1, x0:x1], .3, 1.1) * g).clip(0, 1)[..., None]; k = (blur(ln, .5) * .55)[..., None]; S = F[y0:y1, x0:x1]; S += rgb(120, 92, 62) * (blur(o, r * K * .30) * g * .35)[..., None]; S[:] = S * (1 - al) + (rgb(246, 236, 218) * (1 - k) + rgb(150, 122, 98) * k) * al
class S34:
    on = at(33, -.12); SRC = [(690, 838), (711, 824), (716, 846), (738, 832), (749, 841)]
    def __init__(s):
        s.a = calm(load('M34'), np.zeros((H, W), np.float32)); s.f = blob(431, 646, 15, 40); s.lamp = dist(431, 655); s.co = sum(blob(x, y, 15, 14) for x, y in s.SRC); s.st = poly([(356, 800), (358, 640), (378, 440), (430, 330), (460, 316), (510, 350), (560, 470), (600, 760), (560, 810), (500, 800)], 5); s.lv = sm(300 * K - yy, 0, 150 * K) * sm(1130 * K - xx, 0, 60 * K) * sm(xx, 180 * K, 320 * K); s.tray = np.maximum.reduce([ell(*v, .6) for v in ((1400, 285, 65, 18), (1575, 262, 105, 30), (1420, 438, 90, 20), (1590, 440, 100, 24), (1418, 645, 92, 18))]); s.gr = blob(215, 680, 60, 50) * sm(745 * K - yy, 0, 60 * K); s.hd = sm(yy, 0, 1)
        r = np.random.default_rng(34); n = 19; s.b = 2.45 + np.sort(np.concatenate([np.linspace(0, .6, 5), r.uniform(.3, 1.7, n - 5)])); s.o = [s.SRC[i] if i < 5 else ((r.uniform(1345, 1640), r.choice([265, 432, 640])) if i % 2 else s.SRC[r.integers(5)]) for i in range(n)]; s.v = r.uniform(120, 185, n); s.ph = r.uniform(0, 6.3, n); s.dx = np.array([(-60, 25, 150, 260, 60)[i] if i < 5 else (r.uniform(-290, -60) if s.o[i][0] > 1000 else r.uniform(-60, 320)) for i in range(n)]); s.r = r.uniform(21, 33, n)
    def __call__(s, t):
        u = t - at(34, 0); dx, dy = fire(t, s.f, 4.5); a = bend(s.a, dx + sway(t, s.lv, 2.4, 1.2) + sway(t, s.gr, 3., 1.6), dy) * glow(t, s.lamp, 470, 34, 2.6); p = lambda w, l=.9: ramp(u, w - .15, w + .15) * (1 - .7 * ramp(u, w + .3, w + .3 + l)); a = a * (1 + .55 * s.tray * p(1.04) + .50 * s.st * p(2.16) + .40 * s.co * ramp(u, 2.5, 3.0))[..., None]
        a = smokes(a, t, [(615, 704), (612, 640), (626, 570), (640, 500), (622, 420), (646, 340)], 0, .62 * ramp(t, s.on + .2, s.on + 1.6)); a = spot2(a, 615, 705, 2.4, .8 + .2 * math.sin(t * 4)); a = a.astype(np.float32)
        for i in range(len(s.b)):
            v = u - s.b[i]
            if v <= 0: continue
            q = ramp(v, 0, 1.1); x = s.o[i][0] + s.dx[i] * q * min(1, .4 + v * .3) + 20 * math.sin(v * 2.1 + s.ph[i]) * q; y = s.o[i][1] - s.v[i] * v * (.35 + .65 * q) - 10 * abs(math.sin(v * 4.5 + s.ph[i])); moth(a, x, y, s.r[i] * (.55 + .45 * q), .5 * math.sin(v * 1.7 + s.ph[i]) + .004 * s.dx[i] * .5, .5 + .5 * math.sin(v * 15 + s.ph[i]), ramp(v, 0, .3) * sm(y, 60, 160))
        return a
def spot2(a, x, y, r, g): a = a.astype(np.float32); spot(a, x, y, r, g, (255, 150, 70)); return a
# ---------------------------------------------------------------- 34b. a stone for the insects: they come out of the turned earth, in charcoal
def bug(kind, S=560):
    """An insect in charcoal lines, seen from above, head up: its body and each pair of wings apart, so the wings can beat."""
    B, WG = np.zeros((S, S), np.float32), []; c = S / 2; r = np.random.default_rng(len(kind)); I = lambda p, sd=1: np.int32((np.float32(p) * (sd, 1) * S / 2 + c) * 16)
    def ln(m, p, w, sd=1, v=1.): cv2.polylines(m, [I(curve(p, 8), sd)], False, v, w, cv2.LINE_AA, 4)
    def fl(m, p, v, sd=1): cv2.fillPoly(m, [I(curve(p + [p[0]], 8), sd)], v, cv2.LINE_AA, 4)
    def wing(p, veins, v=.16):
        m = np.zeros((S, S), np.float32)
        for sd in (-1, 1):
            fl(m, p, v, sd); ln(m, p + [p[0]], 6, sd)
            for q in veins: ln(m, q, 2, sd, .75)
        WG.append(blur(m, 1.))
    if kind == 'dragonfly':
        wing([(.04, -.38), (.40, -.60), (.90, -.62), (.94, -.52), (.60, -.40), (.05, -.30)], [[(.05, -.36), (.45, -.54), (.90, -.57)], [(.05, -.33), (.50, -.46), (.85, -.50)], [(.30, -.55), (.34, -.40)], [(.5, -.60), (.54, -.42)], [(.68, -.62), (.72, -.44)]]); wing([(.04, -.28), (.45, -.32), (.86, -.18), (.84, -.06), (.50, -.06), (.05, -.18)], [[(.05, -.25), (.45, -.24), (.84, -.12)], [(.30, -.31), (.30, -.10)], [(.5, -.30), (.52, -.07)], [(.68, -.25), (.70, -.07)]])
        fl(B, [(-.07, -.40), (0, -.44), (.07, -.40), (.08, -.24), (0, -.14), (-.08, -.24)], .95)
        for sd in (-1, 1): cv2.circle(B, tuple(int(v) for v in I([(.05, -.49)], sd)[0]), int(S * .032 * 16), 1., -1, cv2.LINE_AA, 4)
        for j in range(9): y = -.13 + j * .105; w = .042 - .0022 * j; fl(B, [(-w, y), (w, y), (w * .92, y + .088), (-w * .92, y + .088)], .92)
    elif kind == 'beetle':
        wing([(.10, -.10), (.60, -.20), (.92, .10), (.62, .30), (.14, .10)], [[(.12, -.05), (.55, -.05), (.88, .10)], [(.14, .02), (.50, .12), (.66, .26)]]); m = np.zeros((S, S), np.float32)
        for sd in (-1, 1): fl(m, [(.05, -.20), (.30, -.46), (.56, -.52), (.52, -.32), (.28, -.10), (.08, -.06)], .92, sd); ln(B, [(.14, -.12), (.34, -.22), (.36, -.36)], 5, sd); ln(B, [(.16, .06), (.40, .30), (.36, .46)], 5, sd); ln(B, [(.06, -.44), (.16, -.60), (.12, -.68)], 5, sd)
        WG.append(blur(m, 1.)); fl(B, [(-.17, -.10), (0, -.16), (.17, -.10), (.19, .20), (0, .44), (-.19, .20)], .80); fl(B, [(-.19, -.30), (0, -.36), (.19, -.30), (.17, -.14), (0, -.10), (-.17, -.14)], .97); fl(B, [(-.09, -.44), (0, -.48), (.09, -.44), (.10, -.34), (-.10, -.34)], 1.)
        for y in (.02, .12, .22, .31): ln(B, [(-.14, y), (0, y + .03), (.14, y)], 3, 1, .30)
    else:                                                                                                                 # a grasshopper that leaps, wings open
        wing([(.06, -.20), (.42, -.52), (.88, -.50), (.80, -.18), (.40, .06), (.07, .0)], [[(.08, -.16), (.45, -.42), (.86, -.46)], [(.08, -.10), (.50, -.26), (.82, -.30)], [(.08, -.04), (.42, -.08), (.66, -.10)]])
        fl(B, [(-.07, -.30), (0, -.34), (.07, -.30), (.09, 0), (.05, .50), (0, .60), (-.05, .50), (-.09, 0)], .88); fl(B, [(-.08, -.46), (0, -.54), (.08, -.46), (.09, -.32), (-.09, -.32)], .97)
        for sd in (-1, 1): ln(B, [(.07, .02), (.22, -.02), (.34, .16)], 13, sd); ln(B, [(.34, .16), (.26, .46), (.36, .74)], 5, sd); ln(B, [(.06, -.52), (.14, -.76), (.30, -.92)], 3, sd); ln(B, [(.08, -.24), (.24, -.34), (.28, -.50)], 5, sd)
        for y in (.05, .15, .25, .35): ln(B, [(-.06, y), (.06, y)], 3, 1, .25)
    return blur(B, .8), WG
class S34b:
    on = at(34, 4.92)
    #        kind, appears, from (x, y), towards (x, y), size, turn
    FLY = [('dragonfly', 5.95, (1240, 520), (1110, 120), 84, .15), ('grasshopper', 6.45, (1490, 640), (1520, 200), 74, .35), ('beetle', 6.75, (1010, 560), (880, 250), 60, -.30), ('dragonfly', 7.05, (1380, 560), (1330, 60), 76, -.10), ('beetle', 7.50, (1200, 640), (1220, 290), 52, .25), ('grasshopper', 7.75, (930, 540), (1010, 150), 64, .10), ('dragonfly', 8.05, (1580, 600), (1600, 90), 66, .30), ('beetle', 8.05, (1430, 540), (1420, 250), 46, -.2), ('dragonfly', 6.55, (1000, 540), (930, 150), 58, -.35), ('beetle', 6.95, (1560, 560), (1600, 200), 48, .2), ('grasshopper', 7.20, (1130, 560), (1190, 170), 60, -.15), ('dragonfly', 6.85, (1440, 520), (1420, 130), 56, .25)]
    def __init__(s):
        a = load('M34b'); s.a = calm(a, np.zeros((H, W), np.float32)); s.sm = poly([(790, 630), (780, 560), (782, 470), (800, 420), (840, 420), (836, 520), (818, 600), (812, 630)], 9) * sm(628 * K - yy, 0, 50 * K); s.bug = {k: bug(k) for k in ('dragonfly', 'beetle', 'grasshopper')}; s.tw = blob(150, 130, 190, 110) * sm(330 * K - yy, 0, 60 * K); s.gr = poly([(1080, 720), (1672, 860), (1672, 890), (1080, 760)], 16) * .8 + blob(40, 600, 60, 40); s.g = np.clip(.94 + .30 * GR1, .25, 1.15)
    def __call__(s, t):
        u = t - at(34, 0); a = bend(s.a, sway(t, s.sm, 5.5, 2.1) + sway(t, s.tw, 1.8, 1.3) + sway(t, s.gr, 2.6, 1.7), 0).astype(np.float32)
        for i, (k, b, (x0, y0), (x1, y1), r, rot) in enumerate(s.FLY):
            v = u - b
            if v <= 0: continue
            q = v / 1.95; q = q * q * (3 - 2 * q) if q < .5 else .5 + (q - .5) * 1.5; x = x0 + (x1 - x0) * q + 12 * math.sin(v * 3.1 + i); y = y0 + (y1 - y0) * q + 5 * math.sin(v * 6 + i); al = ramp(v, 0, .35); R = r * (.62 + .38 * min(1, q)); B, Wg = s.bug[k]; n = int(R * 2 * K); th = rot + .12 * math.sin(v * 2.6 + i); X, Y = int(x * K), int(y * K)
            if Y < -n or X > W + n: continue
            S = B.shape[0]; o = np.zeros((2 * n, 2 * n), np.float32)
            def put(m, sx): M = cv2.getRotationMatrix2D((S / 2, S / 2), 0, 1); f = 2 * R * K / S; c, z = math.cos(th), math.sin(th); M = np.float32([[f * sx * c, -f * z, 0], [f * sx * z, f * c, 0]]); M[:, 2] = n - M[:, :2] @ np.float32([S / 2, S / 2]); return cv2.warpAffine(m, M, (2 * n, 2 * n), flags=cv2.INTER_AREA)
            for j, w in enumerate(Wg):
                beat = 40 if k != 'beetle' or j == 0 else 3
                for h in (0., .012, .024): o += .42 * put(w, .80 + .20 * math.sin((t + h) * beat + i + 1.6 * j)) if j < 2 and beat > 3 else .36 * put(w, .95 + .05 * math.sin(t * 6 + i))
            o = np.maximum(o * .95, put(B, 1.)); xa, ya = X - n, Y - n; cx0, cy0, cx1, cy1 = max(0, xa), max(0, ya), min(W, xa + 2 * n), min(H, ya + 2 * n)
            if cx1 <= cx0 or cy1 <= cy0: continue
            o = (np.clip(o[cy0 - ya:cy1 - ya, cx0 - xa:cx1 - xa], 0, 1) * s.g[cy0:cy1, cx0:cx1] * al)[..., None]; Z = a[cy0:cy1, cx0:cx1]; dk = sm(yy[cy0:cy1, cx0:cx1], 470 * K, 500 * K)[..., None]; ink = rgb(38, 32, 30) * (1 - dk) + rgb(240, 214, 178) * dk; Z[:] = Z * (1 - np.clip(o, 0, 1) * .93) + ink * np.clip(o, 0, 1) * .93          # pale chalk over the dark earth, charcoal in the sky
            if v < .7: a = dust(a, v, s.pit(x0, y0), 26, 340 + i, (92, 66, 48), (8, -70), .6, 2.)
        return a
    def pit(s, x, y): return blob(x, y, 24, 9)
# ---------------------------------------------------------------- 35. the mist lifts: a stone, a stone, nothing
class S35:
    on = at(35, -.12); BUN = [[(1206, 686), (1201, 672), (1210, 645), (1230, 624), (1262, 614), (1304, 606), (1346, 597), (1382, 592), (1414, 595)], [(1414, 595), (1438, 583), (1460, 583), (1484, 597), (1498, 621), (1510, 631), (1525, 650), (1534, 678), (1530, 693)], [(1430, 600), (1450, 597), (1465, 618), (1470, 642)], [(1398, 597), (1438, 624), (1465, 654), (1465, 696)], [(1316, 609), (1376, 618), (1424, 654), (1446, 702)], [(1270, 624), (1328, 636), (1382, 660), (1422, 691), (1434, 710)], [(1206, 686), (1218, 705), (1292, 712), (1400, 710), (1454, 700)], [(1498, 621), (1501, 648), (1490, 678), (1472, 698)]]      # the bundle of the film's first picture
    def __init__(s):
        s.a = calm(load('M35'), np.zeros((H, W), np.float32)); s.sk = sketch(s.BUN, 5.2, 35, 1.2); s.in_ = blur(poly([p for l in s.BUN[:2] for p in l] + s.BUN[6][::-1], 3), 3) * np.clip(.8 + .25 * GR1, .2, 1.1); s.gr = sm(yy, 470 * K, 560 * K) * (1 - poly([(150, 700), (170, 560), (230, 370), (290, 280), (350, 280), (430, 430), (470, 700), (440, 720), (330, 760), (190, 715)], 10)) * (1 - poly([(655, 700), (668, 520), (700, 480), (960, 480), (1000, 690), (960, 725), (830, 750), (715, 725)], 10)); s.low = sm(yy, 90 * K, 520 * K); s.back = sm(yy, 60 * K, 200 * K) * sm(520 * K - yy, 0, 170 * K); s.n = noise(351, 60); s.here = blob(1370, 640, 210, 90)
    def __call__(s, t):
        u = t - at(35, 0); w = 1 + 1.6 * s.here * ramp(u, 1.9, 2.6); a = bend(s.a, sway(t, s.gr, 2.4, 1.6) * w, 0); m, T = s.sk; q = .79 * ramp(u, 4.75, 6.75); k = np.clip(m, 0, 1) * sm(q - T, 0, .05); r = sm((u - 7.15) * 1.6 - (xx / K - 1210) / 330 * .8 - .1 * s.n, 0, .35) if u > 7 else 0.
        a = lay(a, s.in_ * ramp(u, 5.2, 6.9) * (1 - r), (240, 222, 194), .42); a = lay(a, k * (1 - r), (44, 36, 33), .88); a = dust(a, u - 7.2, m * sm(.80 - T, 0, .05), 420, 35, (60, 48, 42), (150, -46), 1.1, 1.7, .85)
        a = mist(a, s.back, t, .45); x = ease(u, [(-.2, 40), (.25, 560), (.95, 1060), (1.55, 1240), (2.15, 1900)]); f = sm(xx / K - x + 60 * s.n, -90, 190)[..., None] * .97; fog = rgb(236, 219, 192) * (1 + .018 * GR1 + .03 * s.n)[..., None]; return a * (1 - f) + fog * f
# ---------------------------------------------------------------- 36. a child in chalk, who fills in little by little; on the side of the mist, she is still dust
class S36:
    on = at(36, -.12)
    GIRL = [(782, 292), (780, 278), (792, 252), (800, 236), (816, 220), (835, 215), (858, 219), (872, 236), (880, 262), (886, 284), (878, 300), (862, 302), (868, 311), (882, 322), (900, 352), (917, 382), (913, 392), (906, 400), (912, 408), (930, 424), (930, 437), (916, 439), (904, 432), (902, 414), (894, 402), (887, 414), (876, 410), (880, 440), (886, 480), (890, 516), (880, 523), (866, 525), (864, 545), (866, 560), (874, 576), (876, 588), (842, 588), (840, 574), (848, 560), (842, 524), (828, 524), (826, 545), (822, 560), (832, 576), (832, 588), (800, 588), (797, 578), (808, 560), (805, 524), (780, 519), (784, 480), (790, 442), (784, 438), (796, 402), (786, 414), (774, 409), (772, 400), (768, 418), (754, 436), (742, 438), (736, 426), (752, 412), (760, 400), (752, 384), (768, 360), (784, 330), (800, 314), (812, 304)]
    def __init__(s):
        a = s.a = load('M36'); g = s.g = poly(s.GIRL, 1.2, 4); up = 1 - sm(yy, 562 * K, 564 * K); air = sew(a, [(640, 110, 760, 230), (900, 120, 1020, 230)], 60, 36); s.bare = mend(a, g * up, air, 14, 1 - sm(yy, 556 * K, 558 * K), .95, 13); s.bare = mend(s.bare, g * (1 - up), sides(a, 796, 878), 8, sm(yy, 565 * K, 567 * K), .9, 11)
        G = np.zeros((H, W), np.uint8); cv2.polylines(G, [np.int32(curve(s.GIRL + s.GIRL[:1], 4) * K * 16)], True, 255, 3, cv2.LINE_AA, 4); l = a @ GREY; ink = np.clip((blur(l, 5) - blur(l, .7)) / 34, 0, 1) * poly(s.GIRL, 1.) * (1 - poly([(790, 290), (800, 240), (835, 220), (870, 240), (880, 290), (860, 292), (858, 254), (812, 254), (812, 292)], 3)); hair = np.clip((blur(l, .6) - 42) / 70, 0, 1) * poly([(780, 298), (790, 250), (812, 222), (835, 215), (862, 222), (882, 262), (886, 298), (858, 300), (858, 254), (812, 254), (812, 300)], 2)
        s.ch = np.clip(np.maximum(blur(G.astype(np.float32) / 255, .6), hair * .55) * np.clip(.86 + .34 * GR1, .2, 1.1), 0, 1); s.gh = (blur(l, .5) * .62 + 8)[..., None] * rgb(1.02, 1., .97); s.gm = (poly(s.GIRL, 1.2, 0) * .80)[..., None]; an = angles(a); T = strokes(lambda x, y: np.clip((588 - y / K) / 372, 0, 1), an, n=30000, L=30, wd=8, jit=.09, seed=36); s.T = T; s.half = noise(361, 7) * 7; s.vil = ell(150, 390, 330, 190, .8); s.lit = blob(98, 390, 70, 100) + blob(427, 405, 45, 60); s.mm = poly([(1000, 600), (1150, 380), (1400, 220), (1672, 40), (1672, 941), (1250, 941), (1150, 760)], 60); s.wat = sm(yy, 800 * K, 840 * K) * sm(xx, 470 * K, 560 * K) * sm(1500 * K - xx, 0, 120 * K); s.gls = dist(832, 420, .6, 1.4)
    def __call__(s, t):
        u = t - at(36, 0); q = s.wat * 2.2 * (np.sin(yy * .11 - t * 2.1) + .5 * np.sin(yy * .05 + t * 1.4 + xx * .006)); k = sm(ramp(u, .9, 5.3) * 1.40 - s.T - .08, 0, .22); r = sm(xx / K + s.half - ease(u, [(7.0, 960), (7.9, 838), (9., 834)]), -5, 5) * ramp(u, 6.95, 7.05); f = k * (1 - r)
        full = bend(s.a, q, 0); bare = bend(s.bare, q, 0); gm = s.g[..., None]; ff = f[..., None]; ch = bare * (1 - s.gm) + s.gh * s.gm; ch = lay(ch, blur(s.ch, 5) * .5, (190, 182, 176), .30); ch = lay(ch, s.ch, (236, 226, 212), .88); a = full * (1 - gm) + (ch * (1 - ff) + full * ff) * gm; h = ramp(u, 5.55, 6.1) * (1 - .5 * ramp(u, 6.9, 7.6)); a = a * (1 + (.55 * h * s.lit + .24 * h * s.vil + .30 * h * s.g * sm(845 * K - xx, 0, 50 * K)) + (flick(t, 36) - 1) * 1.6 * s.lit)[..., None]
        a = mist(a, s.mm, t, .40); return dust(a, u - 7.32, s.ch * (xx > 845 * K), 420, 36, (232, 224, 214), (150, -30), 1.6, 2.0, .95)
# ---------------------------------------------------------------- 37. the first bath
class S37:
    on = at(37, -.12)
    def __init__(s):
        s.a = load('M37'); s.f = blob(1416, 470, 18, 50); s.lamp = dist(1416, 480); s.wat = poly([(610, 672), (680, 655), (780, 652), (900, 676), (1080, 672), (1180, 668), (1160, 684), (900, 694), (720, 692), (620, 680)], 3) * (1 - poly([(764, 676), (768, 655), (800, 648), (822, 668), (815, 680)], 2)) * (1 - poly([(880, 680), (900, 655), (950, 640), (1080, 640), (1000, 694), (900, 696)], 2)); s.st = poly([(610, 640), (590, 560), (640, 460), (650, 330), (720, 280), (745, 420), (740, 520), (745, 610), (700, 650)], 16) * sm(645 * K - yy, 0, 70 * K); s.bb = dist(900, 580); s.D = np.maximum(poly([(788, 530), (802, 530), (804, 632), (788, 632)], 2), poly([(816, 540), (836, 536), (842, 634), (822, 634)], 2)); s.clo = blob(465, 720, 60, 90)
        hole = np.maximum(poly([(789, 532), (803, 545), (803, 628), (786, 628)], 1.5), poly([(806, 572), (812, 572), (812, 598), (804, 598)], 1.5)); s.b = mend(s.a, hole, sew(s.a, [(745, 520, 785, 600), (740, 440, 770, 520)], 30, 37), 8, 1 - sm(xx, 0, 1) * 0 - poly([(770, 440), (850, 440), (850, 540), (770, 540)], 1) * 1., .95, 9)
    def __call__(s, t):
        dx, dy = fire(t, s.f, 4.5); v, w = fire(t * .45, s.st, 6.); q = s.wat * 1.9 * (np.sin(xx * .045 - t * 4.2) + .6 * np.sin(xx * .09 + t * 5.3)); a = bend(s.b, dx + v, dy + w + q) * glow(t, s.lamp, 620, 37, 2.6); o = np.zeros((H, W), np.float32)
        for i in range(26):                                                                                               # the water that falls from the cloth
            lane = i % 5; p = (t * (1.9 + .13 * (i % 4)) + i * .381) % 1; x0, y0, x1, y1 = ((822, 542, 829, 624), (830, 540, 836, 624), (826, 542, 833, 634), (793, 532, 791, 660), (800, 546, 797, 660))[lane]; e = p ** 1.7; x, y = x0 + (x1 - x0) * e, y0 + (y1 - y0) * e; l = 6 + 16 * p if lane < 3 else 3 + 5 * p; cv2.line(o, (int(x * K * 16), int(y * K * 16)), (int((x + .3) * K * 16), int(min(y + l, y1) * K * 16)), .9 if lane < 3 else .8, 3 if lane < 3 else 4, cv2.LINE_AA, 4)
        a = lay(a, blur(o, .8), (252, 226, 194), .72); o[:] = 0
        for i in range(3):
            p = (t * .9 + i / 3) % 1; cv2.ellipse(o, (int(793 * K * 16), int(664 * K * 16)), (int((5 + 42 * p) * K * 16), int((1.5 + 8 * p) * K * 16)), 0, 0, 360, float(1 - p), 2, cv2.LINE_AA, 4)
        a = lay(a, blur(o, .7) * s.wat, (255, 232, 200), .8); u = t - at(37, 0); a = blink(a, (u - 1.55) / .26, [(873, 565, 10, 9, .15), (913.5, 575.5, 11, 9, .2)], (868, 590)); return a * (1 + .20 * ramp(u, 2.5, 3.2) * np.exp(-(s.bb / (130 * K)) ** 2))[..., None]
# ---------------------------------------------------------------- 37b. the first haircut: a lock falls on the paper, the sun reaches the child
class S37b:
    on = at(37, 3.42)
    def __init__(s):
        s.a = calm(load('M37b'), np.zeros((H, W), np.float32)); s.arm = poly([(1036, 400), (1046, 402), (1075, 440), (1090, 456), (1112, 462), (1130, 470), (1150, 478), (1180, 515), (1210, 540), (1240, 530), (1240, 600), (1200, 580), (1150, 552), (1112, 556), (1095, 540), (1082, 516), (1072, 502), (1064, 482), (1066, 460), (1052, 430)], 1.4, 3); s.al = 1 - sm(xx, 1125 * K, 1262 * K); hole = np.maximum(s.arm, poly(((1036, 400), (1115, 455), (1160, 500), (1110, 560), (1062, 510)), 2, 3)) * sm(1225 * K - xx, 0, 40 * K)
        ho = hole[..., None]; s.bare = s.a * (1 - ho) + sew(s.a, [(1035, 520, 1078, 640), (1040, 590, 1120, 650)], 44, 37) * ho; s.child = blob(935, 560, 130, 250); s.pap = poly([(757, 838), (838, 807), (1052, 813), (995, 848)], 1.5)
        F = np.zeros((H, W), np.float32)                                                                                  # the window's light on the boards
        for i in range(3):
            for j in range(4): x = 250 + 112 * j - 0 * i; y = 778 + 27 * i; k = 34 * i; F = np.maximum(F, poly([(x - k, y), (x + 98 - k, y), (x + 98 - k - 30, y + 23), (x - k - 30, y + 23)], 2.5))
        s.F = F; s.fl = poly([(0, 770), (560, 770), (590, 790), (800, 790), (1060, 800), (1130, 820), (1500, 800), (1672, 790), (1672, 872), (0, 860)], 4); s.n = noise(371, 40)
        l = np.zeros((260, 120), np.float32); r = np.random.default_rng(3)
        for j in range(11): x = 60 + (j - 5) * 2.6; c = curve([(x, 20 + 4 * abs(j - 5)), (x + 12 + r.uniform(-3, 3), 80), (x + 6 + r.uniform(-4, 4), 150), (60 + (x - 60) * .3 - 8 + r.uniform(-5, 5), 225 + r.uniform(-14, 14))], 10); cv2.polylines(l, [np.int32(c * 16)], False, 1., 4, cv2.LINE_AA, 4)
        h = np.zeros((260, 120), np.float32)
        for j in (1, 4, 7, 9): x = 60 + (j - 5) * 2.6; cv2.polylines(h, [np.int32(curve([(x + 1, 34), (x + 13, 85), (x + 7, 150), (60 + (x - 60) * .3 - 6, 212)], 10) * 16)], False, 1., 2, cv2.LINE_AA, 4)
        s.hl = blur(h, .6); s.l = blur(l, .8); s.rim = np.clip(blur(l, 3.4) * 1.4, 0, 1)
    def lock(s, a, x, y, rot, size, sq=1.):
        f = size * K / 260; c, z = math.cos(rot), math.sin(rot); M = np.float32([[f * c, -f * z, 0], [f * z * sq, f * c * sq, 0]]); M[:, 2] = np.float32([x * K, y * K]) - M[:, :2] @ np.float32([60, 125]); r = cv2.warpAffine(s.rim, M, (W, H), flags=cv2.INTER_AREA); m = cv2.warpAffine(s.l, M, (W, H), flags=cv2.INTER_AREA); a = lay(a, r * (1 - s.pap), (214, 178, 140), .85); a = lay(a, m, (34, 28, 25), .97); return lay(a, cv2.warpAffine(s.hl, M, (W, H), flags=cv2.INTER_AREA), (190, 156, 122), .75)
    def __call__(s, t):
        u = t - at(37, 0); d = ramp(u, 3.55, 4.12) * (1 - ramp(u, 4.62, 5.35)); sh = np.float32([-66 * d, -28 * d]); jit = 3.2 * math.exp(-((u - 4.26) / .05) ** 2) - 2 * math.exp(-((u - 4.36) / .05) ** 2); X, Y = (sh[0] + jit) * s.al, sh[1] * s.al; m = bend(s.arm, -X * K, -Y * K)[..., None]; q = ramp(d, 0, .04); b = s.a * (1 - q) + s.bare * q; a = b * (1 - m * q) + bend(s.a, -X * K, -Y * K) * m * q
        a = blink(a, (u - 4.34) / .28, [(914, 471, 12, 10.5, 0), (962, 470, 12, 10.5, 0)], (905, 492)); v = u - 4.30
        x = ease(u, [(5.35, 0), (7.6, 1)]); front = -260 + 1500 * x; L = sm(front - xx / K - .35 * (yy / K - 800) + 22 * s.n, 0, 150) * x ** .3; a = a * (1 + L * (.13 + .30 * s.F * s.fl * (1 - s.pap) + .10 * s.fl))[..., None] + rgb(26, 15, 4) * (L * .55)[..., None]; h = ramp(u, 6.35, 7.5); a = a * (1 + .08 * h * s.child * (1 + .05 * math.sin(t * 1.4)))[..., None]
        a = a * np.minimum(1, 246 / np.maximum(a.max(2), 1))[..., None] if u > 5.3 else a                                 # the sun keeps the colour of the skin
        if v > 0: p = min(1, v / 1.25); e = p * p * (1.55 - .55 * p); sw = math.sin(v * 5.2) * (1 - p); a = s.lock(a, ease(p, [(0, 1010), (.3, 1030), (.75, 1066), (1, 985)]) + 12 * sw, 392 + (828 - 392) * e, .55 * sw + 1.45 * p, 78, 1 - .45 * ramp(p, .8, 1))
        return a
# ---------------------------------------------------------------- 38. the straw hat: the smoke draws the son who wore it, his face hidden by the hat
class S38:
    on = at(38, -.12)
    MAN = [[(795, 274), (777, 302), (767, 336), (759, 367), (749, 404), (743, 441), (735, 469)], [(875, 274), (893, 302), (903, 336), (911, 367), (921, 404), (927, 441), (935, 469)], [(735, 469), (763, 473), (795, 482)], [(935, 469), (907, 473), (875, 482)], [(771, 379), (789, 410), (796, 435), (797, 460), (795, 482)], [(899, 379), (881, 410), (874, 435), (873, 460), (875, 482)], [(769, 476), (769, 516), (761, 550), (771, 568), (785, 575), (791, 559), (789, 544), (793, 485)], [(901, 476), (901, 516), (909, 550), (899, 568), (885, 575), (879, 559), (881, 544), (877, 485)], [(796, 485), (793, 516), (789, 544)], [(874, 485), (877, 516), (881, 544)], [(789, 544), (813, 550), (835, 552)], [(881, 544), (857, 550), (835, 552)], [(791, 553), (790, 615), (787, 708)], [(879, 553), (880, 615), (883, 708)], [(831, 553), (821, 602), (817, 646), (815, 708)], [(839, 553), (849, 602), (853, 646), (855, 708)], [(870, 290), (848, 345), (818, 405), (800, 432)], [(884, 294), (862, 350), (834, 408), (818, 436)], [(806, 292), (822, 325), (834, 358)], [(796, 442), (835, 446), (874, 442)], [(796, 455), (835, 459), (874, 455)], [(822, 446), (812, 466), (802, 476)], [(846, 446), (858, 464), (868, 476)], [(830, 456), (824, 480), (822, 500)], [(840, 456), (848, 480), (852, 500)]]
    def __init__(s):
        s.a = load('M38'); s.f = blob(501, 608, 14, 42); s.lamp = dist(501, 615); old = poly([(840, 585), (832, 500), (846, 460), (896, 420), (900, 380), (935, 350), (955, 365), (940, 410), (935, 450), (900, 480), (868, 500), (884, 540), (872, 585)], 5, 2) * sm(588 * K - yy, -4, 4); s.a = mend(s.a, old, sew(s.a, [(960, 380, 1060, 600), (880, 250, 1050, 340)], 60, 38), 16, 1 - poly([(840, 580), (875, 580), (875, 720), (840, 720)], 2), .95, 9)
        m, T = sketch(s.MAN, 3.0, 38, .8); s.m = np.clip(m, 0, 1); s.T = (.92 - (yy / K - 250) / 460 * .85) + .05 * noise(381, 12); s.back = sm(705 * K - yy, 0, 6 * K) * (1 - poly([(798, 676), (912, 676), (900, 720), (808, 720)], 2)) * (1 - poly([(850, 582), (864, 582), (864, 680), (850, 680)], 1)) * (1 - ell(836, 190, 113, 113, .04)) * (1 - .85 * poly([(808, 300), (866, 300), (866, 388), (808, 388)], 4)); s.body = poly([(790, 262), (755, 400), (735, 470), (765, 560), (790, 702), (880, 702), (905, 560), (935, 470), (915, 400), (880, 262)], 20) * s.back; s.hat = ell(836, 190, 116, 116, .2)
    def __call__(s, t):
        u = t - at(38, 0); dx, dy = fire(t, s.f, 4.5); a = bend(s.a, dx, dy) * glow(t, s.lamp, 520, 38, 2.6); g = ramp(u, 1.55, 3.0); f = ramp(u, 4.35, 5.55); wv = 1.6 * np.sin(yy * .021 - t * 1.9) + 1.2 * np.sin(yy * .05 + t * 1.3); m = bend(s.m, wv + f * 26 * np.sin(yy * .018 - t * 2.2 + xx * .004), f * 60 * K) * s.back * sm(g * 1.25 - s.T, 0, .22) * (1 - f)
        n = np.clip(.55 + .32 * np.roll(FN[0], -int(t * 60) % H, 0), .1, 1); a = lay(a, s.body * n * sm(g * 1.25 - s.T, 0, .3) * (1 - f), (168, 156, 148), .30); a = lay(a, blur(m, 5), (214, 200, 188), .55); a = lay(a, m, (238, 224, 206), .80); a = a * (1 + .22 * s.hat * ramp(u, 2.3, 2.9) * (1 - .7 * f))[..., None]
        a = smokes(a, t, [(857, 580), (852, 530), (846, 470), (862, 410), (880, 350), (930, 290), (960, 210)], 1.2, .60 * (1 - .55 * g * (1 - f)), 1., 8.); return a * (1 - ramp(t, END - 1.05, END - .1))
SC = [S30, S31, S30b, S32, S34, S34b, S35, S36, S37, S37b, S38]; CUTS = [(838, 610), (305, 440), (890, 380), (460, 560), (940, 700), (315, 500), (835, 400), (900, 580), (935, 470), (835, 190)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act4')
