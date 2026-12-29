"""Les oni in charcoal, act 2 (clips 7-19).   python3 act2.py [still t t ... | part numbers]"""
import film
from film import *
import act1
A, END = film.clock(7, 19)
def at(c, t): return A[c] + t
def bodymask(a, p, grow=5, lo=.10, hi=.24): return poly(p, 5, grow) * sm(blur((a[..., 0] - a[..., 1]) / np.maximum(a[..., 0], 1), 4), lo, hi)
def pale(a, m, g=1.1): return a * (1 - m[..., None]) + (a @ GREY)[..., None] * rgb(1.0, .92, .82) * g * 1.45 * m[..., None]

class C07:                                                     # the shadow of a wicked man
    on = 0.
    def __init__(s):
        a = load('C07'); s.n = noise(71, 28)
        q = poly([(918, 580), (944, 580), (956, 640), (974, 680), (962, 726), (900, 726), (892, 680), (908, 640)], 5, 6)[..., None]; glow = shift(a, 78, -6) * (1 + .75 * blob(932, 672, 62, 78))[..., None]; a = a * (1 - q) + glow * q          # no glass on an oil lamp of old Japan: an open flame
        f = load('C13'); x0, y0, x1, y1 = [int(v * K) for v in (1222, 285, 1282, 402)]; f = f[y0:y1, x0:x1]; sc = 1.15; f = cv2.resize(f, None, fx=sc, fy=sc); h, w = f.shape[:2]; X, Y = int(932 * K - w * .47), int(724 * K - h); fm = sm(blur(f[..., 0], 1.5), 95, 190)[..., None]; r = a[Y:Y + h, X:X + w]; r[:] = r * (1 - fm) + np.maximum(r, f * 1.08) * fm
        s.a = a; s.h = [Grow([(958, 70), (974, 78), (1012, 148), (985, 182), (968, 150), (953, 115)], (1000, 168), (962, 74), -72, 0, a), Grow([(1152, 42), (1172, 70), (1188, 110), (1182, 158), (1150, 150), (1140, 135), (1156, 100)], (1165, 160), (1154, 46), 66, 0, a)]
        s.lamp = dist(932, 672); s.f = blob(932, 670, 20, 42); s.sh = poly([(945, 60), (1200, 30), (1280, 280), (1400, 290), (1560, 500), (1672, 640), (1672, 800), (840, 800), (840, 520), (1040, 350), (950, 280)], 30); s.night = moon(a, 1.05) * (1 - .70 * np.exp(-(s.lamp / 330) ** 2))[..., None]
        s.dark = poly([(1000, 110), (1100, 95), (1180, 130), (1240, 250), (1420, 310), (1672, 640), (1672, 800), (840, 800), (840, 560), (1040, 350)], 20)[..., None]; e = load('C02'); s.eyes = np.zeros((H, W, 3), np.float32)
        for (ex, ey, rx, ry), (px, py) in (((672, 417, 40, 26), (1060, 205)), ((866, 385, 48, 34), (1132, 193))): c = e * ell(ex, ey, rx, ry, .25)[..., None]; M = np.float32([[.36, 0, (px - .36 * ex) * K], [0, .36, (py - .36 * ey) * K]]); s.eyes += cv2.warpAffine(c, M, (W, H), flags=cv2.INTER_AREA)
    def __call__(s, t):
        a = s.a; o = lamp_out(t, at(7, 4.90)); gust = math.exp(-((t - at(7, 4.82)) / .2) ** 2)
        for h, d in zip(s.h, (0, .1)): a = h(a, ramp(t, at(7, 1.15) + d, at(7, 1.75) + d))
        dx, dy = fire(t * .8, s.f, 3 + 6 * gust); w = s.sh * (3.2 * math.sin(t * 2.1) + 2 * math.sin(t * 3.7 + 1) + 7 * gust * math.sin(t * 19)) * (1 - o); b = bend(a, dx + w, dy + .3 * w)
        b = b * (1 + ((flick(t, 7) - 1) * 2.4 - .4 * gust) * np.exp(-(s.lamp / 900) ** 2))[..., None]; rad = 260 + 1900 * ramp(t, -.1, .8); b = b * sm(rad - s.lamp + 60 * s.n, 0, 420)[..., None]
        if o > 0:
            k = np.asarray(o * sm(2600 * o - s.lamp, -200, 500) if o < 1 else np.ones((H, W)), np.float32)[..., None]; b = b * (1 - k) + s.night * (1 - .6 * s.dark) * k; b = smoke(b, t, at(7, 5.0), 932, 660)
            e = ramp(t, at(7, 5.6), at(7, 5.9)) * (1 - .9 * math.exp(-((t - at(7, 6.55)) / .06) ** 2)); b = b + s.eyes * rgb(1.1, .62, .34) * e
        return b
