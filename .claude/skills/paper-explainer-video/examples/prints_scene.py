"""Three looks for one painted scene, each brought to life by its own craft:
bois (woodcut: light is carved out of a black block, colour plates pressed on), fusain (charcoal: a lantern uncovers the scene),
gravure (engraving: the lines first, then the colours soak in).   python3 prints.py bois|fusain|gravure [still t t t]"""
import sys, os, math, subprocess, numpy as np, cv2
from multiprocessing import Pool
cv2.setNumThreads(1)
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get('PRINTS_OUT', '/tmp/prints'); os.makedirs(OUT, exist_ok=True)
W, H, FPS, END = 1920, 1080, 30, 16.2
C2, C3 = .9, 6.1                                     # the narration clips start here
MASSIVE, GRANDE, HOMME = C2 + 1.34, C2 + 3.16, C2 + 4.2
ROUGE, BLEUE, CORNES, DENTS, RESS, OGRE = C3 + 3.62, C3 + 3.90, C3 + 4.72, C3 + 5.68, C3 + 7.3, C3 + 8.28
ST = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] in ('bois', 'fusain', 'gravure') else 'bois'
rng = np.random.default_rng(7)
def sm(x, a=0., b=1.): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def rgb(*c): return np.array(c, np.float32)
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
FULL = os.environ.get('FULL', '1') == '1'            # the picture fills the screen (the user's wish); FULL=0 is the first test, with paper margins
TOP = float(os.environ.get('TOP', '.5'))             # which part is kept when a 3:2 picture is cropped to 16:9: 0 its top, 1 its bottom
K = 1920 / 1536 if FULL else 1500 / 1536 if ST != 'fusain' else 1620 / 1536; IW, IH = round(1536 * K), round(1024 * K); X0, Y0 = ((W - IW) // 2, (H - IH) // 2) if not FULL else (0, 0); PH = max(H, IH)
IMG = os.environ.get('PRINTS_IMG', HERE + '/../../../../videos/styles/prints/img')      # bois.png, fusain.png, gravure.png, 1536 x 1024; FULL and TOP below choose the framing
src = cv2.imread(f'{IMG}/{ST}.png')[..., ::-1].astype(np.float32); yy, xx = np.mgrid[0:1024, 0:1536].astype(np.float32)

# ---- the parts of the picture
def poly(p, grow=0, soft=1.2):
    m = np.zeros((1024, 1536), np.uint8); cv2.fillPoly(m, [np.array(p, np.int32)], 255)
    if grow: m = cv2.dilate(m, cv2.getStructuringElement(2, (2 * grow + 1,) * 2))
    return blur(m.astype(np.float32) / 255, soft)
PARTS = dict(
    bois=([(871, 32), (921, 69), (912, 95), (893, 86)], [(979, 5), (1005, 58), (1000, 74), (986, 77), (976, 66)], (936, 178, 956, 201), (995, 157, 1025, 191)),
    fusain=([(871, 29), (921, 74), (914, 95), (893, 84)], [(981, 8), (1006, 58), (1000, 77), (986, 79), (977, 66)], (950, 180, 968, 205), (1003, 167, 1022, 197)),
    gravure=([(880, 31), (930, 72), (922, 97), (900, 88)], [(971, 3), (1001, 60), (998, 77), (984, 79), (972, 68)], (933, 177, 957, 201), (997, 158, 1024, 192)))[ST]
hornL, hornR = poly(PARTS[0], 4), poly(PARTS[1], 4)
def ell(b): x0, y0, x1, y1 = b; return sm(1.25 - ((xx - (x0 + x1) / 2) / ((x1 - x0) / 2 + 2)) ** 2 - ((yy - (y0 + y1) / 2) / ((y1 - y0) / 2 + 2)) ** 2, 0, .25)
tuskL, tuskR = ell(PARTS[2]), ell(PARTS[3])
r, g = src[..., 0], src[..., 1]; hue = (r - g) / np.maximum(r, 1)
CLOTH = poly([(980, 453), (1100, 443), (1180, 424), (1236, 420), (1258, 525), (1222, 552), (1165, 565), (1145, 620), (1118, 750), (1085, 700), (1050, 655), (1005, 605), (985, 570), (936, 565), (968, 470)], 1, 2)
EYES = np.maximum(ell((928, 137, 947, 154)), ell((975, 118, 1012, 138)))
if ST == 'fusain':
    k = ((hue > .30) & (r > 30) & (xx > 820) & (yy < 965) & (yy > 75)).astype(np.uint8); k = cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); body = cv2.morphologyEx(k, cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (25, 25)))
    q, lab, stt, _ = cv2.connectedComponentsWithStats(body); body = np.isin(lab, [i for i in range(1, q) if stt[i, 4] > 1500]); body = cv2.dilate(body.astype(np.uint8), cv2.getStructuringElement(2, (13, 13))).astype(np.float32); body = np.maximum(body, poly([(1040, 88), (1062, 62), (1076, 95), (1070, 140), (1050, 155), (1036, 130)], 2)); body *= 1 - poly([(780, 942), (900, 946), (985, 928), (1003, 905), (1010, 880), (1225, 880), (1238, 955), (1370, 960), (1370, 1023), (780, 1023)], 0); skin = blur(body, 2.5) * sm(blur(hue, 1.6), .10, .24) * (1 - EYES)
