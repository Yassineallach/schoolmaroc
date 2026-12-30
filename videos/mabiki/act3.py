"""Mabiki, act 3 « Rendre l'enfant » (clips 24-29) in charcoal.   python3 act3.py [still t t ... | part numbers]"""
from charcoal import *
from act1 import calm, dull, glow, sew
from act2 import mend, low, sides, move, spark, mist
A, END = clock(24, 29, .5)
def at(c, s): return A[c] + s
def ease(t, ks): x, y = zip(*ks); i = int(np.clip(np.searchsorted(x, t) - 1, 0, len(x) - 2)); u = np.clip((t - x[i]) / (x[i + 1] - x[i]), 0, 1); return y[i] + (y[i + 1] - y[i]) * u * u * (3 - 2 * u)
def spot(F, x, y, r, g, ink=(255, 196, 120), sy=1.):
    """One small light, drawn only where it shines (x, y, r in picture pixels)."""
    X, Y, R = x * K, y * K, r * K; q = int(R * 5) + 3; x0, x1, y0, y1 = max(0, int(X) - q), min(W, int(X) + q), max(0, int(Y) - q), min(H, int(Y) + q)
    if x1 <= x0 or y1 <= y0 or g <= 0: return
    d = ((xx[y0:y1, x0:x1] - X) ** 2 + ((yy[y0:y1, x0:x1] - Y) / sy) ** 2) / (R * R); F[y0:y1, x0:x1] += rgb(*ink) * (g * np.exp(-d))[..., None] + rgb(255, 130, 40) * (g * .26 * np.exp(-d / 6.5))[..., None]
# ---------------------------------------------------------------- 24. six graves are lit one by one; nobody comes to the seventh place
class S24:
    on = 0.; X = (117, 343, 555, 1111, 1322, 1543); T = (.30, .62, .94, 1.62, 1.94, 2.26)
    def __init__(s):
        a = load('M24'); s.a = a; s.f = [blob(x, 638, 13, 32) for x in s.X]; s.d = [dist(x, 655) for x in s.X]; b = a
        for x in s.X: m = poly([(x - 20, 664), (x - 22, 630), (x - 12, 600), (x, 588), (x + 12, 600), (x + 22, 630), (x + 20, 664)], 3)[..., None]; b = b * (1 - m) + shift(a, 0, -78) * m
        l = (b @ GREY)[..., None] * rgb(1.04, 1., .95); s.out = l * (1 - .30 * np.exp(-(np.min(s.d, 0) / (105 * K)) ** 2))[..., None]; s.g = [np.exp(-(d / (150 * K)) ** 4) for d in s.d]; s.sm = blob(330, 560, 150, 60) * 0
        for x in s.X: s.sm = np.maximum(s.sm, poly([(x + 36, 600), (x + 34, 560), (x + 60, 500), (x + 125, 500), (x + 100, 560), (x + 52, 604)], 8))
        s.tr = np.maximum(blob(140, 170, 190, 120), blob(1430, 160, 230, 130)) + .5 * blob(450, 260, 70, 60)
    def __call__(s, t):
        M = np.zeros((H, W), np.float32); dx = sway(t, s.sm, 3.2, 1.5) + sway(t, s.tr, 1.6, 1.2); dy = 0; g = 1.
        for i in range(6):
            k = ramp(t, at(24, s.T[i]), at(24, s.T[i]) + .32); u, v = fire(t + 1.7 * i, s.f[i], 4.5); dx, dy = dx + u, dy + v; M = np.maximum(M, k * s.g[i]); g = g * ((glow(t + 2.1 * i, s.d[i], 190, i) - 1) * k + 1) * (1 + .5 * math.exp(-((t - at(24, s.T[i]) - .16) / .11) ** 2) * np.exp(-(s.d[i] / (90 * K)) ** 2))[..., None]
        M = M[..., None]; return (bend(s.out, dx, dy) * (1 - M) + bend(s.a, dx, dy) * M) * g * ramp(t, 0, .45)
