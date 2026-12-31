"""Mabiki, act 5 « Deux ou trois enfants » (clips 39-46) in charcoal.   python3 act5.py [still t t ... | part numbers]"""
from charcoal import *
import act1
from act1 import calm, dull, glow, green, sew
from act2 import mend, sides, move, wipe, order
from act3 import ease, spot
from act4 import curve, sketch, lay, smokes, dust, GR1
A, END = clock(39, 46, .5)
def at(c, s): return A[c] + s
def pulse(u, w, up=.18, hold=.5, down=.8, rest=.25): return ramp(u, w - .04, w + up) * (1 - (1 - rest) * ramp(u, w + up + hold, w + up + hold + down))
def cap(a): return a * np.minimum(1, 244 / np.maximum(a.max(2), 1))[..., None]                                            # a light that never turns yellow
def tps(P0, P1):
    """charcoal.tps, exact up to the last row and column."""
    P0, P1 = np.float64(P0) * K, np.float64(P1) * K; n = len(P1); U = lambda d: d * np.log(d + 1e-9); D = ((P1[:, None] - P1[None]) ** 2).sum(-1); L = np.zeros((n + 3, n + 3)); L[:n, :n] = U(D) + np.eye(n) * 40; L[:n, n] = 1; L[:n, n + 1:] = P1; L[n, :n] = 1; L[n + 1:, :n] = P1.T; c = np.linalg.solve(L, np.vstack([P0, np.zeros((3, 2))]))
    gy, gx = np.mgrid[0:H + 32:16, 0:W + 32:16].astype(np.float64); G = np.stack([gx.ravel(), gy.ravel()], 1); m = U(((G[:, None] - P1[None]) ** 2).sum(-1)) @ c[:n] + c[n] + G @ c[n + 1:]; F = np.float32([[1 / 16, 0, 0], [0, 1 / 16, 0]]); return [cv2.warpAffine(np.float32(m[:, i].reshape(gx.shape)), F, (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP) for i in (0, 1)]
class Flame:
    """The lamp's flame lifted off its picture: it can sink to k of its height above its foot."""
    def __init__(s, a, x, yb, w=24, h=92):
        s.x, s.yb = x * K, yb * K; z = poly([(x - w, yb), (x - w, yb - h * .6), (x - 5, yb - h), (x + 5, yb - h), (x + w, yb - h * .6), (x + w, yb)], 1.5); m = z * sm(a[..., 2], 95, 150); s.m = blur(cv2.dilate(m, np.ones((5, 5), np.uint8)), 1.); hole = blur(cv2.dilate(m, np.ones((21, 21), np.uint8)), 2.) * sm((yb - 3) * K - yy, -2, 4); q = (1 - np.clip(hole * 1.5, 0, 1)) * sm((yb - 6) * K - yy, 0, 4); f = blur(a * q[..., None], 13) / np.maximum(blur(q, 13), 1e-3)[..., None]; g = shift(a, 46); s.bg = a * (1 - hole[..., None]) + f * np.clip(g / np.maximum(blur(g, 13), 8), .3, 1.9) * hole[..., None]; s.a = a
    def __call__(s, k): j = .45 + .55 * k; F = np.float32([[j, 0, s.x * (1 - j)], [0, k, s.yb * (1 - k)]]); m = cv2.warpAffine(s.m, F, (W, H))[..., None]; return s.bg * (1 - m) + cv2.warpAffine(s.a, F, (W, H), borderMode=cv2.BORDER_REFLECT) * m
# ---------------------------------------------------------------- 39. the village at night: two children, three children, then the large farm
class S39:
    on = 0.; D = [(151, 392, 342, 634), (660, 392, 842, 634), (1254, 366, 1532, 634)]
    def __init__(s):
        a = load('M39'); h = ell(1402, 511, 13, 8, .5)[..., None]; a = a * (1 - h) + (rgb(26, 20, 17) + 22 * GR1[..., None]).clip(8, 60) * h; s.a = a; l = blur(a, .4) @ GREY     # the hidden fifth child bows the head: hair, not half a face
        q = lambda b, g: [(b[0] - g, b[1] - g), (b[2] + g, b[1] - g), (b[2] + g, b[3] + 4), (b[0] - g, b[3] + 4)]; s.m = [np.maximum(poly(q(b, 7), 3), ell((b[0] + b[2]) / 2, 652, (b[2] - b[0]) * .78, 34, .8) * sm(yy, 630 * K, 640 * K)) for b in s.D]; z = np.maximum.reduce(s.m)[..., None]
        s.off = a * (1 - z) + (l * .40)[..., None] * rgb(1.08, 1., .90) * z; an = angles(a); s.T = strokes(lambda x, y: .75 * x / W + .25 * np.abs(y / K - 520) / 520, an, seed=39, jit=.05); s.d = [dist((b[0] + b[2]) / 2, 520, 1.25, 1.) for b in s.D]
        s.field = poly([(1000, 650), (1672, 650), (1672, 925), (590, 925)], 14); s.tree = np.maximum.reduce([blob(145, 160, 120, 80), blob(525, 240, 85, 80), blob(980, 250, 70, 60)]) * sm(330 * K - yy, 0, 60 * K); s.n = noise(39, 26)
    def __call__(s, t):
        u = t - at(39, 0); f = .20 * pulse(u, 1.35, .4, .5, .9, .7); on = [np.clip(max(f, ramp(u, w - .06, w + .22)), 0, 1) for w in (5.42, 6.02, 9.22)]; fl = [.5 * math.exp(-((u - w - .22) / .18) ** 2) if u > w - .2 else 0 for w in (5.42, 6.02, 9.22)]; a = s.off
        for i in range(3): m = (s.m[i] * on[i])[..., None]; a = a * (1 - m) + s.a * m; a = a * (1 + (s.m[i] * (fl[i] + .035 * on[i] * math.sin(t * 2.3 + 2 * i)) + .30 * on[i] * np.exp(-(s.d[i] / (250 * K)) ** 2) * (1 - s.m[i])))[..., None]
        x = (xx / K - 560) / 1110; k = s.field * sm(1.35 * ramp(u, 7.75, 9.0) - x + .03 * s.n, 0, .30); e = s.field * np.exp(-((1.35 * ramp(u, 7.75, 9.0) - .2 - x) / .12) ** 2) * (1 - ramp(u, 8.9, 9.3)); a = a * (1 + (.55 * k)[..., None] * rgb(1.15, 1., .85) + (.5 * e)[..., None])
        r = sm(ramp(t, .05, 2.1) * 1.35 - s.T, 0, .22)[..., None]; a = PAPER * (1 - r) + a * r; return bend(a, sway(t, s.tree, 2.6, 1.3), 0)
# ---------------------------------------------------------------- 40. their shadows on the wall; « comme des chiens »
def people():
    """The eight of M40, one mask each, cut from the wall (saved once)."""
    f = f'{HERE}/assets/m40_mask.png'
    if not os.path.exists(f):
        a = cv2.imread(f'{HERE}/img/M40.png'); M = np.zeros(a.shape[:2], np.uint8)
        for i, (x0, y0, x1, y1) in enumerate(S40.BOX):
            g = np.full(a.shape[:2], 0, np.uint8); m = np.zeros(a.shape[:2], np.uint8); cv2.grabCut(a, m, (x0, y0, x1 - x0, y1 - y0), np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_RECT); g = np.uint8((m == 1) | (m == 3)); g = cv2.morphologyEx(g, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); c, _ = cv2.findContours(g, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); o = np.zeros_like(g); cv2.drawContours(o, [max(c, key=cv2.contourArea)], -1, 1, -1); M[(o > 0) & (M == 0)] = i + 1
        for p in ([(720, 348), (722, 322), (750, 300), (770, 288), (798, 284), (828, 296), (832, 322), (816, 336), (822, 376), (800, 404), (770, 410), (752, 398), (738, 376)], [(752, 778), (782, 778), (786, 824), (724, 834), (716, 822), (748, 806)], [(860, 752), (886, 752), (926, 796), (902, 812), (870, 830), (864, 812), (890, 790)]): g = np.zeros_like(M); cv2.fillPoly(g, [np.int32(p)], 1); M[(g > 0) & (M == 0)] = 2                      # the mother's head and feet
        cv2.imwrite(f, M * 28)
    return np.round(cv2.imread(f, 0) / 28).astype(np.uint8)
class S40:
    on = at(40, -.12); BOX = [(466, 240, 702, 842), (714, 280, 926, 836), (936, 342, 1108, 826), (1084, 394, 1238, 816), (1222, 412, 1360, 816), (1350, 452, 1480, 812), (1476, 482, 1580, 810), (1576, 544, 1668, 808)]
    DOG = [(606, 316, .50), (808, 336, .50), (1000, 366, .72), (1164, 402, .72), (1304, 424, .72), (1430, 462, .70), (1548, 492, .66), (1625, 540, .36)]                                         # left edge, feet, size
    def __init__(s):
        a = calm(load('M40'), np.zeros((H, W), np.float32)); s.a = a; M = people(); big = lambda m: cv2.resize(np.float32(m), (W, round(941 * K)), interpolation=cv2.INTER_LINEAR)[:H]; front = blur(big(M > 0), .8); s.wall = poly([(436, 128), (1700, 128), (1700, 742), (436, 742)], 2) * (1 - front) * (1 - poly([(350, 60), (404, 60), (404, 268), (424, 282), (420, 300), (404, 312), (404, 545), (436, 545), (436, 600), (350, 760)], 1.5))
        d = cv2.imread(f'{HERE}/img/M40b.png', 0)[:, ::-1]; n, L, st, _ = cv2.connectedComponentsWithStats(np.uint8(d < 110)); I = sorted((i for i in range(1, n) if st[i, 4] > 2000), key=lambda i: st[i, 0]); I = I + [I[-1]]; assert len(I) == 8, len(I); q = 2; s.sd = []; s.dd = []
        for i, (x0, y0, x1, y1) in enumerate(s.BOX):
            sil = cv2.resize(np.uint8(M == i + 1), (W // q, round(941 * K / q)), interpolation=cv2.INTER_AREA)[:H // q]; s.sd.append((sil, ((x0 + x1) / 2 * K / q, y1 * K / q)))
            X, Y, w, h, _ = st[I[i]]; g = np.uint8(L[Y:Y + h, X:X + w] == I[i]); lx, fy, z = s.DOG[i]; F = np.float32([[z * K / q, 0, lx * K / q], [0, z * K / q, (fy - h * z) * K / q]]); s.dd.append(s.sdf(cv2.warpAffine(g, F, (W // q, H // q), flags=cv2.INTER_LINEAR)))
        s.n = noise(40, 3) * .5 + noise(41, 40); s.leaf = blob(1672, 60, 1, 1)
    @staticmethod
    def sdf(m): m = np.uint8(m > 0); return cv2.distanceTransform(m, 2, 5) - cv2.distanceTransform(1 - m, 2, 5)
    def __call__(s, t):
        u = t - at(40, 0); g = ramp(u, 2.95, 4.35); p = ramp(u, 4.45, 5.20); q = 2; o = np.full((H // q, W // q), -99., np.float32)
        for i, (sil, (cx, fy)) in enumerate(s.sd):
            pi = float(np.clip(p * 1.35 - .05 * i, 0, 1)); z = min(1.03 + .20 * g, (s.BOX[i][3] - 158 - 34 * g) / (s.BOX[i][3] - s.BOX[i][1])); dx, dy = (34 + 34 * g) * K / q, (-10 - 34 * g) * K / q; d = -99.
            if pi < 1: d = s.sdf(cv2.warpAffine(sil, np.float32([[z, 0, cx * (1 - z) + dx], [0, z, fy * (1 - z) + dy]]), (W // q, H // q), flags=cv2.INTER_NEAREST))
            if pi > 0: b = 2.6 * abs(math.sin(t * 7.5 + 1.3 * i)) * pi; e = cv2.warpAffine(s.dd[i], np.float32([[1, 0, -5 * max(0, u - 5.2)], [0, 1, -b]]), (W // q, H // q), borderValue=-99.); d = e if pi >= 1 else d * (1 - pi) + e * pi
            o = np.maximum(o, d)
        k = cv2.resize(sm(o, -1.6, 1.6), (W, H), interpolation=cv2.INTER_LINEAR); k = blur(k, 1.2) * s.wall * np.clip(.93 + .07 * GR1, .6, 1.1) * (.44 + .24 * g + .10 * p); a = s.a * (1 - k[..., None] * rgb(.92, .98, 1.02)); return a * (1 + (s.wall * .10 * g)[..., None] * rgb(.4, -.4, -1.6))
# ---------------------------------------------------------------- 41. « un ou deux petits-enfants »: she raises one finger, then two
class S41:
    on = at(41, .72); F1 = [(727, 389), (731, 360), (737, 318), (741, 305), (748, 301), (756, 313), (754, 335), (750, 362), (748, 387)]; F2 = [(755, 391), (762, 372), (777, 325), (783, 312), (790, 308), (798, 318), (796, 328), (785, 362), (775, 390), (771, 398)]
    def __init__(s):
        s.a = load('M41'); s.f = blob(777, 720, 15, 40); s.lamp = dist(777, 725); s.g1 = Grow(s.F1, (738, 390), (748, 302), 82, 0, s.a, 1.2, 4); s.g2 = Grow(s.F2, (763, 395), (791, 309), 62, 0, s.a, 1.2, 4); s.k = [poly(s.F1, 3), poly(s.F2, 3)]; s.c = [ell(1120, 560, 88, 84, .8), ell(1366, 606, 84, 76, .8)]; s.e = ell(1590, 650, 110, 70, .9) * sm(xx, 1480 * K, 1530 * K)
        s.b = [sketch([[(727, 389), (736, 384), (748, 389)]], 3.0, 1, .3)[0], sketch([[(754, 390), (762, 391), (771, 400)]], 3.0, 2, .3)[0]]; s.hand = blob(750, 400, 80, 110)
    def __call__(s, t):
        u = t - at(41, 0); v1, v2 = ramp(u, 1.95, 2.42), ramp(u, 2.46, 2.80); a = s.g2(s.g1(s.a, 1.4 if v1 >= 1 else v1), 1.4 if v2 >= 1 else v2)
        for b, v in zip(s.b, (v1, v2)): a = lay(a, b * (1 - ramp(v, 0, .3)), (24, 18, 15), .95)
        dx, dy = fire(t, s.f, 4.5); a = bend(a, dx, dy) * glow(t, s.lamp, 620, 41, 2.6); p1, p2 = pulse(u, 2.40, .2, .5, 1., .45), pulse(u, 2.74, .2, .5, 1., .45); e = pulse(u, 3.45, .35, .45, .8, .0)
        return cap(a * (1 + (.30 * s.k[0] + .30 * s.c[0]) * p1 + (.30 * s.k[1] + .34 * s.c[1]) * p2 + .60 * s.e * e)[..., None])
# ---------------------------------------------------------------- 42. one parent, one child: time, resources, and a flame that sinks
class S42:
    on = at(42, -.12); ROPE = [(455, 548), (490, 545), (530, 552), (565, 565), (582, 610), (590, 660), (582, 705), (552, 745)]; R2 = [(452, 568), (432, 620), (415, 680), (414, 730), (432, 780), (470, 820), (530, 830), (590, 826), (632, 842), (655, 870)]
    def __init__(s):
        s.a = load('M42'); s.f = blob(852, 575, 15, 40); s.fl = Flame(s.a, 852, 616); s.lamp = dist(852, 585); r = np.zeros((H, W), np.uint8)
        for l in (s.ROPE, s.R2): cv2.polylines(r, [np.int32(curve(l) * K)], False, 255, int(26 * K), cv2.LINE_AA)
        s.rope = blur(r.astype(np.float32) / 255, 5); s.al = ((yy / K - 540) / 330).clip(0, 1); s.box = np.maximum(ell(868, 808, 55, 14, .5), .25 * poly([(700, 788), (838, 750), (1004, 786), (908, 826)], 6)); s.bowl = ell(1297, 487, 48, 22, .5); s.kid = [ell(625, 385, 82, 92, .8), ell(1512, 440, 92, 92, .8)]; s.par = [blob(625, 470, 170, 230), blob(1500, 540, 170, 230)]
    def __call__(s, t):
        u = t - at(42, 0); lim = ramp(u, 1.80, 2.55); k = 1 - .48 * lim + .16 * ramp(u, 4.7, 5.3); dx, dy = fire(t, s.f, 4.5); a = bend(s.fl(k), dx, dy) * glow(t, s.lamp, 560, 42, 2.6); a = a * (1 - .26 * (lim - .4 * ramp(u, 4.7, 5.3)) * np.exp(-(s.lamp / (640 * K)) ** 2))[..., None]
        w = np.exp(-((s.al - 1.25 * ramp(u, .40, 1.05)) / .22) ** 2) * (1 - ramp(u, 1.0, 1.3)); g = s.rope * (.40 * pulse(u, .55, .2, .3, .7, .25) + .5 * w) + s.box * 1.0 * pulse(u, 1.28, .2, .35, .7, .3) + .5 * s.bowl * pulse(u, 1.45, .2, .4, .7, .3); q = ramp(u, 4.85, 5.35); g = g + q * sum(.50 * f + .26 * p for f, p in zip(s.kid, s.par))
        a = cap(a * (1 + g)[..., None]); return smokes(a, t, [(1297, 468), (1292, 440), (1302, 405), (1294, 365), (1304, 320)], 2., .30, 1., 7.)
# ---------------------------------------------------------------- 43. the field again: what was pulled lies grey, what stays is green
class S43(act1.S7):
    on = at(43, -.12); LIE = [(250, 850, 82, .80, 0), (520, 868, -98, .86, 1), (800, 856, 74, .84, 1), (1130, 866, -84, .86, 0), (1420, 852, 100, .80, 1)]
    CUTOUT = [([(588, 640), (600, 612), (652, 612), (662, 588), (705, 568), (762, 588), (766, 650), (704, 684), (700, 772), (670, 772), (668, 694), (600, 672)], (684, 690)), ([(878, 660), (925, 618), (988, 640), (1040, 588), (1088, 605), (1082, 640), (1002, 682), (1000, 772), (968, 772), (972, 694), (885, 674)], (985, 690))]
    def __init__(s):
        super().__init__(); b = s.bg; h = poly([(735, 468), (980, 468), (964, 530), (912, 604), (872, 645), (826, 645), (786, 592), (748, 530)], 11) * (1 - np.clip(green(b) * 2, 0, 1)); e = sew(b, [(1000, 470, 1650, 536)], 72, 9); b = b * (1 - h[..., None]) + e * h[..., None]; h = poly([(1500, 40), (1760, 40), (1760, 372), (1395, 372)], 26)[..., None]; s.bg = b * (1 - h) + shift(b, -290) * h
        s.rows = (green(s.bg) * sm(yy, 520 * K, 560 * K))[..., None]; g = green(s.a); grey = dull(s.a); rt = [sketch([[(cx + 1, 722), (cx + 2, 764), (cx - 2, 790), (cx + 5, 822)], [(cx + 2, 772), (cx + 14, 792), (cx + 18, 806)], [(cx, 774), (cx - 12, 790), (cx - 20, 800)]], 2.6, 7 + cx, .6)[0] for cx in (684, 985)]; a = s.bg
        for x, y, r, z, n in s.LIE:
            p, (cx, cy) = s.CUTOUT[n]; m = np.maximum(poly(p, 1.2) * g, rt[n]); F = np.float32(cv2.getRotationMatrix2D((cx * K, cy * K), r, z)); F[:, 2] += ((x - cx) * K, (y - cy) * K); mk = cv2.warpAffine(m, F, (W, H)); im = cv2.warpAffine(np.where((rt[n] > poly(p, 1.2) * g)[..., None], rgb(150, 138, 122), grey), F, (W, H)); sh = blur(cv2.warpAffine(mk, np.float32([[1, 0, 5], [0, 1, 11]]), (W, H)), 5)[..., None]; k = mk[..., None]; a = a * (1 - .8 * sh) * (1 - k) + im * 1.05 * k
        s.bg = a; s.n2 = noise(43, 22)
    def __call__(s, t):
        u = t - at(43, 0); q = sway(t, s.wind, 4.2, 1.6); gl = sm(1.4 * ramp(u, 3.2, 4.7) - xx / W + .04 * s.n2, 0, .3)[..., None]; bg = s.bg * (1 - .18 * s.rows) * (1 + .62 * s.rows * gl); a = bend(bg, q, .2 * q); c = ramp(u, 1.95, 3.05) ** 1.4; mv = lambda m, x, y: cv2.warpAffine(m, np.float32([[1, 0, x * K], [0, 1, y * K]]), (W, H), borderValue=0); pl = s.pl[..., None]; src = s.a * (1 - s.g * pl) + s.grey * .80 * s.g * pl
        if c < 1: x, y = 760 * c, -560 * c; m = mv(s.hd, x, y - s.UP / K)[..., None]; a = a * (1 - m) + mv(s.src, x, y - s.UP / K) * m; p = mv(s.pl, x, y)[..., None]; a = a * (1 - p) + mv(src, x, y) * p
        return a
# ---------------------------------------------------------------- 44. small hands, strong hands: the children grow where they stand
PT = [((492, 35), (367, 57)), ((545, 50), (425, 58)), ((448, 105), (343, 110)), ((582, 105), (472, 105)), ((520, 205), (425, 197)), ((540, 150), (440, 135)), ((430, 135), (342, 163)), ((300, 190), (235, 230)), ((548, 230), (470, 225)), ((220, 405), (183, 415)), ((560, 440), (530, 430)), ((370, 480), (390, 430)), ((228, 575), (240, 560)), ((498, 575), (490, 570)), ((380, 610), (365, 610)), ((245, 715), (230, 705)), ((515, 710), (485, 705)), ((285, 825), (255, 880)), ((470, 825), (460, 880)),
      ((660, 268), (700, 80)), ((628, 330), (690, 130)), ((762, 335), (802, 130)), ((715, 402), (765, 205)), ((668, 365), (708, 155)), ((735, 375), (770, 178)), ((630, 415), (645, 230)), ((760, 420), (815, 235)), ((788, 565), (865, 450)), ((700, 570), (715, 420)), ((614, 640), (607, 535)), ((773, 640), (800, 565)), ((697, 650), (720, 580)), ((605, 755), (605, 715)), ((788, 755), (825, 715)), ((643, 825), (627, 880)), ((757, 825), (795, 880)),
      ((965, 353), (1005, 195)), ((898, 420), (943, 265)), ((1028, 420), (1070, 255)), ((935, 465), (970, 300)), ((930, 438), (967, 272)), ((895, 490), (915, 350)), ((1010, 490), (1060, 340)), ((855, 590), (885, 480)), ((1030, 600), (1085, 520)), ((940, 610), (990, 540)), ((872, 765), (905, 730)), ((1027, 750), (1090, 770)), ((920, 825), (975, 880)), ((1013, 825), (1063, 880)),
      ((1222, 98), (1262, 130)), ((1150, 92), (1200, 118)), ((1100, 170), (1140, 180)), ((1145, 235), (1183, 245)), ((1250, 195), (1278, 222)), ((1130, 260), (1150, 290)), ((1335, 260), (1335, 280)), ((1378, 460), (1372, 480)), ((1250, 490), (1235, 420)), ((1145, 660), (1170, 740)), ((1345, 690), (1360, 750)), ((1210, 825), (1235, 880)), ((1328, 825), (1335, 880)),
      ((1510, 237), (1460, 210)), ((1630, 235), (1615, 200)), ((1400, 332), (1360, 305)), ((1440, 402), (1390, 405)), ((1480, 150), (1470, 148)), ((100, 278), (100, 252)), ((60, 405), (60, 395)), ((0, 0), (0, 0)), ((836, 0), (836, 0)), ((1672, 0), (1672, 0)), ((0, 470), (0, 470)), ((1672, 420), (1672, 420)), ((1672, 700), (1672, 700)), ((0, 700), (0, 700)), ((0, 941), (0, 941)), ((420, 941), (420, 941)), ((836, 941), (836, 941)), ((1250, 941), (1250, 941)), ((1672, 941), (1672, 941))]
class S44:
    on = at(44, -.12)
    def __init__(s):
        a = load('M44'); hold = np.maximum.reduce([sm(yy, 402 * K, 410 * K), poly([(300, 330), (345, 255), (440, 250), (530, 300), (520, 400), (300, 400)], 5), poly([(1200, 420), (1205, 330), (1290, 300), (1350, 325), (1345, 420)], 5)]); s.a = calm(a, hold); s.b = calm(load('M44b'), np.zeros((H, W), np.float32)); s.PA, s.PB = np.float32([p[0] for p in PT]), np.float32([p[1] for p in PT])
        s.T = strokes(lambda x, y: .55 * x / W + .15 * y / H, angles(s.a), n=30000, L=46, wd=10, jit=.09, seed=44); s.T -= np.percentile(s.T, .5); who = np.maximum.reduce([poly(v, 6, 4) for v in ([(300, 190), (440, 30), (590, 60), (590, 200), (570, 470), (525, 720), (495, 830), (250, 830), (215, 420)], [(590, 560), (625, 260), (765, 270), (790, 560), (785, 830), (605, 830)], [(850, 600), (895, 360), (1030, 360), (1036, 600), (1030, 830), (870, 830)], [(1090, 400), (1095, 90), (1255, 80), (1380, 430), (1350, 830), (1180, 830), (1130, 640)])])
        s.gr = np.minimum(1, green(s.a) * 1.4) * sm(yy, 495 * K, 520 * K) * (1 - who); s.gr = blur(s.gr, 4) * (.3 + .7 * ((yy / K - 495) / 440).clip(0, 1)); s.wa = sm(yy, 822 * K, 850 * K) + .6 * sm(yy, 500 * K, 640 * K) * (1 - who) * (1 - np.clip(blur(green(s.a), 5) * 1.6, 0, 1)); s.wa = blur(np.clip(s.wa, 0, 1), 4)
        whob = np.maximum.reduce([poly(v, 7, 5) for v in ([(180, 420), (340, 30), (480, 60), (540, 440), (490, 890), (225, 890)], [(485, 200), (560, 75), (800, 70), (925, 270), (880, 460), (830, 890), (600, 890), (560, 380)], [(850, 610), (940, 185), (1080, 200), (1200, 330), (1190, 520), (1100, 890), (930, 890)], [(1130, 180), (1200, 100), (1300, 120), (1380, 470), (1490, 500), (1480, 620), (1370, 890), (1200, 890), (1150, 700)])]); s.ri = blur(sm(yy, 430 * K, 470 * K) * sm(795 * K - yy, 0, 40 * K) * (1 - whob), 4); s.rk = sm(yy, 430 * K, 800 * K); s.pr = np.maximum(poly([(1395, 338), (1590, 338), (1590, 418), (1398, 418)], 6), poly([(1600, 368), (1690, 368), (1690, 440), (1600, 440)], 6)); s.hs = poly([(1355, 300), (1455, 205), (1625, 195), (1700, 260), (1700, 445), (1380, 445)], 14); s.sp = blob(730, 200, 230, 130) + blob(1040, 470, 160, 130); s.gust = noise(45, 60)
    def early(s, t):
        f = sway(t, s.gr, 3.6, 2.2); w = s.wa * 2.6 * np.sin(yy * .23 - t * 3.2 + 1.3 * np.sin(xx * .012 + t * .7)); a = bend(s.a, f + w, 0); g = s.wa * sm(np.sin(yy * .16 - t * 2.6 + 2.2 * np.sin(xx * .009 + t * .5)), .82, 1.) * .10; return a * (1 + g)[..., None]
    def late(s, t):
        x = (t * 430) % (W + 900) - 450; g = np.exp(-((xx - x + .5 * (yy - 600)) / 210) ** 2); f = s.ri * (1.6 + 5.5 * g) * (1 - .55 * s.rk) * (np.sin(t * 2.5 + xx * .014 + yy * .004) + .8 * g); a = bend(s.b, f, 0); u = t - at(44, 0); p = pulse(u, 6.42, .35, .9, .8, .55); return cap(a * (1 + s.ri * .16 * g + .26 * s.pr * p + .07 * s.hs * p)[..., None])
    def __call__(s, t):
        u = t - at(44, 0); p = ramp(u, 2.80, 4.15)
        if p <= 0: return s.early(t)
        if p >= 1: return s.late(t)
        a, b = s.early(t), s.late(t); M = s.PA * (1 - p) + s.PB * p; r = lambda im, Q: (lambda m: cv2.remap(np.float32(im), m[0], m[1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT))(tps(Q, M)); k = sm(1.35 * ramp(u, 2.95, 4.05) - s.T, 0, .36)[..., None]; return r(a, s.PA) * (1 - k) + r(b, s.PB) * k
# ---------------------------------------------------------------- 45. the frail one: the night passes while she rocks
class S45:
    on = at(45, -.12); EMB = [(1470, 846), (1492, 836), (1524, 846), (1455, 850)]
    def __init__(s):
        s.a = load('M45'); l = blur(s.a, 1.2) @ GREY; win = poly([(333, 48), (630, 48), (630, 346), (333, 346)], 2); s.pane = blur(win * sm(l, 44, 68), .8); s.f = blob(532, 688, 14, 38);  s.lamp = dist(532, 695); s.fl = Flame(s.a, 532, 724, 22, 84); s.emb = blur(sm(s.a[..., 0] / np.maximum(s.a[..., 1], 1), 1.75, 2.2) * sm(s.a[..., 0], 110, 160) * poly([(1330, 800), (1640, 800), (1640, 862), (1330, 862)], 4), 1.); s.ash = (s.a @ GREY)[..., None] * rgb(.62, .60, .58)
        s.rock = blur(poly([(585, 640), (570, 560), (600, 400), (680, 310), (690, 190), (780, 172), (905, 200), (920, 330), (960, 430), (962, 520), (945, 640), (900, 690), (640, 690)], 14, 10), 8) * ((800 - yy / K) / 600).clip(0, 1.05); s.th = np.maximum.reduce([blob(188, 565, 26, 40), blob(248, 640, 26, 75), blob(365, 570, 26, 45)]) * sm(yy, 505 * K, 560 * K); s.loom = blob(230, 420, 260, 330); s.wd = dist(482, 197); s.room = noise(145, 60); s.b = dist(830, 505); s.girl = blob(1190, 450, 110, 120)
    def __call__(s, t):
        u = t - at(45, 0); n = ramp(u, 3.6, 7.5); fear = pulse(u, 2.55, .25, .35, .9, 0.); k = 1 - .42 * fear - .38 * n; a = s.fl(k) * (1 + .30 * math.exp(-((u - 1.55) / .55) ** 2) * np.exp(-(s.b / (150 * K)) ** 2))[..., None]; x = xx / K
        for i, (ex, ey) in enumerate(s.EMB): m = (s.emb * blob(ex, ey, 17, 14) * 1.6).clip(0, 1); g = ramp(u, 1.4 + 1.5 * i, 2.6 + 1.5 * i); a = a * (1 + .35 * (1 - g) * m * math.sin(t * 2.6 + 2 * i))[..., None]; m = (m * g)[..., None]; a = a * (1 - m) + s.ash * m
        dx, dy = fire(t, s.f, 4.5 + 5 * fear); r = 7.5 * math.sin((u + .3) * 2 * math.pi / 2.7); a = bend(a, dx - s.rock * r + sway(t, s.th, 2.2, 1.5), dy) * glow(t, s.lamp, 560, 45, 2.6 + 3 * fear); a = a * (1 - (.30 * fear + .24 * n) * np.exp(-(s.lamp / (560 * K)) ** 2))[..., None]
        p = s.pane[..., None]; day = (s.a @ GREY)[..., None] * rgb(2.45, 2.28, 2.10); a = a * (1 - p * n) + day * p * n; return a * (1 + .75 * n * (np.exp(-(s.wd / (420 * K)) ** 2) * (1 - s.pane))[..., None] * rgb(.92, 1., 1.10))
# ---------------------------------------------------------------- 46. the small sandals
class S46:
    on = at(46, -.12)
    def __init__(s):
        a = load('M46'); s.a = a; s.door = dist(860, 400, 2.2, 1.); s.f = None
        box = lambda x0, y0, x1, y1, q=26: [(x0 + q, y0), (x1 - q, y0), (x1, y0 + q), (x1, y1 - q), (x1 - q, y1), (x0 + q, y1), (x0, y1 - q), (x0, y0 + q)]
        s.p4, s.p3 = poly(box(988, 530, 1186, 676), 4), poly(box(738, 505, 962, 682), 4); s.un = np.maximum(poly([(1322, 590), (1340, 548), (1380, 540), (1410, 530), (1440, 530), (1452, 560), (1476, 600), (1470, 630), (1500, 640), (1560, 660), (1585, 700), (1585, 722), (1555, 712), (1530, 675), (1460, 662), (1430, 672), (1490, 738), (1490, 752), (1470, 752), (1400, 690), (1340, 672), (1318, 630)], 4), poly([(1455, 560), (1470, 545), (1470, 600), (1455, 600)], 3)); every = np.maximum.reduce([s.p4, s.p3, s.un]); near = sm(yy, 498 * K, 506 * K) * sm(726 * K - yy, 0, 6 * K)
        def wood(o): v = (xx / K + o - 1194) % 236; v = np.where(v < 118, v, 236 - v) + 1194; return cv2.remap(a, np.float32(v * K), yy, cv2.INTER_CUBIC)                     # the clean boards between two things, turned over
        s.b4 = mend(a, s.p4, wood(0), near=near, seen=every); s.b3 = mend(s.b4, s.p3, wood(60), near=near, seen=every); lo = sm(yy, 729 * K, 733 * K)[..., None]; f = shift(a, -190); s.bu = mend(s.b3, s.un, wood(150), near=near * sm(1660 * K - xx, 0, 20 * K), seen=np.maximum(s.un, poly([(1455, 500), (1672, 500), (1672, 680), (1455, 610)], 4))) * (1 - lo) + (s.b3 * (1 - s.un[..., None]) + f * s.un[..., None]) * lo
        s.T = strokes(lambda x, y: x / W * 4.2 - 4.2 * 740 / 1672, np.full((H, W), -.55, np.float32), n=22000, L=70, wd=15, jit=.10, seed=46); s.edge = lambda m: cv2.dilate(m, np.ones((3, 3), np.uint8)); s.straw = [curve(l, 10) for l in ([(1345, 600), (1360, 560), (1400, 552), (1440, 575)], [(1350, 620), (1390, 650), (1440, 645), (1465, 610)], [(1362, 585), (1400, 605), (1440, 600)], [(1392, 610), (1412, 545), (1432, 540), (1440, 600)], [(1360, 640), (1400, 655), (1450, 640)], [(1350, 575), (1385, 570), (1430, 620)], [(1400, 640), (1430, 690), (1475, 738)], [(1440, 635), (1500, 655), (1550, 675), (1568, 705)], [(1375, 600), (1410, 625), (1460, 625)], [(1345, 610), (1372, 640), (1410, 648)])]; s.sil = sm(blur(a, .8)[..., 0], 120, 170)
    def one(s, a, bare, m, x0, u, seed):
        """One pair wiped away: chalk strokes, then its dust."""
        if u <= 0: return a
        T = s.T - 4.2 * (x0 - 740) / 1672; k = (sm(u * 1.15 - T, 0, .12) * m)[..., None]; a = a * (1 - k) + bare * k; return dust(a, u - .12, m * s.sil, 170, seed, (216, 168, 116), (150, -46), 1.3, 1.5, .85)
    def __call__(s, t):
        u = t - at(46, 0); a = s.one(s.a, s.b4, s.p4, 988, u - 1.45, 1); a = s.one(a, s.b3, s.p3, 738, u - 5.25, 2); v = u - 6.55
        if v > 0:
            k = (sm(v * 1.5 - (s.T - 4.2 * (1330 - 740) / 1672) * .9, 0, .25) * s.un)[..., None]; a = a * (1 - k) + s.bu * k; ln, ed = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
            for i, c in enumerate(s.straw):
                w = v - .05 - .055 * i
                if w <= 0: continue
                q = ramp(w, 0, .8); n = len(c); cx, cy = c.mean(0); sp = 95 + 12 * i; an = -.35 + .16 * math.sin(i * 2.3) + .9 * w * math.cos(i * 1.7); L = np.linspace(-sp / 2, sp / 2, n); st = np.stack([cx + L * math.cos(an), cy + L * math.sin(an) + (6 + 2.2 * (i % 4)) * np.sin(np.linspace(0, 3.4, n) + 3 * w + i)], 1); z = c * (1 - q) + st * q; z = z + np.float32([(150 + 22 * i) * w * w * 1.25, -(46 + 13 * (i % 5)) * w * (.3 + w) + 4 * math.sin(5 * w + i)]); al = 1 - ramp(w, 1.5, 2.2); pz = [np.int32(z * K * 16)]; cv2.polylines(ed, pz, False, float(al), 6, cv2.LINE_AA, 4); cv2.polylines(ln, pz, False, float(al), 4, cv2.LINE_AA, 4)
            a = lay(a, blur(ed, .7), (26, 18, 13), .85); a = lay(a, blur(ln, .6) * np.clip(.92 + .16 * GR1, .5, 1.1), (206, 154, 104), 1.)
        a = a * (1 + .055 * (flick(t, 46) - 1) * 18 * np.exp(-(s.door / (420 * K)) ** 2))[..., None]; return a * (1 - ramp(t, END - 1.05, END - .1))
SC = [S39, S40, S41, S42, S43, S44, S45, S46]; CUTS = [(1395, 520), (760, 400), (852, 580), (850, 440), (840, 480), (900, 470), (860, 420)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act5')
