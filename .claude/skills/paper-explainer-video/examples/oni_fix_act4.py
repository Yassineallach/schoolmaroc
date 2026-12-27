"""Act 4's paintings made ready for the film, from the user's images (kept as CODE.orig.png):
G43, G45 the blind's pink tint back to the film's blue; G48 its eight lamps out (G48b); G50/G50b the companion in a plain robe
gets his armour, and only the eyes change; G52 a wooden spade, and the forest dark (G52b); G53 the wall without its face and the
face alone (G53wall, G53face), G54 the tile alone (G54tile); G55 the spirits gone (G55b).     python3 tools/fix_act4.py [g48 ...]"""
import os
import sys
import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.signal import fftconvolve
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fix_act3 import rd, wr, soft, lum, ramp, S

Y, X = np.mgrid[:1024, :1536].astype(np.float32)
rng = np.random.default_rng(4)


def tiles(tex, r=8, gain=1.0):
    """Endless paint grain made from a clean patch: the patch scattered at random (spot noise), so nothing repeats."""
    tex = tex - ndi.gaussian_filter(tex, (r, r, 0))
    h, w = tex.shape[:2]; win = np.outer(np.hanning(h), np.hanning(w))
    n = rng.normal(0, 1, (1024 + h, 1536 + w)).astype(np.float32)
    out = np.stack([fftconvolve(n, tex[..., c] * win, 'same')[h // 2:h // 2 + 1024, w // 2:w // 2 + 1536] for c in range(3)], -1)
    return (out * (tex.std((0, 1)).mean() / out.std((0, 1)).mean()) * gain).astype(np.float32)


def membrane(a, w, k=8, n=3000):
    """The paint around a hole carried smoothly across it."""
    sm = cv2.resize(a, None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA)
    wm = cv2.resize(w.astype(np.float32), None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA) > 0
    f = sm.copy(); f[wm] = f[~wm].mean(0)
    for _ in range(n):
        p = np.pad(f, ((1, 1), (1, 1), (0, 0)), 'edge')
        f[wm] = ((p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4)[wm]
    return cv2.resize(f, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_CUBIC)


def blue(a, box):
    """A warm tint back to the film's own blue, at the same lightness."""
    lv, cols = ramp(a); L = lum(a)
    b = np.stack([np.interp(L, np.append(lv, 255), np.append(cols[:, c], 255)) for c in range(3)], -1)
    x0, y0, x1, y1 = box
    m = ndi.gaussian_filter(((X > x0) & (X < x1) & (Y > y0) & (Y < y1)).astype(np.float32), 3)[..., None]
    w = np.clip((ndi.gaussian_filter(a[..., 0] - a[..., 2], 3) + 45) / 25, 0, 1)[..., None] * m
    return a * (1 - w) + b * w


def g43(): wr('G43', blue(rd('G43'), (860, 240, 1440, 690)))
def g45(): wr('G45', blue(rd('G45'), (1090, 170, 1500, 680)))


LAMP = [(293, 185), (434, 185), (569, 185), (705, 185), (840, 183), (969, 183), (1103, 183), (1251, 186)]


def g48():
    a = rd('G48'); wr('G48', a); b = a.copy()
    tone = np.median(a[90:130, 340:1200].reshape(-1, 3), 0) - 8
    t = tiles(a[60:118, 330:560])
    for x, y in LAMP:
        d = np.hypot(X - x, (Y - y)); w = np.clip((76 - d) / 30, 0, 1); w = (w * w * (3 - 2 * w))[..., None]
        dish = ((np.abs(X - x) < 27) & (Y > y + 18) & (Y < y + 64)).astype(np.float32)           # the iron dish stays, unlit
        dish = ndi.gaussian_filter(dish * (ndi.gaussian_filter(lum(a), 1) < 118), 1.0)[..., None]
        w = w * (1 - dish)
        b = b * (1 - w) + np.minimum(b, tone + t) * w
    wr('G48b', b)


def g50():
    a, b = rd('G50'), rd('G50b')
    src = a[:, ::-1]                                                  # the armoured companion of the right side, mirrored
    # his place: x 1274-1389 on the right, seen in the mirror at 146-261; moved to 222-354
    dx, dy = 86, 4
    M = np.float32([[1, 0, dx], [0, 1, dy]]); s = cv2.warpAffine(src, M, (1536, 1024), borderMode=cv2.BORDER_REPLICATE)
    m = soft(a.shape, [(224, 402), (262, 394), (318, 394), (338, 470), (350, 560), (352, 640), (330, 668), (300, 690), (296, 716), (226, 716), (243, 690), (262, 698), (240, 620), (222, 575), (218, 520), (214, 440)], 1.5)
    f = lambda q: q * (1 - m) + s * m
    e = soft(a.shape, [(585, 470), (760, 500), (960, 465), (975, 560), (930, 612), (800, 590), (740, 590), (620, 612), (575, 560)], 5)
    wr('G50', f(a)); wr('G50b', f(a) * (1 - e) + b * e)


def g52():
    a = rd('G52'); hi = a.copy()
    p = np.int32([(1123, 786), (1158, 784), (1160, 846), (1121, 848)])  # a Heian spade is a plain wooden board
    clean = a.copy(); L = np.zeros((1024, 1536), np.uint8); cv2.fillPoly(L, [np.int32([(1116, 780), (1166, 778), (1168, 836), (1144, 852), (1116, 838)])], 255)
    clean = np.where(L[..., None] > 0, cv2.inpaint(a.astype(np.uint8), L, 6, cv2.INPAINT_TELEA).astype(np.float32), a)
    m = np.zeros((1024, 1536), np.uint8); cv2.fillPoly(m, [p], 255, cv2.LINE_AA)
    ln = np.zeros((1024, 1536), np.uint8); cv2.polylines(ln, [p], True, 255, 2, cv2.LINE_AA)
    for q in (1133, 1146): cv2.line(ln, (q, 792), (q - 1, 840), 90, 1, cv2.LINE_AA)
    m, ln = m[..., None] / 255., ln[..., None] / 255.
    wood = np.float32([128, 184, 238]) + 0.8 * tiles(a[600:700, 1040:1090])
    hi = clean * (1 - m) + wood * m; hi = hi * (1 - ln) + np.float32([28, 88, 168]) * ln
    wr('G52', hi)
    # the torch out: its flame and halo become forest, then night over everything it lit
    w = (np.hypot(X - 572, (Y - 505) / 1.35) < 95) & (Y < 572)
    f = membrane(hi, w) + tiles(hi[120:220, 470:560])
    k = ndi.gaussian_filter(w.astype(np.float32), 9)[..., None]
    n = hi * (1 - k) + f * k
    lit = np.exp(-(np.hypot(X - 640, (Y - 580) * 1.1) / 330) ** 2)[..., None]         # what the torch lit loses the most
    n = n * (1 - 0.4 * lit) + np.minimum(n, np.float32([88, 146, 214])) * 0.4 * lit
    ink = np.clip((250 - lum(n)) / 30, 0, 1)[..., None]
    L = lum(n) * (0.55 - 0.10 * lit[..., 0])                             # the same painting, on a night's scale of blues
    N = np.stack([np.interp(L, [0, 25, 60, 100, 150], c) for c in ([4, 8, 20, 58, 116], [18, 36, 74, 116, 164], [60, 96, 156, 204, 232])], -1)
    wr('G52b', n * (1 - ink) + N * ink)


FACE = [(618, 104), (938, 102), (958, 130), (1010, 150), (1000, 200), (1060, 165), (1085, 215), (1070, 330), (1085, 400), (1078, 470), (1140, 545), (1085, 620), (1040, 715),
        (940, 700), (925, 750), (840, 735), (758, 770), (700, 735), (640, 735), (610, 700), (545, 725), (490, 700), (505, 640), (445, 625), (490, 575), (430, 540), (440, 480), (500, 480), (430, 440), (440, 380), (415, 320),
        (440, 250), (490, 270), (470, 190), (505, 155), (560, 175), (535, 150), (600, 150)]


def g53():
    a = rd('G53'); wr('G53', a)
    m = np.zeros((1024, 1536), np.uint8); cv2.fillPoly(m, [np.int32(FACE)], 1)
    w = ndi.binary_dilation(m > 0, iterations=12) & (Y > 101) & (Y < 772)
    clean = [a[640:740, 1090:1190], a[200:260, 1010:1070], a[600:700, 480:540]]
    tone = np.median(np.concatenate([q.reshape(-1, 3) for q in clean[:1]]), 0)
    cloud = ndi.gaussian_filter(rng.normal(0, 1, (1024, 1536)), 45); cloud = cloud / cloud.std() * 7
    f = 0.25 * membrane(a, w) + 0.75 * tone + cloud[..., None] * np.float32([1.3, 0.8, 0.25]) + tiles(clean[0], 12, 0.7)
    k = ndi.gaussian_filter(w.astype(np.float32), 5)[..., None] * (Y > 101)[..., None]
    wr('G53wall', a * (1 - k) + f * k)
    al = ndi.gaussian_filter(m.astype(np.float32), 2)
    L = ndi.gaussian_filter(lum(a), 1.2)                                # between the flames the plaster does not belong to the face
    core = np.zeros_like(m); cv2.fillPoly(core, [np.int32([(600, 95), (960, 95), (985, 300), (985, 480), (945, 640), (860, 680), (700, 680), (610, 640), (575, 470), (575, 290)])], 1)
    keep = np.clip((172 - L) / 25, 0, 1); keep = np.maximum(keep, ndi.gaussian_filter(core.astype(np.float32), 3))
    Image.fromarray(np.dstack([a, 255 * al * keep]).clip(0, 255).astype(np.uint8), 'RGBA').save(S + 'G53face.png')


TILE = [(690, 34), (712, 44), (728, 75), (752, 50), (772, 38), (795, 48), (815, 75), (838, 36), (856, 34), (868, 90), (905, 105), (922, 130), (945, 145), (940, 190), (975, 215), (940, 250), (950, 290), (935, 325), (890, 345),
        (880, 380), (840, 392), (800, 380), (772, 402), (745, 380), (700, 398), (665, 385), (655, 345), (610, 325), (595, 290), (605, 250), (570, 215), (605, 195), (600, 150), (632, 130), (632, 80), (680, 85)]


def g54():
    a = rd('G54'); wr('G54', a)
    al = soft(a.shape, TILE, 1.5)
    Image.fromarray(np.dstack([a, 255 * al]).clip(0, 255).astype(np.uint8), 'RGBA').save(S + 'G54tile.png')


def quilt(src, H, W, B=64, O=22, tries=400):
    """A new stretch of foliage from pieces of painted foliage (image quilting: each piece is chosen to agree with its
    neighbours and joined along the least visible path)."""
    src = [q for q in src if min(q.shape[:2]) >= B]
    out = np.zeros((H + B, W + B, 3), np.float32)
    def cut(e):                                                       # the cheapest vertical path through an overlap
        c = e.copy()
        for y in range(1, len(c)):
            p = np.pad(c[y - 1], 1, constant_values=1e12); c[y] += np.minimum(np.minimum(p[:-2], p[1:-1]), p[2:])
        x = int(c[-1].argmin()); m = np.zeros_like(e)
        for y in range(len(c) - 1, -1, -1):
            if y < len(c) - 1:
                l = max(0, x - 1); x = l + int(c[y, l:x + 2].argmin())
            m[y, x:] = 1
        return m
    for y in range(0, H, B - O):
        for x in range(0, W, B - O):
            old = out[y:y + B, x:x + B]; best = None
            for _ in range(tries if x or y else 1):
                q = src[rng.integers(len(src))]; v, u = rng.integers(q.shape[0] - B + 1), rng.integers(q.shape[1] - B + 1)
                t = q[v:v + B, u:u + B]; t = t[:, ::-1] if rng.random() < 0.5 else t
                e = ((t - old) ** 2).sum(2); c = (e[:, :O].sum() if x else 0) + (e[:O].sum() if y else 0) + 2e3 * (t.min(2) > 235).sum()
                if best is None or c < best[0]: best = (c, t, e)
            _, t, e = best; m = np.ones((B, B), np.float32)
            if x: m[:, :O] = np.minimum(m[:, :O], cut(e[:, :O]))
            if y: m[:O] = np.minimum(m[:O], cut(e[:O].T).T)
            m = ndi.gaussian_filter(m, 0.7)[..., None]
            if not x: m[:, :2] = 1
            out[y:y + B, x:x + B] = old * (1 - m) + t * m if (x or y) else t
    return out[:H, :W]


GHOST = [[(1035, 512), (1085, 530), (1105, 590), (1085, 640), (1050, 690), (1005, 700), (925, 705), (912, 660), (950, 580), (985, 530)],
         [(1150, 440), (1210, 430), (1290, 490), (1335, 590), (1335, 660), (1290, 740), (1230, 790), (1190, 850), (1140, 880), (1085, 850), (1090, 780), (1150, 700), (1160, 640), (1120, 570), (1100, 510), (1125, 480)],
         [(1375, 470), (1430, 465), (1480, 500), (1490, 590), (1470, 660), (1390, 725), (1345, 715), (1365, 640), (1345, 560), (1345, 530), (1370, 520)]]


def g55():
    a = blue(rd('G55'), (180, 510, 528, 905))
    wr('G55', a)
    m = np.zeros((1024, 1536), np.uint8)
    for g in GHOST: cv2.fillPoly(m, [np.int32(g)], 1)
    w = ndi.binary_dilation(m > 0, iterations=10)
    # the trees go on behind them: leaves quilted from the trees of the film's other paintings, at this evening's tone
    q = quilt([rd('G44')[35:165, 120:470], rd('G44')[60:130, 1215:1470], rd('G45')[325:445, 40:280], rd('G43')[330:500, 40:150], rd('G45')[700:790, 40:180]], 470, 440)
    q = q - ndi.gaussian_filter(q, (40, 40, 0), mode='nearest')
    leaf = np.zeros_like(a); leaf[420:890, 905:1345] = q; leaf[420:890, 1345:1536] = q[:, :191]
    f = np.clip(membrane(a, w), 0, 255)
    tone = np.minimum(0.4 * f + 0.6 * np.float32([98, 162, 228]), 235)
    f = tone + leaf * 0.9
    k = ndi.gaussian_filter(w.astype(np.float32), 6)[..., None]
    wr('G55b', a * (1 - k) + f * k)


if __name__ == '__main__':
    for f in (sys.argv[1:] or ['g43', 'g45', 'g48', 'g50', 'g52', 'g53', 'g54', 'g55']): globals()[f]()