class C08:                                                     # changed in hell
    on = 7.0
    def __init__(s):
        a = load('C08'); s.a = a
        B = np.maximum.reduce([poly(p, 4, 5) for p in ([(745, 170), (800, 140), (895, 150), (905, 240), (1040, 240), (1095, 320), (1130, 480), (1085, 577), (1010, 520), (1010, 540), (770, 540), (752, 440), (722, 560), (660, 578), (625, 480), (640, 420), (595, 345), (600, 305), (650, 280), (690, 280), (760, 255)], [(590, 660), (720, 655), (750, 840), (700, 872), (510, 852), (498, 790)], [(960, 680), (1080, 690), (1178, 830), (1160, 885), (1050, 892), (955, 800)])]); eyes = np.maximum(ell(788, 219, 14, 11), ell(848, 206, 15, 12))
        m = B * (1 - eyes) * sm(blur((a[..., 0] - a[..., 1]) / np.maximum(a[..., 0], 1), 3), .12, .26); s.pale = pale(a, m, .92); s.T = strokes(lambda x, y: np.hypot(x - 820 * K, y - 340 * K) / 1000, angles(a), jit=.06, seed=8); s.T -= s.T.min()
        s.h = [Grow([(730, 90), (745, 100), (772, 145), (768, 168), (748, 164), (733, 130)], (764, 162), (734, 92), 44, -14, s.pale), Grow([(850, 74), (866, 95), (864, 140), (852, 156), (836, 150), (845, 110)], (848, 152), (856, 78), 50, 6, s.pale), Grow([(797, 268), (806, 268), (818, 288), (815, 302), (800, 300), (795, 282)], (808, 300), (802, 268), 22, -14, s.pale, 1.5, 2), Grow([(842, 250), (856, 248), (862, 276), (852, 284), (842, 276)], (852, 282), (851, 250), -20, 4, s.pale, 1.5, 2)]
        warm = sm(blur(a[..., 0] - a[..., 2], 5), 60, 130); s.f = warm * (1 - blur(B, 6)) * sm(yy, 0, 60); s.f *= 1 - poly([(740, 520), (1040, 520), (1150, 760), (900, 880), (640, 700)], 12); s.f = blur(s.f, 4); s.wind = blob(690, 160, 70, 90) + .9 * blob(960, 150, 80, 90) + .5 * blob(820, 60, 100, 40); s.n = noise(81, 26); s.low = sm(yy, 200 * K, 800 * K)
    def __call__(s, t):
        k0 = at(8, 3.0); k = sm((t - k0) * 1.15 - s.T, 0, .22)[..., None] if t > k0 else 0; a = s.pale; r = s.a
        for h, d in zip(s.h, (0, .1, .15, .2)): v = ramp(t, at(8, 3.9) + d, at(8, 4.5) + d); a = h(a, v); r = h(r, v)
        a = a * (1 - k) + r * k; dx, dy = fire(t * 1.1, s.f, 13); q = sway(t, s.wind, 5); a = bend(a.astype(np.float32), dx + q, dy + .4 * q)
        a = a * (1 + (flick(t, 8) - 1) * 1.6 * s.low + .16 * s.f * math.sin(t * 5.3))[..., None]; L = sm(H - (H + 500) * ramp(t, s.on + .05, s.on + 1.1) + 200 * s.n * .3, -200, 200) if t < s.on + 1.2 else 0; L = 1 - sm(np.clip(1 - (yy - (H - (H + 520) * ramp(t, s.on - .1, s.on + 1.0))) / 260 + .2 * s.n, 0, 1)) if t < s.on + 1.1 else 1.
        a = a * (L[..., None] if np.ndim(L) else 1); a = sparks(a, t, 300, 720, 46, 330, 640); return sparks(a, t + 9, 1370, 720, 46, 330, 640)
class C09:                                                     # Enma
    on = 12.3
    def __init__(s):
        s.a = load('C09'); a = s.a; s.f = blur((blob(105, 330, 95, 120) + blob(1580, 320, 95, 140)) * sm(blur(a[..., 0] - a[..., 2], 5), 50, 120) * sm(442 * K - yy, 0, 40), 3); s.d1, s.d2 = dist(105, 370), dist(1575, 370); s.n = noise(91, 28)
        s.en = poly([(720, 20), (1110, 60), (1110, 180), (1330, 480), (1330, 520), (460, 520), (470, 400), (640, 230), (640, 130)], 34); s.eyes = np.maximum(ell(879, 186, 14, 11), ell(933, 190, 16, 11)); s.face = dist(905, 215); s.word = chalk_word('Enma', 215, 395, 118, 92); s.wind = blob(300, 470, 130, 50) + blob(1400, 530, 120, 40) + .4 * blob(1000, 200, 40, 50) + .4 * blob(800, 190, 30, 50)
    def __call__(s, t):
        dx, dy = fire(t, s.f, 9); q = sway(t, s.wind, 3.4); a = bend(s.a, dx + q, dy + .4 * q); a = a * (1 + ((flick(t, 9) - 1) * 2.4) * np.exp(-(s.d1 / 620) ** 2) + ((flick(t, 4) - 1) * 2.4) * np.exp(-(s.d2 / 620) ** 2))[..., None]
        L = sm(300 + 900 * ramp(t, s.on, s.on + .9) - np.minimum(s.d1, s.d2) + 50 * s.n, 0, 300); e = ramp(t, at(9, 1.0), at(9, 1.25)) * (1 - math.exp(-((t - at(9, 1.55)) / .06) ** 2)); r = 1500 * ramp(t, at(9, 1.65), at(9, 2.65)); up = sm(r - s.face + 50 * s.n, 0, 300)
        L = L * (1 - s.en * (1 - up) * .97); L = np.maximum(L, s.eyes * e); a = a * L[..., None]; a = a * (1 + .22 * np.exp(-(s.face / 240) ** 2) * math.exp(-max(0, t - at(9, 2.3)) * 1.6) * (t > at(9, 2.1)))[..., None]
        a = write(a, s.word, s.n, ramp(t, at(9, 2.18), at(9, 2.95)), flick(t, 9)); a = sparks(a, t, 100, 320, 22, 90, 330); return sparks(a, t + 5, 1580, 320, 22, 90, 330)
