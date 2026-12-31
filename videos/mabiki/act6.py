"""Mabiki, act 6 « Les signes » (clips 47-57) in charcoal.   python3 act6.py [still t t ... | part numbers]"""
from charcoal import *
from act1 import calm, glow, sew
from act2 import mend, draw, move, CHALK
from act4 import curve, lay, smokes, dust, GR1
from act5 import cap, Flame, pulse, S40
A, END = clock(47, 57, .5)
sdf = S40.sdf
def at(c, s): return A[c] + s
def has(n): return os.path.exists(f'{HERE}/img/{n}.png')
def turn(im, x, y, th, dx=0, dy=0, flags=cv2.INTER_LINEAR):
    """The layer turned by th (radians) round x, y, then moved."""
    c, s = math.cos(th), math.sin(th); X, Y = x * K, y * K; return cv2.warpAffine(im, np.float32([[c, -s, X - c * X + s * Y + dx * K], [s, c, Y - s * X - c * Y + dy * K]]), (W, H), flags=flags, borderMode=cv2.BORDER_REFLECT)
def swing(u, w, amp, f, d): return amp * math.exp(-d * (u - w)) * math.sin(2 * math.pi * f * (u - w)) if u > w else 0.
# ---------------------------------------------------------------- 47. seen from the cradle: four faces, one after another
class S47:
    on = 0.; C = [(500, 185), (1190, 215), (590, 610), (1130, 620)]; EY = [[(543, 157), (564, 243)], [(1187, 213), (1155, 293)], [(585, 568), (672, 637)], [(1146, 570), (1056, 638)]]; T = (.45, 1.05, 1.75, 2.35)
    def __init__(s):
        s.a = load('M47'); mo = poly([(-20, 618), (130, 618), (255, 690), (320, 690), (285, 520), (420, 410), (600, 385), (765, 430), (800, 640), (700, 850), (600, 960), (-20, 960)], 5); fa = poly([(1690, 552), (1560, 588), (1435, 655), (1345, 680), (1312, 560), (1275, 470), (1060, 425), (985, 430), (945, 560), (950, 700), (1040, 810), (1130, 870), (1040, 960), (1690, 960)], 5); l = sm(836 * K - xx, -9, 9); r = (1 - mo) * (1 - fa); s.m = [r * l, r * (1 - l), mo, fa]
        an = angles(s.a); s.T = [strokes(lambda x, y, c=c: np.hypot(x / K - c[0], y / K - c[1]) / 760, an, n=9000, jit=.05, seed=470 + i) for i, c in enumerate(s.C)]; s.T = [T - T.min() + .01 for T in s.T]; s.blk = sew(s.a, [(690, 60, 1000, 370)], 96, 47); s.e = [sum(blob(x, y, 34, 26) for x, y in q) for q in s.EY]; s.h = [blob(x, y, 230, 220) for x, y in s.C]
    def __call__(s, t):
        u = t - at(47, 0); k = sum(m * sm(1.45 * ramp(u, w - .15, w + 1.05) - T, 0, .20) for m, T, w in zip(s.m, s.T, s.T_)); f = flick(t, 47); g = pulse(u, 3.05, .25, .5, .8, .45)
        dx = sum(h * 1.7 * math.sin(t * 1.5 + 1.7 * i) for i, h in enumerate(s.h)); dy = sum(h * 2.2 * math.sin(t * 1.25 + 1.1 * i) for i, h in enumerate(s.h)); a = bend(s.a * (1 + sum(s.e) * .55 * g + sum(s.h) * (.10 * g + (f - 1) * 1.5))[..., None], dx, dy); a = cap(a); k = k[..., None]; b = ramp(t, 0, 1.3); return (PAPER * (1 - b) + s.blk * b) * (1 - k) + a * k
    T_ = T
# ---------------------------------------------------------------- 48. too early: the snow, and a flame that nearly goes out
class S48:
    on = at(48, -.12)
    def __init__(s):
        a = load('M48'); h = poly([(764, 446), (800, 446), (826, 456), (806, 472), (780, 470)], 2)[..., None]; a = a * (1 - h) + shift(a, 62, 16) * h * .97; s.a = a; s.f = blob(1252, 595, 15, 44); s.fl = Flame(a, 1252, 642, 26, 112); s.lamp = dist(1252, 600); s.w = poly([(1131, -10), (1446, -10), (1446, 292), (1131, 300)], 1.5) * sm(284 * K - yy, 0, 10 * K); s.b = blob(835, 485, 110, 55); s.body = blob(815, 400, 230, 300) * sm(800 * K - yy, 0, 200 * K)
    def __call__(s, t):
        u = t - at(48, 0); fear = ramp(u, 2.75, 3.35) * (1 - ramp(u, 4.4, 5.5)); k = 1 - .66 * fear + .05 * fear * math.sin(t * 19); dx, dy = fire(t, s.f, 4.5 + 6 * fear); b = math.sin(t * 2.1); a = bend(s.fl(k), dx, dy + 1.8 * s.b * b + 1.1 * s.body * b) * glow(t, s.lamp, 620, 48, 2.6 + 4 * fear) * (1 - .36 * fear * np.exp(-(s.lamp / (760 * K)) ** 2))[..., None]
        a = fall(a, t + 5, 1700, 481, 3.4, 74, 26, (226, 220, 214), .9, box=s.w); return cap(a * (1 + .16 * pulse(u, .85, .3, .8, 1., .4) * s.b)[..., None])
