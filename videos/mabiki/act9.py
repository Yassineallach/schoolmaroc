"""Mabiki, act 9 « Le retournement » (clips 81-87) in charcoal.   python3 act9.py [still t t ... | part numbers]"""
from charcoal import *
from act1 import calm, dull, glow, green, sew
from act2 import mend, draw, mist, CHALK, FOG
from act3 import ease
from act4 import lay, dust, curve
from act5 import cap, pulse, Flame
A, END = clock(81, 87, .5); END += 2.6
def at(c, s): return A[c] + s
Z = np.zeros((H, W), np.float32)
def page(q, u, v):
    """A point of a page lying in perspective: q = back left, back right, front right, front left."""
    M = cv2.getPerspectiveTransform(np.float32([(0, 0), (1, 0), (1, 1), (0, 1)]), np.float32(q)); p = M @ np.array([u, v, 1.]); return p[0] / p[2], p[1] / p[2]
def column(q, u, v0, v1, seed, w=.030):
    """One column of brushed signs, too small to be read: where the ink is, and the moment (0..1) each point is written."""
    r = np.random.default_rng(seed); m, T = np.zeros((H, W), np.float32), np.full((H, W), 9., np.float32); n = 7
    for i in range(n):
        if r.uniform() < .08: continue
        a, b = (i + .12) / n, (i + .86) / n
        for j in range(4):
            e, f = sorted(r.uniform(a, b, 2)); du = r.uniform(-w, w, 2) * .5; p0, p1 = [page(q, u + d, v0 + (v1 - v0) * z) for d, z in zip(du, (e, f))]; P0, P1 = [(int(x * K * 16), int(y * K * 16)) for x, y in (p0, p1)]; cv2.line(m, P0, P1, float(r.uniform(.7, 1.)), int(r.integers(2, 4)), cv2.LINE_AA, 4); cv2.line(T, P0, P1, float(a), 9, 8, 4)
    return blur(m, .7).clip(0, 1), T
def date1850(cx, cy, size=150):
    """1850 written with a brush (the lettering has no figures): strokes that swell and thin out."""
    o = np.zeros((H, W), np.float32); h = size * K; X = cx * K - 1.02 * h; G = [(0., [[(.00, .26), (.10, .18), (.19, .03), (.18, .35), (.17, .70), (.19, 1.)]]), (.44, [[(.40, .10), (.24, .02), (.07, .12), (.10, .32), (.28, .48), (.41, .68), (.36, .92), (.18, 1.), (.03, .86), (.07, .64), (.26, .46), (.39, .28), (.41, .12)]]), (1.02, [[(.12, .05), (.10, .24), (.07, .46), (.22, .40), (.38, .52), (.39, .78), (.24, .97), (.03, .93)], [(.11, .06), (.25, .07), (.42, .01)]]), (1.58, [[(.30, .03), (.13, .12), (.04, .40), (.07, .76), (.22, .99), (.38, .84), (.43, .48), (.38, .16), (.24, .01)]])]
    for gx, L in G:
        for j, l in enumerate(L):
            c = curve(l, 24); n = len(c); z = np.linspace(0, 1, n); w = (.052 + .030 * np.sin(z * 7.3 + gx * 5 + j)) * h * np.clip(np.minimum(z * 14, (1 - z) * 7), .28, 1)
            for (a, b), r in zip(c, w): cv2.circle(o, (int((X + (gx + a) * h) * 16), int((cy * K - h / 2 + b * h) * 16)), int(r * 16), 1., -1, cv2.LINE_AA, 4)
    dry = cv2.GaussianBlur(np.random.default_rng(92).standard_normal((H, W)).astype(np.float32), (0, 0), sigmaX=1.1, sigmaY=16); dry = dry / dry.std(); o = np.clip(blur(o, 1.1) * 1.3 + .05 * noise(91, 1.5) * (blur(o, 2) > .1), 0, 1) * (1 - .75 * sm(dry, 1.1, 2.0)); return o * np.clip(.86 + .16 * noise(23, 1.1), .35, 1), int(X), int(2.04 * h)
