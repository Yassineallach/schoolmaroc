"""Les oni, act 1 in charcoal (clips 1-6): seven pictures, full screen, uncovered by light.   python3 act1.py [still t t ...]"""
import os, sys, math, subprocess, functools
os.environ.setdefault('FULL', '1'); os.environ.setdefault('TOP', '0')
import numpy as np, cv2
from multiprocessing import Pool
cv2.setNumThreads(1)
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/out'; ONI = HERE + '/../oni'; os.makedirs(OUT, exist_ok=True)
W, H, FPS = 1920, 1080, 30
A = {1: .8, 2: 7.15, 3: 11.83, 4: 20.61, 5: 26.51, 6: 31.64}; END = 40.96     # the clips follow one another, as in the film
def at(clip, s): return A[clip] + s
def sm(x, a=0., b=1.): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def rgb(*c): return np.array(c, np.float32)
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); K = 1920 / 1672                # pictures are 1672 x 941: positions below are in picture pixels
def P(*v): return [q * K for q in v]
PAPER = rgb(13, 12, 12)

# ---------------------------------------------------------------- tools
def load(n):
    a = cv2.imread(f'{HERE}/img/{n}.png')[..., ::-1].astype(np.float32); s = max(W / a.shape[1], H / a.shape[0]); a = cv2.resize(a, (round(a.shape[1] * s), round(a.shape[0] * s)), interpolation=cv2.INTER_LANCZOS4)
    o = (a.shape[0] - H) // 2; a = a[o:o + H, :W]; return (a + .35 * (a - blur(a, 1.6))).clip(0, 255)
def noise(seed, s): n = blur(np.random.default_rng(seed).standard_normal((H, W)).astype(np.float32), s); return n / n.std()
def poly(p, soft=3, grow=0):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [(np.array(p) * K).astype(np.int32)], 255)
    if grow: m = cv2.dilate(m, cv2.getStructuringElement(2, (2 * grow + 1,) * 2))
    return blur(m.astype(np.float32) / 255, soft)
def ell(x, y, a, b, soft=.35): x, y, a, b = P(x, y, a, b); return sm(1 + soft - ((xx - x) / a) ** 2 - ((yy - y) / b) ** 2, 0, 2 * soft)
def dist(x, y, sx=1., sy=1.): x, y = P(x, y); return np.hypot((xx - x) / sx, (yy - y) / sy)
def blob(x, y, a, b): x, y, a, b = P(x, y, a, b); return np.exp(-((xx - x) / a) ** 2 - ((yy - y) / b) ** 2).astype(np.float32)
def angles(a): g = blur(a.mean(2), 6); gx, gy = cv2.Sobel(g, 5, 1, 0), cv2.Sobel(g, 5, 0, 1); j = [blur(q, 16) for q in (gx * gx, gy * gy, gx * gy)]; return .5 * np.arctan2(2 * j[2], j[0] - j[1]) + np.pi / 2
def strokes(when, ang, n=16000, L=66, wd=14, jit=.1, seed=1):
    """A map of the moment each point is drawn, by chalk strokes that follow the shapes."""
    q = np.random.default_rng(seed); m = np.full((H, W), 99., np.float32); px, py = q.uniform(0, W, n), q.uniform(0, H, n); T = when(px, py) + q.normal(0, jit, n)
    for i in np.argsort(-T):
        a = ang[int(py[i]), int(px[i])] + q.normal(0, .14); l = L * q.uniform(.5, 1.3); dx, dy = math.cos(a) * l / 2, math.sin(a) * l / 2; e = wd * q.uniform(.5, 1.2)
        for u in range(4): a0, a1 = -1 + .5 * u, -.5 + .5 * u; cv2.line(m, (int(px[i] + dx * a0), int(py[i] + dy * a0)), (int(px[i] + dx * a1), int(py[i] + dy * a1)), float(T[i] + .04 * u), max(1, int(e * (1 - .3 * abs(u - 1.5)))))
    bad = m > 90; m[bad] = blur(np.where(bad, 0, m), 9)[bad] / np.maximum(blur((~bad).astype(np.float32), 9)[bad], .02); return blur(m, .8)