else: skin = sm(blur(hue, .7), .27, .42) * (xx > 800) * (r > 45); CLOTH = CLOTH * 0
skin = (skin * (1 - CLOTH)).astype(np.float32); skin *= 1 - np.maximum(poly(PARTS[0]), poly(PARTS[1]))
# the same picture before its horns and tusks: the sky, the hair and the skin are borrowed from the same print
bare = src.copy(); R = lambda dx, dy: np.roll(src, (-dy, -dx), (0, 1))
if ST == 'gravure':
    hL_ = np.where((((xx - 902) * 32 + (yy - 80) * 23) < 0)[..., None], R(-62, 0), R(205, 30)); hR_ = np.where((yy < 17)[..., None], R(-55, 0), R(110, 35))
    for m, f in ((hornL, hL_), (hornR, hR_)): bare = bare * (1 - m[..., None]) + f * m[..., None]
else: hm = np.maximum(hornL, hornR)[..., None]; bare = bare * (1 - hm) + R(-222, 4) * hm
b = PARTS[2]; body = tuskL * sm(src[..., 2], 60, 110) if ST != 'fusain' else tuskL * sm(src[..., 1], 60, 100)
patch = R(65, 105) if ST != 'fusain' else R(-2, -34); bare = bare * (1 - body[..., None]) + patch * body[..., None]
b = PARTS[3]; up = (tuskR * sm(b[1] + (b[3] - b[1]) * .64 - yy, -1.5, 1.5))[..., None]; lo = tuskR[..., None] * (1 - sm(b[1] + (b[3] - b[1]) * .64 - yy, -1.5, 1.5))[..., None]
patch = R(20, 125) if ST != 'fusain' else R(4, -26); bare = bare * (1 - up - lo) + patch * up + rgb(26, 24, 24) * (.5 if ST == 'fusain' else 1) * lo
# recolour the skin
def tint(a, ink, dark, ref):
    k = np.clip((a[..., 0] - dark[0]) / (ref - dark[0]), 0, 1.12)[..., None]; return a * (1 - skin2) + skin2 * (dark + k * (ink - dark))
hue2 = (bare[..., 0] - bare[..., 1]) / np.maximum(bare[..., 0], 1)
skin2 = np.maximum(skin, sm(hue2, .20, .36) * np.maximum(tuskL, tuskR))[..., None]
PALE, BLUE, REF, DARK = dict(bois=(rgb(243, 212, 158), rgb(52, 98, 158), 212, rgb(28, 27, 26)), fusain=(rgb(196, 180, 158), rgb(66, 128, 208), 215, rgb(10, 10, 10)), gravure=(rgb(240, 226, 196), rgb(92, 138, 178), 222, rgb(34, 32, 32)))[ST]
def big(a): return cv2.resize(a.astype(np.float32), (IW, IH), interpolation=cv2.INTER_CUBIC if K > 1 else cv2.INTER_AREA)
red, pale, blue = (bare), tint(bare, PALE, DARK, REF), tint(bare, BLUE, DARK, REF)

