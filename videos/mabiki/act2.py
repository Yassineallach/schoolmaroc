"""Mabiki, act 2 « Garder ou renvoyer » (clips 12-23) in charcoal.   python3 act2.py [still t t ... | part numbers]"""
from charcoal import *
import act1
from act1 import calm, dull, glow, sew
A, END = clock(12, 23, .5)
def at(c, s): return A[c] + s
def low(v, k, s=9):
    """The light of a zone, taken from what is around it."""
    A, B = [cv2.resize(m, (W // 8, H // 8), interpolation=cv2.INTER_AREA) for m in (v * k[..., None], k)]; n = d = 0
    for f, g in ((.4, 1.), (1., .02), (2.6, .0004)): n, d = n + blur(A, s * f) * g, d + blur(B, s * f) * g
    return cv2.resize(blur(n / np.maximum(d, 1e-9)[..., None], 1.5), (W, H), interpolation=cv2.INTER_CUBIC)
def mend(a, hole, src, s=9, near=None, c=.62, d=25, seen=None):
    """The picture as if the thing in the hole had never been there: the ground's own texture, in the light of its surroundings."""
    w = 1 - cv2.dilate(np.float32((hole if seen is None else seen) > .02), np.ones((d, d), np.uint8)); w = w if near is None else w * near; x = np.clip(src / np.maximum(blur(src, 40), 6), .1, 2.8) ** c; f = low(a, w, s) * x / np.maximum(blur(x, 40), .5); h = hole[..., None]; return a * (1 - h) + f * h
def fold(a, top, y0, y1, step=83, left=1):
    """Floor boards made of the clean boards between y0 and y1, turned over and slid at each row."""
    b = y1 - y0; n = np.floor((yy / K - top) / b); v = (yy / K - top) % b; v = np.where(n % 2 == 0, v, b - v) + y0; X = xx + n * step * K * left; return cv2.remap(a, X.astype(np.float32), np.float32(v * K), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
def sides(a, x0, x1, out=None):
    """The same boards, row by row, turned over from what lies to the left and to the right of x0..x1."""
    flat = lambda v: v / np.maximum(blur(v, 40), 6) * 60; q = lambda X: flat(cv2.remap(a, np.float32(X), yy, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT_101)); m = sm(xx, ((x0 + x1) / 2 - 40) * K, ((x0 + x1) / 2 + 40) * K)[..., None]; f = q(2 * x0 * K - xx) * (1 - m) + q(2 * x1 * K - xx) * m
    if out is None: return f
    k = (sm(xx, (x0 - 6) * K, x0 * K) * sm((x1 + 6) * K - xx, 0, 6 * K))[..., None]; return flat(out) * (1 - k) + f * k
def order(ang, seed, jit=.09, slope=(0., 0.), at0=(0, 0), n=16000, **k): T = strokes(lambda x, y: (x / K - at0[0]) * slope[0] + (y / K - at0[1]) * slope[1], ang, n=n, jit=jit, seed=seed, **k); return T - np.percentile(T, .5)
def draw(a, full, mask, T, u):
    """A thing appears under the chalk: pale strokes first, then the drawing."""
    if u <= 0: return a
    k = sm(u - T, .05, .16) * mask; e = (sm(u - T, 0, .05) * mask * (1 - sm(u - T, .05, .22)))[..., None] * .42; k = k[..., None]; a = a * (1 - k) + full * k; return a * (1 - e) + rgb(232, 172, 116) * CHALK * e
CHALK = np.clip(.62 + .38 * noise(207, 1.3), .1, 1.2)[..., None]
def wipe(a, bare, mask, T, u):
    if u <= 0: return a
    k = (sm(u - T, 0, .10) * mask)[..., None]; return a * (1 - k) + bare * k
def move(m, x, y=0): return cv2.warpAffine(m, np.float32([[1, 0, x * K], [0, 1, y * K]]), (W, H), borderValue=0)
def spark(a, x, y, r, g):
    d = dist(x, y); return a * (1 + .55 * g * np.exp(-(d / (r * 9 * K)) ** 2))[..., None] + rgb(255, 196, 120) * (g * np.exp(-(d / (r * K)) ** 2))[..., None] + rgb(255, 130, 40) * (g * .30 * np.exp(-(d / (r * 3.2 * K)) ** 2))[..., None]
def mist(a, m, t, g=.5):
    """Mist that drifts slowly over what is outside."""
    n = np.roll(FOG[0], int(t * 34) % W, 1) + .7 * np.roll(FOG[1], -int(t * 21) % W, 1); k = (np.clip(.5 + .38 * n, 0, 1) * m * g)[..., None]; return a * (1 - k) + rgb(226, 211, 193) * k
FOG = [np.stack([0]) if 0 else cv2.GaussianBlur(np.tile(np.random.default_rng(q).standard_normal((H, W)).astype(np.float32), (1, 1)), (0, 0), sigmaX=150, sigmaY=36, borderType=cv2.BORDER_REFLECT) for q in (201, 202)]; FOG = [f / f.std() for f in FOG]; FOG = [f * sm(np.minimum(xx, W - xx), 0, 260) for f in FOG]
# ---------------------------------------------------------------- 12. « garder l'enfant, ou le renvoyer »: the door opens on the mist
class Door:
    """The room of M12, its left panel open by o (0 shut, 1 open)."""
    def __init__(s):
        s.a = load('M12'); s.f = blob(735, 572, 17, 46); s.lamp = dist(735, 580); b = load('M12b'); k = 615 / 665; M = np.float32([[k, 0, (535 - 818 * k) * K], [0, k, (86 - 132 * k) * K]]); s.out = cv2.warpAffine(b, M, (W, H), flags=cv2.INTER_AREA)
        front = np.maximum.reduce([poly([(330, 560), (400, 500), (440, 478), (500, 462), (540, 460), (572, 474), (590, 500), (598, 535), (594, 570), (575, 600), (552, 618), (520, 636), (470, 650), (330, 665)], 1.2), poly([(684, 607), (700, 602), (718, 601), (717, 575), (724, 555), (730, 528), (738, 528), (746, 555), (752, 575), (750, 601), (775, 602), (791, 610), (784, 628), (768, 642), (815, 640), (828, 655), (826, 668), (815, 672), (815, 735), (795, 735), (793, 676), (678, 676), (678, 735), (656, 735), (656, 672), (645, 668), (645, 654), (662, 638), (708, 642), (694, 630)], 1.2)])
        s.zone = poly([(537, 88), (768, 88), (768, 702), (537, 702)], .8) * (1 - front); l = s.a @ GREY; w = 1 - cv2.dilate(np.float32(front > .02), np.ones((9, 9), np.uint8)); fl = np.clip(1.6 * np.exp(-(s.lamp / (62 * K)) ** 4), 0, 1); clean = np.clip(np.maximum(fl, cv2.dilate(front, np.ones((15, 15), np.uint8))), 0, 1)
        s.panel = mend(s.a, clean * sm(yy, 440 * K, 450 * K), sew(s.a, [(602, 492, 682, 600), (604, 560, 642, 640)], 40, 12), 6, poly([(537, 492), (768, 492), (768, 676), (537, 676)], 1), .9); s.L = blur(s.panel @ GREY, 48)[..., None]
    def __call__(s, t, o, lean=0.):
        d = 236 * o; dx, dy = fire(t, s.f, 4.5); dx = dx + s.f * lean * 7 * np.clip((600 - yy / K) / 60, 0, 1); a = bend(s.a, dx, dy) * glow(t, s.lamp, 480, 12)
        if o <= .001: return a
        P0 = shift(s.panel, -d) * np.clip(s.L / np.maximum(shift(s.L, -d).reshape(H, W, 1), 4), .5, 1.6) * glow(t, s.lamp, 480, 12); gap = sm((537 + d) * K - xx, -1, 1)[..., None]; edge = (1 - .75 * np.exp(-((xx - (537 + d) * K) / 5.) ** 2) * min(1, o * 12))[..., None]
        out = mist(s.out, np.ones((H, W), np.float32), t, .42); z = s.zone[..., None]; return a * (1 - z) + (out * gap + P0 * (1 - gap)) * edge * z
class S12(Door):
    on = 0.
    def __call__(s, t): o = ramp(t, at(12, 4.55), at(12, 6.0)); return Door.__call__(s, t, o, o) * ramp(t, 0, .45)
class S12b:
    on = at(12, 6.35)
    def __init__(s):
        s.a = load('M12b'); s.f = blob(312, 648, 14, 40); s.lamp = dist(312, 650); s.out = poly([(490, 136), (1290, 136), (1290, 797), (490, 797)], 3) * sm(790 * K - yy, 0, 260 * K); s.p = [(312, 628), (430, 560), (600, 610), (760, 690), (905, 640), (942, 545), (946, 500)]
    def __call__(s, t):
        dx, dy = fire(t, s.f, 4); a = bend(s.a, dx, dy) * glow(t, s.lamp, 420, 3); u = np.clip((t - at(12, 6.55)) / 1.85, 0, 1); u = u * u * (3 - 2 * u); p = np.float32(s.p); q = u * (len(p) - 1); i = min(int(q), len(p) - 2); f = q - i; g = lambda j: p[np.clip(j, 0, len(p) - 1)]
        x, y = .5 * ((2 * g(i)) + (g(i + 1) - g(i - 1)) * f + (2 * g(i - 1) - 5 * g(i) + 4 * g(i + 1) - g(i + 2)) * f * f + (3 * g(i) - g(i - 1) - 3 * g(i + 1) + g(i + 2)) * f ** 3)
        a = mist(a, s.out, t, .50); return spark(a, x, y, 11 - 8 * u, ramp(t, at(12, 6.45), at(12, 6.7)) * (1 - ramp(u, .86, 1.)))
# ---------------------------------------------------------------- 13. the parents, the grandparents, the family, the village
class S13:
    on = at(13, -.1)
    def __init__(s):
        s.a = load('M13r'); base = load('M13s'); her = cv2.resize(cv2.imread(HERE + '/img/M13g.png', 0), None, fx=K, fy=K)[:H, :W].astype(np.float32) / 255; her = her if her.shape == (H, W) else cv2.resize(her, (W, H))
        dad = [(510, 640), (530, 560), (545, 520), (560, 482), (590, 456), (655, 427), (672, 412), (668, 375), (680, 335), (700, 317), (720, 304), (742, 302), (754, 308), (760, 321), (786, 335), (804, 360), (809, 392), (802, 432), (786, 450), (830, 470), (850, 500), (866, 550), (880, 640)]
        mum = [(900, 640), (912, 560), (925, 520), (945, 500), (920, 470), (912, 445), (913, 412), (925, 375), (945, 355), (975, 346), (981, 332), (1002, 325), (1026, 330), (1042, 347), (1046, 366), (1058, 385), (1063, 420), (1064, 448), (1080, 454), (1095, 474), (1140, 490), (1166, 520), (1181, 560), (1196, 640)]
        old = [(398, 440), (393, 400), (400, 370), (424, 350), (418, 335), (440, 321), (460, 324), (463, 338), (492, 339), (516, 354), (527, 380), (533, 420), (527, 452), (520, 470), (546, 490), (556, 512), (545, 560), (520, 640), (512, 720), (500, 765), (300, 766), (300, 730), (318, 700), (316, 640), (328, 560), (340, 500), (380, 458), (425, 440)]
        fam = [[(455, 152), (463, 138), (482, 136), (500, 131), (532, 130), (562, 141), (576, 165), (576, 250), (548, 264), (568, 300), (578, 340), (592, 362), (672, 376), (672, 412), (590, 456), (545, 500), (380, 500), (250, 590), (252, 556), (290, 500), (296, 470), (330, 432), (314, 380), (318, 326), (344, 270), (370, 234), (400, 220), (460, 203), (468, 180), (458, 164)], [(584, 240), (584, 208), (598, 180), (624, 164), (625, 148), (650, 138), (676, 141), (692, 160), (698, 200), (697, 236), (722, 252), (742, 270), (751, 297), (750, 312), (700, 330), (672, 380), (590, 368), (574, 330), (572, 300), (580, 268)], [(782, 230), (788, 210), (815, 197), (842, 194), (872, 198), (888, 220), (890, 250), (882, 270), (906, 279), (928, 300), (942, 330), (930, 420), (930, 640), (860, 640), (800, 440), (802, 360), (776, 330), (784, 292)], [(932, 216), (943, 200), (964, 189), (1000, 184), (1032, 184), (1052, 196), (1053, 220), (1044, 240), (1037, 262), (1072, 284), (1097, 309), (1117, 350), (1134, 390), (1146, 440), (1162, 470), (1184, 505), (1188, 560), (1140, 500), (1060, 450), (1040, 340), (980, 326), (936, 340), (936, 246)]]
        fg = np.maximum(poly(dad, 1.), poly(mum, 1.)); G = poly(old, 1.2) * (1 - fg); F = np.maximum.reduce([poly(p, 1.2) for p in fam]) * (1 - fg) * (1 - G); Z = poly([(250, 596), (290, 440), (308, 340), (340, 240), (430, 150), (450, 124), (700, 124), (716, 156), (880, 156), (880, 108), (1345, 108), (1354, 120), (1354, 582), (1186, 582), (900, 600), (520, 600)], 2.) * (1 - fg); Z = np.maximum(Z, G)
        src = sew(base, [(372, 48, 632, 126), (870, 58, 1340, 106)], 48, 13); src = src * (blur(src, 2) * 0 + 1.); p = src
        for x0, x1, ya, yb, ye in ((320, 364, 45, 225, 758), (640, 684, 58, 136, 585), (849, 866, 56, 172, 585)):     # the posts go on down behind them
            h = (yb - ya) * K; v = (yy - ya * K) % (2 * h); v = np.where(v < h, v, 2 * h - v) + ya * K; q = cv2.remap(base, xx, np.float32(v), cv2.INTER_LINEAR); m = (sm(xx, x0 * K - 1, x0 * K + 1) * sm(x1 * K - xx, -1, 1) * sm(ye * K - yy, 0, 6))[..., None]; p = p * (1 - m) + q * m
        fx = np.where(xx / K < 1190, xx, 1190 * K + np.abs(((xx / K - 1190 + 48) % 96) - 48) * K); q = cv2.remap(base, np.float32(fx), yy, cv2.INTER_LINEAR); m = (sm(xx, 1186 * K, 1190 * K) * sm(yy, 520 * K, 526 * K))[..., None]; p = p * (1 - m) + q * m; q = shift(base, 0, 150); m = sm(yy, 756 * K, 762 * K)[..., None]
        s.empty = base * (1 - Z[..., None]) + p * Z[..., None]; s.G = np.maximum(G, her); s.F = F; s.V = np.maximum(Z, her); ang = angles(s.a); s.TG = order(ang, 131, .10); s.TF = order(ang, 132, .10, (.0011, 0.), (300, 0)); s.TV = order(ang, 133, .10, (.0006, 0.), (700, 0)); s.low = dist(840, 1000)
    def __call__(s, t):
        a = draw(s.empty, s.a, s.G, s.TG, t - at(13, 2.40)); a = draw(a, s.a, s.F, s.TF, (t - at(13, 4.10)) * .95); a = draw(a, s.a, s.V, s.TV, (t - at(13, 6.55)) * .9); return a * (1 + (flick(t, 13) - 1) * (1.0 + 2.0 * np.exp(-(s.low / 700) ** 2)))[..., None]
# ---------------------------------------------------------------- 14. the neighbours press
class S14:
    on = at(14, -.12)
    def __init__(s):
        s.a = load('M14'); s.fr = np.clip(1.6 * blur(cv2.dilate(sm(s.a[..., 0] - s.a[..., 2], 55, 85) * ell(818, 229, 20, 14, .1), np.ones((5, 5), np.uint8)), 1.), 0, 1); h = np.clip(ell(820, 228, 19, 14, .5), 0, 1)[..., None]; s.no = s.a * (1 - h) + shift(s.a, 34, 26) * h; s.arm = blob(850, 465, 95, 45); s.jaw = blob(690, 400, 38, 34); s.mum = blob(1330, 260, 110, 130) * sm(400 * K - yy, 0, 120 * K); s.arms = poly([(560, 470), (600, 440), (690, 455), (770, 465), (830, 440), (905, 432), (914, 440), (880, 460), (880, 490), (850, 497), (780, 520), (740, 645), (560, 640)], 1.5); s.near = poly([(660, 680), (1080, 670), (1080, 941), (560, 941), (560, 690)], 2)
    def leaves(s, a, t):
        o, c = np.zeros((H, W), np.float32), np.zeros((H, W, 3), np.float32)
        for i in range(17):
            r = np.random.default_rng(140 + i); v = r.uniform(230, 420); x = (r.uniform(0, 2300) + v * t) % 2300 - 190; y = 120 + r.uniform(0, 760) + 46 * math.sin(t * 1.5 + 2 * i) + 60 * ((x / 1900)); g = 14 + 11 * r.uniform(); an = t * (2.2 + r.uniform()) + i; fl = .25 + .75 * abs(math.sin(t * 2.7 + i)); col = [(196, 104, 46), (158, 92, 52), (120, 86, 62)][i % 3]
            box = (np.array([[-1, 0], [-.4, -.42 * fl], [.35, -.36 * fl], [1, 0], [.35, .36 * fl], [-.4, .42 * fl]]) * g) @ np.array([[math.cos(an), math.sin(an)], [-math.sin(an), math.cos(an)]]) + (x, y); q = [np.int32(box * 16)]; cv2.fillPoly(o, q, 1., cv2.LINE_AA, 4); cv2.fillPoly(c, q, [float(z) for z in col], cv2.LINE_AA, 4); cv2.polylines(c, q, True, (34., 28., 26.), 2, cv2.LINE_AA, 4)
        o = blur(o, .8)[..., None]; c = blur(c, .8); return a * (1 - o) + c * np.where(o > .05, 1, 0) * o / np.maximum(o, .4) * np.minimum(1, o * 1.4)
    def __call__(s, t):
        p = ramp(t, at(14, 1.9), at(14, 2.4)) * (1 - ramp(t, at(14, 3.6), at(14, 4.2))); j = p * (6 + 5 * math.sin((t - at(14, 2.0)) * 9)); b = ramp(t, at(14, 2.3), at(14, 3.6)); u = max(0., t - at(14, 3.75)); y = min(372., 640 * u * u); a = s.a if u <= 0 else s.no
        if u > 0: m = (move(s.fr, 0, y) * (1 - np.maximum(s.arms, 0)) * (1 - s.near))[..., None]; a = a * (1 - m) + move(s.a, 0, y) * m
        talk = 1.6 * math.sin(t * 13) * p; a = bend(a, -s.arm * j, -s.arm * .2 * j - s.jaw * talk - s.mum * 7 * b); return s.leaves(a, t)
# ---------------------------------------------------------------- 15. a load for the whole village
class S15:
    on = at(15, -.12)
    def __init__(s):
        s.a = calm(load('M15'), np.zeros((H, W), np.float32)); m = poly([(40, 470), (180, 395), (560, 345), (640, 345), (820, 285), (940, 318), (1080, 298), (1280, 250), (1370, 300), (1370, 335), (1335, 400), (1330, 480), (1310, 610), (1100, 650), (930, 720), (560, 800), (230, 880), (-40, 920), (-40, 640)], 14); foot = 868 - .235 * xx / K; s.w = m * sm(foot - yy / K, 0, 260); s.bale = np.maximum.reduce([blob(385, 505, 90, 80), blob(660, 470, 95, 85), blob(935, 440, 75, 75), blob(1135, 405, 75, 75)])
    def __call__(s, t):
        g = ramp(t, at(15, 2.30), at(15, 2.75)); g += .30 * math.exp(-((t - at(15, 2.80)) / .10) ** 2); bob = 1.6 * np.sin(t * 5.2 + xx * .006); dy = -(s.w * (13 * g + bob) + s.bale * s.w * 7 * g); dx = -s.w * (1.8 * np.sin(t * 2.6 + xx * .004)); a = bend(s.a, dx, dy); u = t - at(15, 2.40)
        if u > 0:
            o = np.zeros((H, W), np.float32)
            for i in range(90):
                r = np.random.default_rng(i); v = u - r.uniform(0, .7); x0, y0 = [(385, 560), (660, 540), (935, 500), (1135, 470)][i % 4]
                if 0 < v < 1.5: cv2.circle(o, (int((x0 + r.uniform(-75, 75) - 14 * v) * K * 16), int((y0 + r.uniform(-10, 10) + 150 * v * v + 20 * v) * K * 16)), int(r.uniform(1.2, 2.8) * 16), float(1 - v / 1.5), -1, cv2.LINE_AA, 4)
            o = blur(o, .7)[..., None] * .8; a = a * (1 - o) + rgb(150, 112, 70) * o
        return a
# ---------------------------------------------------------------- 16. the gifts
class S16:
    on = at(16, -.12)
    def __init__(s):
        a = calm(load('M16'), np.zeros((H, W), np.float32)); s.a = a; s.f = blob(868, 442, 13, 32); s.lamp = dist(868, 455); q = [[(552, 800), (560, 760), (590, 730), (640, 706), (690, 706), (735, 735), (756, 775), (756, 830), (730, 862), (680, 876), (600, 874), (560, 850)], [(756, 852), (766, 800), (790, 744), (925, 742), (936, 760), (930, 830), (918, 872), (775, 876)], [(958, 868), (956, 820), (975, 780), (1006, 745), (1000, 718), (1046, 716), (1042, 748), (1085, 785), (1118, 848), (1124, 868), (1062, 882), (1010, 882)], [(1126, 775), (1145, 756), (1185, 760), (1210, 780), (1245, 795), (1282, 828), (1276, 855), (1240, 858), (1200, 868), (1165, 850), (1140, 820)]]
        s.m = [poly(p, 3, 4) for p in q]; hole = np.maximum.reduce([poly(p, 3, 8) for p in q]) * sm(yy, 700 * K, 716 * K); body = 1 - poly([(400, 690), (540, 700), (600, 716), (700, 712), (780, 690), (780, 600), (400, 600)], 3); b = load('M17'); b = sides(b, 764, 898, b); floor = cv2.remap(b, np.float32(np.where(xx < 1130 * K, np.maximum(xx, 1140 * K - xx), 2260 * K - xx)), yy, cv2.INTER_CUBIC); whole = np.maximum(hole, poly([(600, 724), (740, 724), (800, 716), (1000, 712), (1060, 712), (1130, 745), (1215, 762), (1285, 815), (1285, 868), (1130, 892), (960, 892), (600, 886), (548, 850), (548, 775)], 4)); s.bare = mend(a, whole * np.maximum(body, sm(yy, 712 * K, 722 * K)), floor, 13, poly([(785, 645), (985, 645), (1010, 700), (1150, 748), (1300, 800), (1400, 885), (1672, 900), (1672, 941), (0, 941), (0, 892), (420, 868), (530, 800), (545, 745), (700, 724), (785, 700)], 3), .8, 3, hole); s.T = order(angles(a), 161, .09); s.b = [blob(x, 800, 95, 80) for x in (655, 850, 1040, 1205)]; s.kid = blob(130, 545, 130, 80); s.breath = blob(230, 700, 260, 110)
    def __call__(s, t):
        a = s.bare
        for i, w in enumerate((.45, 1.15, 1.95, 2.60)): a = draw(a, s.a, s.m[i], s.T, (t - at(16, w)) * 1.2)
        dx, dy = fire(t, s.f, 4.5); a = bend(a, dx, dy + s.breath * 2.6 * math.sin(t * 2.4)) * glow(t, s.lamp, 520, 16); g = 1.
        for i, w in enumerate((8.4, 9.0, 9.6, 10.2)): g = g + s.b[i] * (.26 * ramp(t, at(16, w) - .1, at(16, w) + .2))
        return a * (g if np.ndim(g) == 0 else g[..., None])
# ---------------------------------------------------------------- 17. a tenth child
class S17:
    on = at(17, 1.45)
    def __init__(s):
        a = load('M17'); s.f = blob(1103, 468, 13, 36); s.lamp = dist(1103, 480)
        kids = [[(342, 330), (352, 250), (385, 205), (408, 180), (402, 120), (425, 95), (470, 92), (495, 120), (488, 165), (492, 200), (512, 235), (512, 300), (440, 345), (360, 350)], [(500, 290), (520, 235), (535, 205), (528, 160), (548, 138), (585, 134), (612, 155), (616, 205), (606, 228), (626, 270), (640, 340), (642, 420), (624, 455), (616, 470), (616, 590), (616, 650), (545, 655), (520, 600), (500, 470), (500, 380)], [(618, 340), (628, 290), (640, 262), (634, 215), (650, 190), (690, 182), (712, 205), (708, 250), (712, 285), (722, 340), (716, 440), (712, 590), (712, 640), (632, 645), (620, 590)], [(704, 400), (712, 320), (738, 285), (732, 230), (755, 205), (790, 204), (808, 230), (802, 270), (815, 300), (828, 380), (830, 460), (808, 480), (806, 590), (806, 634), (735, 636), (716, 590), (716, 480)], [(806, 400), (812, 330), (806, 290), (820, 250), (850, 234), (880, 244), (892, 290), (888, 320), (900, 380), (902, 450), (894, 580), (888, 624), (828, 626), (812, 570)], [(892, 400), (904, 350), (900, 300), (915, 270), (945, 262), (970, 280), (972, 330), (980, 400), (986, 460), (972, 480), (970, 570), (964, 612), (908, 614), (900, 560)], [(972, 420), (990, 375), (986, 330), (1005, 314), (1030, 314), (1046, 335), (1044, 375), (1058, 420), (1066, 470), (1048, 490), (1044, 570), (1040, 608), (985, 610), (978, 520)]]
        dad = [(250, 640), (290, 540), (310, 430), (335, 400), (404, 365), (402, 345), (415, 310), (425, 298), (425, 278), (460, 268), (486, 285), (488, 298), (518, 315), (534, 345), (532, 385), (522, 415), (500, 440), (515, 470), (530, 560), (545, 640), (565, 760), (250, 760)]; mum = [(0, 700), (30, 560), (60, 460), (110, 415), (160, 412), (148, 385), (150, 355), (155, 325), (190, 312), (222, 322), (225, 330), (260, 332), (295, 355), (308, 390), (304, 430), (290, 460), (330, 560), (330, 760), (0, 760)]
        fg = np.maximum(poly(dad, 1.), poly(mum, 1.)); M = [poly(p, 1.6, 1) * (1 - fg) for p in kids]; lamp = poly([(1040, 520), (1062, 505), (1090, 480), (1140, 505), (1170, 520), (1170, 620), (1040, 620)], 1.5); hole = np.maximum.reduce([poly(p, 3, 7) for p in kids]) * (1 - fg) * (1 - lamp)
        flat = sm(yy, 604 * K, 612 * K)[..., None]; wall = sew(a, [(620, 50, 1030, 128)], 72, 17); s.bare = mend(a, hole * (1 - flat[..., 0]), wall, 24, np.maximum(poly([(345, 50), (1040, 50), (1040, 290), (960, 250), (850, 222), (650, 170), (520, 120), (345, 80)], 2), poly([(1066, 60), (1240, 60), (1240, 300), (1180, 330), (1170, 500), (1140, 500), (1130, 400), (1080, 400), (1068, 470)], 2)), 1.); s.bare = mend(s.bare, hole * flat[..., 0], shift(a, 0, 48), 5, sm(yy, 604 * K, 612 * K)); bag = poly([(776, 800), (790, 765), (815, 742), (800, 725), (815, 712), (845, 712), (858, 722), (846, 745), (870, 765), (890, 800), (892, 832), (770, 832)], 5, 6); s.bare = mend(s.bare, bag, sides(a, 764, 898), 5, None, 1., 5); s.bag = bag
        s.full = a; two = a.copy(); add = []                                                                    # the narrator counts to ten: two more children stand behind the parents
        for p, (cx, cy), (tx, ty), z in ((kids[3], (770, 204), (70, 168), 1.22), (kids[2], (674, 184), (252, 112), 1.30)):
            Q = np.float32([[-z, 0, (tx + z * cx) * K], [0, z, (ty - z * cy) * K]]); m = cv2.warpAffine(poly(p, 1.6, 1), Q, (W, H)) * (1 - fg) * sm(432 * K - yy if tx > 200 else 700 * K - yy, 0, 4); two = two * (1 - m[..., None]) + cv2.warpAffine(a, Q, (W, H), flags=cv2.INTER_CUBIC) * m[..., None]; add.append(m)
        post = 1 - sm(xx, 338 * K, 342 * K); s.two = two; s.M = [add[1], add[0]] + M; s.x = [(add[1], two), (add[0], two)] + [(m, a) for m in M]; s.T = order(angles(a), 171, .06)
    def __call__(s, t):
        a = s.bare
        for j, i in enumerate((2, 0, 3, 1, 4, 5, 6, 7, 8)): m, src = s.x[i]; a = draw(a, src, m, s.T, (t - at(17, 2.45) - .185 * j) * 1.5)
        a = draw(a, s.full, s.bag, s.T, (t - at(17, 5.05)) * 1.2); dx, dy = fire(t, s.f, 4.5); p = t - at(17, 6.50); sq = 9 * math.exp(-5 * p) * math.sin(16 * p) + 6 * ramp(p, 0, .15) if p > 0 else 0; w = blob(830, 755, 70, 52); a = bend(a, dx, dy - w * sq * np.clip((826 - yy / K) / 90, 0, 1)); return a * glow(t, s.lamp, 520, 17)
# ---------------------------------------------------------------- 18. once accepted: the door closes
class S18(Door):
    on = at(18, -.12)
    def __call__(s, t): o = 1 - ramp(t, at(18, 4.75), at(18, 6.15)); a = Door.__call__(s, t, o, o); return a * (1 + .16 * (1 - o) * np.exp(-(s.lamp / (560 * K)) ** 2))[..., None]
# ---------------------------------------------------------------- 19. two opposite roles: a flame in one hand, taken by the other
class S19:
    on = at(19, -.12)
    def __init__(s):
        s.a = load('M19'); q = load('M22'); m = poly([(836, 330), (846, 362), (854, 395), (854, 425), (845, 448), (827, 448), (816, 428), (815, 400), (826, 362)], 1.6); x0, x1, y0, y1 = [int(v * K) for v in (796, 876, 318, 462)]; s.fl, s.fm = q[y0:y1, x0:x1], m[y0:y1, x0:x1]; s.fx = (836 * K - x0, 446 * K - y0); s.d = [dist(335, 690), dist(1335, 690)]
    def flame(s, a, t, x, y, z, g):
        if z < .02 or g <= 0: return a
        n = math.sin(t * 9.1) * .05 + math.sin(t * 14.3) * .03; Q = np.float32([[z, n * z, x * K - z * s.fx[0] - n * z * s.fx[1]], [0, z * (1 + n), y * K - z * (1 + n) * s.fx[1]]]); m = (cv2.warpAffine(s.fm, Q, (W, H)) * g)[..., None]; return a * (1 - m) + cv2.warpAffine(s.fl, Q, (W, H)) * m
    def __call__(s, t):
        b = ramp(t, at(19, 2.35), at(19, 3.2)); u = np.clip((t - at(19, 3.75)) / 1.0, 0, 1); u = u * u * (3 - 2 * u); z = ramp(t, at(19, 4.98), at(19, 5.30)); f = flick(t, 19) * 2 - 1; x = 335 + 1000 * u; y = 716 - 84 * math.sin(math.pi * u) ; l = np.exp(-(dist(x, y - 40) / (300 * K)) ** 2) * b * (1 - z) * f; a = s.a * (.96 + .46 * l)[..., None] + rgb(70, 30, 6) * (l * .55)[..., None]
        size = 1.45 * b * (1 - .5 * math.sin(math.pi * u)) * (1 - z); a = s.flame(a, t, x, y, size, 1.); return smoke(a, t, at(19, 5.12), 1335, 690, .9)
# ---------------------------------------------------------------- 20. alone, or with her own mother
class S20:
    on = at(20, -.12)
    def __init__(s):
        a = load('M20'); s.a = a; s.f = blob(1145, 655, 80, 26); s.fire = dist(1145, 660); s.st = np.maximum(blob(1090, 470, 70, 120), blob(1030, 390, 60, 70)); her = [(1330, 325), (1340, 305), (1362, 282), (1395, 272), (1412, 268), (1420, 255), (1445, 253), (1460, 270), (1458, 292), (1462, 320), (1462, 346), (1482, 350), (1502, 368), (1530, 388), (1556, 420), (1590, 468), (1605, 505), (1612, 530), (1636, 562), (1650, 620), (1645, 680), (1650, 695), (1668, 722), (1668, 736), (1600, 742), (1560, 756), (1400, 754), (1352, 735), (1336, 705), (1344, 680), (1358, 668), (1366, 610), (1370, 520), (1378, 430), (1345, 390), (1340, 352)]
        s.m = poly(her, 1.8, 1); hole = poly(her, 3, 7); b = load('M21'); src = shift(b, -8, 0) * (1 - sm(yy, 560 * K, 580 * K)[..., None]) + a * 0; q = shift(b, -8, -20); up = sm(xx, 1404 * K, 1410 * K)[..., None]; src = shift(b, -8, 0) * (1 - up) + q * up
        boards = fold(a, 680, 762, 800, 120); lo = sm(yy, 680 * K, 686 * K)[..., None]; v = (xx / K - 1338) % 152; ledge = cv2.remap(a, np.float32((1338 - np.minimum(v, 152 - v)) * K), yy, cv2.INTER_CUBIC); m = (sm(yy, 624 * K, 630 * K) * sm(1403 * K - xx, -2, 2))[..., None]; src = src * (1 - m) + ledge * m; src = src * (1 - lo) + boards * lo; g = low(a, 1 - cv2.dilate(np.float32(hole > .02), np.ones((25, 25), np.uint8)), 7) / np.maximum(low(src, np.ones((H, W), np.float32), 7), 4); f = src * np.clip(g.mean(2, keepdims=True), .5, 1.9); s.bare = a * (1 - hole[..., None]) + f * hole[..., None]; s.T = order(angles(a), 201, .10); s.rope = blob(790, 120, 40, 150); s.breath = blob(760, 560, 170, 170)
    def __call__(s, t):
        a = draw(s.bare, s.a, s.m, s.T, (t - at(20, 6.55)) * 1.05); dx, dy = fire(t, s.f, 7); u, v = fire(t * .42, s.st, 7); b = 2.4 * math.sin(t * 3.1); return bend(a, dx + u + sway(t, s.rope, 2.2, 5.), dy + .5 * v + s.breath * b) * glow(t, s.fire, 560, 20)
# ---------------------------------------------------------------- 21. the mother herself: day comes
class S21:
    on = at(21, -.12)
    def __init__(s):
        s.a = load('M21'); s.f = blob(1190, 665, 80, 22); s.fire = dist(1190, 665); s.st = blob(1110, 500, 80, 150); win = poly([(-20, 92), (388, 92), (388, 427), (-20, 427)], 2); slab = np.clip(1.25 * np.exp(-((xx / K - 385) / 330) ** 4 - ((yy / K - 760) / 62) ** 4), 0, 1) * (1 - poly([(605, 850), (625, 780), (690, 700), (660, 640), (1000, 600), (1000, 850)], 6)); l = (s.a @ GREY)[..., None]; k = np.maximum(win, 0)[..., None]; n = s.a * (1 - k) + l * rgb(.43, .45, .49) * k; k = slab[..., None]; q = low(s.a, (1 - slab) * sm(yy, 690 * K, 700 * K), 8); s.night = n * (1 - k) + s.a / np.maximum(blur(s.a, 34), 8) * np.minimum(blur(s.a, 34), q * .92) * k; s.x = xx / K * .9 + np.maximum(yy / K - 430, 0) * .5; s.edge = blob(690, 560, 90, 210)
    def __call__(s, t): u = ramp(t, at(21, .9), at(21, 3.3)); k = sm(1250 * u - s.x, 0, 380)[..., None]; dx, dy = fire(t, s.f, 5); p, v = fire(t * .4, s.st, 7); a = s.night * (1 - k) + s.a * (1 + .10 * u) * k; a = a * (1 + .20 * u * s.edge)[..., None]; return bend(a, dx + p, dy + .5 * v + blob(845, 560, 150, 150) * 1.8 * math.sin(t * 2.2)) * glow(t, s.fire, 420, 21)
# ---------------------------------------------------------------- 22. the lamp goes out; no blanket, no food, no water
class S22:
    on = at(22, -.12)
    def __init__(s):
        a = load('M22'); s.a = a; s.f = blob(836, 392, 14, 40); s.lamp = dist(836, 400); q = [[(108, 790), (140, 752), (200, 715), (235, 672), (260, 663), (470, 672), (502, 700), (502, 735), (475, 775), (450, 812), (112, 812)], [(700, 800), (740, 780), (722, 735), (716, 705), (740, 688), (836, 680), (930, 688), (950, 705), (942, 735), (905, 785), (965, 800), (930, 822), (740, 822)], [(1205, 680), (1210, 640), (1235, 600), (1268, 575), (1268, 552), (1250, 535), (1262, 515), (1325, 510), (1385, 516), (1392, 535), (1372, 555), (1372, 575), (1410, 600), (1434, 640), (1434, 690), (1415, 760), (1405, 772), (1500, 775), (1525, 800), (1420, 815), (1250, 812), (1225, 770)]]
        s.m = [poly(p, 2.5, 3) for p in q]; hole = np.maximum.reduce([poly(p, 3, 9) for p in q]); fl = sm(yy, 596 * K, 602 * K); floor = sides(a, 692, 975, a); floor = sides(floor, 1196, 1535, floor); floor = sides(floor, 98, 512, floor); wall = shift(a, 0, -96); v = (xx / K - 1072) % 172; foot = cv2.remap(a, np.float32((1072 + np.minimum(v, 172 - v)) * K), yy, cv2.INTER_CUBIC); v = (sm(yy, 568 * K, 572 * K) * sm(1398 * K - xx, -1, 1))[..., None]; wall = wall * (1 - v) + foot * v; s.bare = mend(a, hole * fl, floor, 9, fl, .9, 17); h = (hole * (1 - fl))[..., None]; s.bare = s.bare * (1 - h) + wall * h; s.T = order(angles(a), 221, .09)
        s.A = [s.cold(q) for q in (a, s.bare)]; f = sm(yy, 604 * K, 616 * K); big = blur(hole, 7) * f        # the bare paper between the strokes takes the light of the paper around it
        for _ in range(3): L = cv2.dilate(blur(s.A[1] @ GREY, 1.), np.ones((13, 13), np.uint8)); n = lambda w, q: blur(L * w, q) / np.maximum(blur(w, q), .004); g = np.clip(n(f * (1 - np.clip(1.2 * hole, 0, 1)) + 1e-4 * f, 60) / np.maximum(n(f, 14), 4), .7, 1.6); s.A[1] = s.A[1] * (1 + (g - 1) * big)[..., None]
    def cold(s, a):
        fl = poly([(836, 318), (850, 350), (864, 395), (862, 428), (850, 446), (822, 446), (810, 428), (808, 395), (822, 350)], 4)[..., None]; a = mend(a, fl[..., 0], shift(a, 0, -128), 3, 1 - poly([(740, 444), (930, 444), (930, 640), (740, 640)], 2)); l = (a @ GREY)[..., None]; b = blur(l[..., 0], 60)[..., None]; return l / np.maximum(b, 5) * 58 * (np.maximum(b, 5) / 58) ** .42 * rgb(1.10, 1., .87)
    def __call__(s, t):
        k = lamp_out(t, at(22, 2.62), .30); out = []
        for i, (full, bare) in enumerate(((s.a, s.bare), (s.A[0], s.A[1]))):
            if (i == 0 and k >= 1) or (i == 1 and k <= 0): out.append(0.); continue
            q = full
            for j, w in enumerate((5.80, 6.75, 7.42)): q = wipe(q, bare, s.m[j], s.T, (t - at(22, w)) * 1.1)
            out.append(q)
        dx, dy = fire(t, s.f, 4.5 + 7 * math.exp(-((t - at(22, 2.5)) / .2) ** 2)); a = (bend(out[0], dx, dy) * glow(t, s.lamp, 520, 22) if k < 1 else 0.) * (1 - k) + out[1] * k; a = a + rgb(255, 110, 30) * (blob(836, 443, 4, 3) * .8 * k * (1 - ramp(t, at(22, 3.2), at(22, 5.0))))[..., None]; return smoke(a, t, at(22, 2.75), 836, 430, .9)
# ---------------------------------------------------------------- 23. left at a rich man's gate
class S23:
    on = at(23, -.12); HL, HR, YC, R, F, C = 652., 1083., 537., 216., 1317., 867.5; TOP, BOT = 250., 682.
    def __init__(s):
        a = load('M23'); s.a = a; s.L = [(500, 200), (644, 252), (644, 681), (500, 706)]; s.Rq = [(1236, 208), (1091, 256), (1091, 681), (1236, 706)]; s.ml, s.mr = poly(s.L, 1.), poly(s.Rq, 1.); hole = np.maximum(poly(s.L, 2, 6), poly(s.Rq, 2, 6)) * sm(702 * K - yy, 0, 10); wall = sew(a, [(456, 300, 498, 640)], 40, 23); h = hole[..., None]; s.bare = a * (1 - h) + wall * h
        s.basket = poly([(676, 722), (690, 705), (730, 695), (790, 688), (850, 690), (930, 694), (960, 715), (962, 735), (955, 760), (945, 830), (690, 830), (682, 750)], 1.5); l = lambda q: (q @ GREY)[..., None] * rgb(.90, .93, 1.0); near = np.exp(-(dist(820, 720, 1.5, 1.) / (170 * K)) ** 2)[..., None]; s.cold = lambda q: l(q) * (.96 - .30 * near); s.c0, s.cb = s.cold(a), s.cold(s.bare); s.d = dist(860, 600, 1.35, 1.); s.lan = dist(842, 525); s.inn = poly([(666, 244), (1080, 244), (1080, 684), (666, 684)], 1.5) * (1 - s.basket)
    def quad(s, th, right=False):
        out = []
        for r, y in ((s.R, s.TOP), (0, s.TOP), (0, s.BOT), (s.R, s.BOT)): X = s.HL + r * math.cos(th); z = s.F / (s.F - r * math.sin(th)); X = s.C + (X - s.C) * z; out.append((2 * s.C - X if right else X, s.YC + (y - s.YC) * z))
        return np.float32(out) * np.float32(K)
    def __call__(s, t):
        u = ramp(t, at(23, 6.15), at(23, 7.55)); th = 2.03 * u; w = sm(u * 1250 * K - s.d, 0, 260 * K)[..., None] * ramp(u, .05, .4); a = s.cb * (1 - w) + s.bare * w; i = s.inn[..., None]; a = a * (1 - i) + s.bare * i
        for q0, m, right in ((s.L, s.ml, False), (s.Rq, s.mr, True)):
            q1 = s.quad(th, right); Q = cv2.getPerspectiveTransform(np.float32(q0) * np.float32(K), q1); src = s.c0 * (1 - w) + s.a * w; e = cv2.warpPerspective(m, Q, (W, H))[..., None] * (1 - s.basket[..., None]); shade = .80 + .20 * abs(math.cos(th - .9)); a = a * (1 - e) + cv2.warpPerspective(src, Q, (W, H), flags=cv2.INTER_LINEAR) * shade * e
            x = q1[0][0]; ln = np.exp(-((xx - x) / 2.6) ** 2) * (yy > q1[0][1]) * (yy < q1[3][1]) * (1 - s.basket); a = a * (1 - .8 * ln * (1 - u))[..., None]
        a = a * (1 + (flick(t, 23) - 1) * 2 * u * np.exp(-(s.lan / (420 * K)) ** 2))[..., None]; a = fall(a, t, 420, 231, 4.2, 96, 26, (240, 236, 230), .95); return a * (1 - ramp(t, END - 1.15, END - .1))
SC = [S12, S12b, S13, S14, S15, S16, S17, S18, S19, S20, S21, S22, S23]
CUTS = [(600, 400), (735, 850), (850, 400), (330, 500), (868, 450), (860, 450), (1103, 470), (735, 580), (835, 700), (1145, 650), (300, 760), (836, 400)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act2')