# ---------------------------------------------------------------- 49. the look: only the faces
class S49:
    on = at(49, -.12); PE = [[(735, 140), (870, 130), (945, 175), (945, 300), (985, 360), (955, 560), (1000, 640), (935, 800), (675, 800), (670, 740), (705, 600), (745, 360), (740, 250)], [(950, 85), (1130, 85), (1140, 215), (1255, 290), (1262, 420), (1240, 600), (1195, 700), (1195, 825), (1060, 825), (935, 805), (1000, 640), (955, 560), (985, 340), (955, 230)], [(1245, 190), (1405, 180), (1425, 330), (1475, 400), (1468, 640), (1408, 740), (1405, 850), (1195, 845), (1195, 700), (1240, 600), (1262, 420), (1250, 300)], [(1412, 100), (1690, 100), (1690, 880), (1400, 865), (1408, 740), (1468, 640), (1475, 400), (1425, 330)]]
    def __init__(s):
        a = calm(load('M49'), np.zeros((H, W), np.float32)); s.a = a; w = sew(a, [(480, 12, 740, 112), (480, 150, 690, 330)], 72, 49); v = (yy / K - 722) % 116; v = np.where(v < 58, v, 116 - v) + 874; fl = cv2.remap(a, xx, np.float32(v * K), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); ln = sm(yy, 719 * K, 722 * K)[..., None]; r = sm(xx, 668 * K, 676 * K)[..., None]; s.bare = a * (1 - r) + (w * (1 - ln) + fl * ln) * r
        q = np.stack([poly(p, 5, 3) for p in s.PE]); s.m = [m * r[..., 0] for m in q / np.maximum(q.sum(0), 1)]; an = angles(a); s.T = [order_(an, 490 + i, x) for i, x in enumerate((840, 1090, 1340, 1560))]; s.cl = poly([(560, 380), (590, 372), (668, 500), (655, 580), (590, 705), (520, 690), (590, 560)], 14); s.br = [blob(x, y, 130, 170) for x, y in ((840, 330), (1070, 300), (1330, 370), (1520, 330), (330, 330))]
    def __call__(s, t):
        u = t - at(49, 0); dy = sum(1.6 * b * math.sin(t * 1.7 + 1.3 * i) for i, b in enumerate(s.br)); dx = sway(t, s.cl, 3.4, 2.3); f = s.a
        if u > 3.6: return bend(f, dx, dy)
        k = e = 0
        for m, T, w in zip(s.m, s.T, (.75, 1.35, 1.95, 2.55)): v = 1.35 * ramp(u, w, w + .95) - T; k = k + m * (sm(v, .05, .16) if u > w else 0); e = e + m * (sm(v, 0, .05) * (1 - sm(v, .05, .22)) * .42 if u > w else 0)
        k = k[..., None] if not np.isscalar(k) else np.zeros((H, W, 1), np.float32); e = e[..., None] if not np.isscalar(e) else k * 0; a = s.bare * (1 - k) + f * k; a = a * (1 - e) + rgb(232, 172, 116) * CHALK * e
        return bend(a, dx, dy)
def order_(an, seed, x0, sc=1.):
    T = strokes(lambda x, y: (np.hypot(x / K - x0, (y / K - 260) * .9) / 760) * sc, an, n=9000, jit=.06, seed=seed); return T - np.percentile(T, .3)
# ---------------------------------------------------------------- 49b. the room of act 2, at night: they look away, and the mother hides her eyes
class S49b:
    on = at(49, 5.15); MO = [(1160, 212), (1240, 212), (1256, 270), (1258, 330), (1266, 358), (1290, 360), (1308, 392), (1332, 430), (1350, 470), (1362, 520), (1372, 570), (1370, 640), (1395, 690), (1428, 760), (1430, 792), (1404, 818), (1470, 848), (1470, 872), (1030, 874), (1004, 835), (1004, 790), (1040, 768), (1058, 738), (1096, 690), (1100, 648), (1118, 580), (1130, 520), (1138, 450), (1112, 424), (1094, 390), (1094, 320), (1110, 288), (1130, 254), (1154, 236)]
    def __init__(s):
        a, b = load('M49b'), load('M49c'); s.a = a; m = poly(s.MO, 2.5); w = sm(blur(m, 8), .9, 1.); q = blur(w, 60) + 1e-3; g = np.stack([(blur(a[..., i] * w, 60) / q + 2) / (blur(b[..., i] * w, 60) / q + 2) for i in range(3)], -1).clip(.5, 1.6); s.b = a * (1 - m[..., None]) + b * g * m[..., None]; s.m = m; hb = poly([(1080, 380), (1100, 340), (1113, 312), (1148, 295), (1156, 274), (1180, 265), (1215, 270), (1242, 298), (1250, 335), (1256, 372), (1290, 372), (1290, 400), (1080, 400)], 2, 1); o = (m * (1 - hb) * sm(372 * K - yy, 0, 6 * K) * sm(xx, 1116 * K, 1126 * K))[..., None]; s.b = s.b * (1 - o) + shift(a, 0, -115) * o
        s.T = strokes(lambda x, y: np.clip((720 - y / K) / 420, 0, 1) + .25 * np.clip(np.abs(x / K - 1200) / 260, 0, 1), angles(b), n=26000, L=46, wd=10, jit=.09, seed=492); s.T -= np.percentile(s.T, .5); s.f = blob(730, 570, 17, 46); s.lamp = dist(730, 575); s.mid = blob(360, 440, 210, 230); s.rest = blob(1390, 420, 190, 200); s.sl = blob(1210, 520, 130, 190)
    def __call__(s, t):
        u = t - at(49, 0); k = sm(1.45 * ramp(u, 6.25, 7.15) - s.T, 0, .16)[..., None]; a = s.a * (1 - k) + s.b * k; dx, dy = fire(t, s.f, 4.5); return cap(bend(a, dx, dy + 2.4 * s.mid * math.sin(t * 2.6) + 1.2 * s.rest * math.sin(t * 1.5) + 1.6 * s.sl * ramp(u, 7., 7.3) * math.sin(t * 2.4)) * glow(t, s.lamp, 620, 49, 2.6))