# ---------------------------------------------------------------- 25. the straw parcel leaves with the current
class S25:
    on = at(25, -.12); BODY = [(1208, 553), (1209, 540), (1217, 525), (1232, 515), (1262, 513), (1264, 507), (1272, 508), (1280, 511), (1292, 509), (1297, 513), (1291, 519), (1322, 520), (1323, 514), (1334, 520), (1345, 516), (1344, 523), (1368, 526), (1379, 534), (1384, 550), (1381, 568), (1360, 571), (1300, 563), (1240, 557), (1216, 557)]
    def __init__(s):
        a = load('M25'); s.a = a; hole = ell(1322, 575, 190, 82, .35); j = sm(yy + 10 * noise(251, 14), 570 * K, 606 * K)[..., None]; fl = lambda v: v / np.maximum(blur(v, 40), 6) * 60; src = fl(shift(a, 0, -95)) * (1 - j) + fl(shift(a, 0, 62)) * j; s.bare = mend(a, hole, src, 10, None, .8, 9); s.body = poly(s.BODY, 1., 1); s.w = ell(1322, 580, 176, 72, .5) * (1 - .0 * s.body)
        s.r = np.clip(blur(a, .5) / np.maximum(blur(s.bare, 16), 8), .1, 3); fg = poly([(0, 941), (0, 440), (90, 480), (120, 560), (150, 450), (250, 340), (290, 300), (300, 235), (370, 230), (412, 300), (405, 350), (420, 450), (450, 520), (470, 460), (530, 415), (530, 340), (580, 300), (650, 305), (682, 360), (670, 430), (700, 560), (722, 660), (735, 760), (800, 700), (1000, 720), (1100, 700), (1230, 740), (1390, 800), (1500, 780), (1672, 850), (1672, 941)], 14, 8)
        s.wat = sm(yy, 352 * K, 420 * K) * (1 - fg) * sm(xx, 690 * K, 780 * K); s.near = sm(yy, 352 * K, 700 * K); s.mm = np.exp(-((yy / K - 335) / 62) ** 2) * (1 - fg); s.gr = poly([(735, 800), (800, 690), (920, 690), (1100, 720), (1300, 780), (1500, 780), (1672, 880), (1672, 941), (735, 941)], 16) * sm(900 * K - yy, 0, 160 * K); s.gl = poly([(0, 640), (0, 460), (90, 460), (118, 560), (110, 660)], 12) * sm(640 * K - yy, 0, 130 * K); s.sun = dist(1068, 225)
    def __call__(s, t):
        q = s.wat * (1.2 + 2.4 * s.near) * (np.sin(yy * (.16 - .07 * s.near) - t * 2.3) + .5 * np.sin(yy * .061 + t * 1.6 + xx * .004)); g = sway(t, s.gr, 4.2, 1.7) + sway(t, s.gl, 3.4, 1.6, 1.); a = bend(s.bare, q + g, .25 * g); u = t - at(25, 0)
        k = ease(u, [(-.2, 1.), (.0, 1.), (3.0, .80), (4.4, .44), (5.7, .20)]); bob = math.sin(t * 2.0); x, y = 1072 + (1295 - 1072) * k + 3 * k * math.sin(t * 1.1), 366 + (562 - 366) * k + 1.6 * k * bob; al = ramp(k, .17, .30)
        M = cv2.getRotationMatrix2D((1295 * K, 562 * K), 1.1 * bob + 2.5 * (1 - k), k); M[0, 2] += (x - 1295) * K; M[1, 2] += (y - 562) * K; ps = max(0., .42 / k - .42); f = lambda v: cv2.warpAffine(blur(v, ps) if ps > .15 else v, M, (W, H), flags=cv2.INTER_LINEAR, borderValue=0)
        w = (f(s.w) * al)[..., None]; a = a * (1 - w) + blur(a, 16 * max(k, .3)) * f(s.r) * w; b = (f(s.body) * al)[..., None]; a = a * (1 - b) + f(s.a) * (1 - .25 * (1 - k)) * b
        a = mist(a, s.mm, t, .42); return a * (1 + .05 * math.sin(t * .9) * np.exp(-(s.sun / (330 * K)) ** 2))[..., None]
