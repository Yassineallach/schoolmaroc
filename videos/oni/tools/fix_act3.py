"""Act 3's paintings made ready for the film, from the user's images (kept as CODE.orig.png):
G25 its face first in blue; G32b only the face changes; G34b the ogre's shadow set on G34's wall (the two images had
the man at two sizes); G35 no footprints ahead of him; G37 without its smoke; G40 opens as G36; G41 one stray creature
without a torch removed, and the same mountain with its torches out.     python3 tools/fix_act3.py"""
import os
import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

S = 'assets/aquarelle/src/'
rng = np.random.default_rng(3)


def rd(c):
    p = S + c + '.orig.png'
    if not os.path.exists(p):
        Image.open(S + c + '.png').convert('RGB').save(p)
    return np.asarray(Image.open(p).convert('RGB')).astype(np.float32)


def wr(c, a):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(S + c + '.png')


def soft(shape, pts, r):
    m = np.zeros(shape[:2], np.uint8); cv2.fillPoly(m, [np.int32(pts)], 255)
    return ndi.gaussian_filter(m.astype(np.float32) / 255, r)[..., None]


def lum(a):
    return a @ np.array([0.299, 0.587, 0.114], np.float32)


def g25():
    a = rd('G25'); wr('G25b', a)
    red = soft(a.shape, [(985, 165), (1050, 130), (1120, 118), (1200, 150), (1215, 215), (1205, 290), (1172, 330), (1160, 385), (1115, 418), (1080, 436), (1020, 432),
                         (965, 402), (925, 350), (925, 280), (945, 215)], 4)
    # the body's own blue at the same lightness: a ramp read from the painting
    L = lum(a); blue = a[..., 2] > a[..., 0] + 5
    lv = np.arange(0, 256, 8); cols = np.array([np.median(a[blue & (np.abs(L - v) < 6)], 0) if (blue & (np.abs(L - v) < 6)).sum() > 50 else [np.nan] * 3 for v in lv])
    ok = ~np.isnan(cols[:, 0])
    v = np.clip(L + 8, 0, 255)
    b = np.stack([np.interp(v, lv[ok], cols[ok, c]) for c in range(3)], -1)
    wr('G25', a * (1 - red) + b * red)


def g32():
    a, b = rd('G32'), rd('G32b')
    m = soft(a.shape, [(470, 330), (505, 200), (590, 80), (690, 22), (768, 14), (860, 24), (960, 90), (1035, 210), (1062, 330), (1008, 345), (1022, 450),
                       (975, 500), (985, 560), (975, 640), (1000, 690), (930, 770), (900, 850), (640, 850), (600, 760), (545, 690), (560, 640), (560, 560), (570, 500), (522, 450), (520, 345)], 5)
    wr('G32', a); wr('G32b', a * (1 - m) + b * m)


def ramp(a):
    L = lum(a); blue = a[..., 2] > a[..., 0] + 5; lv = np.arange(40, 256, 6)
    n = [blue & (np.abs(L - v) < 4) for v in lv]
    ok = [k for k in range(len(lv)) if n[k].sum() > 200]
    return lv[ok], np.array([np.median(a[n[k]], 0) for k in ok])