def flick(t, s=0.): return 1 + .040 * math.sin(t * 7.1 + s) + .028 * math.sin(t * 11.3 + 1 + s) + .022 * math.sin(t * 17.9 + 2 + s)
FN = [noise(s, 9) for s in (11, 12)]
def bend(a, dx, dy): return cv2.remap(a, xx + dx, yy + dy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
def fire(t, m, amp=5.):
    """The flames: the picture's own fire, bent by a noise that climbs."""
    v = int(t * 210) % H; n1, n2 = np.roll(FN[0], -v, 0), np.roll(FN[1], -int(v * 1.6) % H, 0); return m * amp * n1, m * amp * .8 * n2
def sway(t, m, amp, sp=1.9, ph=0.): return m * amp * (np.sin(t * sp + ph + xx * .012 + yy * .007) + .4 * np.sin(t * sp * 1.7 + xx * .03))
GREY = rgb(.299, .587, .114)
def moon(a, k=.62): return (a @ GREY)[..., None] * rgb(.60, .67, .80) * k
def sparks(F, t, x, y, n=40, spread=150, rise=430, g=1.):
    ov = np.zeros((H, W), np.float32); x, y = P(x, y)
    for i in range(n):
        s = (i * .6180339) % 1; life = 1.8 + 2.2 * s; u = ((t + i * 1.37) % life) / life; q = x + spread * (math.sin(i * 2.4) * .5 + .5 * u * math.sin(i * 1.7) + .12 * math.sin(t * 2.2 + i)); r = y - rise * u ** .85 * (.45 + .55 * s); al = math.sin(math.pi * min(1, u * 1.15)) ** 1.3 if u < .87 else 0
        cv2.circle(ov, (int(q * 16), int(r * 16)), int((1. + 1.3 * s) * 16), float(al), -1, cv2.LINE_AA, 4)
    return F + blur(ov, .8)[..., None] * rgb(255, 160, 72) * (.9 * g)
def tint(a, m, ink, ref=225.):
    k = np.clip((a[..., 0] - 10) / (ref - 10), 0, 1.15)[..., None]; m = m[..., None]; return a * (1 - m) + m * (rgb(10, 10, 10) + k * (rgb(*ink) - 10))
RED, BLUE = (226, 84, 40), (66, 128, 208)

# ---------------------------------------------------------------- 1. the story by the fire
class S1:
    on, off = 0., 7.05
    def __init__(s):
        s.a = load('C01'); s.dark = poly([(1118, 78), (1522, 10), (1527, 640), (1292, 640), (1284, 560), (1262, 515), (1200, 492), (1160, 492), (1172, 452), (1160, 415), (1118, 412)], 4)
        s.eyes = np.maximum(ell(1297, 271, 23, 15), ell(1403, 241, 30, 24)); s.tusk = np.maximum(ell(1328, 364, 20, 28), ell(1438, 348, 21, 32)); s.horn = np.maximum(ell(1207, 135, 48, 50), ell(1397, 93, 34, 46))
        s.f = blob(608, 815, 95, 60) * sm(yy, 690 * K, 800 * K) + .4 * blob(608, 815, 90, 40); s.st = blob(605, 640, 45, 60); s.hearth = dist(608, 830); s.face = dist(1390, 300, 1, 1.15); s.n = noise(21, 26); s.wind = blob(1185, 260, 50, 110) + .5 * blob(1240, 150, 120, 80); s.hand = blob(535, 495, 60, 50)
        s.word = np.zeros((H, W), np.float32); m = word('Oni', 250)
        if m is not None: X, Y = int(735 * K - m.shape[1] / 2), int(228 * K - m.shape[0] / 2); s.word[Y:Y + m.shape[0], X:X + m.shape[1]] = m
        s.word *= np.clip(.86 + .16 * noise(23, 1.1), .35, 1); s.wa = P(735 - 150)[0]
    def __call__(s, t, c=None):
        c = t if c is None else c                                   # c: the fire's own clock (the scene comes back in act 2)
        dx, dy = fire(c, s.f, 6); sx, sy = fire(c * .45, s.st, 6); q = sway(c, s.wind, 3.2); h = 5 * math.sin(c * 1.5) * s.hand; a = bend(s.a, dx + sx + q + h * .4, dy + sy * .5 + .4 * q + h)
        gl = np.exp(-(s.hearth / 620) ** 2); a = a * (1 + ((flick(c) - 1) * 2.4 + .05) * gl)[..., None]
        rad = 330 + 1900 * sm(t, .05, 1.7); lit = sm(rad - s.hearth + 70 * s.n, 0, 420)[..., None]
        eye = sm(t, at(1, 3.14), at(1, 3.40)); bl = 1 - math.exp(-((t - at(1, 3.98)) / .065) ** 2); r = 60 + 620 * sm(t, at(1, 4.2), at(1, 5.75)); fc = sm(r - s.face + 40 * s.n, 0, 190) * sm(t, at(1, 4.1), at(1, 4.5))
        fc = fc * (1 - s.horn * (1 - sm(t, at(1, 4.8), at(1, 5.25)))); fc = np.maximum(fc, s.eyes * eye * bl); fc = np.maximum(fc, .75 * s.tusk * sm(t, at(1, 3.6), at(1, 4.3)))
        show = 1 - s.dark * (1 - fc); a = PAPER * (1 - show[..., None]) + a * (show * (1 + .22 * s.dark * sm(t, at(1, 5.6), at(1, 6.0))))[..., None]
        a = PAPER * (1 - lit) + a * lit; w = s.word * sm(s.wa + 340 * K * sm(t, at(1, 3.95), at(1, 4.95)) - xx + 14 * s.n, 0, 40); w = w[..., None] * .93; a = a * (1 - w) + rgb(236, 222, 198) * flick(t) * w; return sparks(a, c, 608, 790, 34, 130, 420)
# ---------------------------------------------------------------- 2. the giant and the traveller
class S2:
    on, off = 7.0, 16.2
    def __init__(s):
        s.a = load('C02_geant'); a = s.a; g = np.repeat((a @ GREY)[..., None], 3, 2); hue = blur((a[..., 0] - a[..., 1]) / np.maximum(a[..., 0], 1), 4)
        body = poly([(985, 95), (1040, 78), (1100, 80), (1110, 150), (1200, 165), (1275, 215), (1345, 380), (1345, 590), (1262, 600), (1300, 760), (1350, 860), (1225, 862), (1205, 700), (1140, 560), (1060, 570), (1035, 820), (865, 848), (865, 815), (945, 770), (945, 600), (880, 570), (880, 480), (945, 215), (990, 200), (955, 120)], 5, 7)
        cloth = poly([(1012, 398), (1218, 376), (1256, 478), (1150, 520), (1138, 664), (1070, 585), (1036, 480), (985, 492), (1020, 440)], 3); s.eyes = np.maximum(ell(978, 135, 11, 9), ell(1021, 122, 14, 11)); tk = np.maximum(ell(995, 174, 8, 13), ell(1040, 164, 9, 13)); m = body * (1 - cloth) * (1 - np.maximum(s.eyes, tk)) * sm(hue, .07, .20)
        s.grey = a * (1 - m[..., None]) + (g * 1.12 * rgb(1.0, .97, .92)) * m[..., None]; s.red = a; s.blue = tint(a, m, BLUE, 205)
        s.lamp = dist(644, 598); far = 1 - .80 * np.exp(-(s.lamp / 270) ** 2); s.man = poly([(455, 535), (480, 465), (590, 465), (600, 520), (655, 510), (685, 560), (680, 650), (600, 660), (585, 790), (580, 875), (425, 868), (400, 700), (430, 580)], 9, 5)
        s.moonlit = moon(np.maximum(g, .9 * a), 1.0) * (np.maximum(far, .55 * s.man) * (1 - .30 * s.man))[..., None]; s.giant = poly([(900, 20), (1050, 5), (1300, 100), (1300, 210), (1370, 420), (1370, 620), (1310, 640), (1380, 880), (850, 880), (850, 800), (930, 740), (920, 600), (860, 560), (900, 330), (930, 190)], 16)
        ang = angles(a); s.T = strokes(lambda x, y: np.hypot(x - 1030 * K, y - 60 * K) / 1000, ang, jit=.07); s.TL = strokes(lambda x, y: .05 + np.hypot(x - 525 * K, y - 145 * K) / 1500 * .6 + 1.05 * sm(x - .28 * (y - 540) + 45 * np.sin(y / 70), 700 * K, 1010 * K), ang, jit=.05, seed=4); s.n = noise(25, 28); s.wind = blob(1190, 110, 90, 80) + .5 * blob(500, 700, 90, 90) + .6 * blob(250, 260, 230, 110) + .6 * blob(1450, 760, 60, 70)
        s.TR = strokes(lambda x, y: np.hypot(x - 950 * K, y - 760 * K) / 1700, ang, jit=.05, seed=6); s.TR -= s.TR.min()
    def __call__(s, t):
        q = sway(t, s.wind, 4.5); land = sm((t - s.on) * 1.25 - s.TL, 0, .2); gi = sm((t - at(2, .55)) * .95 - s.T, 0, .2); show = land * (1 - s.giant) + gi * s.giant
        a = s.moonlit * show[..., None]; e = sm(t, at(2, .25), at(2, .55)) * (1 - math.exp(-((t - at(2, .95)) / .06) ** 2)); lit = sm(t, at(2, 3.28), at(2, 3.45)); hot = s.eyes[..., None] * e * (1 - lit)
        a = a * (1 - hot) + rgb(255, 150, 62) * hot * np.clip(s.red.mean(2) / 130, .1, 1.15)[..., None]
        if t > at(2, 3.2):          # the lantern: its light grows from the flame to the giant's head
            c = s.grey
            for t0, new in ((at(3, 3.55), s.red), (at(3, 3.95), s.blue)):
                if t > t0: k = sm((t - t0) * 3.4 - s.TR, 0, .22)[..., None]; c = c * (1 - k) + new * k
            r = 60 + 1500 * sm(t, at(2, 3.3), at(2, 4.5)); w = (sm(r - s.lamp + 70 * s.n, 0, 330) * sm(t, at(2, 3.28), at(2, 3.5)))[..., None]; c = c * (1 + ((flick(t, 1) - 1) * 2.2 + .10) * np.exp(-(s.lamp / 520) ** 2))[..., None]; a = a * (1 - w) + c * w
            a = a + rgb(255, 150, 62) * (.20 * flick(t, 1) * sm(t, at(2, 3.28), at(2, 3.6)) * np.exp(-(s.lamp / 150) ** 2))[..., None]
        return bend(a.astype(np.float32), q, .4 * q)
# ---------------------------------------------------------------- 3. the ogre up close
class S3:
    on, off = 16.0, 20.45
    def __init__(s):
        s.a = load('C02'); a = s.a; hue = (a[..., 0] - a[..., 1]) / np.maximum(a[..., 0], 1); k = ((blur(hue, 2) > .36) & (a[..., 0] > 26)).astype(np.uint8); k = cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (27, 27))); q, lab, stt, _ = cv2.connectedComponentsWithStats(k); k = np.isin(lab, [i for i in range(1, q) if stt[i, 4] > 6000]).astype(np.uint8)
        s.hL, s.hR = poly([(456, 42), (500, 78), (612, 160), (600, 205), (556, 236), (520, 215), (478, 130)], 2, 3), poly([(893, -10), (915, -10), (960, 130), (950, 178), (900, 198), (858, 175), (862, 110)], 2, 3)
        s.tL, s.tR = poly([(676, 545), (700, 590), (738, 630), (722, 655), (692, 655), (674, 620)], 2, 2), poly([(890, 522), (922, 560), (944, 618), (930, 638), (895, 630), (886, 580)], 2, 2); s.eyes = np.maximum(ell(672, 417, 38, 24), ell(866, 385, 46, 32)); keep = np.maximum.reduce([s.hL, s.hR, s.tL, s.tR, s.eyes])
        body = poly([(588, 262), (640, 215), (700, 185), (790, 165), (870, 200), (960, 215), (1010, 280), (1062, 330), (1100, 262), (1150, 232), (1152, 330), (1105, 462), (1072, 470), (1075, 600), (1190, 650), (1330, 662), (1480, 712), (1672, 800), (1672, 960), (360, 960), (480, 872), (640, 840), (740, 770), (690, 700), (640, 560), (600, 420), (566, 340)], 9)
        s.m = np.maximum(body, blur(cv2.dilate(k, np.ones((7, 7), np.uint8)).astype(np.float32), 3)) * sm(blur(hue, 5), .10, .22) * (1 - keep)
        B = lambda src, dx, dy: cv2.warpAffine(src, np.float32([[1, 0, dx * K], [0, 1, dy * K]]), (W, H), borderMode=cv2.BORDER_REFLECT); s.fill = lambda src: (B(src, 215, 20), B(src, 150, 0), B(src, -42, 105), B(src, 66, 62)); s.big = [cv2.dilate(q, np.ones((13, 13), np.uint8)) for q in (s.hL, s.hR, s.tL, s.tR)]; s.big = [blur(q, 3) for q in s.big]; s.red, s.blue = a, tint(a, s.m, BLUE, 232); s.fb = s.fill(s.blue); s.T = strokes(lambda x, y: np.hypot(x - 700 * K, y - 640 * K) / 1500, angles(a), jit=.07); s.n = noise(31, 26)
        s.wind = blob(1360, 380, 230, 260) + .8 * blob(420, 520, 90, 230) + .5 * blob(1000, 60, 200, 60); s.light = dist(640, 860); s.wind *= 1 - np.maximum(blob(760, 450, 270, 330), 0)
    def along(s, p0, p1): (a, b), (c, d) = P(*p0), P(*p1); return ((xx - a) * (c - a) + (yy - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2)
    def __call__(s, t):
        k = sm((t - at(3, 7.05)) * 1.5 - s.T * 1.25, 0, .3)[..., None] if t > at(3, 7) else 0; a = s.blue * (1 - k) + s.red * k
        ho = lambda t0, u: 1.3 * sm(t, t0, t0 + u); c, d = ho(at(3, 4.66), .45), ho(at(3, 5.6), .32); g = lambda m, p, v: m * sm(p - v, 0, .10)
        al = (s.along((575, 235), (455, 30)), s.along((905, 215), (903, -20)), s.along((715, 670), (670, 525)), s.along((915, 650), (890, 500)))
        for q in range(4):
            v = (c, c - .1, d, d - .08)[q]
            if v < 1.25: o = g(s.big[q], al[q], v)[..., None]; a = a * (1 - o) + s.fb[q] * o
        for t0, m in ((at(3, 4.9), np.maximum(s.hL, s.hR)), (at(3, 5.8), np.maximum(s.tL, s.tR))): a = a * (1 + .45 * m * math.exp(-max(0, t - t0) * 3) * (t > t0 - .15))[..., None]
        q = sway(t, s.wind, 5.5, 2.1); a = bend(a.astype(np.float32), q, .5 * q); a = a * (1 + ((flick(t, 3) - 1) * 2.0) * np.exp(-(s.light / 900) ** 2))[..., None]
        bl = 1 - .93 * math.exp(-((t - at(3, 6.75)) / .06) ** 2); a = a * (1 - s.eyes * (1 - bl))[..., None]; return a
# ---------------------------------------------------------------- 4. never twice the same
class S4:
    on, off = 20.3, 26.35
    X = (200, 523, 837, 1160, 1482); INKS = ((214, 74, 40), (70, 130, 205), (206, 158, 58), (98, 150, 92), (150, 96, 150))
    def __init__(s):
        s.a = load('C03'); l = blur(s.a.mean(2), 2.2); k = ((l > 140) & (yy < 500 * K)).astype(np.uint8); s.keep = blur(cv2.dilate(cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((4, 4), np.uint8)), np.ones((5, 5), np.uint8)).astype(np.float32), 1.5)
        s.keep = np.maximum(s.keep, np.maximum(ell(1507, 470, 14, 20), ell(1577, 446, 13, 22))) * sm(500 * K - yy, 0, 20); Y = [0, 300, 480, 505, 570, 660, 760, 870, 960]; cuts = [[362, 362, 330, 352, 390, 404, 428, 440, 440], [680, 680, 655, 672, 712, 728, 748, 766, 766], [1000, 1000, 1000, 1030, 1066, 1084, 1104, 1118, 1118], [1318, 1318, 1330, 1335, 1372, 1378, 1378, 1382, 1382]]
        cx = [np.interp(yy[:, 0] / K, Y, c).astype(np.float32)[:, None] * K for c in cuts]; cx = [np.full((H, 1), -99, np.float32)] + cx + [np.full((H, 1), 9e3, np.float32)]
        s.who = [sm(xx, cx[i] - 5, cx[i] + 5) * (1 - sm(xx, cx[i + 1] - 5, cx[i + 1] + 5)) for i in range(5)]
        F5 = [(188, 378, 78, 108), (523, 382, 78, 106), (837, 372, 82, 112), (1160, 382, 78, 112), (1468, 372, 82, 98)]; skin = np.maximum.reduce([ell(x, y, a, b, .3) for x, y, a, b in F5] + [ell(x + d, 352, 24, 46, .4) for x in (188, 523, 837, 1160) for d in (-98, 98)] + [ell(1375, 330, 24, 42, .4), ell(1562, 320, 26, 46, .4)])
        body = poly([(-20, 505), (60, 498), (140, 480), (235, 480), (345, 505), (450, 482), (600, 482), (690, 508), (770, 484), (905, 484), (1045, 512), (1100, 484), (1220, 484), (1345, 540), (1395, 560), (1425, 470), (1480, 455), (1490, 440), (1520, 470), (1555, 545), (1562, 425), (1595, 425), (1612, 500), (1690, 480), (1690, 960), (-20, 960)], 6); s.keep = np.maximum(s.keep, 1 - np.maximum(skin, body))
        lum = np.clip(s.a.mean(2) / 140, 0, 1.25)[..., None]; s.col = [s.a * s.keep[..., None] + (1 - s.keep[..., None]) * (rgb(11, 11, 11) + lum * (rgb(*c) - 11)) for c in s.INKS]; s.T = strokes(lambda x, y: 0 * x + y / 4200, angles(s.a), jit=.12); s.T -= s.T.min()
        s.sp = [dist(x, 480, .62, 1.25) for x in s.X]; s.n = noise(42, 26); s.wind = sum(blob(x + d, 330, 42, 110) for x in s.X for d in (-95, 95))
        s.when = [at(4, v) for v in (.35, .82, 1.32, 1.62, 1.90)]
    def __call__(s, t):
        out = np.zeros_like(s.a); L = np.zeros((H, W), np.float32); turns = [at(4, v) for v in (3.00, 3.95, 4.55)]
        for i in range(5):
            c = s.a
            for j, t0 in enumerate(turns):
                k = sm((t - t0 - .05 * i) * 1.8 - s.T, 0, .25)[..., None]
                if t > t0: c = c * (1 - k) + s.col[(i + 2 * j) % 5 if j else i] * k
            out += c * s.who[i][..., None]; u = t - s.when[i]; e = sm(u, -.05, .30); hot = e * (.72 + .5 * math.exp(-max(0, u) * 1.6)); L = np.maximum(L, hot * sm(330 * (.5 + .5 * e) - s.sp[i] + 24 * s.n, 0, 150))
        al = sm(t, at(4, 2.6), at(4, 3.2)); L = np.maximum(L, al * .98); base = .05 * sm(t, s.on, s.on + .4); L = np.maximum(L, base); q = sway(t, s.wind, 2.6); return bend(out * L[..., None], q, .4 * q)