# ---------------------------------------------------------------- 26. small lights go down the river to the other world; then only the river
class S26:
    on = at(26, -.15)
    def __init__(s):
        s.a = load('M26'); s.wat = sm(yy, 466 * K, 540 * K) * np.clip(1 - .55 * poly([(0, 380), (240, 400), (520, 482), (480, 492), (0, 512)], 6), 0, 1); s.near = sm(yy, 466 * K, 940 * K); s.mm = np.exp(-((yy / K - 438) / 40) ** 2) * np.exp(-((xx / K - 836) / 420) ** 4); s.moon = dist(833, 246); s.rd = np.maximum(poly([(0, 400), (200, 400), (260, 470), (240, 495), (0, 500)], 8), poly([(1420, 430), (1672, 400), (1672, 495), (1400, 480)], 8)) * sm(495 * K - yy, 0, 60 * K)
        r = np.random.default_rng(26); n = 34; s.b = np.sort(np.concatenate([r.uniform(-3.6, .3, 15), r.uniform(.3, 4.6, n - 15)])); side = np.where(np.arange(n) % 2, 1, -1); s.X = side * r.uniform(90, 760, n) * np.where(r.random(n) < .25, .35, 1); s.z = r.uniform(1.0, 1.55, n); s.ph = r.uniform(0, 6.3, n); o = r.permutation(n); s.off = 6.62 + 1.55 * o / n
    def __call__(s, t):
        q = s.wat * (.7 + 3.0 * s.near) * (np.sin(yy * (.20 - .13 * s.near) - t * 2.0) + .5 * np.sin(yy * .05 + t * 1.3 + xx * .005)); a = bend(s.a, q + sway(t, s.rd, 2.2, 1.4), 0); a = mist(a, s.mm, t, .34); a = a * (1 + .045 * math.sin(t * .8) * np.exp(-(s.moon / (300 * K)) ** 2))[..., None]; u = t - at(26, 0); a = a.astype(np.float32)
        for i in range(len(s.b)):
            v = u - s.b[i]
            if v <= 0: continue
            z = s.z[i] + .17 * v + .055 * v * v; k = 1 / z; x = 836 + s.X[i] * k * (1 - .35 * ramp(v, 0, 8)) + 5 * k * math.sin(t * .9 + s.ph[i]); y = 470 + 400 * k + 2.4 * k * math.sin(t * 1.7 + s.ph[i]); e = u - s.off[i]
            g = ramp(v, 0, .9) * (.86 + .14 * math.sin(t * 6.3 + s.ph[i] * 5)) * (1 - ramp(e, 0, .30)) * (1 + .5 * math.exp(-((e - .02) / .07) ** 2))
            if g <= .01: continue
            r = 2.6 + 9 * k; spot(a, x, y - r * .5, r, .95 * g)
            for j in range(1, 7): spot(a, x + 3.0 * math.sin(t * 3.1 + j * 1.9 + s.ph[i]) * k, y + r * (.35 + .72 * j), r * (1.05 - .07 * j), .20 * g * (1 - .14 * j), sy=.30)
        return a
