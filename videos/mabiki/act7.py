"""Mabiki, act 7 « La maisonnée avant tout » (clips 58-66) in charcoal.   python3 act7.py [still t t ... | part numbers]"""
from charcoal import *
from act1 import calm, glow, sew
from act2 import mend, move, mist, CHALK
from act3 import ease
from act4 import curve, lay, dust, GR1
from act5 import cap, pulse
A, END = clock(58, 66, .5)
def at(c, s): return A[c] + s
def warm(a): return a * rgb(1.06, 1., .90)
Z = np.zeros((H, W), np.float32)
# ---------------------------------------------------------------- 58. the ledger: the marks of a brush, a magnifying glass, and the trace of a woman
class S58:
    on = 0.; LX, LY, LR = 1540, 396, 93
    def __init__(s):
        a, b = load('M58'), load('M58b'); pg = poly([(352, 192), (826, 192), (826, 742), (328, 742)], 2); s.lamp = dist(123, 250); s.f = blob(123, 232, 20, 56); s.n = noise(581, 70)
        ring = np.maximum(ell(1539, 398, 111, 106, .03), poly([(1540, 492), (1582, 490), (1602, 548), (1664, 716), (1668, 750), (1642, 770), (1610, 758), (1556, 560)], 1., 2)); hole = blur(cv2.dilate(ring, np.ones((25, 25), np.uint8)), 3) * sm(xx, 1396 * K, 1404 * K)
        x = (xx / K - 1385) % 285; y = np.where(yy / K < 490, yy / K + 200, yy / K); src = cv2.remap(a, np.float32(x * K), np.float32(y * K), cv2.INTER_CUBIC); s.a = mend(a, hole, src, near=sm(xx, 1388 * K, 1394 * K) * sm(yy, 90 * K, 96 * K) * sm(860 * K - yy, 0, 6 * K)); s.g = a; s.ring = np.clip(ring - ell(s.LX, s.LY, s.LR, s.LR, .03), 0, 1); s.lens = ell(s.LX, s.LY, s.LR, s.LR, .03); s.gl = np.maximum((a @ GREY) - 52, 0) * s.lens
        la, lb = blur(a, .8) @ GREY, blur(b, .8) @ GREY; d = blur(la, 30) / np.maximum(blur(lb, 30), 1); D = np.clip((la - lb * d) / np.maximum(la, 30), 0, 1) * poly([(505, 222), (760, 222), (760, 700), (490, 700)], 5) * pg; s.D = sm(D, .07, .30); s.b = np.clip(b * d[..., None], 0, 255); s.w = poly([(505, 222), (760, 222), (760, 700), (490, 700)], 9) * pg
        r = np.random.default_rng(58); s.seg = []; s.R = Z.copy(); s.RT = np.full((H, W), 9., np.float32); cols = [(x, 0) for x in range(1302, 862, -49)] + [(x, 1) for x in range(798, 360, -49)]; n = len(cols)
        for j, (x, left) in enumerate(cols):
            y, y1 = 222 + r.uniform(0, 6), (600 if x < 450 else 716) - (r.uniform(0, 190) if r.random() < .35 else r.uniform(0, 20))
            while y < y1:
                h = r.uniform(17, 31); c = np.array([x + r.normal(0, 1.5) - (.03 * (y - 220) if x < 500 else 0), y + h / 2]); T = (j + (y - 222) / 500) / n
                for q in range(r.integers(2, 5)):
                    p0 = r.uniform(-1, 1, 2) * (11, h * .42); an = r.choice([0., .25, 1.45, 2.2]) + r.normal(0, .25); L = r.uniform(5, 13); e = np.array([math.cos(an), math.sin(an)]) * L; k = r.normal(0, 3, 2); P = np.float32([p0 - e, p0 + k, p0 + e * .6 + k * .4]); w = r.choice([2, 3, 3, 4, 5])
                    if left: s.seg.append((c, curve(P, 4), w, T))
                    else: p = np.int32((curve(P, 4) + c) * K * 16); cv2.polylines(s.R, [p], False, 1., int(w), cv2.LINE_AA, 4); cv2.polylines(s.RT, [p], False, float(T), int(w) + 4, cv2.LINE_8, 4)
                y += h + r.uniform(3, 7)
        s.R = blur(s.R, .7) * np.clip(.86 + .2 * GR1, .4, 1.05); Y, X = np.nonzero(s.D > .45); i = np.sort(r.integers(0, len(X), len(s.seg))); o = np.argsort([q[0][1] for q in s.seg]); s.to = np.zeros((len(s.seg), 2)); s.to[o] = np.stack([X[i], Y[i]], 1) / K; s.dl = r.uniform(0, .38, len(s.seg)); s.ph = r.uniform(-1, 1, len(s.seg))
    def ink(s, u):
        """Every mark of the left page: written, then carried to the figure."""
        m = Z.copy(); w = ramp(u, .95, 4.55); w = (u - .95) / 3.6; g = (u - 4.80) / 1.05
        for (c, P, wd, T), to, dl, ph in zip(s.seg, s.to, s.dl, s.ph):
            if w < T: continue
            q = min(1, max(0, (g - dl) / .62)); q = q * q * (3 - 2 * q); p = c * (1 - q) + to * q; p = p + np.array([34 * ph, -22 * abs(ph)]) * math.sin(math.pi * q); cv2.polylines(m, [np.int32((P * (1 - .55 * q) + p) * K * 16)], False, float(min(1, (w - T) * 30)), max(2, int(wd * (1 - .35 * q))), cv2.LINE_AA, 4)
        return blur(m, .7) * np.clip(.86 + .2 * GR1, .4, 1.05)
    def __call__(s, t):
        u = t - at(58, 0); a = s.a; w = (u - .95) / 3.6; fin = ramp(u, 5.45, 6.05); v = ramp(u, 5.35, 6.0)
        if v > 0: k = (s.w * v)[..., None]; a = a * (1 - k) + s.b * k
        if w > 0: a = lay(a, s.R * sm(w - s.RT, 0, .02), (46, 34, 28), .80)
        if w > .5 and fin < 1: a = lay(a, s.ink(u) * (1 - fin), (46, 34, 28), .80)
        dx, dy = fire(t, s.f, 5); a = bend(a, dx, dy); x = ease(u, [(2.6, 0), (4.25, -452), (4.9, -452), (6.3, -520), (7.8, -528)]); y = ease(u, [(2.6, 0), (3.4, -16), (4.25, 10), (6.3, 26), (7.8, 27)])
        sh = move(np.maximum(s.ring, .0 * s.lens), x - 9, y + 11); a = a * (1 - .42 * blur(sh, 7) * (1 - move(s.ring, x, y)))[..., None]; l = move(s.lens, x, y)[..., None]; X, Y = (s.LX + x) * K, (s.LY + y) * K
        if x < -60: mg = cv2.remap(np.float32(a), np.float32(X + (xx - X) / 1.42), np.float32(Y + (yy - Y) / 1.42), cv2.INTER_CUBIC); a = a * (1 - l) + (mg * 1.03 + (move(s.gl, x, y) * .8)[..., None]) * l
        else: a = a * (1 - l) + np.dstack([move(s.g[..., i], x, y) for i in range(3)]) * l
        r = move(s.ring, x, y)[..., None]; a = a * (1 - r) + np.dstack([move(s.g[..., i], x, y) for i in range(3)]) * r * (1 + .25 * ramp(-x, 50, 420)); a = a * glow(t, s.lamp, 640, 58, 2.6)
        L = np.maximum(sm(2250 * ramp(t, .15, 2.1) - s.lamp + 60 * s.n, 0, 620), blob(123, 236, 46, 72) * ramp(t, .02, .35))[..., None] if t < 2.4 else 1.; return cap(PAPER * (1 - L) + a * L)
