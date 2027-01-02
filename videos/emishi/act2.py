"""Act 2 « Qui étaient les Emishi » (clips 10-23).   python3 act2.py still 1 5 9 ... | python3 act2.py | python3 act2.py 4 5"""
from gravure import *
import gravure as G, cartes as maps
G.GAP.update({10: .40, 11: 1.0, 12: 1.0, 13: .55, 14: .60, 15: .60, 16: .45, 17: .70, 18: .55, 19: .45, 20: .45, 21: .60, 22: .60})
A, LAST = clock(10, 23, .4); LEAD = .55; A = {k: v + LEAD for k, v in A.items()}; END = LAST + LEAD + 1.9; at = lambda c, t: A[c] + t
Q = lambda *p: [(x * 1346 / 1672, y * 1346 / 1672) for x, y in p]                                                      # the pictures of this act are 1672 wide
ELL = lambda x, y, a, b: np.exp(-(((ux - x * .805) / (a * .805)) ** 2 + ((uy - y * .805) / (b * .805)) ** 2)).astype(np.float32)
OCHRE, GREEN, COURT = (214, 160, 76), (118, 143, 101), (196, 92, 74)
# the moments, on the spoken words
CARTE, COREE, YAYOI, REPOUSSE, JOMON, VILLAGE, MELE = at(11, -.30), at(11, 3.3), at(11, 5.0), at(11, 7.3), at(11, 8.05), at(11, 9.40), at(11, 10.35)
CARTE2, YAMATO, CONTINENT, NORDEST, EAU, ANCETRE = at(12, -.35), at(12, .9), at(12, 2.3), at(12, 4.7), at(12, 8.85), at(12, 10.75)
SCRIBE, VELUS, BRUME, ESPRITS = at(13, -.35), at(13, 3.45), at(13, 4.65), at(13, 8.75); SCRIBE2, CHANGE, DEUX, CREVETTE, BARBARE = at(14, -.35), at(14, 2.0), at(14, 4.1), at(14, 5.85), at(14, 7.15)
COUR, ETAT, ROUTE = at(15, -.35), at(15, 1.9), at(15, 4.55); CARTE3, MOT, PAYSANS, EMISHI = at(16, -.30), at(16, .9), at(16, 4.35), at(16, 9.75); CARTE4, GROUPES = at(17, -.25), at(17, 1.15)
NOBLES, SANG, DORMIR = at(18, -.35), at(18, 4.35), at(18, 6.25); SCRIBE3, CHEFS, VOL, FRERES, LUI = at(19, -.25), at(19, 1.75), at(19, 3.15), at(19, 5.15), at(20, 1.30); COLLINE, TUMULUS, DEUXT, JAPON, ECART = at(20, 3.60), at(21, 1.45), at(21, 3.35), at(21, 4.25), at(21, 6.1)
VALLEE, ATTAQUE, ALLIES, NUIT, FEUX = at(22, -.35), at(22, 4.0), at(22, 6.05), at(22, 7.65), at(22, 8.3); VISAGES, BARBES = at(23, -.35), at(23, 2.35)

def over(a, T, m, **k):
    """A later state of the picture, only inside the mask m."""
    l = Layer(a, np.where(m > .01, T, INF).astype(np.float32), **k); c = l.cover; l.cover = lambda t: c(t) * m; l.full = False; return l
def s01():
    a = load('14'); f = lambda x, y: np.where((x > 322) & (x < 640) & (y > 376) & (y < 702), .02 + .55 * np.clip((y - 380) / 320, 0, 1), np.where((x > 686) & (x < 980) & (y > 376) & (y < 702), .22 + .55 * np.clip((y - 380) / 320, 0, 1), .75 + .95 * np.abs(x - 660) / 680)); l = Layer(a, strokes('a', f, '14', seed=101), wait=.30, soak=.6); return Scene(l, moves=[wind([(330, 262, 30, 16, .8)], 1.4)])
# ---- the people who came from the peninsula
MA = maps.Map(136.3, 36.55, 27)
def japan(M): lo, la = M.ll(ux, uy); return ((lo > 129.2) & ~((lo < 130.2) & (la > 34.8)) & ~((lo < 138.6) & (la > 40.5))).astype(np.float32)
def korea(M): lo, la = M.ll(ux, uy); return (((lo < 129.8) & (la > 34.0) & (lo > 125) & (la < 38.9)) * (1 - sm(la + .12 * noise(6, 20), 36.9, 38.6))).astype(np.float32)
def east(M, k=0.): lo, la = M.ll(ux, uy); return sm((lo - 137.6) * .8 + (la - 36.6) * .9 + .30 * noise(5, 40) - k, -.35, .35).astype(np.float32)
@cached
def mA(k):
    j, e, e2 = japan(MA), east(MA, -1.0), east(MA, 1.9); w = [(j * .58, GREEN), (korea(MA) * .68 * (k > 0), OCHRE)] if k < 2 else [(j * .58 * (e if k == 2 else e2), GREEN), (korea(MA) * .68, OCHRE), (j * .70 * (1 - (e if k == 2 else e2)), OCHRE)]; return maps.draw(MA, w)
