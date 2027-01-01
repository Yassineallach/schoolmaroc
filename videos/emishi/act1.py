"""Act 1 « Le prisonnier » (clips 1-9).   VOX: none needed.   python3 act1.py still 1 5 9 ... | python3 act1.py | python3 act1.py 4 5"""
from gravure import *
import gravure as G, cartes as maps
G.GAP.update({2: .75, 3: .60, 5: .40, 8: .45})
A, LAST = clock(1, 9); END = LAST + 1.5; at = lambda c, t: A[c] + t
# the moments, on the spoken words
ENNEMI, MERCI = at(1, 3.45), at(1, 5.55); NOM, FLEUVE, ORDRE, MORT = at(2, 1.05), at(2, 3.0), at(2, 5.62), at(2, 8.62); CARTE, EMISHI, NORDEST, CRETE, SABRE, SHOGUN = at(3, -.45), at(3, 1.1), at(3, 2.95), at(3, 4.15), at(3, 7.45), at(3, 12.35)
CINE, FILM, DESSIN, VILLAGE, VALLEE = at(4, -.30), at(4, 2.62), at(4, 5.95), at(4, 7.55), at(5, 2.35); CHANT, PALAIS = at(6, -.35), at(6, 2.75); HON, ROUGE, HONSHU, PAYS = at(7, -.35), at(7, 1.9), at(7, 5.15), at(7, 6.75); PROV, MUTSU, DEWA, D712 = at(8, -.35), at(8, 2.35), at(8, 4.4), at(8, 5.4)
BUREAU, AUTORITE, BORNE, FLECHES = at(9, -.30), at(9, 2.25), at(9, 3.0), at(9, 6.95)

def s01():
    a = load('01').astype(np.float32); man = poly([(345, 122), (440, 122), (448, 235), (478, 240), (500, 262), (501, 296), (509, 298), (509, 325), (503, 335), (504, 400), (492, 420), (493, 545), (480, 640), (470, 740), (335, 740), (312, 650), (286, 552), (296, 420), (290, 390), (286, 325), (290, 290), (300, 262), (316, 235), (342, 225)], 1.6, 3)
    # the road, the trees and the sky as they were before the prisoner: the same print folded into the gap, without a seam
    src = np.where((ux > 288) & (ux < 620), 150 + np.abs(ux - 425), ux).astype(np.float32); fill = cv2.remap(a, src * K, yy, cv2.INTER_CUBIC); k = sm(uy, 236, 262)[..., None]; fill = fill * k + paper() * (1 - k); bare = a * (1 - man[..., None]) + fill * man[..., None]
    f = lambda x, y: np.minimum(-1.25 + 2.6 * (np.hypot(x - 880, (y - 110) * .9) / 900) ** .9, 2.2)
    T = strokes('a', f, '01', seed=1); Tp = strokes('b', lambda x, y: ENNEMI - .10 + .75 * np.clip((y - 130) / 600, 0, 1), '01', seed=2, L=46, wd=12); Tp = np.where(man > .02, Tp, INF).astype(np.float32)
    P = Layer(a, Tp, wait=.26, soak=.6); k = P.cover; P.cover = lambda t: k(t) * man
    return Scene(Layer(bare, T, wait=.45), P, extras=[word('802', 120, 46, 92, at(1, .25), .7)], moves=[wind([(395, 190, 60, 60), (870, 350, 60, 60, .5), (110, 380, 110, 90, .8), (620, 270, 60, 40, .6)], 2.0)])
def s02():
    a = load('02'); him = figure('02', [(0, 655), (0, 590), (70, 520), (150, 390), (215, 335), (395, 315), (430, 290), (500, 270), (545, 340), (530, 400), (480, 480), (470, 560), (575, 600), (575, 660)]); him = np.maximum(him, poly([(375, 650), (420, 628), (455, 612), (484, 593), (505, 597), (540, 609), (560, 619), (556, 623), (515, 626), (500, 624), (535, 644), (532, 650), (515, 652), (452, 650)], .6))
    f = lambda x, y: np.where(x < 600, MERCI + .75 * (np.hypot(x - 480, y - 380) / 600), MERCI + .55 + .85 * np.clip((x - 600) / 746, 0, 1)); return Scene(Layer(a, strokes('a', f, '02', seed=3), only=him, wait=.55, soak=1.1), moves=[wind([(445, 420, 40, 50), (430, 330, 30, 30)], 1.5)])