class C10:                                                     # the iron club
    on = 16.35
    def __init__(s):
        s.a = load('C10'); a = s.a; s.moon = moon(a, 1.05); s.d = dist(568, 133); s.n = noise(101, 28); s.club = poly([(706, 178), (730, 168), (880, 125), (1010, 65), (1180, 5), (1250, 20), (1250, 100), (1130, 140), (930, 150), (880, 160), (740, 215), (712, 212)], 6, 6); s.ax = along((715, 195), (1245, 45)); s.club *= np.maximum(sm(s.ax, .315, .335), sm(.075 - s.ax, 0, .02))
        s.oni = poly([(735, 180), (780, 130), (870, 110), (900, 190), (960, 140), (1060, 120), (1300, 200), (1260, 330), (1200, 300), (1230, 470), (1330, 600), (1460, 900), (1310, 900), (1190, 680), (1150, 790), (1060, 700), (1000, 620), (920, 850), (750, 850), (850, 620), (940, 520), (960, 400), (840, 360), (800, 250)], 16); s.man = poly([(80, 850), (90, 740), (330, 760), (370, 640), (440, 620), (480, 570), (590, 640), (600, 720), (700, 720), (820, 860), (780, 890), (260, 890)], 22); s.face = dist(1030, 260); s.wind = blob(1210, 220, 80, 70) + .5 * blob(250, 320, 130, 120) + .4 * blob(1560, 420, 120, 200) + .4 * blob(1100, 680, 60, 60); s.sky = blob(620, 330, 130, 25) + blob(230, 130, 260, 80) + blob(1450, 180, 220, 120)
    def __call__(s, t):
        land = sm(200 + 2200 * ramp(t, s.on, s.on + 1.0) - s.d + 60 * s.n, 0, 500); g = ramp(t, at(10, 2.15), at(10, 2.75)); w = sm(100 + 1500 * g - s.face + 60 * s.n, 0, 300) * min(1, g * 5); m = ramp(t, at(10, 3.05), at(10, 3.55)); c = ramp(t, at(10, .65), at(10, 1.35))
        dim = 1 - s.oni * .80 * (1 - w) * (1 - s.club) - s.man * .90 * (1 - m); warm = np.clip(np.maximum(w * s.oni, m * s.man) + .75 * w, 0, 1)[..., None]; a = s.moon * (1 - warm) + s.a * warm; iron = (s.club * sm(c * 1.25 - s.ax, 0, .15))[..., None]; a = a * (1 - iron) + s.a * 1.12 * iron
        gl = np.exp(-((s.ax - (t - at(10, .9)) * 1.1) / .07) ** 2) * s.club * (t < at(10, 2.2)) + np.exp(-((s.ax - (t - at(10, 4.0)) * 1.4) / .08) ** 2) * s.club; a = a * (1 + .9 * gl)[..., None]
        shake = 1.6 * math.sin(t * 17) * ramp(t, at(10, 3.2), at(10, 3.5)) * s.man; q = sway(t, s.wind, 4.2); a = bend(a.astype(np.float32), q + shake + s.sky * (t - s.on) * 3, .4 * q); return a * (land * np.clip(dim, 0, 1))[..., None] * (1 + .03 * math.sin(t * 1.4))
class C11:                                                     # guards of the damned
    on = 21.3
    def __init__(s):
        s.a = load('C11'); a = s.a; s.fd = dist(0, 520, 1.5, 1); s.f = blur(poly([(0, 150), (180, 230), (200, 420), (150, 540), (0, 620)], 20) * sm(blur(a[..., 0] - a[..., 2], 6), 40, 110), 4); s.n = noise(111, 28); s.h = [Grow([(1342, 170), (1362, 205), (1364, 236), (1340, 242), (1332, 215)], (1351, 240), (1342, 172), 46, 0, a), Grow([(1512, 214), (1516, 230), (1488, 274), (1468, 272), (1474, 248)], (1474, 270), (1514, 218), 42, -6, a)]
        s.man = poly([(1170, 60), (1560, 60), (1600, 480), (1600, 930), (920, 930), (940, 720), (1190, 420)], 26); s.head = dist(1370, 350, .9, 1.1); s.eyes = np.maximum(ell(1333, 346, 22, 13), ell(1424, 372, 20, 12)); s.line = poly([(0, 560), (300, 480), (500, 430), (800, 330), (1000, 420), (960, 930), (0, 930)], 26); s.ph = xx / K / 150; s.big = poly([(180, 180), (400, 20), (600, 160), (600, 480), (440, 560), (250, 560), (180, 440)], 20); s.wind = blob(330, 100, 70, 60) + .5 * blob(540, 100, 40, 60) + .5 * blob(1240, 200, 60, 90) + .5 * blob(1400, 110, 110, 30)
    def __call__(s, t):
        a = s.a
        for h, d in zip(s.h, (0, .12)): a = h(a, ramp(t, at(11, 4.15) + d, at(11, 4.8) + d))
        dx, dy = fire(t * .9, s.f, 11); q = sway(t, s.wind, 4); st = s.line * 3.4 * np.abs(np.sin(t * 2.6 + s.ph)) + s.big * 3.0 * abs(math.sin(t * 2.0)); br = s.man * 1.6 * math.sin(t * 1.9)
        a = bend(a.astype(np.float32), dx + q, dy + .4 * q + st + br); a = a * (1 + ((flick(t, 11) - 1) * 2.6) * np.exp(-(s.fd / 700) ** 2))[..., None]; L = sm(350 + 1900 * ramp(t, s.on, s.on + 1.5) - s.fd + 70 * s.n, 0, 480); k = ramp(t, at(11, 3.5), at(11, 4.3)); L = L * (1 - s.man * (1 - k) * .72)
        e = ramp(t, at(11, 4.7), at(11, 5.1)); a = a * L[..., None]; a = a * (1 + .18 * k * np.exp(-(s.head / 260) ** 2))[..., None] + s.eyes[..., None] * rgb(255, 120, 30) * .45 * e * (1 + .3 * math.sin(t * 6)) * sm(a.mean(2), 60, 150)[..., None]
        return sparks(a, t, 60, 480, 30, 170, 420)