def route(M, pts, t0, d, col, wd=15):
    """A brushed path over the sea: three strokes of dry colour, laid along the way."""
    from scipy.interpolate import splprep, splev
    p = np.array([M.xy(*q) for q in pts]); tk, _ = splprep(p.T, s=0, k=min(3, len(p) - 1)); v = np.linspace(0, 1, 400); X, Y = splev(v, tk); m = np.zeros((H, W), np.float32); T = np.full((H, W), INF, np.float32); r = np.random.default_rng(4); nx, ny = -np.gradient(Y), np.gradient(X); n = np.hypot(nx, ny); nx, ny = nx / n, ny / n
    for i in range(399): cv2.circle(T, (int(X[i]), int(Y[i])), wd * 3, float(t0 + d * v[i]), -1)
    for o, g, s in ((0, 1., 1.), (-1.15, .7, .5), (1.2, .6, .45)):
        q = np.stack([X + nx * o * wd, Y + ny * o * wd], 1); a, b = int(r.uniform(0, 25) * (o != 0)), 399 - int(r.uniform(0, 40) * (o != 0)); l = np.zeros((H, W), np.uint8); cv2.polylines(l, [q[a:b].astype(np.int32)], False, 255, max(2, int(wd * s)), cv2.LINE_AA); m = np.maximum(m, l / 255. * g)
    m = blur(m, 1.2) * np.clip(.72 + .30 * noise(77, 3) + .18 * noise(78, 12), 0, 1) * .8; c = rgb(*col)
    def f(a, t):
        if t < t0: return a
        k = (m * sm(t - T, 0, .15))[..., None]; return a * (1 - k) + (c * .55 + a * c / 255 * .45) * k
    return f
def s02():
    flow = lambda o, t, d, s: strokes('b', lambda x, y: t + d * np.hypot(x - o[0], y - o[1]) / s, None, L=46, wd=13, seed=103); k0 = MA.u(128, 36); k1 = MA.u(130.4, 33.5); k2 = MA.u(136.5, 35.3); ko = korea(MA); j = japan(MA)
    return Scene(Layer(mA(0), strokes('a', spread(CARTE, 1.05, MA.u(134, 36)), None, seed=102), wait=.25, soak=.6), over(mA(1), flow(k0, COREE - .55, .7, 200), blur((ko > .01).astype(np.float32), 2), lines=False, soft=.45), over(mA(2), flow(k1, YAYOI + .35, 1.5, 420), blur(j, 2), lines=False, soft=.45), over(mA(3), flow(k2, REPOUSSE, 1.3, 260), blur(j, 2), lines=False, soft=.45),
        extras=[route(MA, [(128.9, 35.0), (129.5, 34.35), (130.2, 33.75)], COREE + .55, .9, OCHRE, 13), word('Yayoi', 125, *MA.u(123.3, 32.35), YAYOI, .7), word('Jōmon', 118, *MA.u(142.35, 39.3), JOMON, .55)])
def s03():
    a = load('15a'); l = Layer(a, strokes('a', spread(VILLAGE, .60, (330, 520)), '15a', seed=104), wait=.24, soak=.55); mv, li = flame([(361, 560, 52, 90)]); mvs = [mv, smoke([(400, 495, 245, 34)]), wind([(70, 120, 120, 110), (1200, 590, 150, 60, 1.2), (980, 600, 110, 60, 1.2), (1080, 480, 200, 30, .8)], 2.3, 1.6)]
    if not os.path.exists(f'{HERE}/assets/gravure/15b.png'): return Scene(l, moves=mvs, extras=[li])
    b = load('15b', like='15a'); return Scene(l, Layer(b, strokes('b', lambda x, y: MELE + 1.5 * np.clip((1346 - x) / 900, 0, 1.3), '15b', seed=105), wait=.14, soak=.45), moves=mvs, extras=[li])
MB = maps.Map(137.2, 37.35, 19.5)
@cached
def mB(k):
    lo, la = MB.ll(ux, uy); j = ((lo > 129.3) & ~((lo < 130) & (la > 34.8))).astype(np.float32); g = np.clip(1 - sm((lo - 134.6) * .55 + (la - 35.2) * .75 + .20 * noise(5, 50), .2, 5.2), 0, 1); y_ = (1 - sm(np.hypot((lo - 135.85) * .8, la - 34.55) + .10 * noise(8, 14), .42, .72)) * (k > 0); hok = la > 41.35; kn = sm((lo - 139.2) * .5 + (la - 36.4) * .9 + .25 * noise(5, 40), -.5, .6)
    w = [(j * .58 * (1 if k < 2 else np.where(hok, 1, kn) if k == 2 else np.where(hok, 1, 1 - g)), GREEN)] + [(j * .72 * (~hok) * (1 - kn if k == 2 else g), OCHRE)] * (k > 1) + [(y_ * .72 * j, COURT)]; return maps.draw(MB, [(np.asarray(a, np.float32), c) for a, c in w], shore=6)