# ---------------------------------------------------------------- 81. wind, sun, and a child held up against the sky
class S81:
    on = 0.
    def __init__(s):
        s.a = calm(load('M81'), Z); up = sm(820 * K - yy, 0, 110 * K); who = np.maximum(poly([(520, 420), (700, 330), (850, 430), (770, 520), (805, 640), (800, 700), (865, 805), (840, 880), (560, 880), (555, 800), (585, 690), (580, 640), (540, 560)], 5, 5), poly([(1075, 520), (1100, 470), (1300, 440), (1350, 540), (1365, 700), (1425, 820), (1430, 900), (1160, 900), (1135, 820), (1170, 740), (1080, 620)], 5, 5)) * up
        s.g = blur(sm(yy, 555 * K, 660 * K) * (1 - who), 4); s.dp = .3 + ((yy / K - 560) / 380).clip(0, 1); s.n = noise(811, 60); s.nn = noise(812, 70); s.up = np.maximum(poly([(620, 10), (1060, 10), (1060, 400), (900, 440), (850, 300), (800, 320), (740, 300), (620, 240)], 34), 0); s.hair = blob(450, 325, 46, 50); s.hand = blob(1035, 410, 60, 60); s.hd = [blob(560, 300, 120, 100), blob(1290, 360, 120, 110)]; s.leg = blob(960, 340, 80, 80)
        r = np.random.default_rng(81); s.seed = [(r.uniform(-.1, 1.), r.uniform(.04, .62), r.uniform(.7, 1.35), r.uniform(0, 6.3)) for _ in range(20)]; s.sun = dist(1250, -120)
    def __call__(s, t):
        u = t - at(81, 0); x = ((t * 420) % (W + 1300)) - 450; g = np.exp(-((xx - x + .5 * (yy - 700) + 50 * s.n) / 300) ** 2); f = s.g * s.dp * (2.6 + 10 * g) * (np.sin(t * 2.4 + xx * .018 + yy * .006) + .8 * g); lift = 7 * math.sin(u * 1.9 - .6) + 15 * (ramp(u, 2.75, 3.35) - ramp(u, 4.1, 5.0))
        dx = -f + 3.2 * s.hair * math.sin(t * 4.1) + 3.5 * s.leg * math.sin(t * 3.0); dy = -.12 * f + s.up * lift + 4 * s.hand * math.sin(u * 1.9 - .2) + sum(1.5 * h * math.sin(t * 1.3 + i) for i, h in enumerate(s.hd)); a = bend(s.a, dx, dy); l = ramp(u, 2.6, 3.9); e = np.exp(-(s.sun / 1500) ** 2)
        a = a * (rgb(.84, .85, .88) * (1 - l) + rgb(1.02, 1.005, .96) * l); a = a * (1 + .10 * l * e)[..., None]; o = np.zeros((H, W), np.float32)
        for px, py, z, ph in s.seed:
            X = ((px + u * .115 * z + .1) % 1.2 - .1) * W; Y = (py + .035 * math.sin(u * .9 + ph) - .012 * u) * H; th = .5 + .35 * math.sin(u * 1.3 + ph); q = lambda r_, b: (int((X + r_ * z * math.sin(b)) * 16), int((Y - r_ * z * math.cos(b)) * 16)); c0 = q(0, 0); cv2.line(o, c0, q(-17, th), .85, 1, cv2.LINE_AA, 4); cv2.circle(o, q(-18, th), int(1.7 * z * 16), .95, -1, cv2.LINE_AA, 4)
            for j in range(-4, 5): cv2.line(o, c0, q(11 - abs(j) * .4, th + j * .30), .7, 1, cv2.LINE_AA, 4)
        a = lay(a, blur(o, .6), (70, 58, 50), .8)
        if t < 1.5: L = sm(2300 * ramp(t, .05, 1.3) - dist(800, 150) + 90 * s.nn, 0, 620)[..., None]; a = PAPER * (1 - L) + a * L
        return a * np.minimum(1, 251 / np.maximum(a.max(2), 1))[..., None]