class C12:                                                     # the torments
    on = 27.3
    HIT = (.62, 1.72, 2.55, 3.42)
    def __init__(s):
        s.a = load('C12'); a = s.a; rim = 549 - 0 * xx + np.maximum(0, np.abs(xx / K - 820) - 90) ** 2 * .0009; s.p = np.maximum(poly([(716, 20), (800, 20), (890, 560), (796, 560)], 5, 5), .95 * poly([(700, 130), (830, 125), (830, 210), (775, 325), (700, 320)], 14)); s.p = np.maximum(s.p, poly([(775, 340), (890, 345), (1000, 350), (990, 420), (790, 440)], 16) * sm(1060 * K - xx, 0, 190 * K)); s.p *= sm(rim * K - yy, 0, 5)
        s.smoke = blob(640, 430, 110, 130) + .5 * blob(920, 520, 60, 40); s.f = blob(430, 650, 90, 160) + blob(1190, 800, 50, 70); s.fd = dist(640, 640, 1.3, 1); s.n = noise(121, 28); s.wind = blob(1150, 180, 80, 90); s.pr = blob(150, 750, 130, 140) + blob(370, 770, 90, 100) + blob(1480, 760, 150, 140); s.pu = [noise(122, 34), noise(123, 60)]
    def __call__(s, t):
        d, imp = 0., 0.
        for h in s.HIT: u = t - at(12, h); d += 30 * (sm(u, -.14, 0) * (1 - sm(u, .08, .72))); imp += math.exp(-max(0, u) * 3.2) * (u > 0)
        dx, dy = fire(t * .8, .6 * s.f + .55 * s.smoke, 10); q = sway(t, s.wind, 3.6); jo = s.pr * 2.2 * math.sin(t * 33) * min(1, imp) * .5; b = bend(s.a, dx + q, dy + .4 * q + s.p * d + jo)
        b = b * (1 + ((flick(t, 12) - 1) * 2.2 + .28 * min(1, imp)) * np.exp(-(s.fd / 620) ** 2))[..., None]; L = sm(250 + 1700 * ramp(t, s.on, s.on + 1.1) - s.fd + 60 * s.n, 0, 460); b = b * L[..., None]
        p = np.clip(.45 + .55 * np.roll(s.pu[0], -int(t * 95), 0) + .3 * np.roll(s.pu[1], -int(t * 60), 0), 0, 1.3) * (blob(700, 400, 170, 160) + .7 * blob(960, 470, 120, 80)) * sm(552 * K - yy, 0, 60) * (.10 + .30 * min(1, imp)); b = b * (1 - p[..., None]) + rgb(214, 172, 128) * p[..., None] * L[..., None]; return sparks(b, t, 450, 700, 30, 150, 480)
class C13:                                                     # the armies below
    on = 31.5
    def __init__(s):
        s.a = load('C13'); a = s.a; s.w = blur(sm(blur(a[..., 0] - a[..., 2], 3), 95, 150) * sm(a.mean(2), 95, 140), 5) * sm(460 * K - yy, 0, 40); s.f = np.clip(s.w * 1.6, 0, 1); s.gen = poly([(630, 130), (740, 130), (760, 220), (820, 190), (900, 200), (900, 260), (1010, 380), (1060, 620), (1130, 941), (560, 941), (640, 560), (640, 300)], 14); s.n = noise(131, 26); s.front = sm(yy + 34 * s.n, 270 * K, 400 * K); s.arm = blob(690, 210, 50, 90); s.gl = blur(s.w, 26)
        s.depth = np.where(yy < 372 * K, (372 * K - yy) / (372 - 200) / K, 0); s.fr = np.abs(xx - 836 * K)
    def __call__(s, t):
        dx, dy = fire(t * 1.2, s.f, 7); a = bend(s.a, dx + s.arm * 2 * math.sin(t * 2.4), dy + s.gen * 1.4 * math.sin(t * 2.2)); lo = sm(150 + 1100 * ramp(t, s.on + .1, at(13, 1.2)) - s.fr + 50 * s.n, 0, 260) * s.front; back = sm(ramp(t, at(13, .9), at(13, 2.9)) * 1.55 - s.depth + .08 * s.n, 0, .30) * (1 - s.front)
        L = np.maximum(lo, back); L = np.maximum(L, s.gen * (.28 + .72 * ramp(t, at(13, 1.7), at(13, 2.2)))); up = sm(170 * K - yy + 30 * s.n, 0, 130) * ramp(t, at(13, 1.2), at(13, 2.6)); L = np.maximum(L, up); L = L + (1 - L) * ramp(t, at(13, 1.9), at(13, 3.0))
        a = a * L[..., None] * (1 + s.gl * (.5 * (np.sin(t * 9 + xx * .02) * .35 + (flick(t, 13) - 1) * 4)))[..., None]; return a * (1 + .22 * s.gen * ramp(t, at(13, 1.9), at(13, 2.3)))[..., None]