def s04():
    yx = MB.u(135.85, 34.55); ko = MB.u(129.6, 33.6); d = lambda x, y: (x - ko[0]) * .80 - (y - ko[1]) * .60
    return Scene(Layer(mB(0), strokes('a', spread(CARTE2, .95, yx), None, seed=106), wait=.22, soak=.45), over(mB(1), strokes('b', lambda x, y: YAMATO - .15 + .5 * np.hypot(x - yx[0], y - yx[1]) / 60, None, L=30, wd=10, seed=107), (np.hypot(ux - yx[0], uy - yx[1]) < 95).astype(np.float32), lines=False, soft=.4),
        Layer(mB(2), strokes('c', lambda x, y: CONTINENT + 1.9 * np.clip(d(x, y) / 1000, -.1, 1.2), None, L=46, wd=13, seed=108), lines=False, soft=.5), Layer(mB(3), strokes('d', lambda x, y: NORDEST + 2.9 * np.clip(d(x, y) / 1000, 0, 1.2), None, L=46, wd=13, seed=109), lines=False, soft=1.1))
def s05():
    a, b = load('16a'), load('16b', like='16a'); m = sm(uy, 457, 463).astype(np.float32); m = np.minimum(m, 1 - .0 * uy); m = m * np.maximum(blur(poly(Q((440, 560), (1160, 560), (1180, 941), (470, 941))), 24), 0); hx, hy = 655, 690
    T = strokes('b', lambda x, y: ANCETRE + .95 * np.hypot(x - hx, (y - hy) * 1.1) / 330, '16b', L=60, wd=13, seed=111)
    def ripple(t):
        """The drop that falls from his hand widens in rings, and the face under it is no longer his."""
        u = t - ANCETRE + .25
        if u < 0 or u > 3.2: return 0., 0.
        r = np.hypot(ux - 634, (uy - 470) * 2.0); g = np.exp(-((r - 300 * u) / 70) ** 2) * math.exp(-u * .8) * (uy > 458); return 0., g * 7 * np.sin((r - 300 * u) * .11)
    return Scene(Layer(a, strokes('a', lambda x, y: EAU + np.where(y < 460, .60 * np.hypot(x - 670, y - 130) / 700, .35 + .6 * (y - 460) / 300), '16a', seed=110), wait=.26, soak=.55), over(b, T, m, lines=False, soft=.45), moves=[water(m * .0 + sm(uy, 462, 480), 1.3), ripple, wind([(655, 30, 50, 30, .8), (300, 220, 110, 60), (1080, 260, 90, 60)], 1.8)])
# ---- the scribe
def him17(): return figure('17', Q((0, 941), (0, 780), (50, 600), (110, 480), (180, 360), (250, 300), (255, 180), (280, 90), (380, 90), (412, 190), (412, 410), (440, 470), (420, 425), (440, 425), (500, 640), (555, 680), (555, 712), (420, 712), (380, 745), (520, 800), (515, 890), (400, 941)))
SHEET = Q((566, 104), (1626, 104), (1626, 700), (920, 700), (900, 688), (566, 688))
def scribe(t0, n, sd): a = load('17'); return Layer(a, strokes('a', lambda x, y: np.where(x < 440, t0 + .55 * np.hypot(x - 270, y - 260) / 500, t0 + .20 + .55 * (x - 440) / 900), '17', seed=sd), only=np.zeros((H, W), np.float32), wait=.1, soak=.3)
def write(*c): return [columns([t], s, x, y, s * 1.3, t0, d, clip=poly(SHEET, 1), **k) for t, s, x, y, t0, d, k in c]
def s06(): return Scene(scribe(SCRIBE, 1, 112), extras=write(('毛', 225, 880, 205, at(13, 2.05), .75, {}), ('人', 225, 880, 430, at(13, 2.9), .6, {}))[::1])
def s07():
    a = load('18').astype(np.float32); men = [Q((492, 80), (592, 80), (620, 220), (690, 280), (735, 470), (725, 640), (712, 880), (390, 880), (395, 620), (362, 480), (400, 290), (490, 230)), Q((1200, 225), (1290, 225), (1345, 340), (1385, 490), (1370, 640), (1340, 800), (1145, 800), (1120, 490), (1150, 340), (1195, 310)), Q((225, 325), (285, 325), (315, 410), (340, 590), (325, 645), (190, 645), (168, 500), (195, 405)), Q((870, 350), (930, 350), (965, 420), (972, 600), (950, 665), (830, 665), (812, 520), (835, 420)), Q((1475, 365), (1530, 365), (1565, 430), (1580, 600), (1555, 645), (1445, 645), (1432, 500), (1455, 430))]
    mist = blur(a, 60) * .25 + rgb(238, 236, 228) * .75; pale = np.clip(mist * .74 + a * .26 + 6, 0, 255); ls = []
    for i, p in enumerate(men): ls.append(over(pale, strokes(f'm{i}', lambda x, y: ESPRITS + .16 * i + .55 * np.clip((y - 90) / 600, 0, 1), '18', L=50, wd=14, seed=120 + i), np.clip(blur(figure('18', p), 1.5) + blur(poly([(x, max(y, max(q[1] for q in p) - 62)) for x, y in p], 7, 2), 1), 0, 1), lines=False, soft=.55))
    return Scene(Layer(a, strokes('a', lambda x, y: BRUME + .95 * np.hypot(x - 445, y - 260) / 900, '18', seed=113), wait=.28, soak=.65), *ls, moves=[wind([(445, 90, 50, 30), (120, 620, 130, 90), (1250, 620, 110, 90), (700, 720, 120, 40), (820, 170, 110, 90, .7), (1180, 130, 110, 80, .7)], 2.2, 1.5)])