# ---------------------------------------------------------------- 82. he writes; the pinwheel stops
class S82:
    on = at(82, -.12); C = (1429.5, 399.); W0, W1 = 3.0, 4.35
    def __init__(s):
        a = load('M82'); s.lamp = dist(1018, 610); s.f = blob(1018, 596, 20, 52); d = dist(*s.C) / K; l = blur(a, 1.2) @ GREY; st = poly([(1432, 436), (1443, 436), (1446, 520), (1434, 520)], 1.)
        big = cv2.morphologyEx(np.uint8((l > 58) & (d < 124)), cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)); big = cv2.morphologyEx(big, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)).astype(np.float32) * (1 - (st > .3)); big = np.maximum(big, d < 17); s.m = blur(big, 1.1)[..., None]; hole = blur(cv2.dilate(big, np.ones((15, 15), np.uint8)), 2.); b = mend(a, hole, shift(a, -250, -60), s=14, c=.9); k = (poly([(1431.5, 404), (1437.5, 404), (1443, 492), (1436, 492)], .9))[..., None]; s.b = b * (1 - k) + shift(a, 3, 84) * k; s.a = a
        q = [(486, 662), (624, 659), (694, 683), (556, 689)]; s.col = []; tip = poly([(590, 590), (618, 590), (637, 668), (628, 670), (610, 640)], 1.2)
        for i in range(10): m, T = column(q, .07 + .092 * i, .95, .10, 820 + i, .05); s.col.append((m * (1 - tip), T))
        s.hand = poly([(420, 520), (520, 480), (600, 500), (640, 670), (600, 640), (540, 610), (430, 600)], 16); s.hd = blob(720, 270, 130, 130); s.br = blob(600, 420, 240, 200); s.w = blob(1350, 765, 230, 120) + .8 * blob(1430, 400, 130, 130); s.n = noise(822, 1.5)
    def angle(s, u):
        o = 4.6; w0, w1 = s.W0, s.W1
        if u < w0: return -(o * (w0 - u) + o * (w1 - w0) / 2)
        if u < w1: return -o * (w1 - u) ** 2 / (2 * (w1 - w0))
        return .10 * math.exp(-2.6 * (u - w1)) * math.sin(5 * (u - w1))
    def __call__(s, t):
        u = t - at(82, 0); th = s.angle(u); c, q = math.cos(th), math.sin(th); X, Y = P(*s.C); F = np.float32([[c, -q, X - c * X + q * Y], [q, c, Y - q * X - c * Y]]); m = cv2.warpAffine(s.m, F, (W, H))[..., None]; a = s.b * (1 - m) + cv2.warpAffine(s.a, F, (W, H)) * m; o = Z
        for i, (k, T) in enumerate(s.col): w = (.35 + .85 * (i - 7)) if i > 6 else -9; o = np.maximum(o, k * sm(u - w - .72 * T, 0, .07)) if u > w else o
        a = lay(a, o, (44, 33, 27), .88); wr = ramp(u, .2, .5) * (1 - ramp(u, 2.75, 3.1)); dx, dy = fire(t, s.f, 4.5); sad = 5 * ramp(u, 3.3, 5.0); a = bend(a, dx + wr * s.hand * 2.4 * math.sin(t * 13), dy - s.hand * (wr * (2.2 * math.sin(t * 9.4) - 1)) + s.br * 1.4 * math.sin(t * 1.2) - s.hd * sad)
        return cap(a * glow(t, s.lamp, 820, 82, 2.3))