# ---------------------------------------------------------------- 27. a light under the floor; it comes back up beside the mother
class S27:
    on = at(27, -.12); GAP = (1392, 857)
    def __init__(s):
        s.a = load('M27'); s.f = poly([(0, 470), (0, 440), (30, 425), (60, 408), (100, 415), (125, 440), (128, 466), (60, 474)], 7); s.lamp = dist(66, 455); s.br = [ell(x, y, w, h, .8) * sm(yy, (y0) * K, (y0 + 70) * K) for x, y, w, h, y0 in ((280, 650, 250, 130, 535), (712, 660, 190, 120, 550), (1040, 660, 180, 120, 545), (1385, 660, 230, 120, 565))]
        l = s.a @ GREY; dark = sm(blur(l, 9) - blur(l, 1.2), 0, 9); line = lambda p0, p1, w: np.exp(-((lambda n: ((xx - p0[0] * K) * n[0] + (yy - p0[1] * K) * n[1]) / (math.hypot(*n) * w * K))((p1[1] - p0[1], p0[0] - p1[0]))) ** 2)
        s.d = dist(*s.GAP); seam = np.maximum.reduce([line((900, 857), (1600, 857), 3.2), line((900, 881), (1600, 881), 3.) * .8, line((900, 795), (1600, 793), 3.6) * .8, line((1222, 800), (1275, 856), 2.6) * (yy > 798 * K) * (yy < 856 * K), line((1462, 884), (1515, 941), 5) * (yy > 882 * K) * .8, line((985, 800), (1000, 850), 2.6) * (yy > 798 * K) * (yy < 856 * K)])
        s.seam = bend(blur(np.float32(seam * (.25 + .75 * dark)), .8), 1.2 * noise(271, 5), 1.7 * noise(272, 7)) * np.clip(.62 + .42 * noise(273, 1.3) + .34 * noise(274, 16), .06, 1.25) * (yy > 780 * K); s.fl = sm(yy, 794 * K, 806 * K); s.p = [(1392, 857), (1450, 800), (1540, 700), (1528, 590), (1462, 520), (1418, 522)]; s.front = poly([(1240, 760), (1672, 735), (1672, 796), (1240, 796)], 3)
    def path(s, u):
        p = np.float32(s.p); q = u * (len(p) - 1); i = min(int(q), len(p) - 2); f = q - i; g = lambda j: p[np.clip(j, 0, len(p) - 1)]; return .5 * ((2 * g(i)) + (g(i + 1) - g(i - 1)) * f + (2 * g(i - 1) - 5 * g(i) + 4 * g(i + 1) - g(i + 2)) * f * f + (3 * g(i) - g(i - 1) - 3 * g(i + 1) + g(i + 2)) * f ** 3)
    def __call__(s, t):
        dx, dy = fire(t, s.f, 4.5)
        for i, m in enumerate(s.br): dy = dy + m * 3.0 * math.sin(t * (1.45 + .13 * (i % 3)) + 1.3 * i)
        a = bend(s.a, dx, dy) * glow(t, s.lamp, 520, 27, 2.6); u = t - at(27, 0); up = ramp(u, 5.72, 6.2); k = ramp(u, .9, 2.0) * (.55 + .45 * ramp(u, 3.6, 4.6)) * (1 - .92 * up) * (.90 + .10 * math.sin(t * 2.3)); R = 140 + 100 * ramp(u, 3.6, 5.0)
        w = k * np.exp(-(s.d / (R * K)) ** 2); a = a * (1 + .75 * w * s.fl)[..., None] + rgb(250, 160, 78) * (s.seam * np.minimum(1.8 * w, 1.1))[..., None]; a = a + rgb(255, 130, 44) * (blur(s.seam, 9) * w * .9)[..., None]
        v = np.clip((u - 5.72) / 1.75, 0, 1); v = v * v * (3 - 2 * v)
        if u > 5.6: x, y = s.path(v); br = 1 + .10 * math.sin(t * 2.6); a = spark(a, x, y + 1.5 * math.sin(t * 1.9), 8.5 * br, ramp(u, 5.65, 6.0) * (1 - .12 * ramp(u, 7.4, 8.2))); a = a * (1 + .42 * ramp(v, .75, 1.) * br * np.exp(-(dist(1360, 525) / (120 * K)) ** 2))[..., None]
        return a