def s08():
    sh = cv2.resize(pic('19'), (int(470 * K), int(470 * K * 941 / 1672)), interpolation=cv2.INTER_AREA); h, w = sh.shape[:2]; X, Y = int(505 * K), int(165 * K); P_ = paper().astype(np.float32); z = sh / np.median(sh.reshape(-1, 3), 0); b = np.ones((H, W, 3), np.float32); e = sm(np.minimum(np.minimum(np.arange(w), w - 1 - np.arange(w))[None], np.minimum(np.arange(h), h - 1 - np.arange(h))[:, None]), 1, 8)[..., None]; b[Y:Y + h, X:X + w] = np.minimum(1, z * 1.03) * e + 1 - e; l = scribe(SCRIBE2, 1, 114); im = np.clip(l.col * b, 0, 255); m = (b.min(2) < .97).astype(np.float32); m = blur(cv2.dilate(m, np.ones((5, 5))), 1)
    Tt = strokes('b', lambda x, y: CREVETTE + .65 * (x - 505) / 470, '19', L=40, wd=10, seed=115); o = write(('毛', 225, 880, 205, -9, .1, {}), ('人', 225, 880, 430, -9, .1, {}))
    def old(a, t):
        """The first name leaves the sheet, as if the paper drank it."""
        k = 1 - ramp(t, CHANGE, CHANGE + 1.1)
        return a * (1 - k) + o[1](o[0](a, t), t) * k if k > 0 else a
    return Scene(l, over(im, Tt, m, wait=.16, soak=.5), extras=[old] + write(('蝦', 215, 1130, 205, DEUX, .95, {}), ('夷', 215, 1130, 430, BARBARE, .65, {})))
# ---- the State, and a word for all of them
ROAD = np.array(Q((600, 742), (690, 725), (790, 692), (900, 660), (985, 625), (1032, 590), (1020, 552), (1012, 528), (1060, 492), (1130, 464), (1195, 435), (1290, 398), (1318, 358), (1312, 325), (1360, 296), (1440, 272), (1475, 240)))
def s09():
    a = load('20').astype(np.float32); d = np.r_[0, np.cumsum(np.hypot(*np.diff(ROAD, axis=0).T))]; v = np.linspace(0, d[-1], 900); X, Y = np.interp(v, d, ROAD[:, 0]), np.interp(v, d, ROAD[:, 1]); cor = np.zeros((H, W), np.uint8); T = np.full((H, W), INF, np.float32)
    for x, y, s in zip(X, Y, v / d[-1]): r = int((34 - 12 * s) * K); cv2.circle(cor, (int(x * K), int(y * K)), r, 1, -1)
    for x, y, s in zip(X[::-1], Y[::-1], v[::-1] / d[-1]): cv2.circle(T, (int(x * K), int(y * K)), int((34 - 12 * s) * K) + 3, float(ROUTE + 2.0 * s), -1)
    lum = blur(a, 3).mean(2); sand = (lum > 176) & (blur(a, 3)[..., 0] - blur(a, 3)[..., 1] > 14); bridge = poly(Q((1040, 500), (1066, 484), (1160, 448), (1196, 458), (1125, 498), (1060, 516))) > 0; m = ((sand | bridge) & (cor > 0)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((7, 7))); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((25, 25))); n, lb, st, _ = cv2.connectedComponentsWithStats(m); m = blur((lb == 1 + st[1:, 4].argmax()).astype(np.float32), 1.3); g = np.clip(.86 + .12 * noise(81, 3) + .07 * noise(82, 20), .5, 1); b = a * (1 - (m * g)[..., None]) + np.clip(a / 232 * rgb(203, 74, 58), 0, 255) * (m * g)[..., None]
    city = np.hypot(ux - 250, (uy - 500) * 1.3); l = Layer(a, strokes('a', lambda x, y: COUR + .9 * np.hypot(x - 250, y - 500) / 1000, '20', seed=116), wait=.3, soak=.8); l.T2 = np.where(city < 430, ETAT - .9 + .7 * city / 430, ETAT + .2 + .9 * np.clip((city - 430) / 800, 0, 1)).astype(np.float32) + .14 * noise(31, 24); l.b = ETAT + 1.3
    return Scene(l, over(b, T + .06 * noise(33, 9), (cor > 0).astype(np.float32), lines=False, soft=.16), moves=[smoke([(1060, 145, 20, 9), (1143, 148, 50, 12), (1216, 145, 45, 12)], 2.6), water(poly(Q((380, 425), (1070, 462), (1070, 490), (380, 440)), 3) + poly(Q((1190, 480), (1672, 520), (1672, 545), (1190, 505)), 3), 1.0)])