# ---- strokes: a map that says when each point is drawn
G_ = blur(src.mean(2), 5); gx, gy = cv2.Sobel(G_, 5, 1, 0), cv2.Sobel(G_, 5, 0, 1); J = [blur(q, 14) for q in (gx * gx, gy * gy, gx * gy)]
ANG = .5 * np.arctan2(2 * J[2], J[0] - J[1]) + np.pi / 2             # along the shapes, as a gouge follows them
def strokes(when, n, L, wd, jit, seed=1):
    q = np.random.default_rng(seed); m = np.full((1024, 1536), 99., np.float32); px, py = q.uniform(0, 1536, n), q.uniform(0, 1024, n); T = when(px, py) + q.normal(0, jit, n)
    for i in np.argsort(-T):
        a = ANG[int(py[i]), int(px[i])] + q.normal(0, .12); l = L * q.uniform(.5, 1.3); dx, dy = math.cos(a) * l / 2, math.sin(a) * l / 2; s = 1 if q.random() < .5 else -1; e = wd * q.uniform(.5, 1.2)
        for u in range(5): # the tool advances: five short pieces, tapered at both ends
            a0, a1 = -1 + .4 * u, -.6 + .4 * u; cv2.line(m, (int(px[i] + s * dx * a0), int(py[i] + s * dy * a0)), (int(px[i] + s * dx * a1), int(py[i] + s * dy * a1)), float(T[i] + .05 * u), max(1, int(e * (1 - .55 * abs(u - 2) / 2))))
    bad = m > 90; m[bad] = blur(np.where(bad, 0, m), 9)[bad] / np.maximum(blur((~bad).astype(np.float32), 9)[bad], .02); return m
def region(px, py, cx, cy, rx, ry): return np.hypot((px - cx) / rx, (py - cy) / ry)
def bg(px, py):
    """When each place appears: moon and sky, then the hills. The giant and the traveller have their own moments."""
    return .45 + 2.7 * np.clip(np.hypot(px - 425, py - 165) / 1300, 0, 1)
def giant(px, py): return MASSIVE - .55 + 1.45 * np.clip(py / 960, 0, 1)
def trav(px, py): return HOMME - .30 + .50 * np.clip((py - 530) / 430, 0, 1)
P_ = dict(bois=(26000, 44, 9, .09, .16), fusain=(22000, 52, 11, .16, .16), gravure=(26000, 40, 9, .12, .14))[ST]
T, To, Tm = [strokes(f, *P_[:4], seed=i) for i, f in enumerate((bg, giant, trav))]; T2 = strokes(lambda x, y: 0 * x, 9000, 60, 14, P_[4], 5)
el = lambda n: cv2.getStructuringElement(2, (n, n))
MO = cv2.morphologyEx((skin > .4).astype(np.uint8), cv2.MORPH_CLOSE, el(61 if ST != 'gravure' else 25)) | (poly([(960, 430), (1245, 405), (1262, 540), (1170, 570), (1120, 750), (1040, 660), (940, 570)], 3) > .5).astype(np.uint8) | (poly([(865, 25), (990, 0), (1100, 0), (1290, 60), (1292, 200), (1150, 180), (1000, 230), (905, 255), (862, 225)], 0) > .5).astype(np.uint8)
MO = cv2.dilate(MO, el(9)); MO[965:] = 0
MM = {'bois': [(320, 600), (378, 536), (460, 556), (470, 600), (488, 588), (504, 588), (532, 962), (512, 966), (495, 700), (462, 740), (450, 830), (466, 958), (400, 964), (312, 954), (322, 838), (262, 826), (285, 690)],
      'fusain': [(340, 592), (408, 527), (488, 550), (490, 600), (545, 580), (585, 580), (600, 735), (535, 735), (505, 690), (505, 825), (475, 880), (476, 978), (400, 980), (300, 952), (318, 850), (285, 830), (310, 690)],
      'gravure': [(338, 598), (402, 534), (470, 562), (474, 604), (498, 578), (514, 578), (534, 976), (514, 978), (500, 740), (480, 770), (480, 880), (476, 976), (326, 974), (328, 880), (268, 830), (290, 690)]}[ST]