# ---------------------------------------------------------------- 5. dressed in his kills
class S5:
    on, off = 26.2, 31.5
    def __init__(s):
        s.a = load('C04'); s.fd = dist(850, 800); s.n = noise(51, 26); s.f = blob(850, 765, 85, 105) * sm(860 * K - yy, 0, 30); ps = [[(858, 85), (1090, 110), (1105, 290), (1105, 735), (880, 735), (845, 300)], [(1110, 110), (1385, 110), (1372, 300), (1385, 800), (1100, 800), (1110, 300)], [(1390, 50), (1700, 0), (1700, 860), (1392, 860), (1378, 300)]]
        s.hide = [poly(p, 14) for p in ps]; w = noise(52, 40) * 16; s.sh = [cv2.remap(poly(p, 34, 20), xx + w, yy + np.roll(w, 300, 1), cv2.INTER_LINEAR) for p in ps]
        s.pend = [(980, 160), (1245, 160), (1510, 120)]; s.wind = blob(330, 140, 130, 70) + .7 * blob(700, 620, 60, 90) + .7 * blob(110, 520, 60, 90); s.hc = [dist(p[0], 700, 1, 1.4) for p in s.pend]
    def __call__(s, t):
        dx, dy = fire(t, s.f, 8); q = sway(t, s.wind, 4); 
        for i, (h, (px, py)) in enumerate(zip(s.hide, s.pend)): dx = dx + h * np.maximum(0, yy - py * K) * .011 * math.sin(t * (1.5 + .12 * i) + i * 1.9)
        a = bend(s.a, (dx + q).astype(np.float32), (dy + .4 * q).astype(np.float32)); gl = np.exp(-(s.fd / 800) ** 2); a = a * (1 + ((flick(t, 5) - 1) * 2.6 + .03) * gl)[..., None]
        L = sm(260 + 1500 * sm(t, s.on + .05, s.on + 1.3) - s.fd + 60 * s.n, 0, 420); hid = np.zeros((H, W), np.float32)
        for h, c, w in zip(s.sh, s.hc, (2.70, 3.22, 3.90)): up = sm(1250 * sm(t, at(5, w) - .06, at(5, w) + .75) - c + 50 * s.n, 0, 260); hid = np.maximum(hid, h * (1 - up))
        L = L * (1 - .86 * hid); return sparks(PAPER * (1 - L[..., None]) + a * L[..., None], t, 850, 740, 52, 170, 560)