def g34():
    a, b = rd('G34'), rd('G34b')
    red = np.clip(ndi.gaussian_filter(((a[..., 0] - a[..., 2]) > -25).astype(np.float32) * (lum(a) < 215), 2) * 2, 0, 1)[..., None]
    (la, ca), (lb, cb) = ramp(a), ramp(rd('G33'))                      # the first image came out violet: the film's blue
    L = lum(a); d = np.stack([np.interp(L, lb, cb[:, c]) - np.interp(L, la, ca[:, c]) for c in range(3)], -1)
    a = a + d * (1 - red) * np.clip((250 - L) / 12, 0, 1)[..., None]
    k = 903 / 863; M = np.float32([[k, 0, -20], [0, k, 0]])
    B = cv2.warpAffine(b, M, (1536, 1024), flags=cv2.INTER_LANCZOS4, borderValue=(255, 255, 255))
    # the wall and the ogre, right of the man; G34 keeps the man, the lamp and the picture's edges
    dk = ndi.binary_opening((ndi.gaussian_filter(lum(B), 2) < 165) & (np.mgrid[:1024, :1536][1] > 556) & (np.mgrid[:1024, :1536][1] < 1385), iterations=6)
    lab, n = ndi.label(dk); dk = lab == 1 + np.argmax(ndi.sum(dk, lab, range(1, n + 1)))
    dk[285:905, 520:775] = True                                    # and all of the first, human shadow
    m = ndi.binary_dilation(dk, iterations=16).astype(np.float32); m[901:] = 0
    man = np.zeros_like(m)
    cv2.fillPoly(man, [np.int32([(200, 1024), (200, 290), (330, 285), (440, 290), (485, 380), (478, 430), (520, 520), (552, 630), (556, 770), (525, 790), (530, 900), (532, 980)])], 1)
    lo = lambda x: ndi.gaussian_filter(x, (60, 60, 0))
    wall = (lum(B) > 178) & (lum(a) > 178)                             # bring the second wall to the first one's tone
    diff = np.stack([ndi.gaussian_filter((a - B)[..., c] * wall, 70) for c in range(3)], -1) / np.maximum(ndi.gaussian_filter(wall.astype(np.float32), 70), 0.02)[..., None]
    light = np.clip((lum(B) - 140) / 60, 0, 1)[..., None]
    B = B + np.clip(diff, -30, 30) * light
    B[770:903, 524:574] = a[770:903, 1056:1106]                        # clean wall beside his robe
    m = ndi.gaussian_filter(m, 5) * (1 - ndi.gaussian_filter(man, 1.5))
    m = m[..., None]
    wr('G34', a); wr('G34b', a * (1 - m) + B * m)


def g35():
    a = rd('G35')
    z = soft(a.shape, [(1210, 416), (1222, 386), (1290, 364), (1390, 328), (1482, 285), (1490, 308), (1400, 354), (1300, 394)], 1)[..., 0] > 0.5
    L = ndi.gaussian_filter(lum(a), 1)
    close = ndi.grey_closing(L, footprint=np.hypot(*np.mgrid[-13:14, -13:14]) <= 13)
    foot = z & ndi.binary_dilation(L < close - 3, iterations=5)
    f = cv2.inpaint(a.astype(np.uint8), foot.astype(np.uint8), 7, cv2.INPAINT_TELEA).astype(np.float32)
    tone = np.median(a[430:520, 1150:1320].reshape(-1, 3), 0)                 # the snow just below the path
    n = ndi.gaussian_filter(rng.normal(0, 1, foot.shape), 1.2); n = n / n.std() * 2.5 + 9 * ndi.gaussian_filter(rng.normal(0, 1, foot.shape), 9) * 9
    f = 0.4 * ndi.gaussian_filter(f, (4, 4, 0)) + 0.6 * tone + n[..., None] * np.float32([1.5, 0.7, 0.1])
    m = ndi.gaussian_filter(foot.astype(np.float32), 1.5)[..., None]
    wr('G35', a * (1 - m) + f * m)


def fill(a, mask, r=9, box=(250, 420, 1250, 1400)):
    """Paint over a masked shape with the paint around it, and the watercolour's grain."""
    u = np.clip(a, 0, 255).astype(np.uint8)
    f = cv2.inpaint(u, (mask > 0.02).astype(np.uint8), r, cv2.INPAINT_TELEA).astype(np.float32)
    f = np.where(mask[..., None] > 0.02, ndi.gaussian_filter(f, (4, 4, 0)), f)
    tex = a[box[0]:box[1], box[2]:box[3]]; tex = tex - ndi.gaussian_filter(tex, (7, 7, 0))
    q = np.concatenate([np.concatenate([tex, tex[:, ::-1]], 1), np.concatenate([tex[::-1], tex[::-1, ::-1]], 1)], 0)
    t = np.tile(q, (8, 8, 1))[:a.shape[0], :a.shape[1]]
    m = ndi.gaussian_filter((mask > 0.02).astype(np.float32), 1.5)[..., None]
    return a * (1 - m) + (f + 0.8 * t) * m