MM = poly(MM, 5, 3); T = np.where(MO > 0, To, T).astype(np.float32)
# the landscape behind the traveller, borrowed from the empty path beside him
S1 = {'bois': 268, 'fusain': 330, 'gravure': 262}[ST]; EMPTY = R(S1, 0)
if ST != 'fusain': q = sm(xx, 474, 488)[..., None]; EMPTY = EMPTY * (1 - q) + R(48, 0) * q
if ST == 'fusain': q = sm(xx, 492, 512)[..., None]; EMPTY = EMPTY * (1 - q) + R(165, 0) * q; MM = np.maximum(MM, blob_ := np.exp(-(np.hypot(xx - 558, yy - 665) / 120) ** 4))
EMPTY, MM, Tm = [big_(v) for v in (EMPTY, MM, Tm)] if (big_ := lambda a: cv2.resize(a.astype(np.float32), (IW, IH), interpolation=cv2.INTER_AREA if K < 1 else cv2.INTER_CUBIC)) else 0
T, T2 = big(T), big(blur(T2, 1)); fb = blur(rng.standard_normal((1024, 1536)).astype(np.float32), 26); fb = big(fb / fb.std())
def along(m, p0, p1): d = np.hypot(p1[0] - p0[0], p1[1] - p0[1]); return ((xx - p0[0]) * (p1[0] - p0[0]) + (yy - p0[1]) * (p1[1] - p0[1])) / d ** 2
hL, hR = big(hornL), big(hornR); aL, aR = big(along(0, PARTS[0][3], PARTS[0][0])), big(along(0, PARTS[1][3], PARTS[1][0])); OWN = 1 - big(sm(blur(hue, .6), .28, .44) * (src[..., 0] > 40)); hL, hR = (hL * OWN, hR * OWN) if ST != 'fusain' else (hL, hR); tL, tR = big(tuskL) * OWN, big(tuskR) * OWN
vL, vR = [big((b[3] - yy) / (b[3] - b[1])) for b in PARTS[2:]]
bx, by = big(xx), big(yy); RED, PAL, BLU, SRC = big(red), big(pale), big(blue), big(src); horns = np.maximum(hL, hR)
# the horned head shares the tint of the moment outside horns and tusks; inside them the original picture
dist = np.hypot(bx - 1080, by - 420) / 640 + .05 * fb; lamp = np.hypot(bx - 558, by - 665)

# ---- paper, edges, wind
def paper(c, k): n = blur(rng.standard_normal((PH, W)).astype(np.float32), .9); n2 = blur(rng.standard_normal((PH, W)).astype(np.float32), 40); return rgb(*c) * (1 + k * n / n.std() + .004 * n2 / n2.std())[..., None]
PAP = dict(bois=lambda: paper((243, 222, 182), .016), fusain=lambda: paper((13, 12, 12), .16), gravure=lambda: paper((243, 232, 209), .012))[ST]()
ed = np.minimum(np.minimum(np.arange(IW)[None], IW - 1 - np.arange(IW)[None]), np.minimum(np.arange(IH)[:, None], IH - 1 - np.arange(IH)[:, None])).astype(np.float32)
ex = np.minimum(np.arange(IW), IW - 1 - np.arange(IW))[None].astype(np.float32); en = blur(rng.standard_normal((IH, IW)).astype(np.float32), 5); en /= en.std()
EDGE = sm(ex + 14 * en, 0, 210)[..., None] * sm(ed, 0, 14)[..., None] if ST == 'fusain' else sm(ed + (1.8 if ST == 'bois' else 9) * en, 3, 6 if ST == 'bois' else 18)[..., None]
if FULL: EDGE = np.ones((IH, IW, 1), np.float32)
def blob(x, y, a, b): return np.exp(-((bx - x) / a) ** 2 - ((by - y) / b) ** 2)
WIND = 3.6 * blob(1205, 95, 95, 85) + 2.2 * blob(885, 190, 32, 60) + 2.0 * blob(230, 400, 170, 150) + 1.6 * blob(370, 740, 100, 80) + 2.6 * blob(1455, 880, 60, 60)
gx0, gy0 = np.meshgrid(np.arange(IW, dtype=np.float32), np.arange(IH, dtype=np.float32))
def cloud(a, t):
    """The middle cloud drifts; the sky behind it is the sky just below."""
    if ST == 'gravure': return a
    x0, x1, y0, y1 = [int(v * K) for v in ((385, 770, 330, 425) if ST == 'bois' else (450, 800, 298, 388))]; h = int(100 * K); out = a.copy(); box = a[y0:y1, x0:x1]; back = a[y0 + h:y1 + h, x0:x1]; m = CM; out[y0:y1, x0:x1] = box * (1 - m) + back * m
    d = 3.2 * t * K; M = np.float32([[1, 0, d], [0, 1, 0]]); c = cv2.warpAffine(box * CA, M, (x1 - x0 + 70, y1 - y0)); al = cv2.warpAffine(CA, M, (x1 - x0 + 70, y1 - y0)); al = al[..., None] if al.ndim == 2 else al; z = out[y0:y1, x0:x1 + 70]; w = min(z.shape[1], c.shape[1]); z[:, :w] = z[:, :w] * (1 - al[:, :w]) + c[:, :w]; return out