# ---------------------------------------------------------------- 50. the omen: the cord leaves the cloth for the branch
class S50:
    on = at(50, -.12); C0 = [(918, 802), (946, 797), (978, 797), (1010, 805), (1040, 811), (1075, 803), (1106, 788), (1140, 782), (1161, 790), (1180, 812), (1206, 826), (1240, 829), (1276, 829)]; HX, HY = 1046, 284
    def __init__(s):
        a = load('M50'); s.a = a; c = curve(s.C0, 8); i = np.linspace(0, len(c) - 1, 60); s.c0 = np.stack([np.interp(i, range(len(c)), c[:, j]) for j in (0, 1)], 1)[::-1]; m = np.zeros((H, W), np.uint8); cv2.polylines(m, [np.int32(s.c0 * K)], False, 255, int(54 * K)); m = blur(m.astype(np.float32) / 255, 2.); s.cord = np.zeros((H, W), np.uint8); cv2.polylines(s.cord, [np.int32(s.c0 * K)], False, 255, int(9 * K)); s.cord = blur(s.cord.astype(np.float32) / 255, 1.5); v = (xx / K - 918) % 280; v = np.where(v < 140, v, 280 - v) + 765; s.bare = mend(a, m, cv2.remap(a, np.float32(v * K), yy, cv2.INTER_CUBIC), near=poly([(760, 750), (1310, 750), (1430, 875), (760, 875)], 3))
        s.win = poly([(468, 54), (1290, 54), (1290, 520), (468, 520)], 2); l = blur(a, 1.2) @ GREY; tree = sm(62 - blur(l, .8), 0, 22) * s.win; sky = s.win * (1 - poly([(740, 440), (770, 330), (790, 260), (850, 200), (905, 240), (890, 330), (890, 440)], 14)) * sm(430 * K - yy, 0, 40 * K); s.tw = blur(s.win, 12) * sky * np.clip(np.hypot(xx / K - 840, yy / K - 330) / 330, 0, 1.2) * sm(xx, 640 * K, 730 * K); z = poly([(466, 198), (560, 198), (600, 228), (700, 234), (700, 248), (560, 256), (466, 254)], 3); s.cl = blur(z * sm(l, 88, 128), 1.); s.nc = mend(a, blur(cv2.dilate(s.cl, np.ones((9, 9), np.uint8)), 1.5) * s.win, shift(a, 6, 100), near=s.win, seen=z); s.moon = dist(650, 157); s.moond = sm(63 * K - s.moon, 0, 3); s.sk = s.win * sm(l, 40, 90); s.ins = 1 - s.win; s.cm = noise(501, 34)
        r = np.random.default_rng(5); b = np.zeros((H, W), np.float32)
        for x, y, w, h in ((-150, 6, 80, 20), (-70, -8, 95, 30), (20, 2, 110, 36), (110, -4, 90, 26), (180, 8, 70, 16)): b = np.maximum(b, np.exp(-((xx / K - 650 - x) / w) ** 4 - ((yy / K - 157 - y) / h / 1.5) ** 2))
        s.big = np.clip(sm(b + .10 * noise(502, 9) + .12 * noise(503, 30), .28, .72), 0, 1); s.bt = np.clip(.78 + .20 * noise(504, 1.5) + .16 * noise(505, 12), .3, 1.3)
    def rope(s, u):
        """Where the cord is: on the cloth, in the air, then on the branch, its loose end in the wind."""
        n = len(s.c0); p = ramp(u, 5.35, 6.95); v = np.linspace(0, 1, n); th = .16 * math.sin(2.1 * (u - 6.6)) * ramp(u, 6.7, 7.4) + .10 * math.sin(3.4 * u + 1) * ramp(u, 6.9, 8); L = 158.; ang = th * (.45 + .9 * v ** 1.5); X = s.HX + np.cumsum(np.sin(ang)) * L / n; Y = s.HY + np.cumsum(np.cos(ang)) * L / n; h = np.stack([X, Y], 1); q = np.clip(1.75 * p - .75 * v, 0, 1); q = (q * q * (3 - 2 * q))[:, None]; c = s.c0 * (1 - q) + h * q; b = np.sin(np.pi * q[:, 0]); c[:, 0] += 34 * b * np.sin(7 * v - 5 * u); c[:, 1] -= 26 * b * np.cos(6 * v + 3 * u); return c, 1 - q[:, 0] * .45
    def __call__(s, t):
        u = t - at(50, 0); cv = ramp(u, 7.7, 10.3); n = ramp(u, 8.55, 9.7) * (1 - 0); a = s.nc if u > 5.2 else s.a; lift = ramp(u, 5.2, 5.4)
        if u > 5.2: c = s.cl[..., None]; m = 60 * ramp(u, 5.2, 9) ; e = s.cl * (1 - ramp(u, 7.4, 8.6)); a = a * (1 - e[..., None]) + s.a * e[..., None]
        if lift > 0: h = (s.a - s.bare) * lift; a = a - h
        a = bend(a, s.tw * (3.2 * math.sin(t * 1.6) + 1.8 * np.sin(t * 2.7 + xx * .013)), s.tw * 1.4 * np.sin(t * 2.0 + xx * .010)); g = pulse(u, 2.85, .25, .9, 1.2, .35) * (1 - lift); a = a * (1 + .75 * g * s.cord)[..., None]
        if u > 5.2:
            c, w = s.rope(u); ln, ed = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32); P16 = np.int32(c * K * 16)
            for i in range(len(c) - 1): j = [P16[i:i + 2]]; cv2.polylines(ed, j, False, 1., int(round(11 * w[i])), cv2.LINE_AA, 4); cv2.polylines(ln, j, False, 1., max(3, int(round(6 * w[i]))), cv2.LINE_AA, 4)
            kn = ramp(u, 6.2, 6.7)
            if kn > 0: q = np.int32(curve([(s.HX - 1, s.HY + 3), (s.HX - 5, s.HY - 8), (s.HX - 2, s.HY - 20), (s.HX + 4, s.HY - 23)], 6) * K * 16); cv2.polylines(ed, [q], False, kn, 7, cv2.LINE_AA, 4); cv2.polylines(ln, [q], False, kn, 4, cv2.LINE_AA, 4)
            a = lay(a, blur(ed, .7) * lift, (24, 18, 16), .9); a = lay(a, blur(ln, .6) * np.clip(.92 + .14 * GR1, .5, 1.1) * lift, (240, 212, 170), 1.)
        a = a * (1 + (s.moond * .05 + .10 * np.exp(-(s.moon / (170 * K)) ** 2) * s.sk) * math.sin(t * 1.3))[..., None]
        if cv > 0:
            x = -330 * (1 - cv); m = move(s.big, x) * s.win * sm(xx, 468 * K, 500 * K); d = np.exp(-(s.moon / (105 * K)) ** 2) * (1 - n * .3); col = (rgb(116, 100, 84) * s.bt[..., None]) * (.62 + .55 * d[..., None]); a = a * (1 - n * (.42 * s.ins + .24 * s.win * (1 - s.moond)))[..., None]; k = (m * .96)[..., None] * (1 - .0 * d[..., None]); a = a * (1 - k) + col * k
        return a