# the ribbon of smoke, from the top of the picture down to the bowl: x, y, half its width
SMOKE = [(938, 8, 17), (938, 45, 18), (960, 68, 16), (1000, 78, 16), (1045, 88, 18), (1064, 105, 21), (1045, 130, 16), (1005, 150, 14), (960, 170, 17), (936, 195, 23),
         (940, 225, 23), (975, 243, 18), (1040, 240, 20), (1100, 245, 20), (1145, 262, 23), (1167, 285, 24), (1150, 312, 21), (1120, 328, 18), (1095, 337, 13), (1055, 338, 14),
         (1010, 337, 16), (970, 352, 16), (930, 365, 18), (895, 385, 22), (882, 410, 24), (895, 440, 22), (940, 455, 17), (975, 475, 21), (983, 495, 20), (965, 518, 18),
         (925, 535, 15), (870, 553, 15), (820, 570, 17), (787, 595, 24), (788, 615, 24), (805, 635, 23), (815, 655, 21), (797, 675, 24), (795, 694, 26)]
HAND = [[(957, 335), (960, 314), (985, 309), (1005, 313), (1040, 350), (1064, 376), (1050, 400), (1030, 385), (1000, 350), (985, 342)],
        [(1032, 312), (1042, 284), (1062, 279), (1080, 284), (1098, 320), (1097, 345), (1090, 380), (1055, 372), (1064, 350), (1064, 330), (1056, 308)]]


def g37():
    a = rd('G37'); wr('G37b', a)
    m, hand = np.zeros(a.shape[:2], np.uint8), np.zeros(a.shape[:2], np.uint8)
    for (x0, y0, r0), (x1, y1, r1) in zip(SMOKE, SMOKE[1:]):
        for q in np.linspace(0, 1, 30):
            cv2.circle(m, (round(x0 + (x1 - x0) * q), round(y0 + (y1 - y0) * q)), round(r0 + (r1 - r0) * q), 1, -1)
    cv2.fillPoly(hand, [np.int32(h) for h in HAND], 1)
    w = (m > 0) & (hand == 0) & (np.arange(1024)[:, None] < 698)
    top = a.copy(); top[:26, 890:990] = a[:26, 1080:1180]; a = top      # the picture's torn edge, without the smoke
    w[:22] = False
    wr('G37', fill(a, w.astype(np.float32)))


TORCH = [(235, 812), (392, 834), (556, 776), (675, 747), (374, 692), (514, 666), (709, 578), (826, 557), (537, 482), (684, 422), (858, 440), (784, 350), (884, 322), (1003, 237)]