if ST != 'gravure':
    x0, x1, y0, y1 = [int(v * K) for v in ((385, 770, 330, 425) if ST == 'bois' else (450, 800, 298, 388))]; b_ = SRC[y0:y1, x0:x1].mean(2); u, v = np.meshgrid(np.linspace(0, 1, x1 - x0), np.linspace(0, 1, y1 - y0)); CM = (sm(np.minimum(u, 1 - u), 0, .06) * sm(np.minimum(v, 1 - v), 0, .1))[..., None].astype(np.float32); CA = (sm(b_, 45, 110 if ST == 'bois' else 95)[..., None] * CM).astype(np.float32)
WARM = rgb(1.05, .98, .88)

def frame(t):
    # the skin: bare paper, red on « rouge », blue on « bleue », red again for the ogre
    k1 = sm((t - ROUGE + .04) * 5.0 - T2 * .9 - dist * .55 + .1, 0, .35); k2 = sm((t - BLEUE + .02) * 3.6 - T2 * .9 - dist * .9 + .1, 0, .35); k3 = sm((t - RESS + .1) * 2.0 - T2 * .8 - dist * .95 + .1, 0, .35)
    if t < ROUGE - .3: a = PAL
    else: a = PAL * (1 - k1[..., None]) + RED * k1[..., None]; a = a * (1 - k2[..., None]) + BLU * k2[..., None]; a = a * (1 - k3[..., None]) + RED * k3[..., None]
    if t > CORNES - .2:
        p = 1.35 * sm(t, CORNES - .06, CORNES + .42); m = hL * sm(p - aL - .1 * T2, 0, .12) + hR * sm(p - .08 - aR - .1 * T2, 0, .12); a = a * (1 - m[..., None]) + SRC * m[..., None]
    if t > DENTS - .2:
        p = 1.4 * sm(t, DENTS - .06, DENTS + .30); m = tL * sm(p - vL, 0, .15) + tR * sm(p - .06 - vR, 0, .15); a = a * (1 - m[..., None]) + SRC * m[..., None]
    if t < HOMME + .8: here = (MM * sm(t - Tm, 0, .10))[..., None]; mm = MM[..., None]; a = a * (1 - mm) + EMPTY * (mm - here) + a * here
    a = cloud(a, t)
    ph = t * 2.0; q = np.sin(ph + bx * .021 + by * .013) + .4 * np.sin(1.7 * ph + bx * .05); a = cv2.remap(a.astype(np.float32), gx0 + (WIND * q * .8).astype(np.float32), gy0 + (WIND * .45 * np.cos(ph * .9 + bx * .025)).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    if ST == 'bois':
        ink = rgb(27, 26, 26) * (1 + .03 * en)[..., None]; cut = sm(t - T, 0, .05)[..., None]; a = ink * (1 - cut) + a * cut
        press = EDGE; b = PAP[Y0:Y0 + IH, X0:X0 + IW]; a = b * (1 - press) + a * press
    elif ST == 'fusain':
        fl = 1 + .035 * math.sin(t * 7.1) + .025 * math.sin(t * 11.3 + 1) + .02 * math.sin(t * 17.9 + 2); on = sm(t, HOMME - .06, HOMME + .16); rad = 1500 * sm(t, HOMME - .06, HOMME + 1.15)
        lit = on * sm(rad - lamp + 60 * fb, 0, 260); lum = a.mean(2, keepdims=True); moonlit = lum * rgb(.62, .68, .80) * 1.05; drawn = sm(t - T, 0, .22)[..., None]; dim = moonlit * drawn * (1 - .0 * lit[..., None])
        lant = np.exp(-(lamp / 130) ** 2); dim = dim
        eye = np.maximum(np.exp(-(((bx - 938) / 15) ** 2 + ((by - 145) / 11) ** 2) ** 2), np.exp(-(((bx - 993) / 19) ** 2 + ((by - 128) / 15) ** 2) ** 2)) * sm(t, .75, 1.35); bl = 1 - math.exp(-((t - 1.95) / .07) ** 2); eye = (eye * (bl if t < MASSIVE + .5 else 1))[..., None]
        glow = 1 + (.10 + (fl - 1) * 2.2) * np.exp(-(lamp / 520) ** 2) * on; full = a * glow[..., None]; L = np.maximum(lit, 0)[..., None]
        a = np.maximum(dim * (1 - L) + full * L, 0); a = a * (1 - eye * (1 - L)) + full * 1.35 * eye * (1 - L); a = a + (rgb(255, 150, 60) * (np.exp(-(lamp / 95) ** 2) * .16 * on * fl)[..., None])
        b = PAP[Y0:Y0 + IH, X0:X0 + IW]; a = np.maximum(b, a * EDGE)
    else:
        lum = a.mean(2, keepdims=True); line = sm(lum, 70, 165) ; b = PAP[Y0:Y0 + IH, X0:X0 + IW]; drawn = sm(t - T, 0, .10)[..., None]; plate = b * line + rgb(38, 35, 34) * (1 - line)
        soak = sm((t - T) * 1.15 - .75 - .22 * fb, 0, .7)[..., None]; a = plate * (1 - soak) + a * soak; a = b * (1 - drawn * EDGE) + a * drawn * EDGE
    F = PAP.copy(); F[Y0:Y0 + IH, X0:X0 + IW] = a
    if ST == 'fusain' and t > HOMME: # sparks of dust in the lantern's light
        ov = np.zeros((PH, W), np.float32)
        for i in range(46):
            s = (i * 0.6180339) % 1; life = 3.5 + 3 * s; u = ((t + i * 1.37) % life) / life; x = X0 + K * (560 + 330 * math.sin(i * 2.4) + 26 * math.sin(t * .8 + i)); y = Y0 + K * (800 - 420 * u + 60 * math.cos(i)); d = math.hypot(x - X0 - K * 558, y - Y0 - K * 665); al = math.sin(math.pi * u) * math.exp(-(d / 330) ** 2) * sm(t, HOMME, HOMME + 1)
            cv2.circle(ov, (int(x * 16), int(y * 16)), int((1.3 + 1.3 * s) * 16), float(al), -1, cv2.LINE_AA, 4)
        F += blur(ov, .8)[..., None] * rgb(255, 170, 90) * .75
    if FULL: o = round((IH - H) * TOP); F = F[o:o + H]
    if t > END - .45: F = F * (1 - sm(t, END - .45, END - .02))
    return F.clip(0, 255).astype(np.uint8)
def one(a):
    lo, hi, p = a; q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '16', '-preset', 'fast', '-pix_fmt', 'yuv420p', '-threads', '1', p], stdin=subprocess.PIPE)
    for i in range(lo, hi): q.stdin.write(frame(i / FPS).tobytes())
    q.stdin.close(); q.wait(); return p
if __name__ == '__main__':
    if 'still' in sys.argv:
        ts = [float(x) for x in sys.argv[3:]]
        with Pool(4) as p: fs = p.map(frame, ts)
        s = np.zeros((360 * ((len(ts) + 2) // 3), 1920, 3), np.uint8)
        for i, f in enumerate(fs): s[i // 3 * 360:i // 3 * 360 + 360, i % 3 * 640:i % 3 * 640 + 640] = cv2.resize(f, (640, 360), interpolation=cv2.INTER_AREA)
        cv2.imwrite(f'{OUT}/p_{ST}.png', s[..., ::-1]); sys.exit()
    n = int(END * FPS); k = 12
    with Pool(4) as p: ps = p.map(one, [(n * i // k, n * (i + 1) // k, f'{OUT}/p_{ST}_{i}.mp4') for i in range(k)], 1)
    open(f'{OUT}/p_{ST}.txt', 'w').write(''.join(f"file '{x}'\n" for x in ps)); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{OUT}/p_{ST}.txt', '-i', f'{OUT}/p_{ST}.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-movflags', '+faststart', f'{OUT}/Style_{ST}.mp4'], check=True); [os.remove(x) for x in ps]