# ---------------------------------------------------------------- 51. « enfants démons »: a shadow gets two teeth, then two horns
class S51:
    on = at(51, -.12); X0, Y0, R = 1075, 330, 196
    HEAD = [(-.86, -.50), (-.97, -.22), (-.95, .02), (-.87, .17), (-.93, .27), (-.985, .34), (-.88, .42), (-.89, .52), (-.64, .56), (-.62, .70), (-.84, .74), (-.84, .84), (-.78, 1.00), (-.56, 1.12), (-.28, 1.12), (-.36, 1.30), (-.72, 1.62), (-.90, 2.1), (1.16, 2.1), (1.05, 1.62), (.72, 1.26), (.74, 1.0), (1.0, .50), (1.08, .0), (.88, -.58), (.44, -.93), (0, -1.04), (-.45, -.90)]
    MOUND = [(-1.0, 1.62), (-1.03, 1.70), (-1.04, 1.76), (-1.05, 1.8), (-1.05, 1.82), (-1.05, 1.84), (-1.05, 1.86), (-1.05, 1.88), (-1.05, 1.9), (-1.05, 1.92), (-1.05, 1.94), (-1.05, 1.96), (-1.05, 1.98), (-1.04, 2.0), (-1.03, 2.02), (-1.02, 2.05), (-1.0, 2.07), (-.9, 2.1), (.6, 2.1), (.62, 1.95), (.60, 1.85), (.56, 1.75), (.48, 1.64), (.36, 1.55), (.15, 1.48), (-.2, 1.45), (-.55, 1.47), (-.82, 1.53)]
    TEETH = [[(-.825, .765), (-.818, .665), (-.765, .655), (-.752, .755)], [(-.742, .755), (-.734, .645), (-.68, .635), (-.668, .735)]]; HORN = [[(-.62, -.74), (-.64, -.94), (-.76, -1.18), (-.52, -1.08), (-.36, -.90)], [(.04, -1.0), (.10, -1.18), (.05, -1.42), (.28, -1.24), (.36, -.92)]]; HB = [(-.52, -.80), (.21, -.95)]
    def __init__(s):
        s.a = load('M51'); s.f = blob(490, 640, 17, 50); s.fl = Flame(s.a, 490, 686, 28, 134); s.lamp = dist(490, 640); s.wall = sm(722 * K - yy, 0, 5) * (1 - poly([(724, 730), (726, 700), (750, 670), (800, 656), (850, 655), (880, 648), (930, 650), (975, 668), (993, 700), (990, 730)], 1.5)); s.soft = noise(511, 14)
    def Q(s, p): return np.float32([(s.X0 + s.R * x, s.Y0 + s.R * y) for x, y in p])
    def __call__(s, t):
        u = t - at(51, 0); g = ramp(u, .05, 1.10); a = s.fl(1.) ; dx, dy = fire(t, s.f, 4.5); a = bend(a, dx, dy) * glow(t, s.lamp, 700, 51, 2.8); p = s.Q(s.MOUND) * (1 - g) + s.Q(s.HEAD) * g; m = np.zeros((H, W), np.float32); I = lambda q: [np.int32(curve(np.vstack([q, q[:1]]), 8) * K * 16)]; J = lambda q: [np.int32(np.float32(q) * K * 16)]; cv2.fillPoly(m, I(p), 1., cv2.LINE_AA, 4); m = sm(blur(m, 5), .38, .62); te, ho = ramp(u, 1.18, 1.50), ramp(u, 2.72, 3.22); o = ho * (1 + .10 * math.sin(math.pi * ramp(u, 3.0, 3.4)))
        if te > 0:
            for q in s.TEETH: q = np.float32(q); b = q[[0, 3]].mean(0); cv2.fillPoly(m, J(s.Q(b + (q - b) * (1, te))), 1., cv2.LINE_AA, 4)
        if ho > 0:
            for q, b in zip(s.HORN, s.HB): b = np.float32(b); cv2.fillPoly(m, I(s.Q(b + (np.float32(q) - b) * o)), 1., cv2.LINE_AA, 4)
        w = 1 + .010 * math.sin(t * 5.1) + .007 * math.sin(t * 8.3); m = turn(m, s.X0, 724, .008 * math.sin(t * 3.7)); m = cv2.warpAffine(m, np.float32([[1, 0, 0], [0, w, 724 * K * (1 - w)]]), (W, H)); k = blur(m, 1.6 + 1.2 * (1 - g)) * s.wall * np.clip(.95 + .06 * GR1 + .03 * s.soft, .7, 1.05) * (.35 + .50 * ramp(u, -.1, .5)); a = a * (1 - k[..., None] * rgb(.90, .94, .96)); return cap(a)