# ---------------------------------------------------------------- 6. an immense strength
class S6:
    on, off = 31.35, 36.75
    CL = [(812, 556, 17), (803, 597, 9), (1110, 557, 18), (1141, 601, 16), (1187, 625, 21), (1138, 664, 11), (1163, 688, 8), (1186, 718, 14), (1213, 774, 12), (1233, 835, 12), (725, 773, 15)]
    def __init__(s):
        s.a = load('C05'); a = s.a.copy(); s.cl = []
        for x, y, r in s.CL:
            X, Y, R = int(x * K), int(y * K), int((r + 5) * K); box = (slice(Y - R, Y + R), slice(X - R, X + R)); u, v = np.meshgrid(np.arange(2 * R) - R, np.arange(2 * R) - R); d = np.hypot(u, v); src = s.a[box].copy(); m = (sm(R - d, 1, 6)).astype(np.float32); dk = blur((src.mean(2) < 122).astype(np.float32), 1.6); s.cl.append((src, (sm(dk, .25, .6) * sm(r * K + 3 - d, 0, 4))[..., None].astype(np.float32), X, Y, R))
            best = min(((dx, dy) for dx in range(-90, 91, 15) for dy in range(-70, 71, 14) if math.hypot(dx, dy) > 2 * R), key=lambda q: np.abs(blur(s.a, 1)[Y + q[1] - R:Y + q[1] + R, X + q[0] - R:X + q[0] + R] - s.a[box])[d > R * .82].mean() + .25 * (s.a[Y + q[1] - R:Y + q[1] + R, X + q[0] - R:X + q[0] + R].mean(2) < 95).mean() * 255)
            a[box] = a[box] * (1 - m[..., None]) + s.a[Y + best[1] - R:Y + best[1] + R, X + best[0] - R:X + best[0] + R] * m[..., None]
        s.bg = a; s.T = strokes(lambda x, y: np.hypot(x - 940 * K, y - 270 * K) / 2100 * .75, angles(s.a), n=15000, L=90, wd=20, jit=.05); s.T -= s.T.min(); s.tree = np.clip(1.1 * blob(1000, 640, 190, 200) + 1.0 * blob(1150, 300, 190, 260) + .5 * blob(850, 380, 190, 90), 0, 1) * sm(900 * K - yy, 0, 130 * K); s.wind = blob(420, 190, 90, 160) + .8 * blob(1130, 90, 130, 80) + .9 * blob(1340, 250, 130, 120) + .6 * blob(250, 130, 110, 120); s.sun = dist(935, 275); s.mist = [noise(61, 60), noise(62, 34)]; s.mm = blob(1330, 470, 420, 90) + .8 * blob(300, 560, 260, 80)
    def __call__(s, t):
        u = sm(t, at(6, .95), at(6, 2.3)); lift = 15 * u + 1.5 * math.sin(t * 2.0) * u; q = sway(t, s.wind, 3.6); F = s.bg
        g = np.random.default_rng(3)
        F = bend(F, (q - .35 * lift * s.tree).astype(np.float32), (.4 * q + lift * s.tree).astype(np.float32)); F = F.copy()
        for i in range(26):
            src, m, X, Y, R = s.cl[i % len(s.cl)]; x0 = g.uniform(800, 1190) * K; y0 = g.uniform(640, 760) * K; vx = (x0 / K - 1000) * .35 + g.uniform(-25, 25); t0 = at(6, 1.0) + g.uniform(0, 3.6) - .2; du = t - t0; first = i < len(s.cl)
            if first: x0, y0, vx, du = X, Y, (X / K - 1000) * .16, t - at(6, 1.05) - .03 * i
            x, y = x0 + vx * max(0, du), y0 + 0 * du + (620 * max(0, du) ** 2) * .5
            if (not first and du < 0) or y > 890 * K: continue
            M = np.float32([[1, 0, x - R - int(x - R)], [0, 1, y - R - int(y - R)]]); X1, Y1 = int(x - R), int(y - R)
            if X1 < 0 or X1 + 2 * R + 1 > W or Y1 < 0 or Y1 + 2 * R + 1 > H: continue
            ang = 80 * du * (1 if i % 2 else -1) if du > 0 else 0; RM = cv2.getRotationMatrix2D((R, R), ang, 1.); RM[:, 2] += M[:, 2]; sz = (2 * R + 1, 2 * R + 1); s1, m1 = cv2.warpAffine(src, RM, sz), cv2.warpAffine(m, RM, sz)[..., None]; b = F[Y1:Y1 + 2 * R + 1, X1:X1 + 2 * R + 1]; b[:] = b * (1 - m1) + s1 * m1
        for i, (sp, w) in enumerate(((16, .5), (-24, .4))): n = np.roll(s.mist[i], int(sp * t), 1); mk = (s.mm * w * np.clip(.35 + .4 * n, 0, 1))[..., None]; F = F * (1 - .40 * mk) + rgb(238, 214, 176) * .40 * mk
        return F * (1 + (.10 + .025 * math.sin(t * 1.3)) * np.exp(-(s.sun / 430) ** 2))[..., None]