# ---------------------------------------------------------------- 82b. the lamp burns down; behind the paper, the day comes
class S82b:
    on = at(82, 4.72); VX = [(72, 183), (194, 308), (319, 434), (461, 574), (586, 697), (707, 811), (849, 967), (979, 1093), (1105, 1224), (1251, 1370), (1382, 1494), (1505, 1612)]; VY = [(53, 143), (154, 242), (253, 343), (354, 446)]
    def __init__(s):
        a = load('M82b'); s.fl = Flame(a, 1266, 768, 26, 102); m = np.zeros((H, W), np.float32)
        for x0, x1 in s.VX:
            for y0, y1 in s.VY: cv2.rectangle(m, (int(x0 * K), int(y0 * K)), (int(x1 * K), int(y1 * K)), 1., -1)
        mo = np.maximum.reduce([ell(565, 280, 40, 32, .12), poly([(545, 400), (532, 370), (538, 330), (556, 300), (590, 272), (630, 263), (680, 270), (718, 296), (738, 328), (742, 360), (734, 392), (716, 415), (690, 440), (670, 462), (560, 480)], 1.5), poly([(300, 530), (330, 480), (390, 420), (470, 392), (502, 380), (514, 360), (545, 372), (600, 420), (600, 540)], 1.5)]); fa = np.maximum.reduce([ell(1099, 171, 42, 24, .12), poly([(1066, 192), (1075, 176), (1130, 180), (1128, 200)], 1.5), poly([(966, 300), (966, 262), (980, 228), (1005, 205), (1040, 190), (1090, 186), (1125, 200), (1146, 228), (1150, 266), (1168, 265), (1186, 263), (1200, 277), (1222, 285), (1260, 291), (1290, 303), (1315, 319), (1340, 346), (1365, 377), (1385, 406), (1410, 440), (1432, 458), (1450, 490), (1030, 490), (1030, 420), (1040, 398), (1015, 380), (1000, 350), (985, 330), (972, 318)], 1.5)])
        s.who = np.maximum(mo, fa); s.m = blur(m, 1.2) * (1 - s.who); s.a = a; g = (a @ GREY); s.tx = np.clip(1 + .30 * (g - blur(g, 12)) / 16, .72, 1.25)[..., None]; s.lamp = dist(1266, 730); s.f = blob(1266, 720, 22, 52); s.hd = [blob(650, 360, 110, 110), blob(1060, 290, 110, 130)]; s.ba = blob(815, 690, 90, 60) + blob(900, 820, 300, 90); s.hn = blob(810, 628, 90, 34); s.n = noise(823, 90)
        s.fr = (1 - s.m) * sm(470 * K - yy, 0, 30) * (1 - s.who); e = blur(s.m, 26); s.rim = e * (1 - s.m); s.low = sm(yy, 560 * K, 941 * K); s.pool = blob(820, 760, 560, 260)
    def __call__(s, t):
        u = t - at(82, 4.9); k = ramp(u, .55, 3.55); z = 1 - .55 * ramp(u, .2, 3.4); a = s.fl(z); dx, dy = fire(t, s.f, 4.5 * z); a = bend(a, dx, dy + sum(1.5 * h * math.sin(t * 1.25 + 2 * i) for i, h in enumerate(s.hd)) + 2.2 * s.ba * math.sin(t * 1.9)); a = a * glow(t, s.lamp, 700, 83, 2.6); a = a * (1 - .30 * (1 - z) * np.exp(-(s.lamp / 620) ** 2))[..., None]
        v = sm(1.55 * k - .55 * (1 - yy / K / 446).clip(0, 1) + .06 * s.n * (1 - k), 0, 1); cold, day = rgb(70, 82, 104), rgb(214, 212, 204); c = cold * (1 - k) + day * k; w = (s.m * v)[..., None]; a = a * (1 - w) + c * s.tx * w
        a = a * (1 + k * (.55 * s.rim + .62 * s.pool + .22 * s.low))[..., None]; a = a + rgb(150, 160, 176) * (k * .085 * (s.rim * 1.2 + s.pool))[..., None]; return cap(a)
# ---------------------------------------------------------------- 83, 84. the plain at dusk: the smoke stops above one house, then another
class S83:
    on = at(83, -.12); ROOFS = [(1088, 507), (832, 459), (1420, 491), (637, 460), (1045, 421), (1232, 451), (1592, 505), (1446, 441)]
    STOP = [at(84, 3.95), at(84, 1.7), 99, at(84, 4.25), at(84, 2.35), 99, at(84, 3.55), 99]
    def __init__(s):
        import act1; q = act1.S2(); s.a = q.sky; s.sund = dist(-200, 260); s.w = chalk_word('Edo', 215, 800, 150); s.n = noise(831, 34); s.pl = q.pl; s.wind = q.wind; s.up = sm(440 * K - yy, 0, 300 * K); r = s.a[..., 0] - s.a[..., 2]; s.wa = blob(1140, 712, 60, 40)
    def __call__(s, t):
        u = t - at(83, 0); k = ramp(u, .2, 7.6); q = sway(t, s.wind, 3.0); a = bend(s.a, q, .4 * q); warm = np.exp(-(s.sund / (1500 - 500 * k)) ** 2)[..., None]; a = a * (rgb(.86, .80, .74) * (1 - k) + rgb(.56, .57, .64) * k + warm * rgb(.20, .10, -.02) * (1 - .35 * k))
        for i, (x, y0) in enumerate(s.ROOFS):
            x0, yb = P(x, y0); h = 215. * K; z1 = s.STOP[i]; v = max(0., t - z1); base = (115 * v ** .9) * K; Y0, Y1, X0, X1 = int(yb - h - 40), int(yb + 4), int(x0 - 60), min(W, int(x0 + 150)); Y0 = max(0, Y0)
            if base > h: continue
            gx, gy = xx[Y0:Y1, X0:X1], yb - yy[Y0:Y1, X0:X1]; z = np.clip(gy / (220 * K), 0, 1); c = x0 + 46 * z ** 1.3 * K + (4 + 20 * z) * np.sin(gy * .022 - t * 1.5 + i); wd = 8 + 34 * z; r = int(t * 62 + 97 * i) % H; n = np.roll(s.pl[i % 2], -r, 0)[Y0:Y1, X0:X1]
            m = np.exp(-((gx - c) / wd) ** 2) * np.clip(.72 + .34 * n, 0, 1) * sm(h - gy, 0, 60) * sm(gy - base, 0, 6 + 46 * min(1, v)) * (1 - .62 * z) * (1 - ramp(v, .5, 1.7)); m = m[..., None]; b = a[Y0:Y1, X0:X1]; b[:] = b * (1 - m) + rgb(240, 226, 206) * m
        return write(a, s.w, s.n, ramp(t, at(83, 1.62), at(83, 2.4)), 1., INK)