# ---------------------------------------------------------------- 52. twins: the door opens on the husband, and shuts
class S52:
    on = at(52, -.12); X0, X1, Y1 = 968, 1373, 797
    def __init__(s):
        a = load('M52'); s.a = a; s.f = blob(843, 610, 17, 44); s.lamp = dist(843, 615); v = (yy / K - 45) % 860; v = np.where(v < 430, v, 860 - v) + 60; h = (xx / K - 1373) % 380; h = np.where(h < 190, h, 380 - h) + 125; wall = cv2.remap(a, np.float32(h * K), np.float32(v * K), cv2.INTER_CUBIC) * .92; q = (sm(xx, 1371 * K, 1374 * K) * sm(yy, 34 * K, 38 * K) * sm(s.Y1 * K - yy, -2, 2))[..., None]; s.r = a * (1 - q) + wall * q; fe = poly([(1040, 780), (1310, 780), (1310, 846), (1040, 846)], 4) * sm(yy, 796 * K, 800 * K); s.nf = mend(a, fe, shift(a, 285), near=sm(yy, 800 * K, 803 * K) * sm(xx, 1000 * K, 1020 * K)); s.fe = sm(yy, (s.Y1 - 2) * K, (s.Y1 + 1) * K)
        wd = s.X1 - s.X0; z = 384 / wd; x = np.arange(int(wd * K)) / K * z; X = np.where(x < 192.5, 1373 + x, np.where(x < 277.5, 1373 + x - 85, 1373 + x - 85)); X = np.minimum(X, 1671.); py, px = np.mgrid[int(36 * K):int(s.Y1 * K), 0:len(x)].astype(np.float32); s.p = cv2.remap(a, np.tile(np.float32(X * K), (py.shape[0], 1)), py, cv2.INTER_CUBIC); s.py = int(36 * K); s.b = [ell(388, 640, 100, 104, .6), ell(592, 640, 92, 106, .6)]; s.mom = blob(470, 480, 170, 260); s.who = blob(1140, 160, 80, 110)
    def __call__(s, t):
        u = t - at(52, 0); o = ramp(u, 3.05, 4.05) * (1 - ramp(u, 6.45, 7.22)); x = s.X0 + (s.X1 - s.X0) * o; f = s.r * (1 + .10 * pulse(u, 4.3, .3, 1., .8, .4) * s.who)[..., None]
        k = (s.fe * sm(xx, (x - 2) * K, (x + 2) * K))[..., None]; a = f * (1 - k) + s.nf * k; X = x * K; i = int(math.floor(X)); p = s.p if X == i else cv2.warpAffine(s.p, np.float32([[1, 0, X - i], [0, 1, 0]]), (s.p.shape[1], s.p.shape[0]), borderMode=cv2.BORDER_REPLICATE); n = min(p.shape[1], W - i); y0, h = s.py, p.shape[0]; sh = np.exp(-np.maximum(X - xx[y0:y0 + h], 0) / 9) * (xx[y0:y0 + h] < X) * .55 * (o > .002) * (o < .998); a = a.copy(); a[y0:y0 + h] *= (1 - sh)[..., None]; a[y0:y0 + h, i:i + n] = p[:, :n] * (1 + .06 * (1 - o))
        dx, dy = fire(t, s.f, 4.5); wd = pulse(u, 6.6, .3, .3, .7, 0) + pulse(u, 3.3, .3, .4, .8, 0); a = bend(a, dx + s.f * 9 * wd, dy + 1.5 * s.mom * math.sin(t * 1.9)) * glow(t, s.lamp, 560, 52, 2.6 + 2 * wd); return cap(a * (1 + .42 * s.b[0] * pulse(u, .60, .25, .3, .8, .25) + .42 * s.b[1] * pulse(u, 1.10, .25, .4, .9, .25))[..., None])