# ---------------------------------------------------------------- 7. what he leaves behind
class S7:
    on, off = 36.55, END + 1
    def __init__(s):
        s.a = load('C06'); s.lamp = dist(840, 765); s.f = blob(840, 758, 16, 30); s.n = noise(71, 34); s.oni = dist(1400, 380, 1, 1.5); s.wind = blob(470, 380, 40, 40) * .5 + blob(210, 575, 40, 30) * .4 + blob(960, 230, 110, 60) * .4; s.moon = dist(1532, 105); s.flame = ell(840, 755, 13, 30, .5); s.T = strokes(lambda x, y: np.abs(x - 840 * K) / 1500 + np.abs(y - 765 * K) / 2600, angles(s.a), jit=.06); s.T -= s.T.min(); s.rice = blob(1050, 620, 170, 70) + blob(1620, 660, 80, 100); s.road = poly([(1350, 560), (1430, 560), (1672, 860), (1672, 941), (1060, 941)], 30)
        s.day = s.a; s.night = moon(s.a, .98) * (1 - .55 * np.exp(-(s.lamp / 420) ** 2))[..., None]
    def __call__(s, t):
        out = sm(t, at(6, 7.12), at(6, 7.36)); fl = flick(t * 1.15, 2); dy = 0
        gust = math.exp(-((t - at(6, 7.0)) / .22) ** 2); dx, dy = fire(t, s.f, 3 + 5 * gust); q = sway(t, s.wind, 2.6) + sway(t, s.rice, 1.8, 2.4); a = bend(s.day, dx + q + 14 * gust * s.f, dy + .3 * q)
        a = a * (1 + ((fl - 1) * 2.6 - .45 * gust) * np.exp(-(s.lamp / 520) ** 2))[..., None]
        sh = sm(1500 * sm(t, at(6, 5.2), at(6, 7.7)) - s.oni + 90 * s.n, 0, 520) * np.clip(s.lamp / (900 * (1 - out) + 1), 0, 1); a = a * (1 - .50 * sh)[..., None]
        nt = s.night * (1 - .20 * sh)[..., None]; k = out * sm(2400 * out - s.lamp, -200, 500) if out < 1 else 1.; k = np.asarray(k, np.float32); k = k[..., None] if k.ndim else k; a = a * (1 - k) + nt * k
        if t > at(6, 7.2):       # a thread of smoke from the dead wick
            u = t - at(6, 7.2); X, Y = P(840, 735); ov = np.zeros((H, W), np.float32); pts = [(X + (10 + .14 * j) * math.sin(j * .035 - t * 2.1) * min(1, j / 60), Y - j) for j in range(0, int(min(330, 210 * u)), 6)]
            if len(pts) > 1: cv2.polylines(ov, [np.int32(np.array(pts) * 16)], False, 1., 3, cv2.LINE_AA, 4)
            a = a + blur(ov, 3.2)[..., None] * rgb(120, 128, 146) * .8 * sm(Y - yy, -10, 40)[..., None] * sm(yy, Y - 330, Y - 60)[..., None] * (1 - sm(u, .9, 2.0)); a = a + rgb(255, 110, 30) * (blob(840, 772, 5, 4) * .8 * (1 - sm(u, .1, 1.2)))[..., None]
        e = sm(t, at(6, 8.1), END - .25); return a * (1 - e) * 1.0