MN = maps.Map(140.75, 39.45, 12.6)
def northland(M): lo, la = M.ll(ux, uy); return (sm(la + .22 * noise(5, 46) - .25 * (lo - 140), 37.75, 38.35) * sm(41.35 + .30 * (lo - 140.2) - la, 0, .08) * (lo > 138.9)).astype(np.float32)
SITES = [(140.15, 40.75), (141.15, 41.05), (140.55, 40.35), (141.45, 40.35), (140.15, 39.75), (140.95, 39.85), (141.75, 39.75), (140.25, 39.2), (141.05, 39.25), (141.6, 39.1), (139.95, 38.65), (140.75, 38.6), (141.35, 38.5)]
TRIBES = [(118, 143, 101), (196, 158, 92), (124, 152, 168), (158, 128, 96), (150, 166, 104), (176, 142, 112), (106, 138, 132), (206, 176, 110), (134, 148, 120), (122, 146, 176), (168, 148, 92), (116, 150, 118), (186, 150, 120)]
def cells():
    p = np.array([MN.u(*s) for s in SITES]); x, y = ux + 9 * noise(91, 26), uy + 9 * noise(92, 26); d = np.stack([np.hypot(x - a, y - b) for a, b in p]); i = d.argmin(0); d.sort(0); return p, i, sm(d[1] - d[0], 5, 12).astype(np.float32)
@cached
def mN(k):
    n = northland(MN)
    so = (1 - n) * (MN.ll(ux, uy)[1] < 38.6) * .58; c_ = [(so.astype(np.float32), COURT)]
    if k == 0: return maps.draw(MN, c_ + [(n * .60, GREEN)], shore=7)
    p, i, e = cells(); return maps.draw(MN, c_ + [(n * .74 * e * (i == j), c) for j, c in enumerate(TRIBES)], shore=7)
NAME = ('蝦夷', 205, MN.u(140.72, 39)[0], MN.u(140, 40.42)[1]); CRIMSON = rgb(178, 44, 36)
def s10(): return Scene(Layer(mN(0), strokes('a', spread(CARTE3, .95, MN.u(140.8, 39.4)), None, seed=117), wait=.2, soak=.5), extras=[columns([NAME[0]], NAME[1], NAME[2], NAME[3], 230, MOT, 1.9, ink=CRIMSON)])
def s11():
    a = load('21'); bd = poly(Q((1238, 308), (1434, 312), (1438, 886), (1240, 876)), 1); return Scene(Layer(a, strokes('a', lambda x, y: PAYSANS + np.where(x < 760, .7 * np.hypot(x - 470, y - 250) / 600, .55 + .6 * np.hypot(x - 1150, y - 200) / 600), '21', seed=118), wait=.28, soak=.6), moves=[wind([(900, 290, 140, 50, .8), (900, 440, 120, 50, .9), (110, 90, 110, 80, .8), (1180, 560, 14, 40, .8)], 2.2, 1.6)], extras=[columns(['蝦夷'], 118, 1072, 325, 150, EMISHI, .95, clip=bd)])
def s12():
    p, ci, e = cells(); M = np.zeros((H, W, 3), np.float32); M = columns([NAME[0]], NAME[1], NAME[2], NAME[3], 230, -9, .1, ink=rgb(0, 0, 0))(M + 255, 0); M = blur(1 - M[..., 0] / 255, .8) / .92; r = np.random.default_rng(5); ys, xs = np.nonzero(M > .5); pts = np.stack([xs, ys], 1).astype(np.float32); cv2.setRNGSeed(3); _, lb, ce = cv2.kmeans(pts, len(SITES), None, (3, 60, .2), 3, cv2.KMEANS_PP_CENTERS); own = np.stack([np.hypot(xx - c[0], yy - c[1]) for c in ce]).argmin(0)
    from scipy.optimize import linear_sum_assignment; D = np.hypot(ce[:, None, 0] - p[None, :, 0] * K, ce[:, None, 1] - p[None, :, 1] * K); to = linear_sum_assignment(D)[1]; parts = []
    for i, c in enumerate(ce): m = M * (own == i); y, x = np.nonzero(m > .02); b = (x.min(), y.min(), x.max() + 1, y.max() + 1); parts.append((m[b[1]:b[3], b[0]:b[2]], b, p[to[i]] * K - c, GROUPES + .05 * i, r.uniform(-50, 50)))
    when = {to[i]: GROUPES + .05 * i + .75 for i in range(len(ce))}; tw = np.array([when[j] for j in range(len(SITES))])
    def bits(a, t):
        for m, b, d, t0, rot in parts:
            u = ramp(t, t0, t0 + 1.0); al = 1 - ramp(t, t0 + .75, t0 + 1.35)
            if al <= 0: continue
            h, w = m.shape; R = cv2.getRotationMatrix2D((w / 2, h / 2), rot * u, 1 - .45 * u); R[:, 2] += (b[0] + d[0] * u, b[1] + d[1] * u); k = (cv2.warpAffine(m, R, (W, H)) * al * .92)[..., None]; a = a * (1 - k) + CRIMSON * k
        return a
    Tc = tw[ci] + .5 * np.min([np.hypot(ux - a, uy - b) for a, b in p], 0) / 60 + .05 * noise(93, 8)
    return Scene(Layer(mN(0), strokes('a', spread(CARTE4, .65, MN.u(140.8, 39.4)), None, seed=119), wait=.12, soak=.35), over(mN(1), Tc.astype(np.float32), blur((northland(MN) > .01).astype(np.float32), 2), lines=False, soft=.35), extras=[bits])