# ---------------------------------------------------------------- 53. « autant de petits à la fois »
class S53:
    on = at(53, -.12); B = [(546, 692), (696, 838), (838, 978), (1000, 1121), (1143, 1284), (1298, 1434)]
    def __init__(s):
        a = calm(load('M53'), np.zeros((H, W), np.float32)); s.a = a; raw = cv2.imread(f'{HERE}/img/M53.png'); s.k = []; kk = np.ones((5, 5), np.uint8)
        for x0, x1 in s.B:
            m = np.zeros(raw.shape[:2], np.uint8); cv2.grabCut(raw, m, (x0 - 6, 572, x1 - x0 + 12, 216), np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_RECT); g = np.uint8((m == 1) | (m == 3)); g = np.maximum(g, np.zeros_like(g)); e = np.zeros_like(g); cx = (x0 + x1) // 2; cv2.ellipse(e, (cx, 633), (45, 40), 0, 0, 360, 1, -1); cv2.ellipse(e, (cx, 722), (60, 60), 0, 0, 360, 1, -1); cv2.rectangle(e, (cx - 68, 588), (cx + 68, 640), 1, -1); g = cv2.morphologyEx(np.maximum(g, e), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); g = cv2.dilate(g, np.ones((17, 17), np.uint8)); s.k.append(blur(cv2.resize(np.float32(g), (W, round(941 * K)))[:H], 2.))
        al = np.maximum.reduce(s.k); al = blur(cv2.dilate(al, np.ones((int(34 * K), int(24 * K)), np.uint8)), 3); ed = [500] + [(s.B[i][1] + s.B[i + 1][0]) / 2 for i in range(5)] + [1475]; s.rest = [sm(xx, (p - 3) * K, (p + 3) * K) * sm((q + 3) * K - xx, 0, 6 * K) * sm(yy, 530 * K, 545 * K) for p, q in zip(ed[:-1], ed[1:])]; X, Y = xx / K, yy / K; y = np.where(Y > 562, 562 - (Y - 562) * .56, Y); L = lambda v: np.interp(v, (500, 550, 600, 650, 665), (1098, 1106, 1126, 1146, 1150)); R = lambda v: np.interp(v, (500, 550, 600, 650, 665), (1384, 1411, 1433, 1441, 1443)); q = np.clip((X - L(Y)) / (R(Y) - L(Y)), 0, 1); x = X - ((L(Y) - L(y)) * (1 - q) + (R(Y) - R(y)) * q) * sm(X, 1040, 1085) * sm(1500 - X, 0, 40); top = cv2.remap(a, np.float32(x * K), np.float32(y * K), cv2.INTER_CUBIC); v = (X - 1456) % 136; v = np.where(v < 68, v, 136 - v) + 1456; rail = cv2.remap(a, np.float32(v * K), yy, cv2.INTER_CUBIC); r0, r1 = 663, 712; A1 = sm(Y, r0 - 1.5, r0 + 1.5); A2 = sm(Y, r1 - 5, r1 + 5)
        b1 = a * (1 - al[..., None]) + top * al[..., None]; b2 = a * (1 - al[..., None]) + rail * al[..., None]; b3 = mend(a, al, shift(a, 0, 66), near=sm(Y, r1 + 6, r1 + 10) * sm(835 - Y, 0, 4), seen=al); s.bare = b1 * (1 - A1)[..., None] + b2 * (A1 * (1 - A2))[..., None] + b3 * A2[..., None]
        an = angles(a); T = strokes(lambda x, y: (780 - y / K) / 205, an, n=12000, L=44, wd=11, jit=.07, seed=53); s.T = T - .02; s.straw = sm(yy, 700 * K, 730 * K) * sm(858 * K - yy, 0, 20 * K); s.st = noise(531, 16); s.sun = noise(532, 90) * sm(np.minimum(xx, W - xx), 0, 420); s.sh = poly([(181, 0), (1530, 0), (1530, 660), (181, 660)], 3); s.wo = blob(1260, 330, 170, 330) * s.sh; s.tail = blob(110, 735, 30, 34); s.cat = blob(410, 600, 90, 110)
    def __call__(s, t):
        u = t - at(53, 0); a = s.bare; rs = 0
        for i, m in enumerate(s.k):
            w = 3.55 + .36 * i; v = u - w
            if v > 0: a = draw(a, s.a, m, s.T, 1.5 * ramp(v, 0, .55)) if v < .55 else a * (1 - m[..., None]) + s.a * m[..., None]; q = (s.rest[i] * (1 - m) * ramp(v, .2, .85))[..., None]; a = a * (1 - q) + s.a * q; rs = rs + blob(sum(s.B[i]) / 2, 775, 90, 40) * math.exp(-v * 2.6) * math.sin(v * 17)
        a = bend(a, 1.8 * s.wo * math.sin(t * 1.3) + 3 * s.straw * rs * s.st + s.tail * 5 * math.sin(t * 2.6) + 1.2 * s.cat * math.sin(t * 1.1), 5 * s.straw * rs + 2.0 * s.wo * math.sin(t * 1.7)); return a * (1 + s.sh * .035 * np.roll(s.sun, int(t * 26) % W, 1))[..., None]