# ---------------------------------------------------------------- 28. the shop: every drawer out of reach of three coins
class S28:
    on = at(28, -.12); COL = [(119, 222), (232, 330), (341, 434), (444, 536), (546, 633), (643, 730), (740, 827), (837, 922), (932, 1020)]; ROW = [(30, 66, 101, 138), (110, 145, 188, 207), (197, 214, 271, 279), (279, 287, 353, 351), (361, 359, 428, 425), (435, 434, 501, 498)]
    OPEN = [(5, 7, 4.72), (4, 5, 4.90), (3, 8, 5.08), (3, 1, 5.26), (2, 6, 5.44), (1, 0, 5.78), (1, 4, 5.95), (1, 7, 6.12), (0, 5, 6.29), (0, 3, 6.46), (0, 1, 6.63)]; COINS = ((944, 553), (983, 555), (962, 564)); SHUT = 7.12
    def __init__(s):
        s.a = calm(load('M28'), np.zeros((H, W), np.float32)); s.scales(); s.nor = np.maximum(poly([(1440, 60), (1506, 60), (1506, 205), (1440, 205)], 7) * sm(yy, 70 * K, 200 * K), poly([(1512, 20), (1600, 20), (1600, 185), (1512, 185)], 7) * sm(yy, 40 * K, 180 * K)); s.tre = blob(1500, 220, 90, 60) + blob(1640, 170, 60, 60); s.her = blob(70, 220, 60, 80); s.coin = sum(blob(x, y, 14, 9) for x, y in s.COINS)
    def scales(s):
        def stick(ls, w): m = np.zeros((H, W), np.uint8); [cv2.line(m, tuple(int(v * K * 16) for v in p), tuple(int(v * K * 16) for v in q), 255, int(w * K), cv2.LINE_AA, 4) for p, q in ls]; return blur(m.astype(np.float32) / 255, .8)
        bowl = lambda x0, x1, y, d: poly([(x0, y + 2), (x0 + 3, y - 5), (x0 + 12, y - 9), (x1 - 10, y - 9), (x1, y - 5), (x1 + 1, y + 2), (x1 - 8, y + d * .45), (x1 - 24, y + d * .85), ((x0 + x1) / 2, y + d), (x0 + 24, y + d * .85), (x0 + 8, y + d * .45)], .9)
        pl = np.maximum.reduce([stick([((149, 410), (149, 552)), ((148, 432), (110, 548)), ((150, 432), (187, 548))], 10), stick([((149, 410), (149, 430))], 15), bowl(97, 199, 552, 30)]); pr = np.maximum.reduce([stick([((296, 408), (297, 548)), ((296, 428), (258, 544)), ((298, 428), (337, 544))], 10), stick([((295, 408), (297, 428))], 14), bowl(247, 344, 547, 28)])
        post = poly([(206, 372), (240, 372), (240, 419), (238, 650), (207, 650), (207, 419)], .8); bm = np.maximum(stick([((150, 400), (296, 400))], 18), stick([((146, 402), (147, 402)), ((298, 399), (299, 399))], 25)); s.post = post; s.lay = [(pl * (1 - post), -1), (pr * (1 - post), 1)]; s.bm = bm
        hole = np.maximum.reduce([pl, pr, bm]) * (1 - post); x0, y0, x1, y1 = [int(v * K) for v in (80, 360, 365, 600)]; c = s.a[y0:y1, x0:x1]; m = np.uint8(cv2.dilate(hole[y0:y1, x0:x1], np.ones((3, 3), np.uint8)) > .06); q = cv2.inpaint(np.uint8(np.clip(c, 0, 255)), m, 4, cv2.INPAINT_TELEA).astype(np.float32); g = (noise(283, 1.1) * .16 + noise(284, 2.2) * .10)[y0:y1, x0:x1, None]; s.bare = s.a.copy(); h = blur(m.astype(np.float32), .8)[..., None]; s.bare[y0:y1, x0:x1] = c * (1 - h) + q * (1 + g) * h
    def weigh(s, T):
        a = s.bare
        for m, d in s.lay: M = np.float32([[1, 0, 0], [0, 1, -d * T * K]]); k = cv2.warpAffine(m, M, (W, H))[..., None]; a = a * (1 - k) + cv2.warpAffine(s.a, M, (W, H)) * k
        M = cv2.getRotationMatrix2D((223 * K, 400 * K), math.degrees(math.atan2(T, 75)), 1.); k = cv2.warpAffine(s.bm, M, (W, H))[..., None]; a = a * (1 - k) + cv2.warpAffine(s.a, M, (W, H)) * k; k = s.post[..., None]; return a * (1 - k) + s.a * k
    def cell(s, r, c):
        x0, x1 = s.COL[c]; a, b, d, e = s.ROW[r]; f = lambda p, q, x: p + (q - p) * (x - 119) / 901; return np.float32([(x0, f(a, b, x0)), (x1, f(a, b, x1)), (x1, f(d, e, x1)), (x0, f(d, e, x0))])
    def drawer(s, F, q, o, seed):
        """One drawer pulled out by o: the dark of its box, what it holds, its front nearer and lower."""
        c = q.mean(0); f = (q - c) * (1 + .085 * o) + c + np.float32([-3, 17]) * o; lo = (np.minimum(q.min(0), f.min(0)) * K - 14).astype(int); hi = (np.maximum(q.max(0), f.max(0)) * K + 24).astype(int); x0, y0 = np.maximum(lo, 0); x1, y1 = min(W, hi[0]), min(H, hi[1]); h, w = y1 - y0, x1 - x0; S = F[y0:y1, x0:x1]
        def pm(p, soft=.9): m = np.zeros((h, w), np.float32); cv2.fillPoly(m, [np.int32((p * K - (x0, y0)) * 16)], 1., cv2.LINE_AA, 4); return blur(m, soft)[..., None]
        sh = pm(f + np.float32([5, 9]) * o, 5.); S[:] = S * (1 - .55 * min(1, o * 1.5) * sh); m = pm(np.float32([q[0], q[1], f[1], f[0]]) + np.float32([(0, 0), (0, 0), (0, 4), (0, 4)])); g = CR[y0:y1, x0:x1]; S[:] = S * (1 - m) + (rgb(26, 21, 18) * g) * m; r = np.random.default_rng(seed); z = np.zeros((h, w), np.float32); wd = f[1, 0] - f[0, 0]
        for j in range(4): X = f[0, 0] + wd * (.17 + .22 * j + r.uniform(-.03, .03)); Y = f[0, 1] + (f[1, 1] - f[0, 1]) * (X - f[0, 0]) / wd + 1; cv2.ellipse(z, (int((X * K - x0) * 16), int((Y * K - y0) * 16)), (int(r.uniform(8, 11) * K * 16), int(r.uniform(6, 10) * o * K * 16)), 0, 180, 360, 1., -1, cv2.LINE_AA, 4)
        z = blur(z, .8)[..., None] * m; S[:] = S * (1 - z) + rgb(214, 188, 150) * np.clip(g, .55, 1.1) * z; M = cv2.getPerspectiveTransform((q * K).astype(np.float32), (f * K - np.float32([x0, y0])).astype(np.float32)); fr = cv2.warpPerspective(s.a, M, (w, h), flags=cv2.INTER_LINEAR); m = pm(f); S[:] = S * (1 - m) + fr * (1 + .16 * o) * m
        e = np.zeros((h, w), np.float32); cv2.polylines(e, [np.int32((f * K - (x0, y0)) * 16)], True, 1., 3, cv2.LINE_AA, 4); e = blur(e, .7)[..., None] * min(1, o * 3); S[:] = S * (1 - e) + rgb(30, 25, 22) * e
    def __call__(s, t):
        u = t - at(28, 0); T = 9.5 * ramp(u, .95, 1.75) * (1 + .5 * math.exp(-max(0, u - 1.5) * 1.6) * math.sin((u - 1.5) * 5.2) * (u > 1.5)) + .8 * math.sin(t * 1.3); dx = sway(t, s.nor, 5.5, 1.7) + sway(t, s.tre, 2., 1.4) + sway(t, s.her, 1.5, 1.3)
        a = bend(s.weigh(T), dx, 0)
        for i, (r, c, w) in enumerate(s.OPEN):
            o = ramp(u, w, w + .34) * (1 + .10 * math.sin(math.pi * np.clip((u - w - .2) / .3, 0, 1))) * (1 - np.clip((u - s.SHUT - .045 * i) / .15, 0, 1) ** 2)
            if o > .01: s.drawer(a, s.cell(r, c), o, 280 + i)
        g = ramp(u, 7.75, 8.05); a = a * (1 + .30 * g * s.coin)[..., None]; a = a.astype(np.float32)
        for j, (x, y) in enumerate(s.COINS):
            k = math.exp(-((u - 7.92 - .17 * j) / .13) ** 2)
            if k > .02:
                X, Y = (x - 6) * K, (y - 4) * K; L = 26 * k * K; v = np.exp(-(np.abs(xx - X) / L * 2.2 + np.abs(yy - Y) / 1.9)) + np.exp(-(np.abs(yy - Y) / L * 2.2 + np.abs(xx - X) / 1.9)); a = a + rgb(255, 240, 210) * (v * k)[..., None]
        return a