# ---- what the court told
@cached
def room(k):
    """0: the wall with nothing on it; 1: the drinker; 2: the sleepers. The nobles are always those of 22b, so that nobody moves."""
    a = load('22b').astype(np.float32); l = a.mean(2); dark = (cv2.GaussianBlur(l, (0, 0), 1.2) < 88).astype(np.uint8); dark = cv2.morphologyEx(dark, cv2.MORPH_CLOSE, np.ones((9, 9))); walk = ((dark == 0) & (uy < 541)).astype(np.uint8); walk = cv2.erode(walk, np.ones((3, 3))); n, lb, st, _ = cv2.connectedComponentsWithStats(walk, connectivity=4); free = (lb == lb[int(20 * K), int(60 * K)]) | (lb == lb[int(110 * K), int(560 * K)]) | (lb == lb[int(500 * K), int(790 * K)]); free = cv2.dilate(free.astype(np.uint8), np.ones((3, 3)))
    near = poly(Q((1036, 585), (1085, 640), (1100, 705), (970, 705), (990, 640))) > 0; flm = cv2.morphologyEx((near & (blur(a, 1)[..., 0] - blur(a, 1)[..., 2] > 112)).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((21, 21))); flm = np.maximum(blur(flm.astype(np.float32), 1.5), (near & (uy > 535)) * 0.); f = (blur(free.astype(np.float32), .8) * (1 - np.clip(flm, 0, 1)))[..., None]; glow = ELL(1035, 640, 420, 260)[..., None]; base = (rgb(240, 216, 176) * (1 - .30 * glow) + rgb(255, 226, 170) * .30 * glow) * (paper().astype(np.float32) / blur(paper().astype(np.float32), 30)); clean = a * (1 - f) + base * f
    if k == 0: return clean.clip(0, 255).astype(np.uint8)
    b = a if k == 1 else load('22c', like='22b').astype(np.float32); s_ = np.clip(1 - b.mean(2) / 207, 0, .62); s_[blur(b, 1.5).std(2) > 32] = 0; sh = (blur(b.mean(2), 4) < 184); sh = cv2.morphologyEx(sh.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5)))
    if k == 2: nob = cv2.dilate(cv2.morphologyEx((cv2.GaussianBlur(b.mean(2), (0, 0), 1.2) < 80).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((15, 15))), np.ones((9, 9))); sh = cv2.morphologyEx(sh & (1 - nob), cv2.MORPH_OPEN, np.ones((9, 9))); full = cv2.morphologyEx(sh, cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (41, 41))); s_ = np.where((nob > 0) & (full > 0), .36, s_).astype(np.float32); gap_ = blur(poly([(x / K, y / K) for x, y in ((728, 512), (752, 430), (770, 345), (800, 318), (855, 318), (895, 350), (912, 470), (905, 505))]), 1.5); s_ = s_ * (1 - gap_) + np.roll(s_, 140, 1) * gap_; sh = np.maximum(full, (gap_ > .5).astype(np.uint8))
    s_ = s_ * blur(sh.astype(np.float32), 1.0) * free * (uy < 541) * (1 - np.clip(flm, 0, 1)); return np.clip(clean * (1 - s_[..., None]) + clean * rgb(.30, .27, .25) * s_[..., None] * 0 + rgb(52, 46, 42) * s_[..., None], 0, 255).astype(np.uint8)
def s13():
    c, d, e = room(0), room(1), room(2); w = (uy < 548).astype(np.float32); mv, li = flame([(830, 572, 60, 210)]); up = lambda t0, du: (t0 + du * np.clip((548 - uy) / 520, 0, 1) + .06 * noise(35, 30)).astype(np.float32)
    return Scene(Layer(c, strokes('a', lambda x, y: NOBLES + .05 + 1.0 * np.hypot(x - 590, (y - 380) * 1.1) / 760, '22b', seed=125), wait=.28, soak=.6), over(d, up(SANG, .65), w, lines=False, soft=.40), over(e, up(DORMIR, .65), w, lines=False, soft=.45), moves=[mv], extras=[li])
def s14():
    h = him17(); l = Layer(load('17'), scribe(SCRIBE3, 1, 126).T, only=h, wait=.1, soak=.8); l.T2 = (LUI + .55 * np.hypot(ux - 270, uy - 260) / 400 + .12 * noise(31, 24)).astype(np.float32); l.b = LUI + 1.6; tx = [('男女交居', at(18, 9)), ('父子無別', at(18, 9)), ('衣毛飮血', at(18, 9)), ('村之無長', CHEFS - .25), ('邑之勿首', CHEFS + .30), ('各貪封堺', VOL - .15), ('並相盜略', VOL + .45), ('昆弟相疑', FRERES - .1)]
    return Scene(l, extras=[columns([c], 92, 1256 - 100 * i, 150, 100, t, .55 if i < 7 else .85, clip=poly(SHEET, 1)) for i, (c, t) in enumerate(tx)])