# ---------------------------------------------------------------- 54. the woman by the pond, and what the water shows
class S54:
    on = at(54, -.12)
    def __init__(s):
        s.a = load('M54'); s.wt = sm(yy, 600 * K, 612 * K); s.dp = ((yy / K - 600) / 341).clip(0, 1); s.reed = np.maximum(blob(190, 300, 190, 150), blob(1580, 320, 130, 150)) * sm(500 * K - yy, 0, 240 * K); s.b = [ell(x, 412, 60, 40, .6) for x in (1082, 1197, 1306, 1402)]; s.bw = [ell(x, 722, 60, 30, .6) for x in (1084, 1196, 1300, 1398)]; s.d = dist(795, 840, 1.9, .62); s.face = blob(812, 185, 60, 60)
        if has('M54b'): s.z = load('M54b'); s.fm = s.wt * poly([(540, 600), (985, 600), (985, 960), (540, 960)], 26); s.n = noise(541, 24)
    def __call__(s, t):
        u = t - at(54, 0); f = s.a
        if has('M54b'): k = (s.fm * sm(2.1 * ramp(u, 5.55, 6.75) - s.d / (330 * K) + .10 * s.n, 0, .5))[..., None]; f = f * (1 - k) + s.z * k
        r = max(0, u - 5.45); R = r * 330 * K; e = s.wt * np.exp(-((s.d - R) / (115 * K)) ** 2) * math.exp(-r * .55) * (r > 0); w = np.sin((s.d - R) * .085); b = 1.1 + 5 * pulse(u, 5.75, .3, .35, .9, 0); dx = s.wt * (.4 + .6 * s.dp) * b * np.sin(yy * .15 - t * 2.4 + 1.2 * np.sin(xx * .008 + t * .6)) + e * 13 * w; dy = s.wt * .8 * np.sin(yy * .10 + t * 1.8) + e * 5 * w
        g = sum(.34 * pulse(u, 2.55 + .24 * i, .2, .5, .9, .2) * (p + .8 * q) for i, (p, q) in enumerate(zip(s.b, s.bw))); a = bend(f * (1 + g)[..., None], dx + sway(t, s.reed, 4.2, 1.4), dy); return cap(a * (1 + e * .30 * np.maximum(w, 0))[..., None] + (e * 9 * np.maximum(w, 0) ** 2)[..., None] * rgb(1., .9, .76))
# ---------------------------------------------------------------- 55. the balance leans to the horse, then finds its level
class S55:
    on = at(55, -.12); C = (835, 106); L, R_ = (381, 106), (1288, 106)
    def __init__(s):
        a = calm(load('M55'), np.zeros((H, W), np.float32)); s.a = a; paper = sew(a, [(890, 160, 1150, 330), (620, 160, 788, 560), (15, 120, 170, 700)], 84, 55); s.pl = poly([(360, 126), (402, 126), (425, 160), (520, 340), (615, 565), (615, 684), (160, 684), (160, 565), (262, 400), (340, 160)], 3); s.pr = poly([(1267, 126), (1309, 126), (1330, 160), (1420, 340), (1516, 565), (1516, 684), (1064, 684), (1064, 565), (1170, 340), (1245, 160)], 3); s.bm = poly([(300, 78), (836, 66), (1370, 78), (1370, 136), (836, 142), (300, 136)], 3); al = np.maximum.reduce([s.pl, s.pr, s.bm]); s.post = poly([(805, 20), (866, 20), (866, 700), (805, 700)], 1.)[..., None]
        e = (sm(al, 0, .6))[..., None]; s.bg = a * (1 - e) + paper * e; s.sh = noise(551, 70) * sm(np.minimum(xx, W - xx), 0, 420)
    def __call__(s, t):
        u = t - at(55, 0); q = 0 if u < 3.0 else .125 * (1 - math.exp(-2.2 * (u - 3.0)) * (math.cos(3.6 * (u - 3.0)) + .6 * math.sin(3.6 * (u - 3.0)))); r = u - 5.25; th = -(q if r < 0 else .125 * math.exp(-1.35 * r) * (math.cos(3.4 * r) + .4 * math.sin(3.4 * r)) * 1.) + .004 * math.sin(t * 1.4); a = s.bg.copy()
        for m, (x, y), ph in ((s.pl, s.L, 0.), (s.pr, s.R_, 1.4)):
            c, z = math.cos(th), math.sin(th); X, Y = x - s.C[0], y - s.C[1]; dx, dy = c * X - z * Y - X, z * X + c * Y - Y; sw = .010 * math.sin(t * 2.3 + ph) + swing(u, 3.05, .030, .75, .9) * (1 if ph else -1) + swing(u, 5.3, .024, .7, .8); k = turn(m, x, 140, sw, dx, dy)[..., None]; a = a * (1 - k) + turn(s.a, x, 140, sw, dx, dy, cv2.INTER_CUBIC) * k
        k = turn(s.bm, *s.C, th)[..., None]; a = a * (1 - k) + turn(s.a, *s.C, th, flags=cv2.INTER_CUBIC) * k; a = a * (1 - s.post) + s.a * s.post; return a * (1 + .018 * np.roll(s.sh, int(t * 20) % W, 1))[..., None]