CR = np.clip(.95 + .28 * noise(281, 1.2), .4, 1.6)[..., None]
# ---------------------------------------------------------------- 29. she pushes the packet back
class S29:
    on = at(29, -.10); PACK = [(831, 756), (846, 750), (925, 749), (930, 755), (929, 782), (914, 798), (834, 797)]
    ARM = [(888, 752), (905, 735), (925, 712), (950, 694), (985, 690), (1010, 660), (1046, 634), (1052, 622), (1085, 592), (1110, 566), (1150, 530), (1185, 480), (1215, 436), (1260, 440), (1275, 540), (1262, 570), (1240, 620), (1215, 660), (1190, 706), (1176, 716), (1150, 712), (1100, 690), (1080, 664), (1050, 678), (1010, 704), (995, 722), (965, 742), (950, 757), (935, 752), (928, 748)]
    def __init__(s):
        s.a = load('M29'); s.f = blob(801, 508, 17, 42); s.lamp = dist(801, 520); s.k = np.maximum(poly(s.ARM, 1., 1), poly(s.PACK, 1., 1)); s.al = 1 - sm(xx, 985 * K, 1235 * K); hole = np.maximum(poly(s.ARM, 2, 4), np.maximum(poly(s.PACK, 2, 5), poly([(915, 776), (1172, 778), (1172, 802), (915, 802)], 3))) * sm(1215 * K - xx, 0, 60 * K); wall = sm(690 * K - yy, -2, 2); src = sides(s.a, 826, 1185, None) * (1 - wall[..., None]) + sew(s.a, [(930, 440, 1070, 560), (1010, 380, 1150, 480)], 48, 29) * wall[..., None]
        fl = mend(s.a, hole * (1 - wall), src, 12, (yy > 692 * K).astype(np.float32), .85, 15); s.bare = mend(fl, hole * wall, src, 12, (yy < 688 * K).astype(np.float32), .85, 15)
    def __call__(s, t):
        u = t - at(29, 0); d = 11 * ramp(u, 2.05, 2.75) + 50 * ramp(u, 3.95, 5.0); sh = d * K * s.al * (1 + .0 * xx); dx, dy = fire(t, s.f, 4.5); z = 5 * math.exp(-((u - 4.5) / .45) ** 2); dx = dx + s.f * z * np.clip((540 - yy / K) / 60, 0, 1); br = 1.4 * math.sin(t * 1.5) * (ell(1360, 520, 150, 170, .8) * (1 - s.k) + ell(290, 440, 190, 190, .8))
        g = glow(t, s.lamp, 520, 29, 2.6); lay = bend(s.a, sh, br * 0) * 1.; m = bend(s.k, sh, 0)[..., None]; a = bend(s.bare, dx, dy + br); old = bend(s.a, dx, dy + br); q = ramp(d, 0, 1.5); a = old * (1 - q) + a * q; a = a * (1 - m * q) + lay * m * q
        return a * g * (1 - ramp(t, END - 1.15, END - .1))
SC = [S24, S25, S26, S27, S28, S29]; CUTS = [(833, 700), (1080, 400), (836, 470), (1400, 540), (960, 555)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act3')
