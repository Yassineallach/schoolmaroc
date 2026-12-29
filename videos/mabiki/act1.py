"""Mabiki, act 1 « Éclaircir les semis » (clips 1-11) in charcoal.   python3 act1.py [still t t ... | part numbers]"""
import json
from PIL import Image, ImageDraw, ImageFont
from charcoal import *
A, END = clock(1, 11, .8)
def at(c, s): return A[c] + s
COLD = rgb(.60, .67, .80)
def green(a): r, g, b = a[..., 0], a[..., 1], a[..., 2]; g = np.maximum(g, 1); return blur(sm(1.20 - r / g, 0, .10) * sm((g - b) / g, .16, .28) * sm(g, 24, 44), 1.2)
def dull(a, keep=0.): l = (a @ GREY)[..., None] * rgb(1.10, 1.0, .86); return l * (1 - keep) + a * keep      # a leaf without its green
def calm(a, field):
    """Green belongs to the seedlings alone: the trees and the hills turn to warm grey."""
    m = np.maximum(green(a), sm(a[..., 2] - .86 * a[..., 0], 0, 14))[..., None] * (1 - field[..., None]); return a * (1 - m) + dull(a) * m
def glow(t, d, r, s=0., k=2.4): return (1 + (flick(t, s) - 1) * k * np.exp(-(d / r) ** 2))[..., None]
def sew(src, boxes, n=96, seed=3):
    """A ground made of random pieces of the picture's own paper."""
    r = np.random.default_rng(seed); win = np.outer(np.hanning(n), np.hanning(n)).astype(np.float32)[..., None]; T, V = np.zeros((H + n, W + n, 3), np.float32), np.full((H + n, W + n, 1), 1e-6, np.float32); mu = np.mean([src[int(b * K):int(d * K), int(a * K):int(c * K)].mean((0, 1)) for a, b, c, d in boxes], 0)
    for y in range(0, H, n // 3):
        for x in range(0, W, n // 3): a, b, c, d = [int(v * K) for v in boxes[r.integers(len(boxes))]]; u, v = r.integers(a, c - n), r.integers(b, d - n); T[y:y + n, x:x + n] += (src[v:v + n, u:u + n] - mu) * win; V[y:y + n, x:x + n] += win ** 2
    return (T / np.sqrt(V))[:H, :W] + mu
# ---------------------------------------------------------------- 1. the bundle, then the faces around it
class S1:
    on = 0.
    def __init__(s):
        s.a = load('M01r'); s.n = noise(21, 30); s.lamp = dist(1080, 690); s.f = blob(1080, 684, 16, 34); s.b = dist(805, 785, 2.1, 1.); s.w = chalk_word('Japon', 165, 545, 128); s.fl = blob(1080, 690, 46, 52)
    def __call__(s, t):
        dx, dy = fire(t, s.f, 4); a = bend(s.a, dx, dy) * glow(t, s.lamp, 520, 0); k = ramp(t, .15, 1.9); L = sm(118 * K * k - s.b + 14 * s.n, 0, 90) * k; L = np.maximum(L, s.fl * ramp(t, .05, .5)); r = 90 + 1650 * ramp(t, at(1, 3.05), at(1, 6.2)); L = np.maximum(L, sm(r - s.lamp + 80 * s.n, 0, 400) * ramp(t, at(1, 3.05), at(1, 3.5)))[..., None]
        return write(PAPER * (1 - L) + a * L, s.w, s.n, ramp(t, at(1, 3.15), at(1, 4.05)), flick(t))
# ---------------------------------------------------------------- 2. the age of Edo: the sun rises, then smoke, roof after roof
class S2:
    on = at(2, -.15); ROOFS = [(1088, 507, 5.2), (832, 459, 5.7), (1420, 491, 6.1), (637, 460, 6.5), (1045, 421, 6.85), (1232, 451, 7.2), (1592, 505, 7.5), (1446, 441, 7.8)]
    def __init__(s):
        a = load('M02'); ridge = poly([(0, 430), (300, 372), (480, 335), (570, 331), (700, 345), (900, 322), (985, 298), (1050, 290), (1085, 293), (1110, 300), (1145, 305), (1180, 303), (1215, 312), (1300, 290), (1380, 262), (1480, 248), (1560, 262), (1672, 270), (1672, 941), (0, 941)], 1.2)
        sun = poly([(1070, 306), (1078, 270), (1100, 252), (1130, 246), (1160, 252), (1182, 272), (1190, 306)], 4) * (1 - ridge); s.sky = a * (1 - sun[..., None]) + shift(a, -205, -6) * sun[..., None]; s.a = a; s.ridge = ridge[..., None]; s.disc = dist(0, 0) * 0
        s.n = noise(31, 34); s.g = noise(33, 1.3); s.wind = blob(250, 180, 260, 120) + .4 * blob(700, 760, 160, 60); s.sund = dist(1130, 300); s.w = chalk_word('Edo', 215, 800, 150); s.pl = [noise(q, 11) for q in (35, 36)]; s.rice = blob(1140, 712, 40, 34)
    def __call__(s, t):
        u = ramp(t, at(2, .1), at(2, 4.2)); y = 372 - 86 * u; X, Y = P(1130, y); d = np.hypot(xx - X, yy - Y); disc = (sm(46 * K - d + 1.5 * s.g, -1.5, 1.5) * np.clip(.93 + .07 * s.g, .7, 1))[..., None]
        q = sway(t, s.wind, 3.4); a = s.sky * (1 - disc) + rgb(243, 132, 48) * disc; a = a * (1 - s.ridge) + s.a * s.ridge; a = bend(a, q, .4 * q)
        lit = sm(2700 * u - s.sund + 60 * s.n * u, 0, 1100)[..., None] * (.25 + .75 * u); dawn = a * rgb(.40, .39, .46); a = dawn * (1 - lit) + a * lit; a = a + rgb(60, 26, 4) * (np.exp(-(d / 330) ** 2) * (1 - .6 * u) * u)[..., None]
        for i, (x, y0, t0) in enumerate(s.ROOFS):
            v = t - at(2, t0) + .35
            if v <= 0: continue
            x0, yb = P(x, y0); h = min(215., 125 * v ** .8) * K; Y0, Y1, X0, X1 = int(yb - h - 40), int(yb + 4), int(x0 - 60), int(x0 + 150); Y0 = max(0, Y0); X1 = min(W, X1); gx, gy = xx[Y0:Y1, X0:X1], yb - yy[Y0:Y1, X0:X1]; z = np.clip(gy / (220 * K), 0, 1)
            c = x0 + 46 * z ** 1.3 * K + (4 + 20 * z) * np.sin(gy * .022 - t * 1.5 + i); wd = 8 + 34 * z; r = int(t * 62 + 97 * i) % H; n = np.roll(s.pl[i % 2], -r, 0)[Y0:Y1, X0:X1]; m = np.exp(-((gx - c) / wd) ** 2) * np.clip(.72 + .34 * n, 0, 1) * sm(h - gy, 0, 60) * sm(gy, 0, 6) * (1 - .62 * z) * min(1, v * 1.4); m = m[..., None]; b = a[Y0:Y1, X0:X1]; b[:] = b * (1 - m) + rgb(246, 232, 208) * m
        return write(a, s.w, s.n, ramp(t, at(2, 4.0), at(2, 4.75)), 1., INK)
# ---------------------------------------------------------------- 3. one life in three
class S3:
    on = at(3, -.15)
    def __init__(s):
        s.a = load('M03'); s.d = [dist(x, 512) for x in (499, 1014, 1516)]; s.f = [blob(x, 508, 13, 30) for x in (499, 1014, 1516)]; fl = poly([(1486, 452), (1546, 452), (1546, 534), (1518, 540), (1486, 534)], 4)[..., None]; base = s.a * (1 - fl) + shift(s.a, 0, -92) * .8 * fl
        l = (base @ GREY)[..., None] * rgb(1.06, 1.0, .92); near = np.exp(-(np.maximum(xx - 1040 * K, 0) / (330 * K)) ** 2)[..., None]; m = (sm(xx, 1060 * K, 1190 * K) * sm(yy, 400 * K, 520 * K) * (1 - .55 * sm(yy, 800 * K, 930 * K)))[..., None]; s.out = base * (1 - m) + (l * (.52 + .20 * near) + base * rgb(.16, .10, .06) * near) * m       # what is left when its lamp is out: the same drawing, without its warm light
    def __call__(s, t):
        dx = dy = 0; k = lamp_out(t, at(3, 3.82), .30); g = 1.
        for i in range(3): u, v = fire(t + 1.7 * i, s.f[i], 4 + (6 * math.exp(-((t - at(3, 3.70)) / .2) ** 2) if i == 2 else 0)); dx, dy = dx + u, dy + v; g = g * ((glow(t + 2.3 * i, s.d[i], 300, i) - 1) * (1 - k if i == 2 else 1) + 1)
        a = (bend(s.a, dx, dy) * (1 - k) + bend(s.out, dx, dy) * k) * g; a = a + rgb(255, 110, 30) * (blob(1516, 533, 4, 3) * .8 * k * (1 - ramp(t, at(3, 4.0), at(3, 5.2))))[..., None]; return smoke(a, t, at(3, 3.92), 1516, 522, .9)
# ---------------------------------------------------------------- 4. the map
class S4:
    on = at(4, -.15)
    def __init__(s):
        px = lambda p: np.stack([960 + (np.float64(p)[:, 0] - 136.6) * 69, 540 - (np.float64(p)[:, 1] - 36.75) * 86], 1); D = json.load(open(HERE + '/assets/japan_10m.json')); land = {}; line = np.zeros((H, W), np.uint8)
        for name, th in (('Japan', 3), ('far', 2)):
            m = np.zeros((H, W), np.uint8)
            for r in sum([D[c] for c in ([name] if name == 'Japan' else ['South Korea', 'North Korea', 'Russia', 'China'])], []): q = np.int32(px(r) * 16); cv2.fillPoly(m, [q], 255, cv2.LINE_AA, 4); name == 'Japan' and cv2.polylines(line, [q], True, 255, th, cv2.LINE_AA, 4)
            land[name] = m.astype(np.float32) / 255
        J, F = land['Japan'], land['far']; src = load('M09'); s.bg = sew(src, [(1390, 10, 1665, 330), (5, 10, 400, 290)]) * .95; n1, n2 = noise(51, 1.0), noise(52, 2.2); d = cv2.distanceTransform((J < .5).astype(np.uint8), 2, 5); r = 0.
        for q, w, g in ((9, 1.5, .42), (20, 1.4, .28), (34, 1.3, .18), (52, 1.3, .10)): r = r + np.exp(-((d + 1.5 * n2 - q) / w) ** 2) * g * sm(noise(53, 14), -.9, .5)
        g = cv2.GaussianBlur(np.random.default_rng(54).standard_normal((H, W)).astype(np.float32), (0, 0), sigmaX=9, sigmaY=1.1); M = cv2.getRotationMatrix2D((W / 2, H / 2), 38, 1.3); g = cv2.warpAffine(g, M, (W, H), borderMode=cv2.BORDER_REFLECT); s.h = np.clip(.55 + .45 * g / g.std() + .12 * n1, 0, 1.5)       # hatching
        s.J, s.F = J, F; s.chalk = np.clip(blur(line.astype(np.float32) / 255, .8) * 1.35 * np.clip(.80 + .32 * n1, .1, 1.1), 0, 1) + r * (1 - J); s.edge = blur(J, 1); T = strokes(lambda x, y: (x - 480) * .55 / 1100 + (1000 - y) / 1500, np.full((H, W), -.66, np.float32), n=9000, L=120, wd=22, jit=.05, seed=9); s.T = T - np.percentile(T[J > .5], .5); s.n = noise(55, 22); s.sp = noise(56, 5)
        def spot(lon, lat, a, b): x, y = px([(lon, lat)])[0]; return np.exp(-((xx - x) / (a * 69)) ** 2 - ((yy - y) / (b * 86)) ** 2)
        s.ne = np.clip(1.25 * np.maximum(spot(140.6, 38.9, 1.25, 1.9), spot(140.2, 36.9, 1.0, .8)), 0, 1); s.sw = np.maximum.reduce([spot(133.4, 33.5, .85, .42), spot(131.35, 32.2, .5, .7), spot(133.8, 35.0, .8, .33)]); s.c = np.clip(1.3 * spot(137.2, 35.6, 1.9, 1.0), 0, 1); s.few = np.maximum.reduce([spot(136.1, 35.2, .17, .13), spot(138.1, 36.3, .19, .15), spot(137.2, 34.95, .15, .12)])
    def __call__(s, t):
        k = sm((t - s.on - .25) * .85 - s.T, 0, .16); land = s.edge * k; a = s.bg * (1 - .0 * s.F[..., None]) + rgb(62, 58, 54) * (s.F * s.h * .42 * ramp(t, s.on + .2, s.on + 1.4))[..., None]; a = a * (1 - land[..., None]) + (rgb(34, 31, 29) + rgb(92, 85, 77) * (s.h * .75)[..., None]) * land[..., None]
        c = np.clip(s.chalk * k, 0, 1)[..., None]; a = a * (1 - c) + rgb(232, 220, 200) * c; fl = lambda p: 1 + .10 * np.sin(t * 2.3 + p + s.n * 1.2) + .05 * math.sin(t * 6.1 + p)
        def ember(a, m, p, t0, t1, g=1.):
            u = ramp(t, t0, t1)
            if u <= 0: return a
            q = np.clip(sm(m + (.09 * s.n + .34 * (s.h - .60) + .07 * s.sp) * sm(m, .02, .25), 1.02 - .80 * u, 1.42 - .80 * u), 0, 1) * u; x = (q * land * np.clip(.26 + .66 * s.h, 0, 1.02) * fl(p) * g)[..., None]; halo = (blur(cv2.resize((q * s.J).astype(np.float32), (W // 4, H // 4)), 9)); halo = cv2.resize(halo, (W, H))[..., None]; return a * (1 - .72 * np.clip(x, 0, 1)) + rgb(238, 122, 42) * x + rgb(150, 62, 14) * halo * .42 * g
        a = ember(a, s.ne, 0, at(4, 1.6), at(4, 2.7)); a = ember(a, s.sw, 2, at(4, 3.3), at(4, 4.4), .95); cen = (s.c * land * ramp(t, at(4, 4.85), at(4, 5.6)))[..., None]; a = a * (1 + .75 * cen); return ember(a, s.few, 4, at(4, 7.15), at(4, 7.8), .8)
# ---------------------------------------------------------------- 5. they loved their children
class S5:
    on = at(5, -.15)
    def __init__(s):
        a = load('M05'); s.field = poly([(1372, 455), (1672, 455), (1672, 790), (1590, 780), (1592, 740), (1570, 630), (1470, 630), (1480, 735), (1440, 770), (1402, 640), (1398, 560)], 5) * (1 - poly([(1470, 640), (1610, 640), (1595, 840), (1480, 840)], 4)); s.field = np.maximum(s.field, poly([(1475, 640), (1610, 640), (1605, 742), (1480, 742)], 5)); a = calm(a, s.field); s.g = (green(a) * s.field)[..., None]
        s.a, s.grey = a, dull(a) * .96; s.n = noise(61, 44); s.sun = dist(120, 200)
        s.wind = blob(1530, 95, 150, 80) + .5 * blob(1580, 690, 90, 90) + .35 * blob(995, 480, 50, 30); s.girl = blob(705, 150, 70, 90); s.T = strokes(lambda x, y: np.hypot(x - 1530 * K, y - 640 * K) / 1100, angles(a), jit=.05, seed=12); s.T -= s.T.min()
    def __call__(s, t):
        q = sway(t, s.wind, 4.6, 1.7); b = 1.8 * math.sin(t * 3.1) * s.girl; v = (.12 + 1.02 * sm((t - at(5, 4.0)) * 1.15 - s.T, 0, .3))[..., None] * s.g; g = np.clip(v, 0, 1.2)
        a = s.a * (1 - s.g) + (s.grey * (1 - g) + s.a * g) * s.g; a = a * (1 + .16 * g * ramp(t, at(5, 4.8), at(5, 5.6))); a = a * (1 + (.05 * math.sin(t * .9) + .03) * np.exp(-(s.sun / 900) ** 2))[..., None]; return bend(a, q, .4 * q + b)
# ---------------------------------------------------------------- 6. the word
def kanji(ch, f, size):
    """The character, and when each point of it is inked: the strokes in their order (KanjiVG)."""
    im = Image.new('L', (size * 2, size * 2), 0); ImageDraw.Draw(im).text((size // 2, size // 4), ch, font=ImageFont.truetype(f'{HERE}/assets/fonts/{f}.ttf', size), fill=255); m = np.asarray(im, np.float32) / 255; ys, xs = np.nonzero(m > .1); m = m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; h, w = m.shape; S = [np.float64(q) for q in json.load(open(HERE + '/assets/mabiki_strokes.json'))['strokes'][ch]]; al = np.concatenate(S); lo, hi = al.min(0) - 2, al.max(0) + 2
    gy, gx = np.mgrid[0:h, 0:w]; best, T, t0 = np.full((h, w), 1e9), np.zeros((h, w)), 0.
    for q in S:
        q = (q - lo) / (hi - lo) * (w, h); run = 0.
        for a, b in zip(q, q[1:]):
            d = b - a; n = np.hypot(*d) + 1e-6; u = np.clip(((gx - a[0]) * d[0] + (gy - a[1]) * d[1]) / n ** 2, 0, 1); e = np.hypot(gx - a[0] - u * d[0], gy - a[1] - u * d[1]); k = e < best - 1e-3; best[k] = e[k]; T[k] = (t0 + run + u * n)[k]; run += n
        t0 += run + .16 * h                                      # the brush lifts
    return m, (T / t0).astype(np.float32)
class S6:
    on = at(6, -.15)
    def __init__(s):
        s.a = load('M06'); s.pot = blob(185, 250, 130, 110); s.g = (green(s.a) * poly([(60, 160), (310, 160), (310, 350), (60, 350)], 5))[..., None]; s.grey = dull(s.a); s.lamp = dist(1392, 130); s.f = blob(1393, 120, 26, 55); s.n = noise(71, 26); s.k, s.T = np.zeros((H, W), np.float32), np.full((H, W), 9., np.float32); s.t0 = []
        for i, (ch, f) in enumerate((('間', 'YujiSyuku-ma'), ('引', 'YujiSyuku-biki'))): m, T = kanji(ch, f, 262); h, w = m.shape; X, Y = int(1100 * K - w / 2), int((350 + 262 * i) * K - h / 2); s.k[Y:Y + h, X:X + w] = m; s.T[Y:Y + h, X:X + w] = T * (.70 if i == 0 else .30) + .70 * i
        s.k *= np.clip(.94 + .07 * noise(72, 1.2), .7, 1); s.w = chalk_word('Mabiki', 185, 668, 486); s.wind = blob(185, 235, 90, 60)
    def __call__(s, t):
        dx, dy = fire(t, s.f, 6); q = sway(t, s.wind, 2.6); v = ramp(t, at(6, 5.2), at(6, 5.95)); a = s.a * (1 - s.g) + (s.grey * (1 - v) + s.a * 1.12 * v) * s.g; a = bend(a * (1 + .22 * v * s.pot)[..., None], dx + q, dy + .4 * q)
        k = (s.k * sm(np.clip((t - at(6, 2.15)) / 2.35, 0, 1.05) - s.T, 0, .012) * .94)[..., None]; a = a * (1 - k) + rgb(*INK) * k; a = write(a, s.w, s.n, ramp(t, at(6, 2.36), at(6, 3.1)), 1., INK); return a * glow(t, s.lamp, 700, 6)
# ---------------------------------------------------------------- 7. too close together
class S7:
    on = at(7, -.15); D = 112; UP = 150
    def __init__(s):
        a = load('M07'); plant = [(686, 442), (700, 424), (762, 427), (786, 455), (800, 420), (838, 402), (864, 408), (850, 432), (803, 468), (803, 492), (822, 532), (828, 572), (854, 582), (852, 622), (840, 694), (820, 694), (806, 645), (783, 625), (786, 572), (806, 560), (798, 520), (784, 482), (758, 472), (714, 471)]
        hand = [(738, 350), (760, 312), (828, 232), (872, 218), (1050, 202), (1120, 150), (1218, 66), (1172, 45), (1178, 28), (1215, 0), (1230, -30), (1700, -30), (1700, 40), (1534, 246), (1530, 308), (1442, 356), (1396, 332), (1306, 236), (1240, 262), (1120, 340), (1000, 408), (968, 442), (970, 470), (962, 505), (905, 548), (872, 550), (820, 535), (800, 545), (766, 520), (752, 480), (760, 425), (742, 400)]
        skin = blur(sm(a[..., 0] / np.maximum(a[..., 1], 1), 1.30, 1.42) * sm(a[..., 0], 70, 110), 2.) * sm(566 * K - yy, 0, 8 * K); s.pl = poly(plant, 1.6, 3) * (1 - np.clip(2 * skin, 0, 1)); hd = poly(hand, 2, 4); gone = np.maximum(poly(plant, 4, 20), poly(hand, 5, 22))[..., None]
        earth = sew(a, [(10, 815, 1660, 935)], 72) * .62; side = sm(xx, 1330 * K, 1400 * K)[..., None]; rows = shift(a, -705) * (1 - side) + shift(a, -1000) * side; low = sm(yy, 455 * K, 500 * K)[..., None]; fill = rows * (1 - low) + earth * low; near = (1 - np.clip(gone * 1.5, 0, 1)) * (1 - np.clip(green(a) * 2, 0, 1))[..., None]; lum = lambda v, k: blur(v * k, 60) / np.maximum(blur(k[..., 0], 60), 1e-3)[..., None]; fill = fill * (1 + (np.clip(lum(a, near) / np.maximum(blur(fill, 60), 3), .62, 1.5) - 1) * sm(yy, 250 * K, 340 * K)[..., None]); s.bg = a * (1 - gone) + fill * gone; s.a = a; s.g = green(a)[..., None]; s.grey = dull(a) * .92
        U = s.UP; cloth = sew(a, [(1560, 5, 1668, 150)], 72, 5); top = np.zeros((U, W), np.uint8); q = np.int32(np.float32([(1222, 0), (1420, -U / K), (1690, -U / K), (1690, 0)]) * K + (0, U)); cv2.fillPoly(top, [q], 255); top = blur(top.astype(np.float32) / 255, 1.5); edge = np.zeros((U, W), np.uint8); cv2.line(edge, tuple(map(int, q[0])), tuple(map(int, q[1])), 255, 7, cv2.LINE_AA); e = blur(edge.astype(np.float32) / 255, 1.2)[..., None]
        s.src = np.vstack([cloth[:U] * (1 - .8 * e), a]); s.hd = np.vstack([np.maximum(top, e[..., 0]), hd]); s.free = blur(cv2.dilate(s.pl, np.ones((9, 9), np.uint8)), 1.2); pts = [(744, 400), (799, 400), (797, 440), (801, 480), (801, 520), (786, 528), (772, 505), (757, 480), (750, 445)]; fg = poly(pts, 1.5); ln = np.zeros((H, W), np.uint8)
        for q in ([(746, 405), (750, 445), (757, 480), (772, 506)], [(799, 405), (797, 440), (801, 480), (801, 520)]): cv2.polylines(ln, [np.int32(np.float32(q) * K)], False, 255, 5, cv2.LINE_AA)
        k = (fg * s.free)[..., None]; s.whole = s.src.copy(); s.whole[U:] = a * (1 - k) + shift(a, 0, -75) * (1 - .85 * blur(ln.astype(np.float32) / 255, 1.)[..., None]) * k; s.free = s.free * (1 - fg)        # the finger, whole, while it has no leaf in front of it
        s.pull = noise(83, 7); s.wind = sm(yy, 510 * K, 560 * K) * sm(735 * K - yy, 0, 120 * K)                    # the sleeve goes on above the picture
    def __call__(s, t):
        up = ramp(t, at(7, 5.55), at(7, 6.05)); come = 1 - ramp(t, at(7, 4.0), at(7, 5.25)); d = s.D * (1 - up); q = sway(t, s.wind, 4.2, 1.6); a = bend(s.bg, q, 0); mv = lambda m, x, y: cv2.warpAffine(m, np.float32([[1, 0, x * K], [0, 1, y * K]]), (W, H), borderValue=0)
        soil = (1 - sm(yy + 4 * s.pull, 696 * K, 712 * K))[..., None]; g = ramp(t, at(7, 5.95), at(7, 6.55)); pl = s.pl[..., None]; src = s.a * (1 - s.g * pl * g) + s.grey * .80 * s.g * pl * g
        if come < 1: x, y = 760 * come, d - 560 * come - s.UP / K; m = (mv(s.hd, x, y) * (1 - mv(s.free, x, y + s.UP / K) * sm(come, 0, .03)))[..., None]; e = float(sm(come, 0, .03)); a = a * (1 - m) + mv(s.src * (1 - e) + s.whole * e, x, y) * m
        sw = q * (1 - up) * float(come > 0) * come; p = mv(s.pl, 0, d)[..., None] * soil; a = a * (1 - p) + mv(src, 0, d) * p
        for i in range(16):                                      # crumbs of earth
            r = np.random.default_rng(i); u = t - at(7, 5.7) - r.uniform(0, .5)
            if 0 < u < .5: x, y = P(822 + r.uniform(-24, 24), 640 + s.D * .4 * (1 - up)); cv2.circle(a, (int(x + 40 * u * r.uniform(-1, 1)), int(y + 420 * u * u)), int(r.integers(2, 5)), [float(v) for v in rgb(92, 58, 38) * r.uniform(.6, 1.2)], -1, cv2.LINE_AA)
        return a
# ---------------------------------------------------------------- 7b. the whole field prospers
class S7b:
    on = at(7, 6.72)
    def __init__(s):
        a = load('M07b'); s.low = sm(yy, 366 * K, 374 * K); a = calm(a, s.low); s.a = a; s.g = (green(a) * s.low)[..., None]; s.grey = dull(a) * .90; s.z = ((yy / K - 368) / 573).clip(0, 1) ** .45; s.n = noise(91, 26); s.wind = s.low * (.25 + .75 * s.z) * np.minimum(1, green(a) * 1.5) + .5 * blob(1560, 140, 100, 70)
    def __call__(s, t):
        k = sm(1.25 * ramp(t, at(7, 7.0), at(7, 8.25)) - (1 - s.z) + .03 * s.n, 0, .10)[..., None]; a = s.a * (1 - s.g) + (s.grey * (1 - k) + s.a * 1.06 * k) * s.g; q = sway(t, blur(s.wind, 5), 4.0, 2.0); return bend(a, q, .3 * q)
# ---------------------------------------------------------------- 8. the bowls
class S8:
    on = at(8, .72); X = (163, 378, 603, 811, 1027, 1256, 1483)
    def __init__(s):
        s.a = load('M08'); a = s.a; s.hearth = dist(1140, 630); s.f = blob(1140, 625, 90, 34) * sm(672 * K - yy, 0, 20); s.st = np.maximum.reduce([blob(603, 672, 48, 62), blob(790, 690, 40, 40), blob(1015, 668, 48, 62), .55 * blob(1165, 395, 42, 52)]); s.b = [np.clip(1.5 * np.exp(-((xx / K - x) / 98) ** 4 - ((yy / K - 778) / 74) ** 4), 0, 1) for x in s.X]
        n = np.floor((yy / K - 700) / 38); v = (yy / K - 700) % 38; v = np.where(n % 2 == 0, v, 38 - v) + 867; fill = cv2.remap(a, (xx + n * 83 * K * np.where(xx < W / 2, 1, -1) + 0 * yy).astype(np.float32), (v * K + 0 * xx).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)        # the boards under the row, turned over
        s.sp = [poly([(x - 100, 706), (x + 100, 706), (x + 104, 800), (x + 70, 852), (x - 70, 852), (x - 104, 800)], 6) for x in s.X]; hole = np.maximum.reduce([s.sp[i] for i in (0, 1, 5, 6)]); every = np.maximum.reduce(s.sp); w = sm(yy, 690 * K, 712 * K) * (1 - every); low = lambda v, k: (lambda n, d: n / np.maximum(d, 1e-4)[..., None])(cv2.resize(blur(cv2.resize(v * k[..., None], (W // 8, H // 8)), 9), (W, H)), cv2.resize(blur(cv2.resize(k, (W // 8, H // 8)), 9), (W, H)))
        fill = low(a, w) * np.clip(fill / np.maximum(blur(fill, 40), 6), .1, 2.8); s.bare = a * (1 - hole[..., None]) + fill * hole[..., None]; s.T = strokes(lambda x, y: x * 0 + y / 9000, np.full((H, W), -.5, np.float32), n=16000, L=70, wd=16, jit=.09, seed=14); s.T -= np.percentile(s.T, .5)
    def __call__(s, t):
        b = s.a
        for j, i in enumerate((0, 6, 1, 5)):
            u = t - at(8, 2.60 + .26 * j)
            if u > 0: k = (sm(u * 1.1 - s.T, 0, .10) * sm(s.sp[i], 0, .02))[..., None]; b = b * (1 - k) + s.bare * k
        dx, dy = fire(t, s.f, 7); u, v = fire(t * .42, s.st, 7); a = bend(b, dx + u, dy + .5 * v) * glow(t, s.hearth, 560, 8); g = 1.
        for i, w in ((2, 4.66), (3, 4.92), (4, 5.20)): g = g + s.b[i] * (.13 * ramp(t, at(8, w) - .08, at(8, w) + .18))
        return a * ((1 + .14 * ramp(t, at(8, 5.7), at(8, 6.5))) * g)[..., None]
# ---------------------------------------------------------------- 9. the parents
class S9:
    on = at(9, -.12)
    def __init__(s): s.a = load('M09'); s.low = dist(840, 1000); s.eyes = np.maximum.reduce([ell(603, 430, 34, 14), ell(690, 437, 22, 12), ell(1032, 497, 34, 15), ell(1128, 497, 32, 14)])
    def __call__(s, t): f = (flick(t, 9) - 1) * (1.4 + 2.6 * np.exp(-(s.low / 760) ** 2)); return s.a * (1.02 + f + .20 * s.eyes * ramp(t, at(9, 1.2), at(9, 1.9)))[..., None]
# ---------------------------------------------------------------- 10. behind every window
class S10:
    on = at(10, -.12); T = (6.36, 6.58, 6.80, 7.02, 7.36, 7.72)
    def __init__(s):
        s.a = load('M10r'); w = [[(627, 402), (694, 392), (694, 498), (627, 496)], [(721, 390), (785, 382), (785, 505), (721, 502)], [(822, 374), (900, 364), (900, 509), (822, 506)], [(957, 354), (1054, 343), (1054, 524), (957, 521)], [(1126, 336), (1266, 322), (1266, 539), (1126, 533)], [(1397, 278), (1616, 243), (1616, 552), (1397, 545)]]; ref = [(678, 635, 24, 55), (770, 660, 28, 62), (855, 745, 46, 135), (1008, 780, 58, 105), (1175, 855, 78, 100), (1460, 890, 90, 70)]
        s.w = [np.clip(np.maximum(poly(p, 1.6, 2), np.exp(-((xx / K - x) / a) ** 4 - ((yy / K - y) / b) ** 4) * sm(yy, 575 * K, 590 * K)), 0, 1) for p, (x, y, a, b) in zip(w, ref)]; s.far = np.maximum.reduce([poly(p, 2, 2) for p in ([(80, 395), (132, 395), (132, 476), (80, 476)], [(168, 408), (188, 408), (188, 464), (168, 464)], [(818, 282), (886, 270), (886, 316), (818, 322)], [(618, 332), (657, 326), (657, 358), (618, 362)])])
        s.halo = [blob((p[0][0] + p[1][0]) / 2, (p[0][1] + p[2][1]) / 2, 1.2 * (p[1][0] - p[0][0]), .9 * (p[2][1] - p[0][1])) for p in w]; s.lamp = dist(349, 815); s.n = noise(121, 34); s.night = moon(s.a, .84); s.water = sm(yy, 580 * K, 600 * K) * sm(xx, 600 * K, 660 * K); s.all = np.maximum.reduce(s.w + [s.far]); s.face = dist(420, 260)
        s.hm = poly([(265, 60), (540, 60), (620, 560), (600, 941), (190, 941), (195, 600), (265, 330)], 14)
    def __call__(s, t):
        q = s.water * 2.2 * np.sin(yy * .16 + t * 2.4); a = bend(s.a, q, 0) * glow(t, s.lamp, 420, 10, 2.0); r = 170 + 800 * ramp(t, at(10, .05), at(10, 1.5)); L = sm(r - s.lamp + 50 * s.n, 0, 340) * (.45 + .55 * s.hm); up = [ramp(t, at(10, x), at(10, x) + .28) for x in s.T]; lit = np.maximum.reduce([w * u for w, u in zip(s.w, up)] + [s.far * up[2]]); amb = sum(.42 * h * u for h, u in zip(s.halo, up)) + .10 * sum(up) / 6
        dark = s.night * (1 - .80 * s.all * (1 - .75 * s.water))[..., None]; L = np.maximum(L * (1 - s.all), np.clip(amb, 0, 1) * (1 - s.all)); L = np.maximum(L, lit)[..., None]; f = 1 + .05 * lit * math.sin(t * 5 + 1); a = dark * (1 - L) + a * L * f[..., None]; wet = .30 + 1.0 * np.exp(-(s.lamp / 420) ** 2) + .55 * np.clip(amb, 0, 1); a = fall(a, t, 260, 7, 0, 1150., -90., (226, 196, 160), .30, 30., wet * (1 - .75 * s.hm)); return a
# ---------------------------------------------------------------- 11. the door slides open: one bundle, then two
class S11:
    on = at(11, -.12); D = 352
    def __init__(s): s.a = load('M11r'); s.lamp = dist(824, 385); s.f = blob(824, 378, 15, 36); s.door = sm(829 * K - yy, 0, 6)
    def __call__(s, t):
        o1, o2 = ramp(t, at(11, .22), at(11, 1.6)), ramp(t, at(11, 3.95), at(11, 5.0)); d1, d2 = s.D * (1 - o1), s.D * (1 - o2); dx, dy = fire(t, s.f, 5); a = bend(s.a, dx, dy) * glow(t, s.lamp, 480, 11)
        l, r = shift(s.a, -d1), shift(s.a, d2); ml, mr = sm((486 + d1) * K - xx, -1, 1), sm(xx - (1191 - d2) * K, -1, 1); m = (np.maximum(ml, mr) * s.door)[..., None]; a = a * (1 - m) + (l * ml[..., None] + r * mr[..., None]) * m
        wide = blur((1 - ml) * (1 - mr), 46)[..., None]; low = (1 - s.door)[..., None]; a = a * (1 - low) + (a * wide + dull(s.a) * .62 * (1 - wide)) * low; return a * (1 - ramp(t, END - 1.15, END - .1))
SC = [S1, S2, S3, S4, S5, S6, S7, S7b, S8, S9, S10, S11]
CUTS = [(1130, 300), (499, 510), (400, 800), (700, 150), (1392, 120), (420, 640), (836, 900), (1140, 620), (840, 900), (349, 815), (840, 400)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act1')