class C14:                                                     # a demon while still alive
    on = 35.4
    def __init__(s):
        a = load('C14'); cap = poly([(704, 78), (768, 20), (950, 74), (1028, 160), (985, 232), (880, 170), (742, 106)], 5, 5)[..., None]; a = a * (1 - cap) + shift(a, 330, 20) * .85 * cap; s.a = a
        B = np.maximum.reduce([poly(p, 4, 9) for p in ([(684, 240), (800, 215), (862, 250), (868, 330), (850, 500), (815, 560), (760, 480), (740, 420), (690, 300)], [(385, 590), (475, 590), (480, 680), (575, 750), (570, 775), (290, 785), (290, 750), (380, 690)], [(1180, 635), (1255, 640), (1260, 690), (1360, 780), (1340, 800), (1110, 795), (1120, 740), (1180, 690)])]); eyes = np.maximum(ell(720, 320, 14, 9), ell(781, 305, 17, 12)); m = B * (1 - eyes) * sm(blur((a[..., 0] - a[..., 1]) / np.maximum(a[..., 0], 1), 3), .10, .22); s.pale = pale(a, m, .95)
        s.h = [Grow([(650, 178), (662, 188), (704, 232), (702, 252), (680, 250), (655, 210)], (700, 248), (650, 180), -40, 60, s.pale), Grow([(781, 157), (796, 190), (802, 232), (780, 240), (770, 225), (776, 190)], (786, 238), (783, 160), 44, 10, s.pale), Grow([(730, 364), (740, 364), (756, 392), (748, 400), (734, 392)], (748, 398), (734, 366), 26, -14, s.pale, 1.5, 2), Grow([(792, 356), (802, 355), (812, 378), (806, 388), (794, 386)], (802, 386), (798, 357), -24, 6, s.pale, 1.5, 2)]
        s.T = np.minimum.reduce([dist(430, 720) / 900, dist(1230, 720) / 900, .55 + dist(770, 480) / 900]); q = strokes(lambda x, y: s.T[np.clip(y.astype(int), 0, H - 1), np.clip(x.astype(int), 0, W - 1)], angles(a), jit=.05, seed=14); s.T = q - q.min(); s.lamp = dist(125, 280); s.n = noise(141, 28); s.ppl = poly([(1230, 200), (1672, 200), (1672, 800), (1330, 780), (1230, 480)], 24); s.wind = blob(600, 240, 80, 90) + blob(980, 270, 110, 70); s.lm = blob(125, 285, 60, 60)
    def __call__(s, t):
        a, r = s.pale, s.a
        for h, d in zip(s.h, (0, .12, .15, .2)): v = ramp(t, at(14, 4.55) + d, at(14, 5.25) + d); a = h(a, v); r = h(r, v)
        k0 = at(14, 1.7); k = sm((t - k0) * .36 - s.T, 0, .10)[..., None] if t > k0 else 0; a = a * (1 - k) + r * k; tr = ramp(t, at(14, 4.0), at(14, 4.6)); q = sway(t, s.wind, 3.2 + 3 * tr); a = bend(a.astype(np.float32), q + s.ppl * 1.3 * tr * math.sin(t * 21), .4 * q)
        fl = (flick(t, 14) - 1) * (2.2 + 4 * tr); a = a * (1 + fl * np.exp(-(s.lamp / 900) ** 2))[..., None]; L = sm(260 + 2100 * ramp(t, s.on, s.on + 1.3) - s.lamp + 60 * s.n, 0, 520); L = L * (1 - .70 * s.ppl * (1 - ramp(t, at(14, 4.5), at(14, 5.1)))); return a * L[..., None]
class C15:                                                     # loose among the living
    on = 41.7
    WIN = (((800, 690), 22, 60, 1.55), ((1212, 690), 42, 60, 1.72), ((1295, 650), 46, 80, 1.95), ((715, 640), 58, 85, 2.18), ((575, 590), 85, 130, 2.42), ((1490, 600), 110, 150, 2.68))
    def __init__(s):
        s.a = load('C15'); a = s.a; s.moon = moon(a, .9); warm = sm(blur(a[..., 0] - a[..., 2], 3), 55, 120); s.win = [(np.clip(blob(x, y, w, h) * 1.8, 0, 1) * np.maximum(warm, blur(warm, 9)), w0) for (x, y), w, h, w0 in s.WIN]; s.post = np.clip(blob(238, 470, 34, 420) * 1.8, 0, 1); s.md = dist(1125, 145); s.n = noise(151, 28)
        s.oni = poly([(670, 420), (720, 230), (840, 150), (830, 20), (980, 10), (1080, 130), (1200, 380), (1190, 600), (1100, 760), (1040, 860), (840, 860), (780, 640), (700, 560)], 22); s.eyes = np.maximum(ell(888, 115, 12, 8), ell(925, 109, 13, 8)); s.me = dist(168, 440, .6, 1); s.eye = ell(173, 424, 27, 21, .5); s.lid = shift(a, 4, 46); s.lid *= (1 - .75 * np.exp(-((yy / K - 431 + ((xx / K - 173) / 15) ** 2) / 2.4) ** 2) * ell(173, 428, 24, 14, .3))[..., None]; s.wind = blob(1010, 110, 60, 60) + .7 * blob(860, 130, 40, 60) + .8 * blob(760, 470, 80, 60) + .8 * blob(1080, 620, 80, 120) + .8 * blob(1160, 330, 50, 120); s.sky = blob(760, 105, 180, 50) + blob(1380, 200, 250, 130)
    def __call__(s, t):
        q = sway(t, s.wind, 4.5); bob = s.oni * 5 * abs(math.sin((t - s.on) * 2.35)); a = s.a
        for m, w in s.win + [(s.post, 3.0)]: k = (m * ramp(t, at(15, w), at(15, w) + .16))[..., None]; a = a * (1 - k) + s.moon * .55 * k
        a = bend(a.astype(np.float32), q + s.sky * (t - s.on) * 3, .4 * q - bob); g = ramp(t, at(15, .15), at(15, 1.0)); e = ramp(t, s.on, s.on + .25); L = sm(260 + 2200 * ramp(t, s.on - .1, s.on + .8) - s.md + 60 * s.n, 0, 500); L = L * (1 - s.oni * .93 * (1 - g)); L = np.maximum(L, s.eyes * e); o = ramp(t, at(15, 2.6), at(15, 3.1)); L = L * (1 - .25 * o)
        bl = 1 - math.exp(-((t - at(15, 1.3)) / .06) ** 2) - ramp(t, at(15, 2.95), at(15, 3.05)); o = (s.eye * (1 - max(0, bl)))[..., None]; return (a * (1 - o) + s.lid * (1 - .45 * ramp(t, at(15, 3.0), at(15, 3.16))) * o) * L[..., None]