def s03():
    a = load('03'); t0 = at(2, -.20)
    f = lambda x, y: np.minimum(t0 + .05 + .55 * np.hypot((x - 892) / 130, (y - 240) / 34) * .28, t0 + .25 + .85 * (np.hypot(x - 892, y - 300) / 560) ** .9); return Scene(Layer(a, strokes('a', f, '03', L=50, wd=13, seed=4), wait=.42), extras=[word('Aterui', 215, 62, 330, NOM, .95)], moves=[wind([(750, 250, 70, 150), (1045, 250, 70, 150), (890, 40, 110, 50, .7), (890, 520, 80, 110, .6)], 2.4)])
def s04():
    a = load('04'); f = lambda x, y: np.where(x - (y - 300) * .25 < 520, FLEUVE + .45 * np.clip(x / 520, 0, 1), FLEUVE + .55 + .85 * np.clip((x - 520) / 826, 0, 1)); b = a.astype(np.float32); riv = blur((((b[..., 2] - b[..., 0]) > -14) & (b.mean(2) > 95) & (uy > 195)).astype(np.float32), 5) * poly([(440, 195), (1346, 215), (1346, 715), (1160, 690), (1040, 600), (1000, 470), (830, 330), (560, 240)], 16)
    return Scene(Layer(a, strokes('a', f, '04', seed=5), wait=.30, soak=.6), moves=[water(riv, 2.4), wind([(130, 480, 60, 50), (345, 385, 70, 40), (335, 245, 40, 40), (715, 235, 40, 70, 1.3), (990, 300, 40, 70, 1.3), (100, 150, 110, 60, .7)], 2.8, 3.1)])
def s05():
    a = load('05'); f = spread(ORDRE, .95, (676, 200)); cols = ['斬夷大墓公', '阿弖利爲', '盤具公母禮等', '此二虜者', '並奧地之賊首也', '野生獸心', '反覆无定']; sheet = poly([(362, 318), (994, 318), (994, 592), (362, 592)], 1.5)
    return Scene(Layer(a, strokes('a', f, '05', seed=6), wait=.34, soak=.6), extras=[columns(cols, 34, 945, 346, 66, ORDRE + .75, MORT - ORDRE - 1.15, clip=sheet), seal('太政官印', 148, 497, 480, MORT)])
MA = maps.Map(137.4, 38.35, 31)
def north(M, lat=37.9, w=.9): lo, la = M.ll(ux, uy); return (sm(la + .30 * noise(5, 46) + .12 * noise(6, 14) - .25 * (lo - 140), lat - w / 2, lat + w / 2) * sm(41.30 + .30 * (lo - 140.2) - la, 0, .08) * (lo > 138.9)).astype(np.float32)
GREEN, COURT = (118, 143, 101), (196, 92, 74)
@cached
def m1(k): n = north(MA); return maps.draw(MA, [(n * .66, GREEN)] if k else [])
def s06():
    x0, y0 = MA.u(140.8, 39.6); f = lambda x, y: CARTE + 1.15 * (np.hypot(x - x0, y - y0) / 1000) ** .8; g = strokes('b', lambda x, y: NORDEST - .55 + 1.0 * np.hypot(x - x0, y - y0) / 130, None, L=40, wd=12, seed=8); b = m1(1); Tg = np.where(np.hypot(ux - x0, uy - y0) < 190, g, INF).astype(np.float32)
    return Scene(Layer(m1(0), strokes('a', f, None, seed=7), wait=.25, soak=.6), Layer(b, Tg, lines=False, soft=.5), extras=[word('Emishi', 128, x0 + 85, y0 + 22, EMISHI, .85)])