# ---------------------------------------------------------------- 59. the string of coins comes down into her palm
class S59:
    on = at(59, -.12); CY = (301, 334, 367, 400, 431, 463, 489, 518, 541, 565, 588, 619, 655); CX = 792
    HEAP = [(906, 529), (938, 527), (888, 541), (921, 539), (953, 538), (874, 554), (906, 552), (938, 551), (968, 549), (868, 568), (898, 566), (930, 565), (958, 562)]
    def __init__(s):
        a = load('M59'); s.a0 = a; h = poly([(764, 238), (824, 238), (828, 690), (824, 780), (764, 780), (762, 690)], 2) * sm(yy, 240 * K, 244 * K); s.a = mend(a, h, shift(a, -92), near=poly([(560, 250), (830, 250), (830, 860), (560, 860)], 2), c=.8); s.f = dist(60, 330); s.br = blob(1450, 430, 220, 260); s.R = int(27 * K); R = s.R; gy, gx = np.mgrid[-R:R + 1, -R:R + 1]; d = np.hypot(gx, gy); s.al = np.float32(sm(25.5 * K - d, 0, 2.)); s.al2 = np.float32(sm(22.4 * K - d, 0, 1.6)); cut = lambda y: a[int(y * K) - R:int(y * K) + R + 1, int(s.CX * K) - R:int(s.CX * K) + R + 1]; s.c = [cut(y).copy() for y in s.CY]; s.cl = cut(655).copy(); ro = cv2.warpAffine(s.cl, cv2.getRotationMatrix2D((R, R), 42, 1), (2 * R + 1, 2 * R + 1)); mk = (sm(8.5 * K - abs(gx), 0, 3) * sm(gy, 9 * K, 12 * K))[..., None]; s.cl = s.cl * (1 - mk) + ro * mk
        s.cord = poly([(780, 238), (806, 238), (806, 290), (780, 290)], 1.5) * sm(blur(a, .6) @ GREY, 40, 80); s.tas = poly([(770, 672), (818, 672), (826, 778), (764, 778)], 1.5) * sm(blur(a, .6) @ GREY, 38, 76); s.palm = blob(915, 560, 90, 46)
    def put(s, a, im, x, y, sy, p=0.):
        R = s.R; A_ = s.al * (1 - p) + s.al2 * p; M = np.float32([[1, 0, 0], [0, 1 / sy, R - R / sy]]); q = cv2.warpAffine(im, M, (2 * R + 1, 2 * R + 1), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP); m = cv2.warpAffine(A_, M, (2 * R + 1, 2 * R + 1), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
        X, Y = x * K, y * K; i, j = int(X), int(Y); F = np.float32([[1, 0, X - i], [0, 1, Y - j]]); q = cv2.warpAffine(q, F, (2 * R + 1, 2 * R + 1)); m = cv2.warpAffine(m, F, (2 * R + 1, 2 * R + 1))[..., None]; v = a[j - R:j + R + 1, i - R:i + R + 1]; v[:] = v * (1 - m) + q * m
    def __call__(s, t):
        u = t - at(59, 0); a = s.a.copy(); th = .050 * math.sin(2.9 * u + .6) * (1 - ramp(u, 1.9, 2.3)) + .03 * ramp(u, 1.9, 2.2); n = len(s.CY); P_ = []; x0, y0 = s.CX, 240
        for i, y in enumerate(s.CY):
            r = y - y0; x1, y1 = x0 + r * math.sin(th * (1 + r / 900)), y0 + r * math.cos(th); p = (u - 2.08 - .050 * (n - 1 - i)) / .50; p = min(1, max(0, p)); p = p * p * (3 - 2 * p); hx, hy = s.HEAP[n - 1 - i]; c = math.sin(math.pi * p); P_.append((x1 * (1 - p) + hx * p + 18 * c, y1 * (1 - p) + hy * p - 30 * c, p))
        q0, q1 = P_[0][2], P_[-1][2]; dx0, dy0 = P_[0][0] - s.CX, P_[0][1] - s.CY[0]
        if q0 < .98:
            k = (move(s.cord, dx0 * .6, dy0) * (1 - ramp(q0, .7, .98)))[..., None]; a = a * (1 - k) + np.dstack([move(s.a0[..., i], dx0 * .6, dy0) for i in range(3)]) * k
        k = s.tas; dx1, dy1 = P_[-1][0] - s.CX, P_[-1][1] - s.CY[-1]; M = np.float32([[1, 0, dx1 * K], [0, 1, dy1 * K]]); k = (cv2.warpAffine(k, M, (W, H)) * (1 - ramp(q1, .55, .95)))[..., None]; a = a * (1 - k) + cv2.warpAffine(s.a0, M, (W, H)) * k
        o = np.argsort([q[1] if q[2] > .5 else q[1] - 1000 for q in P_])
        for i in o:
            x, y, p = P_[i]; im = s.c[i] * (1 - ramp(p, .1, .6)) + s.cl * ramp(p, .1, .6); gl = 1 + .55 * max(0, math.sin(5.2 * u - i * .42)) ** 8 + .5 * math.exp(-((u - 3.15) / .25) ** 2); s.put(a, np.minimum(im * gl * (1 + .62 * p), 250), x, y, 1 - .52 * p, p)
        b = math.sin(t * 1.6); hit = math.exp(-max(0, u - 2.6) * 4) * (u > 2.45); return cap(bend(a, 0, 1.6 * s.br * b - 3.5 * s.palm * hit * math.sin((u - 2.45) * 16)) * glow(t, s.f, 900, 59, 2.4) * (1 + .18 * s.br * pulse(u, 3.3, .3, .6, .6, .5))[..., None])
# ---------------------------------------------------------------- 60. outside in the rain: behind them, the light goes out
class S60:
    on = at(60, -.12)
    def __init__(s):
        a = load('M60'); s.a = a; who = np.maximum(poly([(560, 330), (566, 262), (610, 262), (655, 300), (654, 345), (690, 395), (720, 520), (690, 540), (690, 600), (684, 760), (540, 760), (540, 600), (504, 520), (540, 400)], 1.5), poly([(1022, 240), (1060, 184), (1092, 184), (1124, 250), (1180, 340), (1196, 440), (1168, 560), (1145, 790), (992, 790), (994, 570), (970, 545), (968, 470), (938, 445), (976, 320), (1030, 285)], 1.5)); w = sm(blur(a, .7)[..., 0], 105, 175)
        s.pane = poly([(608, 220), (1045, 220), (1045, 652), (608, 652)], 1) * (1 - who) * w; gr = sm(yy, 788 * K, 800 * K) * (1 - poly([(570, 788), (668, 788), (668, 838), (570, 838)], 9)) * (1 - poly([(980, 788), (1160, 788), (1160, 840), (980, 840)], 9)); s.wet = gr * sm(blur(a, 1.5)[..., 0] - blur(a, 1.5)[..., 2], 30, 110); l = (a @ GREY)[..., None]; s.off = l * rgb(.40, .37, .36) * s.pane[..., None] + (.62 * l + .38 * blur(l[..., 0], 4)[..., None]) * rgb(.40, .375, .355) * s.wet[..., None] * (1 - s.pane[..., None]); s.k = np.maximum(s.pane, s.wet)[..., None]; s.off = s.off / np.maximum(s.k, .02); q = sm(a[..., 0] - a[..., 2], 22, 105) * blob(828, 560, 330, 420) * (1 - ell(608, 335, 46, 42)) * (1 - ell(1073, 255, 46, 62)); edge = blur(cv2.dilate(s.pane, np.ones((19, 19), np.uint8)), 3); q = np.maximum(q, edge * sm(a[..., 0] - a[..., 2], 15, 70) * (1 - ell(608, 335, 40, 38)) * (1 - ell(1073, 258, 40, 56))); cold = l * rgb(1.02, .98, .97); s.cold = (a * .42 + cold * .58) * .86 * (1 - .60 * q)[..., None]; s.wk = blob(828, 560, 620, 560)[..., None]; s.halo = np.exp(-(dist(830, 440, 1.25, 1.) / (330 * K)) ** 2) * (1 - s.pane)
        s.pud = gr * sm(a[..., 0], 130, 200); r = np.random.default_rng(60); s.dr = [(r.uniform(20, 1640), r.uniform(0, 1), r.uniform(.5, .8)) for _ in range(46)]; s.rp = [(x, y, r.uniform(0, 1)) for x, y in ((380, 868), (320, 874), (440, 862), (760, 890), (860, 878), (940, 892), (720, 884), (1270, 905), (1390, 890), (1340, 900))]; s.br = blob(610, 430, 90, 90) + blob(1070, 400, 90, 100); s.leaf = blob(70, 380, 110, 150) + blob(70, 690, 90, 90) + .6 * blob(1560, 330, 90, 70)
    def __call__(s, t):
        u = t - at(60, 0); L = 1 - ramp(u, 5.18, 5.42); q = pulse(u, 4.55, .15, .1, .25, 0) * .35 + pulse(u, 4.95, .1, .05, .2, 0) * .55; L = max(0, L * (1 - q) * flick(t, 60)) if u < 5.42 else 0.; k = s.k * (1 - min(1, L)); e = s.wk * (1 - min(1, L)); a = s.a * (1 - e) + s.cold * e; a = a * (1 - k) + s.off * k; a = a * (1 - s.halo * .22 * (1 - min(1, L)))[..., None]; v = (t * 260) % H
        o = np.zeros((H, W), np.float32)
        for x, y, p in s.rp: z = (t * 1.1 + p) % 1; cv2.ellipse(o, (int(x * K * 16), int(y * K * 16)), (int((4 + 30 * z) * K * 16), int((1.5 + 8 * z) * K * 16)), 0, 0, 360, (1 - z) ** 1.3, 2, cv2.LINE_AA, 4)
        for x, p, sp in s.dr:                                                                                            # the drops that leave the straw
            z = ((t / sp + p) % 1) ** 1.8; y = (190 - 0 * x) + 640 * z
            if 120 < x < 1610: cv2.line(o, (int(x * K * 16), int((y - 9 - 16 * z) * K * 16)), (int(x * K * 16), int(y * K * 16)), .75, 2, cv2.LINE_AA, 4)
        a = bend(a, sway(t, s.leaf, 3.2, 2.6) + s.pud * 2.2 * np.sin(yy * .22 - t * 6), 1.3 * s.br * math.sin(t * 1.7)); a = lay(a, blur(o, .8), (214, 200, 186), .50); return cap(fall(a, t + 3, 520, 601, 1.2, 1900, -150, (206, 198, 190), .30, streak=62))
# ---------------------------------------------------------------- 61. « souillure »: what leaves the hands, then clear water
class S61:
    on = at(61, -.12)
    def __init__(s):
        a = calm(load('M61'), Z); s.a = a; hand = poly([(360, 640), (480, 500), (745, 560), (800, 562), (900, 625), (985, 650), (985, 672), (920, 722), (820, 738), (770, 720), (690, 668)], 1.5); rim = poly([(398, 812), (470, 782), (620, 758), (800, 748), (980, 744), (1240, 750), (1300, 778), (1392, 822), (1290, 832), (1000, 838), (760, 842), (500, 838)], 3); s.w = rim * (1 - hand); s.st = np.maximum(poly([(958, 412), (990, 424), (958, 455), (932, 520), (920, 600), (918, 664), (892, 664), (900, 600), (912, 520), (932, 450)], 2.5), poly([(893, 640), (975, 640), (960, 668), (880, 670)], 3) * .6)
        s.dp = np.maximum.reduce([poly([(x - b, 730), (x + b, 730), (x + b, 802), (x - b, 802)], 2) for x, b in ((802, 9), (846, 13), (876, 8), (910, 14))]) * (1 - hand); s.dpk = s.dp * sm(blur(a, .8) @ GREY, 118, 176); s.fl = [noise(611, 5), noise(612, 11)]; s.n = [noise(613, 46), noise(614, 17), noise(615, 90)]; s.d = np.hypot((xx / K - 872) / 1., (yy / K - 796) / .215); s.mi = sm(620 * K - yy, 0, 200 * K) * sm(yy, 250 * K, 420 * K) * (1 - poly([(355, 100), (450, 100), (430, 560), (355, 560)], 4)) * (1 - poly([(745, 100), (805, 100), (845, 600), (775, 600)], 4)) * (1 - poly([(950, 430), (1000, 320), (1440, 230), (1672, 190), (1672, 941), (1440, 941), (1440, 350), (1000, 440)], 4)) * (1 - poly([(0, 150), (480, 480), (480, 640), (0, 800)], 4)) * (1 - hand) * (1 - s.st); l = (blur(a, .7) @ GREY); s.skin = hand * sm(l, 90, 150); s.palm = poly([(805, 640), (880, 622), (975, 640), (965, 672), (890, 700), (800, 700)], 12)
    def __call__(s, t):
        u = t - at(61, 0); a = s.a; out = ramp(u, 1.35, 2.2) * (1 - ramp(u, 5.55, 6.3)); g = ramp(u, 1.55, 4.9); cl = (u - 5.75) / 1.15
        q = np.roll(s.fl[0], int(t * 620) % H, 0) + .7 * np.roll(s.fl[1], int(t * 480) % H, 0); wob = s.d + 34 * s.n[0] + 16 * np.roll(s.n[1], int(t * 22) % W, 1) + 20 * np.sin(s.d * .03 - t * 1.4)
        if u > 1.3:
            k = sm(70 + 560 * g ** .8 - wob, 0, 130) * np.clip(.74 + .22 * s.n[1] + .18 * np.roll(s.n[2], -int(t * 16) % W, 1), .35, 1) * ramp(u, 1.5, 2.1)
            if cl > 0: k = k * (1 - sm(900 * cl - wob, 0, 230))
            a = lay(a, k * s.w, (38, 33, 32), .88); a = lay(a, s.dpk * out, (34, 29, 28), .9)
        rp = np.sin(s.d * .125 - t * 6.5) * np.exp(-s.d / 330); a = bend(a, s.st * 2.2 * q + s.w * 2.4 * np.sin(yy * .3 - t * 3), (s.st + s.dp) * 6 * q + s.w * 3.2 * rp); a = a * (1 + (s.st + s.dp * .8) * .16 * q + s.w * .16 * rp)[..., None]; a = mist(a, s.mi, t, .55); return np.minimum(a, 250)
# ---------------------------------------------------------------- 62. a trade: one notch, then another
class S62:
    on = at(62, -.12); N = 25
    def __init__(s):
        a = load('M62'); strip = poly([(1199, 20), (1266, 20), (1268, 790), (1199, 790)], 2.5); l = blur(a, .8) @ GREY; s.y = [42 + 30.15 * i for i in range(s.N)]; s.a = a; u = (xx / K - 1161) % 72; clean = cv2.remap(a, np.float32((1161 + np.minimum(u, 72 - u)) * K), np.float32(yy + np.where(u > 36, np.where(yy > 500, -97, 97), 0) * K), cv2.INTER_CUBIC); s.bare = mend(a, strip, clean, near=poly([(1164, 0), (1274, 0), (1276, 830), (1164, 830)], 2), c=.9); s.m = [poly([(1200, y - 15), (1260, y - 15), (1260, y + 15), (1200, y + 15)], 2) for y in s.y[::-1]]; s.t = [.55 + 4.35 * (i / (s.N - 1)) ** .60 for i in range(s.N)]; s.f = blob(1082, 672, 17, 50); s.lamp = dist(1082, 680); s.hand = blob(720, 608, 80, 42); s.hd = blob(600, 320, 120, 130); s.bo = blob(470, 480, 170, 210)
    def __call__(s, t):
        u = t - at(62, 0); K_ = Z; fl = Z; D = []
        for m, tt, y in zip(s.m, s.t, s.y[::-1]):
            if u > tt - .02: K_ = K_ + m * sm(1.25 * min(1, (u - tt + .02) / .13) - (xx / K - 1200) / 60, 0, .25); fl = fl + m * math.exp(-(u - tt) * 3.2) if u - tt < 1.6 else fl
            if 0 < u - tt < .7: D.append((u - tt, y))
        k = np.clip(K_, 0, 1)[..., None]; a = s.bare * (1 - k) + s.a * k; a = a * (1 + .95 * blur(fl, 5) if not np.isscalar(fl) else 1)[..., None]
        for v, y in D: a = dust(a, v, poly([(1206, y - 6), (1254, y - 6), (1254, y + 8), (1206, y + 8)], 1), 14, int(y), (236, 186, 126), (-46, 150), .7, 1.5, .85)
        q = max(0, math.sin(t * 2.3)) ** 2; dx, dy = fire(t, s.f, 4.5); return cap(bend(a, dx, dy - 5.5 * s.hand * q + 1.2 * s.hd * math.sin(t * 1.15) + 1.3 * s.bo * math.sin(t * 1.5)) * glow(t, s.lamp, 620, 62, 2.6))
# ---------------------------------------------------------------- 63. famine, an explanation that is wiped away
class S63:
    on = at(63, -.12)
    def __init__(s):
        a = calm(load('M63'), Z); s.a = a; who = np.maximum.reduce([poly([(345, 700), (380, 560), (430, 380), (555, 310), (570, 215), (640, 215), (695, 330), (730, 560), (760, 690), (720, 720), (430, 750)], 6), poly([(750, 690), (800, 480), (805, 370), (860, 340), (910, 380), (915, 480), (965, 620), (970, 710), (760, 710)], 6), poly([(950, 740), (975, 560), (1010, 320), (1060, 225), (1130, 225), (1150, 330), (1240, 420), (1270, 620), (1330, 705), (1210, 760)], 6), poly([(715, 705), (970, 705), (970, 835), (720, 835)], 6)]); s.fi = sm(yy, 408 * K, 440 * K) * (1 - who); s.dp = .35 + 1.1 * ((yy / K - 408) / 500).clip(0, 1); s.top = blur(s.fi * sm(900 * K - yy, 0, 160 * K), 5); s.mi = sm(yy, 372 * K, 440 * K) * sm(900 * K - yy, 0, 420 * K) * (1 - blur(cv2.dilate(who, np.ones((25, 25), np.uint8)), 7)); s.paper = sew(a, [(60, 30, 1600, 205)], 96, 63); s.paper = s.paper * (blur(a, 60).mean() * 0 + 1)
        s.T = strokes(lambda x, y: 1 - .92 * np.exp(-((x / K - 850) / 560) ** 2 - ((y / K - 560) / 330) ** 2), np.full((H, W), -.40, np.float32), n=8000, L=190, wd=34, jit=.05, seed=63); s.T = 1.02 - s.T; s.T = np.clip(s.T, 0, 2); s.T = s.T - s.T.min(); s.T = 1 - s.T / s.T.max(); s.T = (1 - s.T); s.hd = [blob(x, y, 75, 80) for x, y in ((625, 320), (858, 430), (1080, 320))]; s.tuft = [blob(598, 238, 34, 26), blob(1100, 250, 40, 30), blob(858, 362, 26, 20)]; s.dk = sm(blur(a, 1) @ GREY, 60, 150); s.n = noise(631, 50)
    def __call__(s, t):
        u = t - at(63, 0); x = ((t * 300) % (W + 1100)) - 400; g = np.exp(-((xx - x + .4 * (yy - 600) + 40 * s.n) / 260) ** 2); f = s.top * s.dp * (2.4 + 8 * g) * (np.sin(t * 2.3 + xx * .020 + yy * .005) + .7 * g); f = f + sum(2.6 * h * math.sin(t * 3.1 + i) for i, h in enumerate(s.tuft)); b = sum(1.5 * h * math.sin(t * 1.2 + 1.7 * i) for i, h in enumerate(s.hd)); a = mist(bend(s.a, f, b), s.mi, t * 1.5, .62); w = (u - 7.15) / 1.35
        if w > 0: k = sm(1.25 * w - (1 - s.T), 0, .10); e = (sm(1.25 * w - (1 - s.T), -.03, .03) * (1 - sm(1.25 * w - (1 - s.T), .03, .30))); a = a * (1 - k[..., None]) + s.paper * k[..., None]; sm_ = blur(s.a, 16); a = a * (1 - (.50 * e * k)[..., None]) + sm_ * (.50 * e * k)[..., None]
        return np.minimum(a, 250)
# ---------------------------------------------------------------- 64. the first circle of the film, in a rich house
class S64:
    on = at(64, -.12); AB = [(1160, 875), (1240, 848), (1482, 858), (1425, 896)]
    def __init__(s):
        a = load('M64'); o = blob(884, 735, 17, 13) * sm(a[..., 0] - 1.28 * a[..., 2], 0, 30); l = (a @ GREY)[..., None]; a = a * (1 - o[..., None]) + l * rgb(1.06, 1., .90) * o[..., None]; s.a = a; s.n = noise(21, 64); s.lamp = dist(1095, 690); s.f = blob(1095, 676, 16, 42); s.fl = blob(1095, 690, 46, 56); s.b = dist(805, 775, 2.1, 1.); s.who = np.maximum.reduce([poly([(0, 800), (70, 560), (300, 320), (330, 245), (400, 250), (445, 320), (440, 440), (440, 640), (490, 820)], 4), poly([(430, 700), (470, 470), (560, 380), (560, 300), (640, 290), (690, 380), (660, 470), (745, 700)], 4), poly([(800, 700), (860, 440), (850, 320), (900, 245), (980, 250), (1000, 360), (1100, 440), (1190, 700)], 4), poly([(1180, 720), (1240, 400), (1210, 290), (1265, 210), (1320, 215), (1345, 320), (1480, 380), (1672, 760)], 4)]); scr = poly([(345, 55), (1565, 40), (1565, 640), (345, 640)], 3) * (1 - s.who); s.gold = scr * sm(a[..., 0], 110, 190); s.sack = poly([(0, 40), (330, 90), (330, 330), (60, 700), (0, 700)], 6) * (1 - s.who); s.silk = s.who * sm(blur(a, .8) @ GREY, 62, 130) * sm(yy, 380 * K, 440 * K); s.ab = poly(s.AB, 2); up = poly([(1246, 848.6), (1472, 859.6), (1455, 867.2), (1226, 855.8)], .7); lo = poly([(1211, 862), (1448, 873.2), (1420, 884), (1172, 871.6)], .7); dk = rgb(21, 20, 21); s.beads = [(m[..., None], s.a * m[..., None] + dk * (1 - m[..., None]), d) for m, d in ((up, -1.), (lo, 1.))]; s.bd = blob(805, 765, 120, 50); s.abd = poly([(1125, 880), (1225, 838), (1500, 852), (1448, 912)], 7); s.cx = (xx / K - 1160 - (875 - yy / K) * 1.35)
    def __call__(s, t):
        u = t - at(64, 0); p = ramp(u, 5.9, 7.35); dx, dy = fire(t, s.f, 4.5); w = np.exp(-((s.cx - (300 * p - 20)) / 34) ** 2) * (0 < p < 1) + .0; f = sm(300 * p - 20 - s.cx, 0, 26); pic = s.a
        if p > 0:
            for m, src, d in s.beads: pic = pic * (1 - m) + bend(src, -6.5 * K * d * f, 2.9 * K * d * f) * m                # the beads slide on their rods, the bar stays
        a = bend(pic, dx, dy + 1.4 * s.bd * math.sin(t * 2.1) + 1.2 * blob(900, 330, 90, 90) * math.sin(t * 1.3)); x = -200 + 2300 * ramp(u, 2.25, 4.1); sh = np.exp(-((xx - x + .35 * yy) / 170) ** 2); x2 = -200 + 2400 * ramp(u, 3.1, 5.0); sk = np.exp(-((xx - x2 + .35 * yy) / 200) ** 2)
        a = a * glow(t, s.lamp, 620, 64) * (1 + s.gold * .46 * sh + .42 * s.silk * sk + .30 * s.sack * pulse(u, 1.95, .5, .9, 1.2, .1) + s.abd * .55 * pulse(u, 5.75, .35, 1.2, .7, .35) + s.ab * .9 * w)[..., None]
        if u < 3.2: k = ramp(u, -.1, 1.0); L = sm(118 * K * k - s.b + 14 * s.n, 0, 90) * k; L = np.maximum(L, s.fl * ramp(u, -.1, .3)); r = 90 + 1950 * ramp(u, .75, 3.0); L = np.maximum(L, sm(r - s.lamp + 70 * s.n, 0, 620) * ramp(u, .75, 1.2))[..., None]; a = PAPER * (1 - L) + a * L
        return cap(a)
def cut(a, pts):
    """The exact shape of a person inside a rough outline."""
    im = cv2.resize(a, (W // 2, H // 2), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8)[..., ::-1].copy(); o = poly(pts, .1, 12)[::2, ::2]; n = cv2.erode(poly(pts, .1)[::2, ::2], np.ones((25, 25), np.uint8)); g = np.where(o < .5, 0, 3).astype(np.uint8); g[n > .5] = 1; cv2.setRNGSeed(1); cv2.grabCut(im, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
    m = cv2.morphologyEx(np.uint8((g == 1) | (g == 3)), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); c, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); m = cv2.drawContours(m * 0, [max(c, key=cv2.contourArea)], -1, 1, -1); return blur(cv2.resize(np.float32(m), (W, H)), 2.5)
# ---------------------------------------------------------------- 65, 66. six people, then one house
class S65:
    on = at(65, -.12); MID = (0, 448, 626, 861, 1078, 1284, 1672)
    WHO = [[(300, 345), (365, 345), (385, 430), (440, 560), (425, 640), (415, 845), (265, 845), (262, 640), (232, 600), (262, 440)], [(490, 405), (555, 405), (560, 470), (615, 600), (595, 660), (590, 845), (480, 845), (465, 640), (452, 600), (480, 480)], [(705, 325), (772, 325), (775, 395), (845, 560), (815, 640), (800, 850), (682, 850), (662, 640), (638, 560), (690, 400)], [(925, 360), (995, 360), (1000, 440), (1045, 600), (1025, 645), (1020, 848), (910, 848), (895, 640), (878, 590), (920, 450)], [(1150, 445), (1218, 445), (1222, 520), (1258, 630), (1235, 690), (1235, 848), (1140, 848), (1128, 680), (1110, 640), (1150, 520)], [(1340, 512), (1412, 512), (1412, 580), (1436, 690), (1420, 725), (1420, 845), (1335, 845), (1325, 720), (1310, 690), (1345, 590)]]
    def __init__(s):
        a, b = load('M65'), load('M65b'); s.a, s.b = a, bend(b, -.6 * K, -.2 * K); s.p = [cut(a, v) for v in s.WHO]; s.q = [blur(cv2.dilate((m > .25).astype(np.float32), cv2.getStructuringElement(2, (41, 41))), 4) for m in s.p]; wd = (16 + 130 * sm(yy, 735 * K, 765 * K)) * K; edge = lambda x: sm(xx - x * K + .5 * (wd - 16 * K), -wd, wd) if 0 < x < 1672 else np.full((H, W), float(x <= 0), np.float32); s.col = [1 - edge(r) for r in s.MID[1:]]; s.T = strokes(lambda x, y: .9 * np.clip((y / K - 320) / 540, 0, 1), np.full((H, W), -.62, np.float32), n=9000, L=120, wd=26, jit=.04, seed=65)
        win = poly([(140, 290), (1530, 290), (1530, 578), (140, 578)], 1); s.win = win * sm(s.b[..., 0] - s.b[..., 2], 30, 80); s.win = np.maximum(s.win, win * .35); gr = sm(yy, 742 * K, 775 * K); s.lit = np.maximum(s.win, .85 * gr * sm(s.b[..., 0] - s.b[..., 2], 20, 70)); s.lg = blur(win, 60); s.roof = poly([(285, 42), (1362, 42), (1672, 262), (0, 262)], 6); s.leaf = blob(60, 90, 120, 90) + blob(1630, 480, 70, 90) + blob(1640, 620, 70, 90) + blob(1560, 750, 90, 50); s.br = [blob(x, y, 70, 70) for x, y in ((340, 480), (535, 520), (742, 460), (960, 500), (1185, 570), (1375, 630))]; s.n = noise(651, 40)
    def __call__(s, t):
        u = t - at(65, 0); v = t - at(66, 0); W_ = (.55, 1.0) ; w = [2.15, 2.6, 3.05, 3.5, .45, .80]; g = sum(m * pulse(u, q, .25, .55, 1.1, .12) for m, q in zip(s.p, w)); y = 300 - 330 * ramp(u, 5.0, 6.9); rf = s.roof * np.exp(-((yy / K - y + 12 * s.n) / 70) ** 2); a = bend(s.a, 0, sum(1.3 * m * math.sin(t * 1.5 + .8 * i) for i, m in enumerate(s.br))) * (1 + .42 * g + .62 * rf)[..., None]
        if v > .15:
            L = .55 + .45 * ramp(v, 2.15, 2.6) + .10 * pulse(v, 2.3, .3, .4, 1., 0); L *= flick(t, 65) ** .6; b = s.b * (1 - s.lit * (1 - L))[..., None] + (s.lg * 20 * max(0, L - .5))[..., None] * rgb(1., .55, .2)
            for i in range(6):                                                                                          # one after another: rubbed out outside, lit inside
                e = v - .22 - .285 * i
                if e <= 0: break
                w = s.T * .42; k = sm(e - w, 0, .05); o = s.q[i]; m = (s.col[i] * (1 - sum(s.q)).clip(0, 1) * ramp(e, .04, .5) + o * k)[..., None]; a = a * (1 - m) + b * m; d = (o * sm(e - w, -.05, 0) * (1 - sm(e - w, .02, .16)))[..., None] * .42; a = a * (1 - d) + rgb(206, 176, 146) * CHALK * d
        return cap(bend(a, sway(t, s.leaf, 3., 1.5), 0)) * (1 - ramp(t, END - .95, END - .08))
SC = [S58, S59, S60, S61, S62, S63, S64, S65]; CUTS = [(790, 300), (830, 440), (900, 650), (1082, 680), (850, 560), (1095, 690), (836, 440)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act7')