# ---------------------------------------------------------------- 56. « un troisième pouvait être de trop »
class S56:
    on = at(56, -.12)
    def __init__(s):
        a = load('M56'); s.a = a; s.p = poly([(1194, 262), (1228, 240), (1400, 234), (1550, 240), (1600, 280), (1608, 370), (1585, 424), (1480, 442), (1250, 440), (1194, 390)], 4, 3); s.bare = mend(a, s.p, shift(a, 0, -192), seen=s.p, c=.8); an = np.full((H, W), -.35, np.float32); T = strokes(lambda x, y: (x / K - 1200) / 420, an, n=14000, L=80, wd=16, jit=.09, seed=56); s.T = T; n = noise(561, 40)
        band = lambda x: sm(1.12 - ((xx / K - x - .22 * (yy / K - 300)) / 235) ** 2 + .05 * n, 0, .55) * sm(900 * K - yy, 0, 420 * K); s.b = [band(375), band(870), band(1405)]; s.fa = [blob(375, 310, 110, 110), blob(885, 350, 100, 100)]; s.q = blob(560, 640, 620, 230) * sm(yy, 470 * K, 640 * K); s.he = [blob(370, 290, 170, 170), blob(870, 340, 160, 160)]
    def __call__(s, t):
        u = t - at(56, 0); a = s.a; g = [ramp(u, 3.95, 4.55), ramp(u, 4.30, 4.90), pulse(u, 5.05, .3, .35, .7, 0.)]; k0 = .5 * pulse(u, .6, .4, 1.2, 1., .0); v = u - 5.72
        if v > 0: k = (sm(1.35 * ramp(v, 0, .95) - s.T, 0, .14) * s.p)[..., None]; a = a * (1 - k) + s.bare * k; a = dust(a, v - .1, s.p * sm(blur(s.a, .8) @ GREY, 60, 100), 230, 56, (216, 178, 132), (130, -44), 1.2, 1.6, .85)
        dy = sum(h * 1.3 * math.sin(t * 1.5 + i) for i, h in enumerate(s.he)) * .5 + s.q * 4.6 * math.sin(t * 1.5 + .4); a = bend(a, 0, dy); c = rgb(.94, 1., 1.10); L = s.b[0] * (.38 * g[0] + .3 * k0) + s.b[1] * (.38 * g[1] + .3 * k0) + s.b[2] * .30 * g[2] + s.fa[0] * .16 * g[0] + s.fa[1] * .16 * g[1]; return cap(a * (1 + L[..., None] * c))
# ---------------------------------------------------------------- 57. the wheel of the twelve animals stops on the horse
class S57:
    on = at(57, -.12); C = (836, 451)
    def __init__(s):
        a = load('M57'); s.a = a; X, Y = xx / K - s.C[0], yy / K - s.C[1]; r = np.hypot(X, Y); s.ring = sm(r, 230, 236) * sm(410 - r, 0, 8); s.th = (np.arctan2(X, -Y) / (2 * np.pi)) % 1; s.f = blob(1441, 395, 17, 44); s.lamp = dist(1441, 410); l = blur(a, .7) @ GREY; s.an = sm(l, 62, 120); s.hand = poly([(-20, 530), (150, 505), (240, 380), (300, 350), (330, 130), (420, 95), (450, 170), (385, 385), (380, 470), (300, 590), (262, 740), (200, 715), (200, 960), (-20, 960)], 9, 6); s.fl = Flame(a, 1441, 447, 28, 112); s.cen = np.exp(-(r / 210) ** 4)
    def pos(s, u):
        """The light's place on the wheel, in turns: it runs, slows down and stops at the bottom, on the horse."""
        v = np.clip((u - .55) / 5.15, 0, 1); return 2.5 * (1 - (1 - v) ** 2.35)
    def __call__(s, t):
        u = t - at(57, 0); p = s.pos(u); st = ramp(u, 5.45, 5.95); d = np.abs((s.th - p + .5) % 1 - .5) * 12; tr = ((p - s.th) % 1) * 12; v = 12 * (s.pos(u + .03) - s.pos(u - .03)) / .06; e = sm(1.0 - d, .30, .62) * ramp(u, .2, .7); tail = np.exp(-tr / max(.05, .16 * min(v, 9))) * (tr < 7) * ramp(u, .4, .9) * min(1, v / 2.5) * .55; g = s.ring * np.maximum(e, tail)
        a = s.fl(1 - .35 * st * (1 - .4 * ramp(u, 6.8, 7.5)) + .05 * st * math.sin(t * 17)); dx, dy = fire(t, s.f, 4.5 + 5 * st); q = st * .004 * math.sin(t * 31) + .003 * math.sin(t * 1.7); h = s.hand[..., None]; ht = turn(s.hand, 60, 800, q)[..., None]; a = a * (1 - ht) + turn(a, 60, 800, q) * ht; a = bend(a, dx, dy) * glow(t, s.lamp, 620, 57, 2.4 + 4 * st)
        a = a * (1 + (g * (.35 + .75 * s.an) * (1 + .35 * st))[..., None] * rgb(1.15, .95, .70)) + (g * (1 - s.an) * 14)[..., None] * rgb(1., .55, .22); return cap(a) * (1 - ramp(t, END - 1.05, END - .1))
SC = [S47, S48, S49, S49b, S50, S51, S52, S53, S54, S55, S56, S57]; CUTS = [(836, 470), (1252, 600), (560, 520), (730, 575), (1090, 800), (490, 640), (1170, 500), (980, 700), (800, 800), (836, 420), (1400, 340)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act6')