def s07():
    a = load('06'); f = lambda x, y: np.minimum(CRETE + .8 * np.hypot(x - 600, y - 300) / 620, CRETE + 1.25); mv = [wind([(500, 700, 60, 90, .8), (255, 560, 50, 70, .8), (90, 480, 50, 70, .8), (800, 440, 70, 70), (610, 150, 60, 50), (1148, 322, 16, 26, 1.6), (385, 190, 40, 40), (240, 170, 40, 40)], 2.6)]
    puffs = [(948, 600, CRETE + 1.1), (690, 226, CRETE + 1.7), (948, 600, CRETE + 2.9), (428, 226, CRETE + 2.3)]
    def breath(a, t):
        for x, y, t0 in puffs:
            u = (t - t0) / 1.5
            if 0 < u < 1: g = np.exp(-(((ux - x - 46 * u) / (12 + 30 * u)) ** 2 + ((uy - y + 9 * u) / (7 + 15 * u)) ** 2)) * (.75 + .25 * noise(70, 9)) * math.sin(math.pi * u ** .6) * .62; a = a * (1 - g[..., None]) + rgb(250, 244, 232) * g[..., None]
        return a
    return Scene(Layer(a, strokes('a', f, '06', seed=9), wait=.34, soak=.65), moves=mv, extras=[breath])
def s08():
    a, b = load('07a'), load('07b', like='07a'); f = lambda x, y: SABRE + .95 * np.hypot(x - 700, y - 420) / 640; sh = poly([(0, 0), (330, 0), (345, 150), (345, 290), (310, 300), (250, 400), (215, 480), (180, 578), (0, 578)], 3); ar = poly([(425, 300), (640, 300), (640, 385), (560, 385), (470, 415), (440, 340)], 3); m = np.maximum(sh, ar)
    g = strokes('b', lambda x, y: SHOGUN - .10 + .60 * np.clip(np.hypot(x - 230, y - 120) / 420, 0, 1), '07b', L=60, wd=15, seed=11); q = Layer(b, np.where(m > .01, g, INF).astype(np.float32), lines=False, soft=.22); k = q.cover; q.cover = lambda t: k(t) * m
    l = Layer(a, strokes('a', f, '07a', seed=10), wait=.34, soak=.7); l.T2 = l.T2 + .9 * blur(sh, 20) * np.clip((560 - uy) / 420, 0, 1); l.b += .9      # the shadow rises on the wall after the men
    mv, li = flame([(777, 668, 95, 330)]); return Scene(l, q, moves=[mv], extras=[li])
