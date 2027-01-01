"""Mabiki, act 8 « Gouo Djou et les ancêtres » (clips 67-80) in charcoal.   python3 act8.py [still t t ... | part numbers]"""
from charcoal import *
from act1 import calm, glow, sew
from act2 import mend, sides, move, draw, wipe, spark, CHALK
from act3 import ease, spot
from act4 import curve, lay, smokes, dust, GR1
from act5 import cap, pulse, Flame
from act7 import cut
A, END = clock(67, 80, .5)
def at(c, s): return A[c] + s
Z = np.zeros((H, W), np.float32)
def align(b, a, s=14):
    """The second picture of a pair, moved so that its lines fall on those of the first."""
    def n(x): l = cv2.resize(x, (W // 2, H // 2), interpolation=cv2.INTER_AREA) @ GREY; l = blur(l, 1.5) - blur(l, 16); return np.clip(128 + 46 * l / (blur(abs(l), 16) + 3), 0, 255).astype(np.uint8)
    f = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM).calc(n(a), n(b), None); f = np.dstack([cv2.medianBlur(np.ascontiguousarray(f[..., i]), 5) for i in (0, 1)]); f = np.clip(blur(f, s), -14, 14); f = cv2.resize(f, (W, H)) * 2; return bend(b, f[..., 0], f[..., 1])
def unface(a, dy=0):
    """The newborn stays a closed bundle: cloth where a small face was drawn."""
    h = poly([(1306, 684), (1318, 668), (1345, 662), (1374, 663), (1392, 674), (1396, 694), (1386, 711), (1362, 704), (1332, 695)], 1.6, 2); return mend(a, h, shift(a, -96, 36), s=7, near=poly([(1180, 730), (1215, 690), (1270, 678), (1330, 712), (1400, 720), (1440, 720), (1430, 760), (1250, 772)], 2), d=9, c=.85)
# ---------------------------------------------------------------- 67. a hand unrolls the tale; its name is brushed on the bare paper
class S67:
    on = 0.; PAD = 220
    def __init__(s):
        a = load('M67'); s.a = a; L = [(113, 224), (131, 222), (130, 190), (172, 188), (173, 222), (187, 224), (190, 300), (190, 505), (195, 522), (190, 560), (190, 686), (181, 712), (177, 744), (146, 744), (141, 776), (192, 820), (268, 945), (-130, 945), (-60, 850), (0, 806), (42, 780), (46, 730), (24, 640), (22, 590), (34, 548), (58, 538), (62, 500), (84, 472), (108, 456), (114, 455)]; p = int(s.PAD * K)
        m = np.zeros((H, W + p), np.uint8); cv2.fillPoly(m, [(np.float32(L) * K + [p, 0]).astype(np.int32)], 255); s.m = blur(m.astype(np.float32) / 255, 1.3); s.l = cv2.copyMakeBorder(a, 0, 0, p, 0, cv2.BORDER_REFLECT)
        hole = np.maximum(poly([(108, 236), (1480, 236), (1480, 696), (108, 696)], 1.5), poly([(-5, 430), (200, 430), (204, 780), (290, 945), (-5, 945)], 3)); hole = np.maximum(hole, poly([(104, 180), (196, 180), (196, 760), (104, 760)], 2)); y = (yy / K - 178) % 344; y = np.where(y < 172, 178 - y, y - 166); Y = np.where((yy / K > 178) & (yy / K < 762), y, yy / K); X = np.where((xx / K < 300) & (yy / K >= 762), xx / K + 320, np.abs(xx / K - 260)); s.bare = mend(a, hole, cv2.remap(a, np.float32(X * K), np.float32(Y * K), cv2.INTER_CUBIC), s=11, seen=np.maximum(hole, poly([(1470, 180), (1660, 180), (1660, 941), (1380, 941)], 2)), c=.9)
        s.w = chalk_word('Guo Ju', 200, 468, 452); s.n = noise(671, 34); s.lamp = dist(830, 460); s.leaf = poly([(1040, 250), (1420, 250), (1420, 380), (1150, 420), (1040, 400)], 22); s.nn = noise(672, 70)
    def __call__(s, t):
        u = t - at(67, 0); x = 1085 * (1 - ramp(u, .05, 3.35)); e = (150 + x) * K; r = sm(xx - e, -1, 1)[..., None]; a = bend(s.a, sway(t, s.leaf, 2.2, 1.7), 0); a = write(a, s.w, s.n, ramp(u, 3.30, 4.15), 1., INK); a = s.bare * (1 - r) + a * r
        d = (xx - e - 40 * K) / K; pg = sm(yy, 243 * K, 247 * K) * sm(688 * K - yy, 0, 4 * K); a = a * (1 - .36 * np.exp(-np.maximum(d, 0) / 22) * (d > -45) * pg)[..., None]; F = np.float32([[1, 0, x * K - int(s.PAD * K)], [0, 1, 0]]); m = cv2.warpAffine(s.m, F, (W, H))[..., None]; l = cv2.warpAffine(s.l, F, (W, H), borderMode=cv2.BORDER_REPLICATE); a = a * (1 - m) + l * m; a = a * glow(t, s.lamp, 900, 67, 1.4)
        if t < 1.6: L = sm(2300 * ramp(t, .05, 1.35) - dist(1330, 440) + 90 * s.nn, 0, 620)[..., None]; a = PAPER * (1 - L) + a * L
        return cap(a)
# ---------------------------------------------------------------- 68. her food runs into his bowl, to the last drop
class S68:
    on = at(68, -.12)
    def __init__(s):
        a = load('M68'); s.a = a; st = poly([(1086, 530), (1112, 522), (1113, 548), (1108, 606), (1096, 612), (1092, 560)], 2., 2); s.st = st; s.bg = mend(a, st, shift(a, 46), s=7, near=sm(xx, 1030 * K, 1040 * K) * sm(1200 * K - xx, 0, 9) * sm(yy, 535 * K, 542 * K) * sm(598 * K - yy, 0, 6), c=.9); s.f = blob(1536, 600, 20, 52); s.lamp = dist(1536, 620); s.food = ell(1112, 611, 46, 8, .6); s.n = [noise(681, 4), noise(682, 9)]; s.br = blob(440, 430, 1, 1); s.hd = blob(960, 360, 95, 110); s.kid = blob(1320, 490, 110, 110); s.pa = blob(280, 220, 100, 130) + blob(530, 250, 90, 110); s.k = blob(1310, 560, 190, 260); s.lip = blob(1100, 528, 22, 11)
    def __call__(s, t):
        u = t - at(68, 0); end = (u - 7.15) / .42; v = int(t * 520) % H; q = np.roll(s.n[0], v, 0) + .7 * np.roll(s.n[1], int(t * 400) % H, 0); dx, dy = fire(t, s.f, 5); mv = 1.3 * s.hd * math.sin(t * 1.2) + 1.4 * s.kid * math.sin(t * 1.7 + 1) + 1.1 * s.pa * math.sin(t * 1.05 + 2)
        top = 518 + 100 * max(0, end) ** 1.7; k = s.st * sm(yy, (top - 7) * K, (top + 7) * K) if end > 0 else s.st; a = s.bg * (1 - k[..., None]) + bend(s.a, s.st * 1.9 * q, 0) * k[..., None]; rp = np.sin(np.hypot((xx / K - 1101), (yy / K - 611) * 5) * .42 - t * 13) * (1 - ramp(u, 7.3, 8.0)); a = a * (1 + .15 * q * k + .16 * s.food * rp)[..., None]; a = bend(a, dx, dy + mv)
        for j, (x, sd) in enumerate(((1140, 0.), (1122, 2.3), (1160, 4.1))): a = smokes(a, t * .8, [(x, 600), (x + 12, 545), (x + 26, 490), (x + 22 + 8 * j, 425), (x + 34 + 10 * j, 350)], sd, .30 * ramp(u, .4, 2.) * (1 + .5 * ramp(u, 6.3, 7.4)), 1., 11.)
        return cap(a * glow(t, s.lamp, 760, 68, 2.5) * (1 + .22 * s.k * ramp(u, 7.0, 7.9))[..., None])
# ---------------------------------------------------------------- 69. the moon brings the father's shadow to the child; her lamp sinks
class S69:
    on = at(69, -.12)
    def __init__(s):
        a = load('M69'); s.fl = Flame(a, 484, 598, 22, 96); s.f = blob(484, 560, 20, 50); s.lamp = dist(484, 585); man = np.maximum.reduce([poly([(865, 92), (885, 105), (890, 130), (905, 160), (895, 195), (945, 225), (985, 320), (940, 360), (935, 470), (935, 640), (940, 690), (890, 698), (870, 660), (850, 695), (790, 695), (795, 620), (800, 480), (800, 465), (770, 455), (752, 370), (780, 240), (845, 195), (828, 150), (845, 105)], 1), poly([(1003, 282), (1014, 282), (1002, 588), (1028, 592), (1024, 660), (992, 694), (960, 660), (956, 590), (990, 584)], 1), poly([(925, 260), (975, 310), (1020, 312), (1020, 345), (975, 348), (930, 330)], 1)]); s.man = man
        s.win = np.clip(a @ GREY / 130, .25, 1.25); s.n = noise(69, 24); s.boy = blob(700, 800, 110, 60) + blob(1100, 800, 260, 60); s.wife = blob(330, 480, 130, 210)
        fl = poly([(688, 708), (1080, 708), (1300, 945), (330, 945)], 24); s.fm = fl * sm(yy, 705 * K, 712 * K); s.mo = dist(952, 138)
    def shadow(s, g):
        """His shape laid down on the floor from his feet: g is its length."""
        h = (yy / K - 702) / max(g, .01); Y = 696 - h; w = 1 + .42 * np.clip(h / 600, 0, 1); X = 862 + (xx / K - 862 + .30 * np.maximum(h, 0) * min(1, g / .30)) / w; m = cv2.remap(s.man, np.float32(X * K), np.float32(Y * K), cv2.INTER_LINEAR, borderValue=0) * (h > 0); return blur(m, 1.6)
    def __call__(s, t):
        u = t - at(69, 0); k = 1 - .62 * ramp(u, 6.35, 7.2); a = s.fl(k); dx, dy = fire(t, s.f * k, 5); a = bend(a, dx, dy + 1.5 * s.boy * math.sin(t * 1.35) + 2.2 * s.wife * (math.sin(t * 5.2) * .35 + math.sin(t * 1.7)) * .7); w = np.exp(-(s.lamp / (560 * K)) ** 2); a = a * (1 - .46 * (1 - k) / .62 * w)[..., None] * glow(t, s.lamp, 620, 69, 2.6)
        m = ramp(u, .1, 1.5); g = .02 + .30 * ramp(u, 1.35, 3.25); sh = s.shadow(g); L = s.fm * m * (1 - .97 * sh) * s.win; a = a + (L * 88)[..., None] * rgb(.86, .93, 1.06); return cap(a * (1 + .10 * m * np.exp(-(s.mo / 260) ** 2))[..., None])
# ---------------------------------------------------------------- 70. the spade, the blow, the gold
class S70:
    on = at(70, -.12); UP = (-.353, -.935); HIT = (.42, 1.34, 2.58)
    def __init__(s):
        a, b = load('M70'), load('M70b'); s.a, s.b = a, align(b, a); s.man = np.maximum(poly([(700, 385), (735, 385), (868, 740), (905, 740), (945, 890), (930, 912), (880, 900), (818, 760), (850, 745)], 6, 3), .55 * poly([(640, 260), (690, 190), (800, 180), (830, 100), (920, 100), (930, 260), (930, 420), (860, 600), (780, 610), (700, 560), (650, 330)], 34)) * sm(897 * K - yy, 0, 54 * K); s.f = blob(1400, 690, 18, 42); s.lamp = dist(1400, 700); s.pot = dist(965, 832); s.n = noise(70, 60); s.gold = blob(965, 830, 110, 34); r = np.random.default_rng(70); s.cl = [(r.uniform(-60, 60), r.uniform(.85, 1.2), r.uniform(-1, 1), r.uniform(3.5, 10), r.uniform(0, .22), r.uniform(0, 6.3)) for _ in range(46)]
    def lift(s, u):
        v = 0.
        for h in s.HIT: v = max(v, ramp(u, h - .62, h - .17) * (1 - ramp(u, h - .15, h)))
        return v
    def __call__(s, t):
        u = t - at(70, 0); v = s.lift(u); d = 26 * K * v; jolt = 5 * math.exp(-(u - 2.58) * 9) * math.sin((u - 2.58) * 60) if u > 2.58 else 0; dx, dy = fire(t, s.f, 4.5); a = bend(s.a, dx - s.man * (s.UP[0] * d + jolt), dy - s.man * s.UP[1] * d); a = a * glow(t, s.lamp, 620, 70, 2.5)
        for h in s.HIT[:2]:                                                                                              # the earth thrown on the heap
            o = Z.copy(); z0 = u - h - .30
            if -.1 < z0 < 1.5:
                for x, p, q, r, dl, ph in s.cl:
                    z = (z0 - dl) / (.72 * p)
                    if 0 < z < 1: X = 890 + x * .6 + (-520 + 90 * q - x * .6) * z; Y = 800 - (150 * p + 190) * 4 * z * (1 - z) * .8 - 165 * z + 30 * q * z; cv2.ellipse(o, (int(X * K * 16), int(Y * K * 16)), (int(r * 16), int(r * 11)), math.degrees(ph + 5 * z), 0, 360, 1., -1, cv2.LINE_AA, 4)
                a = lay(a, blur(o, .8) * np.clip(.8 + .3 * GR1, .3, 1.1), (178, 116, 70), .95)
        if u > 2.55: a = a.copy(); spot(a, 905, 868, 11, 2.2 * math.exp(-(u - 2.55) * 5), (255, 226, 170)); a = sparks(a, t, 905, 868, 16, 60, 120, .9 * math.exp(-(u - 2.58) * 3.5)); g = ramp(u, 3.2, 4.5) * (.75 + .25 * math.sin(t * 9)) * (1 - ramp(u, 4.7, 5.0)); spot(a, 922, 888, 46, .34 * g, (255, 190, 90), .42)
        e = u - 4.50
        if e > 0: R = 60 * K + 2250 * ramp(e, 0, 1.25) ** 1.15; k = sm(R - s.pot + 80 * s.n * min(1, e * 2), 0, 330)[..., None]; b = bend(s.b, dx, dy) * (1 + .09 * (flick(t * 1.3, 7) - 1) * 6 * np.exp(-(s.pot / (420 * K)) ** 2) + .25 * s.gold * max(0, math.sin(t * 5)))[..., None]; a = a * (1 - k) + b * k; fr = np.exp(-((s.pot - R + 150) / 130) ** 2) * math.exp(-e * 2.6); a = a * (1 + .7 * fr)[..., None]; a = sparks(a, t, 965, 820, 34, 200, 480, .8 * ramp(e, .1, .5))
        return cap(a)
# ---------------------------------------------------------------- 71. Heaven's reward: the sun finds them
class S71:
    on = at(71, -.12)
    def __init__(s):
        s.a = calm(load('M71'), Z); s.n = noise(71, 60); an = np.arctan2(xx - 850 * K, yy + 330 * K); r = np.random.default_rng(71); s.ray = [np.interp(an, np.linspace(-1.2, 1.2, 60), np.convolve(r.uniform(0, 1, 60), np.ones(2) / 2, 'same')) for _ in range(2)]; s.fall = sm(930 * K - yy, 0, 640 * K) * np.exp(-(an / .62) ** 2); s.w = [blob(1230, 400, 190, 330), blob(800, 500, 210, 330), blob(520, 560, 190, 300)]; s.pot = blob(1100, 765, 90, 34); s.leaf = sm(330 * K - yy, 0, 120 * K) * np.maximum(sm(420 * K - xx, 0, 140 * K), sm(xx, 1000 * K, 1120 * K) * (1 - blob(1220, 170, 130, 150)))
        s.br = [blob(1215, 170, 90, 110), blob(860, 260, 120, 110), blob(560, 300, 100, 110)]
    def __call__(s, t):
        u = t - at(71, 0); a = bend(s.a, sway(t, s.leaf, 2.6, 1.6), sum(1.3 * m * math.sin(t * 1.5 + i * 1.3) for i, m in enumerate(s.br))); g = ramp(u, 1.9, 3.5); f = sm(-260 + 1560 * g - yy + 60 * s.n, 0, 420); l = np.clip(f + sum(m * ramp(u, w, w + .8) * .8 for m, w in zip(s.w, (1.35, 2.35, 2.9))), 0, 1)[..., None]; a = a * (rgb(.60, .63, .70) * (1 - l) + l * rgb(1.03, 1.01, .97))
        ry = (.5 + .5 * math.sin(t * .6)) * s.ray[0] + (.5 - .5 * math.sin(t * .6)) * s.ray[1]; a = lay(a, sm(ry, .30, .85) * s.fall * ramp(u, 1.75, 2.9), (255, 240, 206), .40); a = a * (1 + .34 * s.pot * max(0, math.sin(t * 6)) * ramp(u, 2.6, 3.0) + .12 * s.w[1] * pulse(u, 4.6, .4, 1., .5, 1.))[..., None]
        for x, y, p in ((1085, 752, 0.), (1130, 765, 1.9), (1050, 768, 3.6)): a = np.ascontiguousarray(a); spot(a, x, y, 5, .8 * max(0, math.sin(t * 3.2 + p)) ** 6 * ramp(u, 2.6, 2.9), (255, 244, 200))
        return np.minimum(a, 250)
# ---------------------------------------------------------------- 72. the tale's light goes from row to row, like an echo
class S72:
    on = at(72, -.12)
    def __init__(s): s.a = load('M72'); s.d = dist(870, 660, 1.45, 1.); s.n = noise(72, 46); s.sc = poly([(392, 560), (790, 570), (940, 570), (1325, 548), (1325, 700), (1180, 730), (950, 600), (770, 600), (590, 730), (400, 690)], 8); s.br = [blob(x, y, 70, 80) for x, y in ((225, 370), (440, 460), (710, 300), (1030, 280), (1255, 440), (270, 170), (485, 200), (1215, 190), (1430, 200), (625, 130), (885, 120))]; s.me = poly([(765, 430), (865, 365), (960, 430), (960, 580), (1290, 740), (1290, 941), (430, 941), (430, 740), (770, 590)], 10)
    def __call__(s, t):
        u = t - at(72, 0); a = bend(s.a, 0, sum(1.2 * m * math.sin(t * 1.4 + 1.1 * i) for i, m in enumerate(s.br))); R = (150 + 640 * ramp(u, .1, 2.9)) * K; L = .46 + .54 * np.maximum(sm(R - s.d + 26 * s.n, 0, 170 * K), s.sc); wv = sum(np.exp(-((s.d - (120 + 420 * (u - w)) * K + 18 * s.n) / (46 * K)) ** 2) * g for w, g in ((.45, .55), (1.15, .46), (1.85, .38)) if u > w); return cap(a * (L * (1 + wv * (1 - s.me)))[..., None] * glow(t, s.d, 600, 72, 1.8))
# ---------------------------------------------------------------- 73. the boy, the newborn; then the altar opens: the family first
class S73:
    on = at(73, -.12)
    def __init__(s):
        a, b = unface(load('M73')), load('M73b'); s.a = a; bb = cv2.remap(b, np.float32((607 + (xx / K - 606) * 1.012) * K), np.float32((63 + (yy / K - 63) * 1.0167) * K), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); s.b = bb; s.cab = poly([(640, 96), (1068, 96), (1068, 601), (640, 601)], 1.5)
        q = lambda x: cv2.GaussianBlur(x, (0, 0), 30); s.rel = np.clip(q(bb) / np.maximum(q(a), 5), .9, 2.1); s.rel = s.rel * (1 - blur(poly([(540, 96), (1180, 96), (1180, 601), (540, 601)], 20), 9)[..., None] * .55) + .55 * blur(poly([(540, 96), (1180, 96), (1180, 601), (540, 601)], 20), 9)[..., None]
        s.boy = np.maximum(cut(a, [(405, 228), (500, 232), (485, 330), (470, 380), (525, 530), (490, 615), (495, 690), (485, 810), (355, 812), (345, 690), (330, 615), (303, 530), (365, 380), (330, 260), (345, 232)]), 0); s.boy = np.maximum(s.boy, .8 * ell(420, 800, 130, 26, .8)); s.bun = np.maximum(ell(1312, 722, 150, 66, .35), .85 * ell(1330, 785, 250, 44, .6)); s.beam = [poly([(385, -20), (450, -20), (560, 830), (280, 830)], 34), poly([(1285, -20), (1340, -20), (1560, 820), (1090, 820)], 34)]
        s.f = blob(724, 478, 16, 40) + blob(988, 478, 16, 40); s.lamp = dist(855, 450); k = np.float32; s.src = [k([(660, 118), (852, 118), (852, 584), (660, 584)]), k([(1046, 118), (853, 118), (853, 584), (1046, 584)])]; I = lambda x, y: (606 + (x - 607) / 1.012, 63 + (y - 63) / 1.0167); s.ins = [k([I(658, 148), I(552, 113), I(552, 597), I(658, 594)]), k([I(1058, 148), I(1170, 116), I(1170, 599), I(1058, 594)])]; s.h = (I(658, 0)[0], I(1058, 0)[0]); s.g = np.clip(s.rel.mean(2) - 1, 0, 1.2)
    def door(s, a, th, i, L):
        """One leaf turned on its hinge by th."""
        hx = s.h[i]; sg = 1 if i == 0 else -1; w = 196.; c, n = math.cos(th), math.sin(th); z = 1 / (1 - .105 * n); ox = hx + sg * w * c * z * (1 if c > 0 else .86); t0, b0 = 118 + 29 * n, 584 + 0 * n; m = 350; t1, b1 = m - (m - 118) * z, m + (584 - m) * z; dst = np.float32([(hx, t0), (ox, t1), (ox, b1), (hx, b0)])
        if abs(ox - hx) < 1.5: return a
        front = c > 0; M = cv2.getPerspectiveTransform((s.src[i] if front else s.ins[i]) * K, dst * K); im = cv2.warpPerspective(s.a if front else s.b, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); k = (poly([tuple(p) for p in dst], 1.))[..., None]; sh = (1 - .35 * n) if front else .55 + .45 * L; return a * (1 - k) + im * sh * k
    def __call__(s, t):
        u = t - at(73, 0); l1 = ramp(u, 1.0, 2.5); l2 = ramp(u, 4.5, 5.9); o = ramp(u, 7.98, 9.2); base = .58 + .42 * ramp(u, 6.6, 7.6); m = base + (1.16 - base) * np.clip(s.boy * l1 + s.bun * l2, 0, 1); a = s.a * (m * (1 + .10 * s.beam[0] * l1 + .10 * s.beam[1] * l2))[..., None] + ((s.beam[0] * l1 + s.beam[1] * l2) * (1 - .9 * o) * np.clip(.6 + .4 * GR1, 0, 1.2) * 9)[..., None] * rgb(1., .72, .46)
        a = bend(a, 0, 1.2 * s.bun * math.sin(t * 1.4) + 1.1 * blob(415, 310, 80, 90) * math.sin(t * 1.3))
        if o > 0:
            L = ramp(o, .05, .8) * flick(t, 73); a = a * (1 + (s.rel - 1) * min(1, L)) if L > 0 else a; dx, dy = fire(t, s.f, 4); k = (s.cab * ramp(o, 0, .05))[..., None]; a = a * (1 - k) + bend(s.b, dx, dy) * (.25 + .75 * L) * k; th = o * math.radians(124)
            for i in (0, 1): a = s.door(a, max(th, .001), i, L)
            a = a * glow(t, s.lamp, 700, 73, 2.)
        return cap(a)
# ---------------------------------------------------------------- 74. the dead stand behind the living, row after row
class S74:
    on = at(74, -.12); clip = 74
    R1 = [(168, 280), (360, 275), (564, 282), (765, 262), (1008, 278), (1183, 292), (1360, 285), (1522, 292)]; R2 = [(250, 168), (477, 180), (640, 182), (900, 190), (1085, 188), (1253, 190), (1430, 178)]; R3 = [(367, 95), (535, 92), (707, 92), (847, 102), (979, 92), (1152, 90), (1312, 94)]
    HAIR = [[(232, 445), (230, 410), (250, 384), (256, 364), (274, 354), (292, 364), (296, 380), (322, 396), (336, 430), (330, 460), (300, 420), (255, 420)], [(762, 452), (763, 402), (785, 374), (802, 360), (818, 354), (835, 360), (852, 374), (869, 402), (868, 450), (856, 462), (774, 462)], [(986, 482), (984, 446), (1003, 418), (1020, 408), (1030, 392), (1052, 387), (1076, 394), (1082, 408), (1102, 422), (1118, 452), (1112, 488), (1094, 498), (1006, 498)], [(1213, 548), (1216, 520), (1238, 500), (1252, 485), (1282, 485), (1298, 502), (1318, 520), (1322, 552), (1310, 575), (1220, 575)], [(1392, 568), (1390, 545), (1402, 532), (1424, 536), (1440, 542), (1475, 542), (1495, 534), (1520, 538), (1527, 556), (1512, 575), (1508, 600), (1408, 600), (1404, 575)], [(470, 520), (468, 480), (492, 458), (497, 442), (520, 438), (542, 445), (546, 460), (575, 476), (590, 515), (582, 540), (566, 500), (490, 500)]]
    FAM = [[(275, 358), (330, 400), (335, 470), (395, 530), (420, 740), (405, 860), (150, 865), (145, 760), (108, 745), (165, 540), (230, 480), (232, 400)], [(515, 442), (580, 480), (585, 540), (560, 560), (630, 620), (655, 770), (620, 865), (440, 865), (428, 760), (455, 620), (500, 560), (468, 510), (475, 470)], [(818, 358), (868, 400), (865, 460), (850, 490), (920, 530), (958, 740), (925, 865), (680, 868), (660, 740), (710, 530), (780, 490), (765, 400)], [(1050, 392), (1115, 430), (1110, 500), (1090, 540), (1150, 590), (1168, 760), (1160, 865), (950, 865), (948, 740), (975, 590), (1010, 540), (985, 480), (1000, 420)], [(1265, 485), (1322, 520), (1315, 600), (1345, 640), (1370, 765), (1335, 865), (1195, 865), (1178, 770), (1205, 640), (1220, 600), (1212, 530)], [(1455, 535), (1525, 550), (1505, 630), (1505, 660), (1537, 780), (1535, 860), (1385, 862), (1378, 770), (1410, 660), (1412, 620), (1392, 555)]]
    def __init__(s):
        a = load('M74'); s.a = a; f = np.maximum.reduce([cut(a, p) for p in s.FAM]); f = np.maximum.reduce([f, sm(yy, 815 * K, 825 * K)] + [poly(h, 1.2, 1) for h in s.HAIR]); s.fam = f; pp = lambda x, y, r, h, b: np.maximum(ell(x, y, r, h, .25), poly([(x - r * .45, y + h * .5), (x + r * .45, y + h * .5), (x + b * .72, y + h * 1.15), (x + b, y + h * 2.0 if b > 90 else y + 118), (x + b * 1.08, 482 if b > 90 else y + 118), (x - b * 1.08, 482 if b > 90 else y + 118), (x - b, y + h * 2.0 if b > 90 else y + 118), (x - b * .72, y + h * 1.15)], 2)); r1 = np.maximum.reduce([pp(x, y, 50, 74, 96) for x, y in s.R1]); r2 = np.maximum.reduce([pp(x, y, 44, 60, 84) for x, y in s.R2]); r3 = np.maximum.reduce([pp(x, y, 40, 54, 74) for x, y in s.R3])
        s.r1 = r1 * (1 - f); s.r2 = r2 * (1 - r1) * (1 - f); s.r3 = r3 * (1 - r2) * (1 - r1) * (1 - f); up = sm(492 * K - yy, 0, 12 * K) * sm(yy, 25 * K, 35 * K) * (1 - f); g = sew(load('M76'), [(845, 735, 1660, 930)], 84, 74) * .92; s.bare = a * (1 - up[..., None]) + g * up[..., None]; s.m = [q * up for q in (s.r1, s.r2, s.r3)]; s.full = s.bare * (1 - sum(s.m).clip(0, 1)[..., None]) + a * sum(s.m).clip(0, 1)[..., None]; s.T = [strokes(lambda x, y: .55 * np.abs(x / K - 840) / 800, np.full((H, W), -.62, np.float32), n=9000, L=96, wd=22, jit=.05, seed=740 + i) for i in range(3)]; s.T = [T - T.min() for T in s.T]; s.hd = sum(blob(x, y, 46, 60) * math.sin(i * 1.7) for i, (x, y) in enumerate(s.R1 + s.R2 + s.R3)); s.hc = sum(blob(x, y, 46, 60) * math.cos(i * 1.7) for i, (x, y) in enumerate(s.R1 + s.R2 + s.R3)); s.fh = [blob(x, y, 70, 80) for x, y in ((280, 440), (525, 510), (815, 430), (1048, 480), (1265, 555), (1457, 600))]; s.any = sum(s.m).clip(0, 1); s.d = dist(840, 620, 1.5, 1.); s.n = noise(745, 40)
    def breathe(s, a, t): return bend(a, 1.5 * (s.hd * math.sin(t * .9) + s.hc * math.cos(t * .9)) * s.any, sum(1.2 * m * math.sin(t * 1.3 + i) for i, m in enumerate(s.fh)) * s.fam + 1.2 * (s.hd * math.cos(t * 1.1) + s.hc * math.sin(t * 1.1)) * s.any)
    def __call__(s, t):
        u = t - at(74, 0); a = s.bare; full = s.full * (1 + .30 * s.any)[..., None]
        for m, T, w in zip(s.m, s.T, (1.40, 2.35, 3.05)): k = (sm(u - w - T, .04, .16) * m)[..., None]; a = a * (1 - k) + full * k; a = lay(a, m * sm(u - w - T, 0, .06) * (1 - sm(u - w - T, .06, .30)) * CHALK[..., 0], (190, 176, 162), .34)
        g = ramp(u, 4.2, 5.3); w = sm((200 + 900 * g) * K - s.d + 24 * s.n, 0, 240 * K) * s.any * g; a = a * (1 + w[..., None] * rgb(.62, .34, .12)); return cap(s.breathe(a, t) * (1 + .05 * s.fam * math.sin(t * 2))[..., None])
# ---------------------------------------------------------------- 75. the rite: the smoke takes the shape of the dead
class S75:
    on = at(75, -.12)
    def __init__(s):
        s.a = load('M75'); o = load('M76'); l = blur(o, .6) @ GREY; m = cut(o, [(1368, 92), (1410, 120), (1418, 200), (1400, 245), (1470, 285), (1520, 470), (1505, 552), (1225, 552), (1212, 470), (1260, 285), (1335, 245), (1322, 180), (1330, 115)]); v = m * np.clip(.16 + 1.0 * sm(l, 28, 190), 0, 1); q = .56; F = np.float32([[q, 0, (1201 - q * 1366) * K], [0, q, (338 - q * 552) * K]]); s.old = cv2.warpAffine(v, F, (W, H), flags=cv2.INTER_AREA) * sm(345 * K - yy, 0, 120 * K); s.n = [noise(751, 22), noise(752, 22), noise(753, 30)]; s.f = blob(971, 442, 17, 42) + blob(1436, 452, 17, 42); s.l1, s.l2 = dist(971, 450), dist(1436, 460); s.coin = poly([(1100, 808), (1180, 802), (1184, 834), (1105, 836)], 3); s.hd = blob(560, 200, 100, 110); s.bd = blob(430, 480, 190, 210); s.bell = blob(782, 735, 80, 50)
    def __call__(s, t):
        u = t - at(75, 0); dx, dy = fire(t, s.f, 5); a = bend(s.a, dx, dy + 1.8 * s.hd * math.sin(t * 2.1) + 1.2 * s.bd * math.sin(t * 1.1)) * glow(t, s.l1, 330, 75, 2.) * glow(t, s.l2, 330, 76, 2.); a = a * (1 + .75 * s.coin * pulse(u, 1.7, .25, .7, .8, .2) + .5 * s.bell * pulse(u, 3.0, .08, .1, 1.3, 0))[..., None]; a = np.ascontiguousarray(np.float32(a)); spot(a, 1201, 372, 5, .5 + .3 * math.sin(t * 6), (255, 150, 80)); g = ramp(u, 3.35, 4.75); out = ramp(u, 4.95, 6.0); k = 1 - .55 * g
        a = smokes(a, t, [(1201, 362), (1204, 320), (1198, 262), (1206, 190), (1198, 110), (1204, 20), (1200, -40)], 0., .62 * k * ramp(u, -.1, .8), 1., 10.); a = smokes(a, t * 1.1, [(1201, 362), (1198, 315), (1208, 250), (1196, 170), (1206, 90), (1196, -30)], 2.2, .42 * k * ramp(u, .2, 1.4), 1., 15.)
        if g > 0: w = (1 - g) * 70 + 7 + 70 * out; v = int(t * 46) % H; ol = bend(s.old, w * np.roll(s.n[0], -v, 0), w * np.roll(s.n[1], -v, 0) * .8 + (210 * out ** 1.5 - 60 * (1 - g)) * K); ol = .30 * blur(ol, 20) + .80 * blur(ol, 1.1 + 15 * (1 - g) + 12 * out); a = lay(a, ol * np.clip(.80 + .24 * np.roll(s.n[2], -v, 0), .25, 1.1) * ramp(g, .0, .7) * (1 - .85 * out), (214, 198, 182), .84)
        return cap(a)
# ---------------------------------------------------------------- 76. the wheel without end; one light leaves it
class S76:
    on = at(76, -.12); C = (460, 462); RQ = .9853
    def __init__(s):
        a = load('M76'); cx, cy = s.C; circ = cv2.remap(a, xx, np.float32((cy + (yy / K - cy) / s.RQ) * K), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); r = np.hypot(xx / K - cx, yy / K - cy); pap = sew(a, [(845, 300, 965, 900), (840, 740, 1660, 930)], 84, 76); rim = sm(r, 301, 306) * sm(374 - r, 0, 4); hub = sm(82 - r, 0, 4); L = circ * np.maximum(rim, hub)[..., None]; M = np.maximum(rim, hub)
        sp = poly([(438, 142), (492, 142), (492, 396), (438, 396)], 1.) * (1 - hub) * (1 - rim)
        for k in range(6):                                                                                               # six spokes, like the wheel of rebirths (the picture came with eight)
            F = cv2.getRotationMatrix2D((cx * K, cy * K), 60 * k, 1); m = cv2.warpAffine(sp, F, (W, H)); im = cv2.warpAffine(circ, F, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); L = L * (1 - m[..., None]) + im * m[..., None]; M = np.maximum(M, m)
        s.L = L / np.maximum(M, .02)[..., None]; s.M = M; w = blur(np.float32(np.hypot((xx / K - cx), (yy / K - cy) / 1.015) < 392), 6)[..., None]; x = blur(poly([(925, -5), (1680, -5), (1680, 745), (925, 745)], 2), 12)[..., None]; s.bg = a * (1 - np.maximum(w, x)) + pap * np.maximum(w, x); s.full = a * (1 - w) + pap * w; s.o = dist(1366, 330); s.n = noise(761, 46); s.cl = sm(yy, 480 * K, 540 * K) * sm(xx, 930 * K, 1000 * K); s.p = [.35, 1.55, 2.85, 4.0, 5.15]; s.br = blob(1366, 170, 60, 80); s.fo = [noise(762, 60), noise(763, 60)]
    def th(s, u): return .42 * max(0, u + .2) + .30 * ramp(u, 1.8, 3.4) * max(0, u - 1.8)
    def __call__(s, t):
        u = t - at(76, 0); th = s.th(u); cx, cy = s.C; F = cv2.getRotationMatrix2D((cx * K, cy * K), -math.degrees(th), 1); m = cv2.warpAffine(s.M, F, (W, H), flags=cv2.INTER_LINEAR)[..., None]; l = cv2.warpAffine(s.L, F, (W, H), flags=cv2.INTER_CUBIC); a = s.bg; g = ramp(u, 6.35, 7.25)
        if g > 0: b = 1 - .55 * ramp(u, 7.5, 8.2) * (1 - ramp(u, 8.22, 8.42)) - .55 * ramp(u, 8.5, 8.98) * (1 - ramp(u, 9.0, 9.2)); f = bend(s.full, s.cl * 5 * np.roll(s.fo[0], int(t * 14), 1), 1.4 * s.br * math.sin(t * 1.3) + s.cl * 4 * s.fo[1] * math.sin(t * .8)); k = (sm((60 + 640 * g) * K - s.o + 40 * s.n, 0, 240) * b * (1 + .12 * math.exp(-max(0, u - 7.2) * 2)))[..., None]; a = a + (f - a) * k
        a = a * (1 - m) + l * m; a = np.ascontiguousarray(np.float32(a)); go = (u - 5.25) / 1.35; gl = ramp(u, .1, 1.3)
        for i, p in enumerate(s.p):
            q = p + th; x, y, r, z = cx + 338 * math.sin(q), cy - 338 * math.cos(q), 9., .9
            if i == 0:
                if go > 1.02: continue
                r, z = 9 + 4 * ramp(u, 1.2, 2.0), .9 + .7 * ramp(u, 1.2, 2.0)
                if go > 0: q0 = p + s.th(5.25); P0 = np.float32([cx + 338 * math.sin(q0), cy - 338 * math.cos(q0)]); tg = np.float32([math.cos(q0), math.sin(q0)]); e = go * go * (3 - 2 * go); P3 = np.float32([1366, 300]); P1 = P0 + tg * 300; P2 = np.float32([1180, 620]); x, y = (1 - e) ** 3 * P0 + 3 * (1 - e) ** 2 * e * P1 + 3 * (1 - e) * e * e * P2 + e ** 3 * P3; r, z = 14, 1.7
            j = .86 + .14 * math.sin(t * 7 + 2.1 * i); spot(a, x, y, r, z * gl * j)
        return cap(a)
# ---------------------------------------------------------------- 77. from hand to hand
class S77:
    on = at(77, -.12); F_ = [(417, 583), (808, 581), (1271, 633)]
    def __init__(s):
        a = load('M77'); s.fl = []; b = a
        for x, y in s.F_: f = Flame(b, x, y, 20, 88); b = f.bg; s.fl.append(f.m)
        s.a, s.b = a, b; s.f = [blob(x, y - 30, 18, 44) for x, y in s.F_]; s.d = [dist(x, y - 35) for x, y in s.F_]; s.w = [blob(x, y - 70, 175 if i < 2 else 150, 250 if i < 2 else 210) for i, (x, y) in enumerate(s.F_)]; s.gl = [blob(x, y - 32, 52, 44) * sm((y - 2) * K - yy, 0, 8) for x, y in s.F_]; s.hd = [blob(405, 380, 90, 110), blob(805, 360, 90, 110), blob(1271, 480, 80, 95)]; s.alt = poly([(810, 95), (1170, 95), (1170, 395), (890, 395), (880, 250), (810, 200)], 14)
    def __call__(s, t):
        u = t - at(77, 0); on = [1., ramp(u, 2.75, 3.05), ramp(u, 7.25, 7.6)]; mv = sum(1.5 * h * math.sin(t * 1.2 + i) for i, h in enumerate(s.hd)); D = [fire(t + i, f, 4.5) for i, f in enumerate(s.f)]; m = sum(f * o for f, o in zip(s.fl, on)).clip(0, 1)[..., None]; a = s.b * (1 - m) + s.a * m; a = bend(a, sum(d[0] for d in D), sum(d[1] for d in D) + mv)
        k = Z
        for w, o, f in zip(s.w, on, s.gl): k = k + w * (1 - o); a = a * (1 - .36 * f * (1 - o))[..., None]
        k = np.clip(k, 0, 1)[..., None]; l = (a @ GREY)[..., None]; a = a * (1 - k) + l * rgb(.68, .57, .49) * k
        for i, (d, o) in enumerate(zip(s.d, on)): a = a * (1 + ((flick(t, 77 + i) - 1) * 2.4 * o + .30 * o * (pulse(u, (9, 2.85, 7.35)[i], .2, .15, .8, 0))) * np.exp(-(d / (260 * K)) ** 2))[..., None]
        a = a * (1 + .62 * s.alt * pulse(u, 3.7, .5, 1.3, 1.2, .35))[..., None]; a = np.ascontiguousarray(np.float32(a))
        for w0, w1, p, q in ((1.75, 2.85, (417, 535), (808, 535)), (6.25, 7.35, (808, 535), (1271, 590))):
            e = (u - w0) / (w1 - w0)
            if 0 < e < 1: e = e * e * (3 - 2 * e); spot(a, p[0] + (q[0] - p[0]) * e, p[1] + (q[1] - p[1]) * e - 90 * math.sin(math.pi * e), 10, 1.5 * min(1, 8 * e * (1 - e) + .3))
        return cap(a)
# ---------------------------------------------------------------- 78. too poor to pay: the rows are wiped away, the farthest first
class S78(S74):
    on = at(78, -.12)
    def __call__(s, t):
        u = t - at(78, 0); a = s.full * (1 + .30 * s.any)[..., None]
        for m, T, w in zip(s.m[::-1], s.T[::-1], (1.45, 2.2, 2.95)): a = wipe(a, s.bare, m, T, u - w); e = m * sm(u - w - T, -.05, .02) * (1 - sm(u - w - T, .04, .24)); a = lay(a, e * CHALK[..., 0], (196, 180, 164), .34)
        return cap(s.breathe(a, t))
# ---------------------------------------------------------------- 79. one ceremony more, one child less
class S79:
    on = at(79, -.12); X = (361, 417, 471, 526, 581, 638, 694, 747, 801, 853)
    def __init__(s):
        a = load('M79'); s.a = a; z = [poly([(x - 12, 265), (x - 13, 246), (x - 4, 228), (x + 4, 228), (x + 13, 246), (x + 12, 265)], 2.5) for x in s.X]; s.z = z; al = np.maximum.reduce(z); hole = blur(cv2.dilate(al, np.ones((9, 9), np.uint8)), 2) * sm(266 * K - yy, 0, 5); s.bare = mend(a, hole, shift(a, 0, -66), s=5, near=poly([(325, 130), (890, 130), (890, 262), (325, 262)], 3), c=.9, d=5); s.d = [dist(x, 262) for x in s.X]; s.al = blob(600, 330, 420, 250) * sm(905 * K - xx + .0 * yy, -60 * K, 160 * K); s.f = al; w = blob(1400, 700, 290, 190); q = sm(a[..., 0] - a[..., 2], 20, 90); s.fl = Flame(a, 1549, 652, 18, 72); s.w = np.clip(w * 1.35, 0, 1); s.ld = dist(1549, 640); s.hd = blob(527, 490, 60, 70) + blob(733, 530, 60, 70)
    def __call__(s, t):
        u = t - at(79, 0); on = [1. if i in (4, 5) else ramp(u, w, w + .16) for i, w in zip(range(10), (3.55, 3.20, 2.85, 2.45, 0, 0, 2.60, 3.02, 3.38, 3.72))]; n = sum(on) / 10; out = ramp(u, 5.28, 5.5); g = 1 - out; bl = s.fl(max(.02, g * (1 - .3 * pulse(u, 5.05, .08, .03, .1, 0)))) if u > 5 else s.a; m = np.clip(sum(z * (1 - o) for z, o in zip(s.z, on)), 0, 1); m = np.clip(blur(cv2.dilate(m, np.ones((7, 7), np.uint8)), 1.5), 0, 1)[..., None] if n < .999 else 0.
        dx, dy = fire(t, s.f + blob(1549, 625, 14, 34) * g, 3.6); a = bl * (1 - m) + s.bare * m; a = bend(a, dx, dy + 1.1 * s.hd * math.sin(t * 1.2)); a = a * (1 - s.al * .42 * (1 - n))[..., None]; fr = sum(np.exp(-(d / 90) ** 2) * .55 * pulse(u, w, .12, .05, .6, 0) for d, w in zip(s.d, (3.55, 3.20, 2.85, 2.45, 99, 99, 2.60, 3.02, 3.38, 3.72))); a = a * (1 + fr + (flick(t, 79) - 1) * 1.6 * s.al)[..., None]
        k = (s.w * out)[..., None]; l = (a @ GREY)[..., None]; a = a * (1 - k) + l * rgb(.80, .68, .58) * k; a = a * (1 + (flick(t, 80) - 1) * 2.4 * g * np.exp(-(s.ld / (230 * K)) ** 2))[..., None]; return cap(smoke(a, t, at(79, 5.42), 1549, 640, .8))
# ---------------------------------------------------------------- 80. a long row of the dead, a short row of children
class S80:
    on = at(80, -.12); PX = [(484, 666), (1006, 1190)]
    def __init__(s):
        a = load('M80'); s.a = a; s.m = []; f = a
        for x0, x1 in s.PX: m = poly([(x0 - 6, 760), (x0 + 8, 690), (x1 + 2, 690), (x1 + 24, 760), (x1 + 26, 800), (x1 + 10, 828), (x0 - 6, 828)], 3.); s.m.append(m); X = xx / K - x0 + 5 if x0 < 800 else 212 - (xx / K - x0); wl = sm(767 * K - yy, -1.5, 1.5); f = mend(f, m * wl, shift(a, 0, -140), s=9, near=sm(yy, 600 * K, 610 * K) * sm(758 * K - yy, 0, 5), d=9, c=.9); src = cv2.remap(a, np.float32(X * K), yy, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); cm = lambda q: blur(np.repeat(q[int(774 * K):int(842 * K)].mean(0)[None], 9, 0), 22)[4]; lc = a[int(774 * K):int(842 * K)].mean(0); l0, l1 = lc[int((x0 - 34) * K):int((x0 - 8) * K)].mean(0), lc[int((x1 + 30) * K):int((x1 + 58) * K)].mean(0); w = np.clip((xx[0] / K - x0 + 10) / (x1 - x0 + 40), 0, 1)[:, None]; g = src / np.maximum(cm(src), 5)[None] * (l0 * (1 - w) + l1 * w)[None]; h = (m * (1 - wl))[..., None]; f = f * (1 - h) + g * h
        s.f = f; s.T = [strokes(lambda x, y, c=(x0 + x1) / 2: .30 + .55 * (x / K - c) / 180, np.full((H, W), -.62, np.float32), n=12000, L=90, wd=20, jit=.04, seed=800 + i) for i, (x0, x1) in enumerate(s.PX)]; s.T = [T - np.percentile(T[m > .5], 1) for T, m in zip(s.T, s.m)]; s.tab = poly([(74, 138), (1595, 138), (1595, 392), (74, 392)], 4) * sm(blur(a, .8) @ GREY, 20, 70); s.lamp = dist(-40, 500); s.sn = [blob((x0 + x1) / 2, 765, 130, 75) for x0, x1 in ((222, 404), (752, 924), (1268, 1446))]
    def __call__(s, t):
        u = t - at(80, 0); a = s.a
        for m, T, w in zip(s.m, s.T, (5.45, 6.15)): a = wipe(a, s.f, m, T, u - w); e = m * sm(u - w - T, -.05, .02) * (1 - sm(u - w - T, .04, .26)); a = lay(a, e * CHALK[..., 0], (226, 186, 142), .42); a = dust(a, u - w - .25, m, 26, int(w * 10), (226, 178, 124), (46, 60), .9, 1.5, .7)
        x = -150 + 2000 * ramp(u, 1.2, 4.6); a = a * (1 + 1.15 * s.tab * np.exp(-((xx / K - x) / 120) ** 2) + .35 * s.tab * sm(x - xx / K, 0, 200))[..., None]; return cap(a * glow(t, s.lamp, 1000, 81, 2.2)) * (1 - ramp(t, END - .95, END - .08))
SC = [S67, S68, S69, S70, S71, S72, S73, S74, S75, S76, S77, S78, S79, S80]; CUTS = [(1100, 540), (484, 560), (800, 500), (965, 830), (870, 640), (415, 500), (855, 400), (1201, 360), (460, 462), (417, 560), (808, 560), (600, 250), (1400, 700)]
if __name__ == '__main__':
    if sys.argv[1:] == ['times']: print({k: round(v, 2) for k, v in A.items()}, round(END, 2), [round(s.on, 2) for s in SC])
    else: run(SC, CUTS, END, 'act8')