# ---- what the earth says
def s15():
    a, b = load('23a'), load('23b', like='23a'); T = strokes('b', lambda x, y: TUMULUS + 1.0 * np.hypot(x - 430, (y - 300) * 1.2) / 760, '23b', L=60, wd=15, seed=128)
    return Scene(Layer(a, strokes('a', lambda x, y: COLLINE + .9 * np.hypot(x - 430, y - 300) / 900, '23a', seed=127), wait=.24, soak=.55), Layer(b, T, wait=.14, soak=.5), moves=[wind([(1230, 620, 120, 110, .8), (330, 720, 90, 40, .8)], 1.8, 1.5)])
def s16():
    a = load('24').astype(np.float32); cx = W // 2; S = 42 * K; line = 2.6 * K; P_ = paper().astype(np.float32); T = strokes('a', lambda x, y: np.where(x > 673, DEUXT + .75 * np.hypot(x - 1060, y - 330) / 560, JAPON + .75 * np.hypot(x - 330, y - 330) / 560), '24', seed=129); T = np.where(np.abs(ux - 673) < 1.5, np.minimum(T, JAPON + .5), T).astype(np.float32)
    def plates(f, t):
        """Two prints side by side, each with its own edge; on « l'écart » they close up into one landscape."""
        d = S * (1 - ramp(t, ECART, ECART + 2.3))
        if d < .05: return f
        L_ = cv2.warpAffine(f.astype(np.float32), np.float32([[1, 0, -d], [0, 1, 0]]), (W, H), borderMode=cv2.BORDER_REPLICATE); R_ = cv2.warpAffine(f.astype(np.float32), np.float32([[1, 0, d], [0, 1, 0]]), (W, H), borderMode=cv2.BORDER_REPLICATE); l = np.clip(cx - d - xx + .5, 0, 1)[..., None]; r = np.clip(xx - cx - d + .5, 0, 1)[..., None]; o = P_ * (1 - l - r).clip(0, 1) + L_ * l + R_ * r
        k = (np.exp(-((xx - cx + d) / line) ** 4) + np.exp(-((xx - cx - d) / line) ** 4)).clip(0, 1)[..., None] * min(1., d / 9); return o * (1 - k) + INK * k
    return Scene(Layer(a, T, wait=.22, soak=.55), extras=[plates])
def s17():
    a = load('25'); h = sm(uy + 9 * noise(95, 30), 300, 336); tree = poly(Q((1180, 60), (1672, 20), (1672, 440), (1560, 450), (1500, 420), (1200, 320)), 14); g = h * (1 - np.clip(tree, 0, 1)); side = ux + .55 * (uy - 480) + 26 * noise(96, 30) < 772
    l = Layer(a, strokes('a', lambda x, y: VALLEE + 1.15 * np.hypot(x - 760, y - 250) / 800, '25', seed=130), wait=.26, soak=.7); d1, d2 = np.hypot(ux - 300, uy - 560), np.hypot(ux - 1130, uy - 560); late = np.where(side, ATTAQUE - .45 + .75 * d1 / 560, ALLIES - .45 + .75 * d2 / 480) + .10 * noise(31, 24); late = blur(late.astype(np.float32), 9); l.T2 = np.where(g > .5, late, l.T2).astype(np.float32); l.b = ALLIES + 1.0
    return Scene(l, moves=[wind([(40, 540, 50, 40, 1.2), (290, 500, 50, 24, 1.2), (265, 392, 26, 16), (200, 470, 60, 50, .8), (1180, 120, 160, 80, .8)], 2.6, 2.6), water(poly(Q((600, 690), (900, 640), (1200, 590), (1672, 560), (1672, 575), (1300, 612), (900, 672), (600, 712)), 4), 1.5)])
FX = [(390, 742, 62, 290, 150), (1222, 534, 42, 170, 80), (660, 384, 28, 120, 52), (275, 323, 28, 130, 50), (1333, 316, 26, 110, 46), (890, 273, 22, 95, 38), (1516, 215, 16, 75, 28)]
def s18():
    a = load('26').astype(np.float32); gl = [ELL(x, y - 12 * h / 62, rx * .8, ry * .8) for x, y, h, rx, ry in FX]; k0 = np.clip(sum(gl) * 2.2, 0, 1)[..., None]; env = blur(blur(a * (1 - k0), 30) + .02 * blur(a * (1 - k0), 110), 6) / np.maximum(blur(blur(1 - k0[..., 0], 30) + .02 * blur(1 - k0[..., 0], 110), 6), 1e-4)[..., None]; lum = a.mean(2); tex = np.clip(lum / np.maximum(blur(lum, 9), 1), .42, 1.22)[..., None]; off = env * (.12 + .88 * tex); k = np.clip(sum(np.clip(g * 1.7, 0, 1) for g in gl), 0, 1)[..., None]; dark = a * (1 - k) + off * k; mv, li = flame([(x * .805, y * .805, h * .805, rx * .7) for x, y, h, rx, _ in FX]); ls = [over(a, (FEUX + .30 * i + .45 * (1 - g) + .03 * noise(97, 20)).astype(np.float32), np.clip(g * 1.7 * 1.15, 0, 1), lines=False, soft=.30) for i, g in enumerate(gl)]
    return Scene(Layer(dark, strokes('a', spread(NUIT, .75, (673, 150)), '26', seed=132), wait=.16, soak=.45), *ls, moves=[mv, smoke([(x * .805, (y - h * 1.1) * .805, h * 2.3, h * .45) for x, y, h, _, _ in FX], 2.6)], extras=[lambda a, t: a + (li(a, t) - a) * ramp(t, FEUX + .6, FEUX + 1.6)])