def word(txt, size):
    """The film's lettering, in chalk; its font is private (videos/oni/assets/fonts/private)."""
    sys.path.insert(0, ONI)
    try:
        import brushfont; brushfont.TRACK = -.04; a = np.asarray(brushfont.mask(txt, size), np.float32); return a / a.max()
    except Exception as e: print('no lettering:', e); return None
SC = [S1, S2, S3, S4, S5, S6, S7]
@functools.lru_cache(maxsize=2)
def scene(i): return SC[i]()
@functools.lru_cache(maxsize=2)
def cut(i):
    """How picture i comes over the one before: chalk strokes that start where its light is."""
    x, y = ((420, 160), (700, 640), (200, 420), (850, 780), (935, 275), (840, 765))[i - 1]; ang = np.full((H, W), -.62, np.float32); T = strokes(lambda px, py: np.hypot(px - x * K, py - y * K) / 1900 * .42, ang, n=7000, L=210, wd=34, jit=.03, seed=80 + i); return T - T.min()
GR = [np.random.default_rng(s).standard_normal((H, W, 1)).astype(np.float32) for s in range(1, 3)]
def frame(t):
    i = max(j for j, s in enumerate(SC) if t >= s.on); F = scene(i)(t)
    if i and t < SC[i - 1].off + .35 and t - SC[i].on < .62:
        k = sm(t - SC[i].on - cut(i), 0, .06)[..., None]; F = scene(i - 1)(t) * (1 - k) + F * k
    F = F + GR[0] * 1.6
    return F.clip(0, 255).astype(np.uint8)