SCREEN = (193, 66, 1154, 436)
def s09():
    a = load('08').astype(np.float32); v = load('09').astype(np.float32); x0, y0, x1, y1 = [int(q * K) for q in SCREEN]; h = (y1 - y0) / (x1 - x0) * W; top = 95 * K; im = cv2.resize(v[int(top):int(top + h)], (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA); b = a.copy(); free = blur((cv2.morphologyEx(a[y0:y1, x0:x1].mean(2), cv2.MORPH_CLOSE, np.ones((3, 3))) > 168).astype(np.float32), .9)[..., None]; im = np.clip(im * 1.06 + 6, 0, 255); b[y0:y1, x0:x1] = a[y0:y1, x0:x1] * (1 - free) + im * free
    # « Princesse Mononoké » itself: an official still given by Studio Ghibli on its site, in its own colours, cropped to the screen (kept out of git)
    g = cv2.imread(f'{HERE}/assets/private/mononoke001.jpg')[..., ::-1].astype(np.float32); hh = int(g.shape[1] * (y1 - y0) / (x1 - x0)); g = cv2.resize(g[2:2 + hh], (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA); still = a.copy(); still[y0:y1, x0:x1] = a[y0:y1, x0:x1] * (1 - free) + g * free
    box = poly([(SCREEN[0], SCREEN[1]), (SCREEN[2], SCREEN[1]), (SCREEN[2], SCREEN[3]), (SCREEN[0], SCREEN[3])]) > 0; lit = Layer(still, np.where(box, FILM, INF).astype(np.float32), lines=False, soft=.38)
    T = np.where(poly([(SCREEN[0], SCREEN[1]), (SCREEN[2], SCREEN[1]), (SCREEN[2], SCREEN[3]), (SCREEN[0], SCREEN[3])]) > 0, strokes('b', lambda x, y: DESSIN - .05 + .75 * np.abs(x - 674) / 480, None, L=60, wd=16, seed=13), INF).astype(np.float32)
    return Scene(Layer(a, strokes('a', lambda x, y: np.where((y > 380), CINE + .7 * np.abs(x - 645) / 700, CINE + .5 + .6 * np.abs(x - 674) / 700), '08', seed=12), wait=.30, soak=.6), lit, Layer(b, T, wait=.28, soak=.6))
FIRES = [(545, 522, 50, 90), (642, 590, 40, 80)]
def s10():
    a = load('09'); r = lambda x, y: np.maximum(np.abs(x - 674) / 480, np.abs(y - 251) / 185); f = lambda x, y: VILLAGE - .05 + .55 * np.clip(r(x, y), 0, 2.8) / 1.6; mv, li = flame(FIRES); T = strokes('a', f, '09', seed=14); d = np.minimum(np.hypot(ux - 545, uy - 500), np.hypot(ux - 642, uy - 580)); l = Layer(a, T, wait=.45, soak=.8); l.T2 = T + .9 * np.clip(d / 800, 0, 1) + .14 * noise(31, 24); l.b += 1.0
    return Scene(l, moves=[mv, smoke([(555, 480, 165, 34), (790, 510, 230, 46)]), wind([(110, 170, 130, 150), (1290, 300, 80, 150), (870, 690, 200, 60, .7), (240, 535, 24, 30)], 2.0, 1.5)], extras=[li])
SPOTS = [(395, 235, 0), (755, 250, .55), (1230, 232, 1.0), (655, 292, 1.4), (1275, 300, 1.75), (890, 205, 2.0), (1035, 195, 2.25), (560, 200, 2.45), (1120, 212, 2.6), (1165, 185, 2.75), (700, 180, 2.9), (425, 185, 3.0)]
def s11():
    a, b = load('09'), load('10', like='09')
    def f(x, y): t = np.min([t0 + .85 * (np.hypot(x - a_, (y - b_) * 1.25) / 110) ** 1.25 for a_, b_, t0 in SPOTS], 0); return VALLEE + np.minimum(t, 3.1 + .5 * np.hypot(x - 700, y - 260) / 700 + np.where(y > 380, .25, 0))
    mv, li = flame(FIRES); T0 = np.full((H, W), VALLEE - 9, np.float32); g = Layer(b, strokes('a', f, '10', seed=15, L=60, wd=15, jit=.05), wait=.16, soak=.45)
    return Scene(Layer(a, T0, lines=False), g, moves=[mv, smoke([(555, 480, 165, 34), (790, 510, 230, 46)] + [(x, y - 8, 62, 13) for x, y, _ in SPOTS]), wind([(110, 170, 130, 150)], 2.0, 1.5), water(poly([(780, 325), (900, 300), (1000, 225), (1090, 225), (1030, 275), (930, 330), (1346, 385), (1346, 425), (900, 350)], 6), 1.2)], extras=[li])
def s12():
    a, b = load('11b'), load('11a'); f = lambda x, y: PALAIS + np.where(y > 478, .0 + .55 * np.abs(x - 674) / 700, .30 + 1.75 * np.clip((478 - y) / 410, 0, 1) + .10 * np.abs(x - 674) / 600)
    return Scene(Layer(a, strokes('a', lambda x, y: CHANT + 1.0 * np.hypot(x - 674, y - 400) / 780, '11b', seed=16), wait=.32, soak=.6), Layer(b, strokes('b', f, '11a', seed=17, jit=.05), wait=.14, soak=.5), moves=[wind([(60, 380, 90, 110), (1280, 380, 90, 110)], 1.8, 1.4)])
MB = maps.Map(137.2, 37.35, 19.5)
@cached
def m2(k): n = north(MB, 38.0, 1.1); return maps.draw(MB, [((1 - n) * .52 * (maps_lat(MB) < 41.2) * honshu(MB), COURT)] * (k > 0) + [(n * .66, GREEN)] * (k > 1), shore=6)
def maps_lat(M): return M.ll(ux, uy)[1]
def honshu(M):
    """Only Honshû and its neighbours to the south-west: not Korea, not Hokkaidô."""
    lo, la = M.ll(ux, uy); return ((lo > 129.3) & ~((lo < 130) & (la > 34.8))).astype(np.float32)
def s13():
    x0, y0 = MB.u(135.8, 34.6); x1, y1 = MB.u(140.8, 39.4); n = north(MB, 38.0, 1.1); R = strokes('b', lambda x, y: ROUGE + 2.2 * np.clip(np.hypot(x - x0, y - y0) / 520, 0, 1.25), None, L=46, wd=13, seed=19); Gn = strokes('c', lambda x, y: PAYS - .25 + .9 * np.hypot(x - x1, y - y1) / 230, None, L=40, wd=12, seed=20); Gn = np.where((n > .01) & (np.hypot(ux - x1, uy - y1) < 330), Gn, INF).astype(np.float32)
    return Scene(Layer(m2(0), strokes('a', spread(HON, .95, (x0, y0)), None, seed=18), wait=.25, soak=.5), Layer(m2(1), R, lines=False, soft=.5), Layer(m2(2), Gn, lines=False, soft=.5), extras=[word('Honshū', 125, *MB.u(131.3, 38.9), HONSHU, .8)])
MC = maps.Map(140.45, 39.15, 12.2)
def sides(M):
    """Mutsu on the Pacific side of the Ôu mountains, Dewa on the other; the north of both is left open, as it was then."""
    lo, la = M.ll(ux, uy); rid = np.interp(la, [36.8, 37.5, 37.9, 38.4, 38.95, 39.4, 39.8, 40.3, 40.9], [139.6, 140.0, 140.25, 140.6, 140.75, 140.8, 140.85, 140.9, 140.9]) + .03 * noise(7, 12); e = sm(lo - rid, -.03, .03); cap = sm(40.1 + .25 * noise(8, 40) - la, -.45, .45); s_ = sm(la - 36.95 - .10 * noise(9, 30), -.12, .12); d = sm(la - 37.95 - .8 * np.clip(139.9 - lo, 0, 1) * 0 + .08 * noise(10, 20), -.15, .15); return (e * cap * s_).astype(np.float32), ((1 - e) * cap * d).astype(np.float32)
@cached
def m3(k): e, w = sides(MC); return maps.draw(MC, [(e * .60, COURT)] * (k > 0) + [(w * .66, (206, 158, 84))] * (k > 1), shore=7)
def s14():
    xe, ye = MC.u(141.1, 38.4); xw, yw = MC.u(140.2, 39.2); e, w = sides(MC); R = lambda s_, x, y, m, t, sd: np.where(m > .01, strokes(s_, lambda a, b: t + .9 * np.hypot(a - x, b - y) / 300, None, L=44, wd=13, seed=sd), INF).astype(np.float32); X = MC.u(141.95, 38.6); Y = MC.u(138.9, 39.75)
    return Scene(Layer(m3(0), strokes('a', spread(PROV, .95, MC.u(140.7, 39)), None, seed=21), wait=.25, soak=.5), Layer(m3(1), R('b', xe, ye, e, MUTSU - .2, 22), lines=False, soft=.45), Layer(m3(2), R('c', xw, yw, w, DEWA - .2, 23), lines=False, soft=.45), extras=[word('Mutsu', 150, X[0], X[1], MUTSU, .7), word('Dewa', 150, Y[0] - 330, Y[1], DEWA, .6), word('712', 130, Y[0] - 335, Y[1] + 150, D712, .6)])
MD = maps.Map(140.3, 38.75, 14.5)
def s15():
    a = load('12').astype(np.float32); x0, y0, x1, y1 = [int(v * K) for v in (170, 64, 1080, 650)]; land = MD.land(); ink = maps.engrave(MD, land, 1., 3); w = x1 - x0; h = y1 - y0; cw = int(H * w / h); cx = (W - cw) // 2; q = cv2.resize(np.dstack([ink, blur(land, 1.5)])[:, cx:cx + cw], (w, h), interpolation=cv2.INTER_AREA); P = np.zeros((H, W, 2), np.float32); P[y0:y1, x0:x1] = q; hands = poly([(60, 480), (190, 480), (225, 570), (200, 660), (60, 660)], 2) + poly([(1060, 480), (1180, 480), (1180, 660), (1050, 660), (1028, 568)], 2); P *= (1 - np.clip(hands, 0, 1))[..., None]
    b = a * (1 - .16 * P[..., 1:]) + rgb(214, 176, 120) * .16 * P[..., 1:]; b = b * (1 - P[..., :1] * .92) + INK * P[..., :1] * .92; T = np.where(P.max(2) > .004, strokes('b', lambda x, y: BUREAU + .75 + .85 * np.clip((y - 60) / 590, 0, 1), None, L=50, wd=14, seed=25), INF).astype(np.float32)
    lx, ly = MD.xy(140.95, 39.75); sx, sy = (x0 + (lx - cx) * w / cw) / K, (y0 + ly * h / H) / K; return Scene(Layer(a, strokes('a', spread(BUREAU, .8, (620, 350)), '12', seed=24), wait=.25, soak=.45), Layer(b, T, lines=False, soft=.10), extras=[seal('太政官印', 150, sx, sy, AUTORITE, 1.5)])
def s16():
    a, b = load('13a').astype(np.float32), load('13b', like='13a').astype(np.float32); ar = [((500, 199), (667, 228)), ((522, 278), (728, 311)), ((523, 368), (700, 395))]; draw_ = Layer(a, strokes('a', lambda x, y: np.where(np.abs(x - 674) < 190, BORNE + .5 * y / 758, BORNE + .30 + .75 * (np.abs(x - 674) - 190) / 480), '13a', seed=26), wait=.32, soak=.6); M = []
    for (x0, y0), (x1, y1) in ar:
        d = np.array([x1 - x0, y1 - y0]) / math.hypot(x1 - x0, y1 - y0); n = np.array([-d[1], d[0]]); p = np.array([x0, y0]); q = np.array([x1, y1]); o = poly([p - 4 * d - 4 * n, p + 8 * d - 17 * n, p + 64 * d - 11 * n, p + 74 * d - 4 * n, q - 12 * d - 4 * n, q - 8 * d - 7 * n, q - 7 * n + 0 * d, q + 6 * d, q + 7 * n, q - 8 * d + 7 * n, q - 12 * d + 5 * n, p + 74 * d + 5 * n, p + 60 * d + 14 * n, p + 14 * d + 15 * n], .7); M.append((o, poly([q - 34 * d - 32 * n, q + 42 * d - 32 * n, q + 42 * d + 32 * n, q - 34 * d + 32 * n], 3), d))
    board = columns(['陸奧國'], 84, 674, 232, 120, BORNE + .9, .9)
    def arrows(f, t):
        """Each arrow flies in over three frames, then stays: the wood cracks around it and the writing stays whole."""
        for i, (o, c, d) in enumerate(M):
            u = t - FLECHES - .30 * i
            if u < -.10: continue
            if u < 0: k = -u * 5200; A = np.float32([[1, 0, -d[0] * k], [0, 1, -d[1] * k]]); o_ = cv2.GaussianBlur(cv2.warpAffine(o, A, (W, H)), (41, 1), 0) * .8; b_ = cv2.warpAffine(b, A, (W, H)); f = f * (1 - o_[..., None]) + b_ * o_[..., None]
            else: f = f * (1 - c[..., None]) + np.minimum(f, np.where(b.mean(2, keepdims=True) < 120, b, 255)) * c[..., None]; f = f * (1 - o[..., None]) + b * o[..., None]
        return f
    def quiver(t):
        d = 0.
        for i, ((x0, y0), (x1, y1)) in enumerate(ar):
            u = t - FLECHES - .30 * i
            if 0 < u < .7: yl = y0 + (ux - x0) * (y1 - y0) / (x1 - x0); d = d + np.clip((x1 - ux) / 170, 0, 1.2) * np.exp(-((uy - yl) / 20) ** 2) * 4.5 * math.sin(u * 62) * math.exp(-u * 7)
        return 0., d
    return Scene(draw_, moves=[quiver, wind([(120, 130, 160, 110), (400, 110, 110, 90), (980, 110, 120, 90), (1230, 110, 130, 110), (706, 590, 22, 50, 1.5), (600, 660, 120, 50, .7), (780, 660, 120, 50, .7)], 2.2, 1.7)], extras=[board, arrows])
SCENES = [(-9, s01), (MERCI, s02), (at(2, -.20), s03), (FLEUVE, s04), (ORDRE, s05), (CARTE, s06), (CRETE, s07), (SABRE, s08), (CINE, s09), (VILLAGE - .05, s10), (VALLEE, s11), (CHANT, s12), (HON, s13), (PROV, s14), (BUREAU, s15), (BORNE, s16)]
SCENES = [(t - .12 if i else t, f) for i, (t, f) in enumerate(SCENES)]
if __name__ == '__main__': print('fin', round(END, 2), {k: round(v, 2) for k, v in A.items()}); run(SCENES, END, 'act1')