class C01b(act1.S1):                                           # the grandmother again: these are the oni of the stories
    on = 45.25
    def __init__(s): super().__init__(); s.word = s.word * 0
    def __call__(s, t): u = float(np.interp(t, [45.2, at(15, 5.9), at(15, 6.3), at(15, 6.9), at(15, 7.95)], [2.2, 3.8, 4.25, 4.95, 6.6])); return super().__call__(u, t)
PAPERQ = [(676, 142), (1350, 72), (1352, 783), (676, 783)]
class Paper:
    def blank(s, a, shade, clean, skip=0.):
        """The paper as it is before any shadow falls on it: its light, taken round the shadow, and its own grain, sewn from clean pieces of it."""
        p = poly(PAPERQ, 1.5); w = ((poly(PAPERQ, 1, 0) > .99) & (shade < .02) & (np.asarray(skip) < .02)).astype(np.float32); q = 8; S = lambda m: cv2.resize(m, (W // q, H // q), interpolation=cv2.INTER_AREA); A, B = S(a * w[..., None]), S(w); num, den = 0, 0
        for sg, g in ((40, 1.), (110, .03), (260, .001)): num = num + cv2.GaussianBlur(A, (0, 0), sg / q) * g; den = den + cv2.GaussianBlur(B, (0, 0), sg / q) * g
        base = cv2.GaussianBlur(cv2.resize(num / np.maximum(den, 1e-9)[..., None], (W, H), interpolation=cv2.INTER_CUBIC), (0, 0), 6); c = load('C19'); hp = c / np.maximum(blur(c, 7), 1) - 1; own = ((a / np.maximum(blur(a, 7), 1) - 1) ** 2).mean(2); A, B = S(own * w), S(w); num, den = 0, 0
        for sg, g in ((40, 1.), (110, .03), (260, .001)): num = num + cv2.GaussianBlur(A, (0, 0), sg / q) * g; den = den + cv2.GaussianBlur(B, (0, 0), sg / q) * g
        amp = np.sqrt(np.maximum(cv2.resize(num / np.maximum(den, 1e-9), (W, H)), 0)); rng = np.random.default_rng(6); n = 96; win = np.outer(np.hanning(n), np.hanning(n)).astype(np.float32); T, V = np.zeros((H, W, 3), np.float32), np.full((H, W), 1e-6, np.float32); x0, y0, x1, y1 = [int(v * K) for v in clean]
        for y in range(60, H - n, 32):
            for x in range(740, 1600, 32): u, v = rng.integers(x0, x1 - n), rng.integers(y0, y1 - n); T[y:y + n, x:x + n] += hp[v:v + n, u:u + n] * win[..., None]; V[y:y + n, x:x + n] += win ** 2
        k = (p * blur((shade > .02).astype(np.float32), 9))[..., None]; T = T / np.sqrt(V)[..., None]; T = T / np.sqrt((T[200:800, 800:1400] ** 2).mean()); return a * (1 - k) + base * (1 + T * amp[..., None]) * k
    def kanji(s):
        sys.path.insert(0, ONI); import brushfont; m = np.asarray(brushfont.mask('鬼', 470), np.float32) / 255; c = np.asarray(brushfont.kanji_clock(m), np.float32); x, y = int(1022 * K - m.shape[1] / 2), int(440 * K - m.shape[0] / 2); s.k, s.kt = np.zeros((H, W), np.float32), np.full((H, W), 9., np.float32); s.k[y:y + m.shape[0], x:x + m.shape[1]] = m; s.kt[y:y + m.shape[0], x:x + m.shape[1]] = c; s.k *= np.clip(.95 + .05 * noise(161, 1.2), .8, 1)
    def ink(s, a, v): o = (s.k * (sm(v - s.kt, 0, .02) if v < 1 else 1))[..., None] * .95; return a * (1 - o) + rgb(20, 15, 13) * o
GHOST = [(890, 130), (1010, 125), (1110, 180), (1240, 440), (1250, 700), (1230, 784), (800, 784), (800, 470), (900, 380), (890, 250)]
class C16(Paper):                                              # a character from China
    on = 49.8
    def __init__(s): s.a = load('C16'); s.g = poly(GHOST, 8, 8); s.b = s.blank(s.a, poly(GHOST, 1, 8), (686, 150, 868, 290), poly([(660, 180), (725, 185), (880, 270), (880, 345), (770, 330), (775, 620), (660, 620)], 1, 8)); s.kanji(); s.n = noise(162, 30); s.c = dist(1015, 430); s.pg = poly(PAPERQ, 20); s.f = blob(1560, 390, 40, 60); s.drop = blob(790, 260, 80, 60)
    def __call__(s, t):
        g = ramp(t, at(16, 5.3), at(16, 6.1)); q = s.g * (5 * np.sin(t * 1.7 + yy * .012) + 3 * math.sin(t * 2.6)); sh = bend(s.a, q.astype(np.float32), np.zeros_like(q)); k = (s.g * g)[..., None]; a = s.b * (1 - k) + (s.b * np.clip(blur(sh, 1.2) / np.maximum(blur(s.b, 1.2), 1), .2, 1.02)) * k if g else s.b
        a = s.ink(a, ramp(t, at(16, 3.3), at(16, 5.0)) if t < at(16, 5.0) else 1); a = a * (1 + (flick(t, 16) - 1) * 1.1 * s.pg + (flick(t, 3) - 1) * 2 * s.f)[..., None]; L = sm(300 + 1700 * ramp(t, s.on, s.on + 1.2) - s.c + 60 * s.n, 0, 520); return a * L[..., None]
class C17:                                                     # in the Buddhist texts
    on = 56.4
    def __init__(s):
        s.a = load('C17'); sys.path.insert(0, ONI); import sutra; cols, rows = 18, sutra.ROWS; cw, ch = 104, 64; F = np.zeros((rows * ch, cols * cw), np.float32); D, T = F.copy(), F.copy() + 9
        for i, c in enumerate(sutra.TEXT[:cols * rows]):
            col, row = divmod(i, rows); px = 60 if c == '鬼' else 50; g = sutra._char(c, px).astype(np.float32) / 255; cx, cy = int((cols - 1 - col + .5) * cw), int((row + .5) * ch); y0, x0 = cy - px, cx - px; ys, xs = slice(max(0, y0), min(F.shape[0], y0 + 2 * px)), slice(max(0, x0), min(F.shape[1], x0 + 2 * px)); g = g[ys.start - y0:ys.stop - y0, xs.start - x0:xs.stop - x0]; o = D if c == '鬼' else F; o[ys, xs] = np.maximum(o[ys, xs], g); w = g > 0; T[ys, xs][w] = (col + row / rows) / cols
        M = cv2.getPerspectiveTransform(np.float32([[0, 0], [cols * cw, 0], [cols * cw, rows * ch], [0, rows * ch]]), np.float32([P(262, 380), P(1420, 376), P(1478, 624), P(204, 628)])); W1 = lambda m, f=cv2.INTER_AREA, b=0: cv2.warpPerspective(m, M, (W, H), flags=f, borderValue=b)
        arch = 13 * K * (1 - ((xx - 840 * K) / (600 * K)) ** 2) * np.clip(1 - (yy / K - 365) / 265, 0, 1); hide = 1 - np.maximum(np.maximum(ell(839, 512, 82, 90, .08), np.maximum(ell(757, 553, 19, 40, .15), ell(921, 553, 19, 40, .15))), poly([(720, 660), (770, 598), (905, 598), (950, 660)], 2))
        s.F, s.D = [cv2.remap(W1(m), xx, yy + arch, cv2.INTER_LINEAR) * hide for m in (F, D)]; s.T = cv2.remap(W1(T, cv2.INTER_NEAREST, 9), xx, yy + arch, cv2.INTER_NEAREST); s.gl = blur(s.D, 16); s.gl /= s.gl.max(); s.lamp = dist(288, 190); s.n = noise(171, 28); s.br = blob(840, 760, 400, 180); s.tex = np.clip(.92 + .1 * noise(172, 1.1), .6, 1)
    def __call__(s, t):
        v = ramp(t, s.on - .5, at(17, 3.3)); v = np.clip((t - at(17, .1)) / 3.1, 0, 1); k = (s.F * s.tex * (.86 * sm(v * 1.02 - s.T, 0, .012)))[..., None]; a = s.a * (1 - k) + rgb(38, 27, 20) * k; p = sum(math.exp(-max(0, t - at(17, w)) * 2.2) * (t > at(17, w) - .05) for w in (3.5, 4.36, 5.2)); r = ramp(t, at(17, 3.4), at(17, 3.6)); d = (s.D * sm(v * 1.02 - s.T, 0, .012))[..., None]
        a = a + (s.gl * .75 * min(1, p))[..., None] * rgb(255, 150, 60); a = a * (1 - d) + (rgb(28, 20, 16) * (1 - r) + rgb(196, 38, 16) * r) * d; b = bend(a.astype(np.float32), np.zeros_like(xx), (s.br * 1.6 * math.sin(t * 1.6)).astype(np.float32) * (s.D < .01)); b = b * (1 + ((flick(t, 17) - 1) * 1.9) * np.exp(-(s.lamp / 900) ** 2))[..., None]
        return b * sm(300 + 2100 * ramp(t, s.on - .1, s.on + 1.0) - s.lamp + 60 * s.n, 0, 520)[..., None]
class C18:                                                     # anything that frightens
    on = 62.2
    EYES = (((257, 260), (287, 269), 16, 12, .9), ((641, 314), (704, 313), 14, 16, 1.7), ((1397, 457), (1453, 457), 18, 18, 2.6), ((1128, 388), (1128, 388), 20, 20, 3.5))
    WHO = ((200, 330, 190, 260, 6.95), (560, 330, 240, 330, 7.36), (890, 220, 110, 130, 7.66), (1110, 360, 160, 170, 8.05), (1470, 380, 210, 250, 8.44))
    def __init__(s):
        s.a = load('C18'); s.lamp = dist(889, 606); s.n = noise(181, 28); s.eye = [(np.maximum(ell(*p, rx, ry, .3), ell(*q, rx, ry, .3)) * sm(s.a.mean(2), 95, 150), w) for p, q, rx, ry, w in s.EYES]; s.who = [(dist(x, y, a / 200, b / 200), w) for x, y, a, b, w in s.WHO]; s.fog = blob(200, 540, 200, 60) + blob(1100, 560, 200, 70) + blob(1450, 580, 180, 60); s.wind = blob(270, 330, 60, 190) + .8 * blob(1130, 300, 90, 70) + .9 * blob(1500, 260, 150, 100) + .5 * blob(1200, 120, 130, 40); s.snake = blob(680, 260, 60, 110); s.f = blob(889, 606, 16, 24); s.pu = noise(182, 60); s.moon = moon(s.a, 1.0); s.near = sm(yy, 560 * K, 760 * K)
    def __call__(s, t):
        q = sway(t, s.wind, 4.5, 1.6); a = bend(s.a, (q + s.snake * 6 * math.sin(t * 1.3) + s.fog * 10 * math.sin(t * .7)).astype(np.float32), .3 * q); fl = flick(t, 18); fr = ramp(t, at(18, 7.0), at(18, 7.4)); L = (.035 + .95 * np.exp(-(s.lamp / (400 + 60 * fr)) ** 2)) * ramp(t, s.on - .1, s.on + .5)
        for d, w in s.who: g = ramp(t, at(18, w) - .1, at(18, w) + .45); L = np.maximum(L, g * sm(250 * (.4 + .6 * g) - d + 16 * s.n, 0, 130) * (1.0 + .25 * math.exp(-max(0, t - at(18, w)) * 2.5)))
        L = np.maximum(L, ramp(t, at(18, 8.6), at(18, 9.3)) * (.95 - .15 * sm(s.lamp, 700, 1300))); a2 = a * L[..., None] + bend(s.moon, q, .3 * q) * ((.44 + .22 * s.near) * ramp(t, s.on, s.on + 1.0) * np.clip(1 - L, 0, 1))[..., None]
        for i, (m, w) in enumerate(s.eye): e = ramp(t, at(18, w), at(18, w) + .22) * (1 - math.exp(-((t - at(18, w) - .8 - .25 * i) / .06) ** 2)) * (1 - math.exp(-((t - at(18, 6.1) - .2 * i) / .06) ** 2)); a2 = a2 * (1 - m[..., None]) + (a * np.maximum(L, e)[..., None]) * m[..., None]
        fg = np.clip(.3 + .4 * np.roll(s.pu, int(t * 26), 1), 0, 1) * s.fog * .20 * L; a2 = a2 + fg[..., None] * rgb(150, 130, 112); return a2 * (1 + ((fl - 1) * 2.6 + .35 * fr * math.exp(-max(0, t - at(18, 7.2)) * 1.2)) * np.exp(-(s.lamp / 420) ** 2))[..., None]
OGRE = [(930, 100), (1090, 100), (1160, 230), (1230, 300), (1290, 560), (1320, 700), (1230, 784), (820, 784), (720, 700), (760, 520), (810, 300), (880, 230)]
class C19(Paper):                                              # the word becomes the ogre
    on = 71.95
    def __init__(s):
        s.a = load('C19'); c = load('C16'); s.g = poly(GHOST, 8, 8); s.o = poly(OGRE, 8, 8); b16 = s.blank(c, poly(GHOST, 1, 8), (686, 150, 868, 290), poly([(660, 180), (725, 185), (880, 270), (880, 345), (770, 330), (775, 620), (660, 620)], 1, 8)); s.b = s.blank(s.a, poly(OGRE, 1, 8), (686, 150, 868, 290)); R = lambda a, b: np.clip(blur(a, 1.6) / np.maximum(blur(b, 1.6), 1), .25, 1.0)
        s.rg = 1 - (1 - R(c, b16)) * s.g[..., None]; s.ro = 1 - (1 - R(s.a, s.b)) * s.o[..., None]; s.kanji(); s.n = noise(191, 22); s.c = dist(1015, 430); s.pg = poly(PAPERQ, 20); s.f = blob(1560, 390, 40, 60); s.up = dist(1015, 760, 1, 1.3) / (760 * K); s.sg = np.maximum(s.g, s.o)
    def __call__(s, t):
        k = sm(ramp(t, at(19, 3.9), at(19, 5.75)) * 1.5 - s.up + .10 * s.n, 0, .35); w = ramp(t, at(19, 3.5), at(19, 4.4)) * (1 - ramp(t, at(19, 5.4), at(19, 6.2))); q = (s.sg * ((4 + 12 * w) * np.sin(t * 1.9 + yy * .014) + 2 * math.sin(t * 2.7))).astype(np.float32); z = np.zeros_like(q); rg, ro = bend(s.rg, q, z), bend(s.ro, q * .5, z); k = k[..., None]
        P0 = poly(PAPERQ, 1.5)[..., None] if not hasattr(s, 'p0') else s.p0; s.p0 = P0; shade = rg * (1 - k) + ro * k; man = 1 - np.clip(s.sg, 0, 1)[..., None]; a = s.a * man + s.b * shade * (1 - man); a = s.ink(a, 1); a = a * (1 + (flick(t, 16) - 1) * 1.1 * s.pg + (flick(t, 3) - 1) * 2 * s.f)[..., None]
        L = sm(500 + 1700 * ramp(t, s.on - .2, s.on + .8) - s.c, 0, 520); return a * L[..., None] * (1 - ramp(t, END - 1.0, END - .12))
SC = [C07, C08, C09, C10, C11, C12, C13, C14, C15, C01b, C16, C17, C18, C19]
CUTS = [(800, 800), (110, 350), (570, 130), (0, 520), (460, 700), (836, 300), (125, 280), (1120, 145), (610, 800), (1015, 430), (290, 190), (890, 610), (1015, 430)]
if __name__ == '__main__': run(SC, CUTS, END, 'act2')