BEARDS = [Q((108, 395), (135, 400), (150, 404), (180, 412), (212, 404), (235, 398), (262, 385), (268, 470), (256, 560), (225, 630), (185, 690), (150, 640), (112, 560), (98, 470)), Q((400, 330), (440, 330), (455, 350), (515, 352), (575, 345), (590, 320), (640, 330), (652, 400), (610, 470), (575, 545), (525, 592), (490, 560), (440, 480), (395, 400)), Q((745, 385), (790, 410), (825, 425), (852, 428), (885, 424), (915, 405), (955, 372), (965, 470), (958, 600), (920, 740), (868, 880), (835, 790), (785, 680), (745, 560), (735, 460)), Q((1108, 330), (1140, 332), (1185, 342), (1230, 332), (1262, 325), (1262, 420), (1235, 520), (1212, 600), (1185, 628), (1155, 560), (1118, 440)), Q((1395, 375), (1440, 365), (1470, 372), (1517, 378), (1565, 370), (1600, 340), (1672, 400), (1660, 470), (1615, 560), (1590, 620), (1525, 700), (1450, 680), (1425, 560), (1385, 470))]
def s19():
    a = load('27'); T = strokes('c', lambda x, y: VISAGES + .55 + .75 * np.clip((y - 260) / 498, 0, 1), '27', seed=133); inkd = np.zeros((H, W), np.float32); heads = [((38, 78, 246, 318), 322), ((288, 45, 540, 262), 286), ((562, 105, 790, 340), 345), ((832, 38, 1040, 262), 272), ((1085, 90, 1320, 292), 300)]
    for i, (b, ((x0, y0, x1, y1), lip)) in enumerate(zip(BEARDS, heads)):
        q = np.array(b); g = poly(b, 1.5, 3); t0, t1 = q[:, 1].min(), q[:, 1].max(); hd = poly([(x0, y0), (x1, y0), (x1, y1), (.75 * x1 + .25 * x0, y1 + 30), (.25 * x1 + .75 * x0, y1 + 30), (x0, y1)]); e = strokes(f'h{i}', lambda x, y: VISAGES + .10 + .08 * i + .75 * np.hypot(x - (x0 + x1) / 2, y - (y0 * .45 + y1 * .55)) / 190, '27', L=46, wd=12, seed=150 + i); jag = strokes(f'j{i}', lambda x, y: np.where((x > x0) & (x < x1) & (y < y1 - 6) & (y > y0 - 30), 0., 9.), '27', L=40, wd=10, jit=.01, seed=160 + i) < 4; T = np.where(jag, e, T); inkd = np.maximum(inkd, jag); rag = strokes(f'r{i}', lambda x, y: np.where(cv2.remap(g, np.float32(x * K)[None], np.float32(y * K)[None], 1)[0] > .5, 0., 9.), '27', L=30, wd=7, jit=.01, seed=170 + i) < 4; s_ = strokes(f'b{i}', lambda x, y: BARBES + .08 * abs(i - 2) + 1.15 * np.clip((y - t0) / (t1 - t0), 0, 1), '27', L=54, wd=9, jit=.05, seed=140 + i); T = np.where(rag, s_, T); inkd = np.maximum(inkd, rag)
    l = Layer(a, T.astype(np.float32), wait=.16, soak=.6); l.T2 = (np.where(blur(inkd, 3) > .5, T + .1 * noise(31, 24), BARBES + .7 + .7 * np.clip((uy - 300) / 458, 0, 1) + .14 * noise(31, 24))).astype(np.float32); l.b = BARBES + 1.6
    return Scene(Layer(paper(), strokes('a', spread(VISAGES - .05, .55, (673, 250)), None, seed=134), lines=False, soft=.12), l, moves=[wind([(145, 480, 60, 90), (420, 400, 70, 90), (685, 560, 70, 130), (955, 430, 50, 80), (1230, 480, 80, 90), (400, 220, 120, 60, .5), (1240, 250, 120, 80, .6)], 2.2, since=BARBES + 1.2)])
SCENES = [(-9, s01), (CARTE, s02), (VILLAGE, s03), (CARTE2, s04), (EAU, s05), (SCRIBE, s06), (BRUME, s07), (SCRIBE2, s08), (COUR, s09), (CARTE3, s10), (PAYSANS, s11), (CARTE4, s12), (NOBLES, s13), (SCRIBE3, s14), (COLLINE, s15), (DEUXT, s16), (VALLEE, s17), (NUIT, s18), (VISAGES, s19)]
SCENES = [(t - .12 if i else t, f) for i, (t, f) in enumerate(SCENES)]
if __name__ == '__main__': print('fin', round(END, 2), {k: round(v, 2) for k, v in A.items()}); run(SCENES, END, 'act2')