# ---------------------------------------------------------------- 84. names go out of the register
class S84:
    on = at(84, 4.68)
    def __init__(s):
        a = load('M84'); s.a = a; L, R = [(456, 707), (668, 708), (693, 748), (402, 752)], [(694, 706), (902, 706), (960, 750), (716, 748)]; fin = poly([(520, 600), (590, 640), (616, 716), (604, 722), (592, 716), (570, 704), (530, 704)], 1.2, 2); s.c = []
        for i, (q, u) in enumerate([(L, .07 + .078 * j) for j in range(12)] + [(R, .07 + .078 * j) for j in range(12)]): m, _ = column(q, u, .08, .93, 840 + i, .040); s.c.append(m * (1 - fin))
        o = [4, 17, 9, 21, 1, 13, 7, 19, 11, 15, 5, 23, 2, 18]; s.when = {c: 1.25 + .125 * i for i, c in enumerate(o)}; s.lamp = dist(268, 600); s.f = blob(268, 590, 20, 52); out = poly([(1238, 52), (1648, 52), (1648, 730), (1330, 735), (1238, 470)], 3); s.g = out * sm(yy, 430 * K, 520 * K) * (1 - poly([(1236, 360), (1640, 360), (1640, 462), (1236, 462)], 3)); s.sky = out * sm(250 * K - yy, 0, 40 * K) * (1 - poly([(1500, 170), (1660, 170), (1660, 340), (1500, 340)], 8)); s.hd = [blob(620, 300, 110, 120), blob(990, 300, 110, 120)]; s.fi = poly([(470, 590), (560, 610), (622, 724), (560, 712), (510, 690)], 12)
        s.eye = ell(690, 728, 330, 60, .5)
    def __call__(s, t):
        u = t - at(84, 4.78); o, e = Z, Z
        for i, m in enumerate(s.c):
            w = s.when.get(i, 99)
            if u < w + .3: o = np.maximum(o, m * (1 - ramp(u, w, w + .28)))
            if 0 < u - w < .5: e = np.maximum(e, blur(m, 4) * 1.5 * math.sin(math.pi * (u - w) / .5))
        a = lay(s.a, o, (40, 30, 26), .9); a = lay(a, e, (226, 196, 160), .55); x = ((t * 330) % 900) + 1100; g = np.exp(-((xx / K - x) / 120) ** 2); dx, dy = fire(t, s.f, 4.5); tap = 3.5 * max(0, math.sin(u * 5.2)) * (1 - ramp(u, 1.0, 1.3)); a = bend(a, dx - s.g * (1.6 + 5 * g) * (np.sin(t * 2.4 + xx * .03) + .6 * g) - 9 * s.sky * math.sin(t * .35), dy + s.fi * tap + sum(1.5 * h * math.sin(t * 1.2 + 2 * i) for i, h in enumerate(s.hd)))
        return cap(a * glow(t, s.lamp, 900, 84, 2.2) * (1 + .10 * s.eye * ramp(u, .9, 1.4))[..., None])