def one(a):
    lo, hi, p = a; q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '16', '-preset', 'fast', '-pix_fmt', 'yuv420p', '-threads', '1', p + '.tmp.mp4'], stdin=subprocess.PIPE)
    for i in range(lo, hi): q.stdin.write(frame(i / FPS).tobytes())
    q.stdin.close(); q.wait(); os.replace(p + '.tmp.mp4', p); return p
if __name__ == '__main__':
    if 'still' in sys.argv:
        ts = sorted(float(x) for x in sys.argv[2:]); n = len(ts)
        with Pool(4) as p: fs = p.map(frame, ts, max(1, n // 4))
        s = np.zeros((360 * ((n + 2) // 3), 1920, 3), np.uint8)
        for i, f in enumerate(fs): s[i // 3 * 360:i // 3 * 360 + 360, i % 3 * 640:i % 3 * 640 + 640] = cv2.resize(f, (640, 360), interpolation=cv2.INTER_AREA)
        cv2.imwrite(f'{OUT}/still.png', s[..., ::-1]); sys.exit()
    only = [int(x) for x in sys.argv[1:]]                       # python3 act1.py 3 4 : redo these parts only
    n = int(END * FPS); k = 24; jobs = [(n * i // k, n * (i + 1) // k, f'{OUT}/part_{i:02d}.mp4') for i in range(k)]
    jobs, every = [j for i, j in enumerate(jobs) if not only or i in only], [j[2] for j in jobs]
    for j in jobs: os.path.exists(j[2]) and os.remove(j[2])
    with Pool(4) as p: p.map(one, jobs, 1)
    open(f'{OUT}/parts.txt', 'w').write(''.join(f"file '{x}'\n" for x in every)); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{OUT}/parts.txt', '-i', f'{OUT}/loud.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-movflags', '+faststart', f'{OUT}/Acte1_fusain.mp4'], check=True)