def g41():
    a = rd('G41').copy()
    # the creature with a long neck and no torch, and the halo round its head
    m = np.zeros(a.shape[:2], np.float32)
    cv2.fillPoly(m, [np.int32([(918, 372), (906, 362), (928, 325), (936, 300), (936, 262), (950, 252), (966, 262), (964, 280), (952, 284), (953, 330), (950, 350), (955, 364), (945, 372)])], 1)
    m = ndi.binary_dilation(m > 0, iterations=3).astype(np.float32)
    halo = np.hypot(np.mgrid[:1024, :1536][1] - 938, np.mgrid[:1024, :1536][0] - 262) < 36
    n = m.copy(); n[halo] = 1; n[322:] = 0
    a = fill(a, n, 5, (630, 740, 880, 1010))
    src = np.roll(a, (13, -52), (0, 1)); m[:318] = 0
    f = ndi.gaussian_filter(m, 2)[..., None]
    a = a * (1 - f) + src * f
    Y, X = np.mgrid[:1024, :1536].astype(np.float32)
    dark = a.copy()
    tone = np.median(a[630:770, 870:1010].reshape(-1, 3), 0)
    tex = a[630:770, 870:1010]; tex = tex - ndi.gaussian_filter(tex, (12, 12, 0))
    def out(x, y, r, dark, clip=None):
        d = np.hypot(X - x, (Y - y) * 0.9); w = np.clip((r - d) / (r * 0.45), 0, 1); w = w * w * (3 - 2 * w)
        t = np.zeros_like(a); y0, x0 = max(0, int(y) - 70), max(0, int(x) - 70); h, ww = min(140, 1024 - y0), min(140, 1536 - x0); t[y0:y0 + h, x0:x0 + ww] = tex[:h, :ww]
        return dark * (1 - w[..., None]) + np.minimum(dark, tone + t) * w[..., None]
    for x, y in TORCH + [(932, 268), (906, 325), (1019, 219)]:
        dark = out(x, y, 62, dark)
    wr('G41b', a); wr('G41', dark)


def g38():
    a = rd('G38'); wr('G38b', a)
    m = np.zeros(a.shape[:2], np.uint8)
    cv2.fillPoly(m, [np.int32([(745, 100), (800, 40), (850, 0), (1140, 0), (1168, 330), (1135, 335), (1100, 240), (1040, 262), (1000, 215), (985, 240), (1025, 320), (1020, 400), (985, 420), (960, 470),
                               (905, 482), (925, 400), (880, 330), (860, 380), (800, 425), (775, 420), (800, 340), (740, 330), (705, 410), (660, 410), (655, 330), (590, 350), (570, 395), (545, 380), (525, 370),
                               (520, 460), (490, 440), (465, 380), (480, 330), (530, 290), (530, 240), (590, 180), (660, 170), (720, 160)])], 1)
    w = ndi.binary_dilation(m > 0, iterations=6)
    # the night between the trees: the surrounding paint carried in smoothly (membrane), then the grain
    k = 8; sm = cv2.resize(a, None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA); wm = cv2.resize(w.astype(np.float32), None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA) > 0
    wm = ndi.binary_dilation(wm, iterations=1); wm[:3] = False
    sm[:4][np.broadcast_to(np.arange(192) > 60, (4, 192)) & np.broadcast_to(np.arange(192) < 152, (4, 192))] = np.median(a[60:160, 580:700].reshape(-1, 3), 0)
    f = sm.copy(); f[wm] = f[~wm].mean(0)
    for _ in range(3000):
        g = (np.roll(f, 1, 0) + np.roll(f, -1, 0) + np.roll(f, 1, 1) + np.roll(f, -1, 1)) / 4
        f[wm] = g[wm]
    f = cv2.resize(f, (1536, 1024), interpolation=cv2.INTER_CUBIC)
    tex = a[70:150, 580:680]; tex = tex - ndi.gaussian_filter(tex, (9, 9, 0))
    q = np.concatenate([np.concatenate([tex, tex[:, ::-1]], 1), np.concatenate([tex[::-1], tex[::-1, ::-1]], 1)], 0)
    m = ndi.gaussian_filter(w.astype(np.float32), 3)[..., None]; m[:24] = 0
    top = a.copy(); top[:30, 800:1160] = np.concatenate([a[:30, 620:800], a[:30, 620:800][:, ::-1]], 1)
    wr('G38', top * (1 - m) + (f + np.tile(q, (8, 9, 1))[:1024, :1536]) * m)


def g40():
    b = rd('G40'); wr('G40b', b); wr('G40', np.asarray(Image.open(S + 'G36.png').convert('RGB')).astype(np.float32))


if __name__ == '__main__':
    for f in (g25, g32, g34, g35, g37, g38, g40, g41): f()