# ---------------------------------------------------------------- 85. the painted shadow grows horns
class S85:
    on = at(85, -.12)
    def __init__(s):
        a, b = load('M85'), load('M85b'); g = lambda v: blur(cv2.resize(v @ GREY, (W // 2, H // 2), interpolation=cv2.INTER_AREA), 2.) / 255; msk = np.uint8(poly([(930, 170), (1340, 170), (1340, 690), (930, 690)], 0.1)[::2, ::2] < .5); M = np.float32([[1, 0, 0], [0, 1, -6]]); _, M = cv2.findTransformECC(g(a), g(b), M, cv2.MOTION_AFFINE, (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 80, 1e-5), msk, 5); M[:, 2] *= 2; b = cv2.warpAffine(b, M, (W, H), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REFLECT)
        s.m = poly([(972, 193), (1322, 193), (1322, 655), (948, 655), (950, 640), (1000, 575), (1012, 500), (1012, 362), (1009, 338), (972, 300)], 4); pa = s.m * (((a @ GREY) > 125) & ((b @ GREY) > 125)); pa = blur(pa, 30) + 1e-3; f = blur(a * s.m[..., None] * ((a @ GREY) > 125)[..., None] * ((b @ GREY) > 125)[..., None], 30) / blur(b * s.m[..., None] * ((a @ GREY) > 125)[..., None] * ((b @ GREY) > 125)[..., None] + .02, 30); s.b = b * np.clip(f, .8, 1.25); s.a = a
        an = np.full((H, W), 1.35, np.float32); s.T = strokes(lambda x, y: (655 - y / K).clip(0, 470) / 462 * .95 + .16 * sm(230 * K - y, 0, 40 * K), an, n=12000, L=64, wd=15, jit=.035, seed=85); s.lamp = dist(1443, 575); s.f = blob(1443, 565, 18, 48); s.vi = sm(yy, 640 * K, 730 * K); s.hd = [blob(85, 720, 110, 120), blob(375, 740, 110, 120), blob(718, 800, 100, 110), blob(957, 860, 80, 90), blob(1135, 760, 110, 130), blob(1410, 840, 100, 130), blob(1580, 760, 100, 120)]; s.pr = blob(360, 240, 110, 130); s.tab = poly([(560, 185), (1335, 185), (1335, 690), (560, 690)], 10); s.sh = s.m
    def __call__(s, t):
        u = t - at(85, 0); near = ramp(u, .0, 1.5); a = s.a; w = (u - 2.35) / 1.15
        if w > 0: k = (s.m * sm(w * 1.15 - s.T, 0, .08)); e = s.m * sm(w * 1.15 - s.T, -.03, .02) * (1 - sm(w * 1.15 - s.T, .02, .14)); a = a * (1 - k[..., None]) + s.b * k[..., None]; a = lay(a, e, (40, 30, 26), .34)
        dx, dy = fire(t, s.f, 5 + 4 * pulse(u, 2.4, .3, .8, .8, 0)); sh = 7 * (ramp(u, 2.95, 3.2) - .65 * ramp(u, 3.5, 4.4)); a = bend(a, dx + 1.6 * s.sh * math.sin(t * 2.1) * ramp(u, 3.5, 3.8), dy + sum((1.4 * math.sin(t * 1.3 + 1.7 * i) - sh) * h for i, h in enumerate(s.hd)) + 1.3 * s.pr * math.sin(t * 1.2)); r = 360 + 1100 * near; L = (.62 + .38 * near) * (.62 + .38 * np.exp(-(s.lamp / (r * K)) ** 2)) / (.62 + .38 * np.exp(-(s.lamp / (1460 * K)) ** 2)); return cap(a * L[..., None] * glow(t, s.lamp, 900, 85, 2.2))
# ---------------------------------------------------------------- 86. two children, then three, four, five
class S86:
    on = at(86, -.12)
    def __init__(s):
        a = calm(load('M86'), Z); s.a = a; X, Y = xx / K, yy / K; px = lambda x0, y0, x1, y1: a[int(y0 * K):int(y1 * K), int(x0 * K):int(x1 * K)].reshape(-1, 3).mean(0)
        lit, shade = px(1160, 330, 1280, 470), px(880, 110, 1020, 190); l1 = sm(Y - (300 - .385 * (X - 840)), -5, 7)[..., None]; wall = shade * (1 - l1) + lit * l1; bar = np.exp(-((Y - (300 - .30 * (X - 1080))) / 7) ** 2) * sm(X, 640, 860) + np.exp(-((X - 1128) / 7) ** 2) * sm(Y, 215, 250) * (1 - sm(Y, 480, 600)); wall = wall * (1 - .13 * np.clip(bar, 0, 1))[..., None]
        hf = lambda c: c / np.maximum(blur(c, 30), 6); tw = hf(sew(a, [(1160, 320, 1285, 470)], 96, 86)); ts = hf(sew(a, [(460, 20, 1180, 200)], 96, 87)); wall = wall * (ts * (1 - l1) + tw * l1)
        fo = lambda v, n: np.abs((v % (2 * n)) - n); fy = np.float32((838 + (Y - 600).clip(0, 400) * .55 % 96) * K); fq = [cv2.remap(a, np.float32((12 + (X - 590 + q) % 380) * K), fy, cv2.INTER_CUBIC) for q in (0, 190)]; fw = np.abs(((X - 590) % 380) / 190 - 1)[..., None]; fw = 1 - sm(fw, .55, .85); fl = hf(fq[0]) * fw + hf(fq[1]) * (1 - fw); fg = sm(Y, 596, 750)[..., None]; floor = (px(845, 608, 850, 640) * .35 + lit * .55) * (1 - fg) + px(1262, 800, 1290, 850) * fg; floor = floor * fl; e = sm(Y + 1.5 * noise(861, 20), 597, 602)[..., None]; vis = np.float32((blur(a, 2)[..., 2] > 138) & (Y < 590) & (Y > 120) & (X > 600) & (X < 1290))[..., None]; cw = (blur(a * vis, 26) + .002 * blur(a * vis, 90)) / np.maximum(blur(wall * vis, 26) + .002 * blur(wall * vis, 90), 1e-4); cw = np.where(blur(vis[..., 0], 90)[..., None] > .01, cw, 1).clip(.85, 1.2); wall = wall * blur(cw, 6); bare = wall * (1 - e) + floor * e; bare = bare * (1 - .55 * np.exp(-((Y + 1.5 * noise(861, 20) - 599) / 2.) ** 2) * np.clip(.7 + .4 * noise(862, 3), .2, 1))[..., None]
        fr = poly([(540, 746), (600, 738), (616, 744), (620, 722), (627, 702), (640, 686), (660, 673), (690, 664), (727, 665), (754, 678), (777, 693), (786, 710), (789, 721), (812, 719), (852, 719), (880, 710), (905, 701), (950, 692), (985, 695), (1006, 706), (1019, 720), (1046, 733), (1083, 744), (1092, 757), (1180, 761), (1250, 785), (1260, 945), (400, 945), (400, 830)], 1.2); hz = poly([(796, 664), (815, 650), (834, 648), (856, 662), (852, 700), (856, 724), (812, 726), (796, 690)], .5) > .5
        ha = cv2.dilate(np.uint8(hz & ((blur(a, .8) @ GREY) > 118)), np.ones((6, 6), np.uint8)); fr = np.maximum(fr, blur(np.float32(ha), .9)); body = lambda p: poly(p, 1.2) * (1 - fr)
        s.k = [body([(594, 480), (610, 420), (640, 380), (690, 360), (688, 300), (725, 240), (800, 240), (835, 300), (834, 370), (835, 440), (841, 560), (841, 760), (606, 760), (609, 690), (600, 640), (594, 590)]), body([(841, 560), (846, 480), (880, 430), (875, 380), (895, 325), (945, 292), (1000, 292), (1016, 340), (1020, 400), (1046, 445), (1048, 520), (1060, 560), (1060, 620), (1066, 660), (1068, 720), (1052, 760), (841, 760)]), body([(1046, 445), (1070, 410), (1130, 396), (1190, 420), (1228, 480), (1270, 510), (1306, 545), (1300, 600), (1297, 628), (1310, 645), (1320, 680), (1290, 700), (1266, 735), (1258, 766), (1180, 768), (1082, 760), (1052, 745), (1068, 720), (1066, 660), (1060, 620), (1060, 560), (1048, 520)])]
        s.bare = bare; al = np.maximum.reduce(s.k); al = blur(cv2.dilate(al, np.ones((9, 9), np.uint8)), 1.6) * (1 - fr); al = np.maximum(al, poly([(655, 262), (700, 235), (1170, 235), (1190, 300), (1215, 372), (1285, 395), (1290, 590), (1290, 700), (1240, 760), (650, 760), (640, 420)], 9) * (1 - fr)); keep = np.maximum(poly([(1310, 300), (1700, 300), (1700, 941), (1262, 941), (1262, 735), (1292, 702), (1324, 682), (1312, 648), (1299, 628), (1302, 590), (1308, 545)], 1.), poly([(300, 300), (560, 250), (588, 400), (592, 590), (598, 640), (607, 690), (604, 760), (300, 760)], 1.)); al = (al * (1 - keep))[..., None]; s.b = a * (1 - al) + bare * al
        an = angles(a); s.T = [strokes(lambda x, y, c=c: np.hypot(x / K - c[0], y / K - c[1]) / 420 * .62, an, n=14000, L=52, wd=12, jit=.05, seed=860 + i) for i, c in enumerate(((760, 260), (945, 320), (1130, 410)))]; s.T = [T - np.percentile(T[k > .5], .5) for T, k in zip(s.T, s.k)]; s.w = date1850(800, 115); s.n = noise(863, 34); s.sun = dist(1700, 420); s.hand = blob(828, 676, 34, 40); s.bb = blob(740, 730, 110, 70); s.hd = [blob(390, 230, 110, 120), blob(560, 320, 90, 100), blob(1290, 270, 110, 120)]; s.hk = [blob(762, 350, 90, 100), blob(945, 410, 80, 90), blob(1130, 490, 90, 90)]; s.nn = noise(864, 70)
    WHEN = (1.0, 5.92, 6.50)
    def __call__(s, t):
        u = t - at(86, 0); a = s.b
        for m, T, w in zip(s.k, s.T, s.WHEN): a = draw(a, s.a, m, T, u - w)
        f = ramp(u, 7.15, 7.6)
        if f > 0: a = a * (1 - f) + s.a * f
        mv = sum(1.5 * h * math.sin(t * 1.3 + 1.9 * i) for i, h in enumerate(s.hd)) + sum(1.6 * h * math.sin(t * 1.5 + 2.1 * i) * ramp(u, w + .9, w + 1.4) for i, (h, w) in enumerate(zip(s.hk, s.WHEN))); a = bend(a, s.hand * 7 * math.sin(t * 6.2) + 1.6 * s.bb * math.sin(t * 3.1), mv + 1.8 * s.bb * math.sin(t * 2.3) + 2 * s.hand * math.sin(t * 5)); l = ramp(u, .0, 1.3); k = sm(2300 * l - s.sun + 90 * s.nn, 0, 900)[..., None]; a = a * (rgb(.66, .66, .70) * (1 - k) + rgb(1.02, 1.005, .97) * k); return write(np.minimum(a, 250), s.w, s.n, ramp(u, 2.45, 3.25), 1., INK)
# ---------------------------------------------------------------- 87. today: the green comes back, and last of all into one small pot
class S87:
    on = at(87, -.12)
    def __init__(s):
        a = load('M87'); pot = poly([(925, 325), (1075, 325), (1075, 402), (1030, 420), (980, 420), (925, 400)], 5); fld = np.maximum(sm(yy, 515 * K, 540 * K), pot); a = calm(a, fld); s.a = a; g = np.minimum(1, green(a) * 1.5) * fld; s.g = blur(cv2.dilate(g, np.ones((5, 5), np.uint8)), 1.5); s.pot = pot; s.f = s.g * (1 - pot); s.b = dull(a); s.n = noise(871, 40); s.hand = poly([(440, 560), (520, 590), (565, 720), (570, 800), (535, 830), (500, 770), (440, 690)], 20); s.leaf = blur(s.f, 3) * sm(890 * K - yy, 0, 130 * K); s.hd = [blob(640, 250, 130, 130), blob(1130, 270, 130, 130)]; s.pt = blob(1010, 400, 110, 130); s.nn = noise(872, 70); s.T = strokes(lambda x, y: x / W, np.full((H, W), -.9, np.float32), n=9000, L=40, wd=12, jit=.02, seed=87)
    def __call__(s, t):
        u = t - at(87, 0); k = s.f * sm(1.12 * (u - 1.35) / 2.3 - s.T, 0, .06) + s.g * s.pot * ramp(u, 4.05, 4.9); col = s.a * (1 + .10 * s.g * s.pot * pulse(u, 4.5, .5, .6, 1.2, 0))[..., None]; a = s.a * (1 - s.g[..., None]) + s.b * s.g[..., None]; a = a * (1 - np.clip(k, 0, 1)[..., None]) + col * np.clip(k, 0, 1)[..., None]
        pull = 12 * ramp(u, 2.5, 4.0); a = bend(a, sway(t, s.leaf, 2.0, 1.7), s.hand * (pull + 1.2 * math.sin(t * 1.9)) + sum(1.5 * h * math.sin(t * 1.15 + 2 * i) for i, h in enumerate(s.hd)) + 2.0 * s.pt * math.sin(t * 1.15 + 1.)); return np.minimum(a, 250) * (1 - ramp(t, END - 1.1, END - .08))
SC = [S81, S82, S82b, S83, S84, S85, S86, S87]; CUTS = [(700, 300), (1266, 720), (800, 400), (690, 730), (1443, 560), (760, 740), (560, 800)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act9')
