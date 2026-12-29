"""M13: serious mouths instead of smiles, and the grandmother (from M01, turned round) beside the mother. Writes img/M13r.png (and img/M13g.png, her mask)."""
import cv2, numpy as np
a = cv2.imread('img/M13.png'); h, w = a.shape[:2]; rng = np.random.default_rng(4)
def mouth(hide, lines, th=2.6):
    """hide: zones where the old mouth is wiped; lines: the new mouth, as curves."""
    global a
    m = np.zeros((h, w), np.uint8)
    for x0, y0, x1, y1, r in hide: cv2.line(m, (x0, y0), (x1, y1), 255, r, cv2.LINE_AA)
    m = (m > 60).astype(np.uint8) * 255; ok = ((a[..., 2] > 125) & (cv2.dilate(m, np.ones((5, 5), np.uint8)) == 0)).astype(np.float32); f = cv2.GaussianBlur(a * ok[..., None], (0, 0), 7) / np.maximum(cv2.GaussianBlur(ok, (0, 0), 7), 1e-3)[..., None]; g = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 1.3); g /= g.std(); s = cv2.GaussianBlur((m / 255.).astype(np.float32), (0, 0), 1.)[..., None]
    f = f * (1 + .045 * g[..., None] * s); a = np.clip(a * (1 - s) + f * s, 0, 255); o = np.zeros((h * 4, w * 4), np.uint8)
    for p, k in lines:
        p = np.float32(p); t = np.linspace(0, 1, 24)[:, None]; q = (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t ** 2 * p[2]
        for i in range(23): cv2.line(o, tuple(int(v * 4) for v in q[i]), tuple(int(v * 4) for v in q[i + 1]), 255, max(2, int(4 * th * k * (.55 + .45 * np.sin(np.pi * (i + .5) / 23)))), cv2.LINE_AA)
    o = cv2.resize(o, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255 * .93; a = np.clip(a * (1 - o) + np.float32([26, 28, 32]) * o, 0, 255).astype(np.uint8)
mouth([(494, 446, 514, 445, 12), (490, 441, 493, 451, 6)], [([(494, 448), (504, 445), (515, 446)], 1.), ([(501, 456), (507, 456), (512, 456)], .5)])                       # the grandfather
mouth([(715, 471, 740, 479, 8)], [([(717, 476), (728, 475), (740, 480)], 1.)])                                                              # the father
mouth([(976, 508, 993, 502, 8)], [([(977, 507), (985, 505), (993, 507)], .95)], 2.3)                                                       # the mother
mouth([(801, 277, 816, 276, 12)], [([(801, 279), (808, 276), (816, 278)], .95), ([(805, 284), (808, 284), (811, 284)], .5)], 2.3)                               # the young man
mouth([(958, 275, 970, 273, 9)], [([(957, 277), (962, 275), (969, 276)], .9)], 2.1)                                                         # the young woman
mouth([(547, 243, 556, 240, 9), (538, 250, 547, 238, 8)], [([(546, 242), (550, 240), (556, 242)], .9)], 2.1)                                                          # the uncle
mouth([(1111, 234, 1124, 234, 6)], [([(1112, 235), (1117, 234), (1123, 235)], .8)], 1.8); mouth([(735, 222, 747, 222, 6)], [([(736, 223), (741, 222), (746, 223)], .8)], 1.8)
b = cv2.imread('img/M01r.png'); b = cv2.resize(b, (w, h)) if b.shape[1] != w else b
P = np.float32([(586, 297), (612, 292), (640, 300), (650, 318), (672, 326), (692, 345), (697, 385), (695, 415), (680, 445), (662, 472), (682, 478), (694, 510), (706, 560), (722, 592), (736, 640), (742, 672), (746, 700), (735, 722), (700, 745), (668, 772), (600, 780), (500, 772), (476, 752), (470, 700), (440, 682), (420, 630), (414, 596), (424, 556), (434, 505), (448, 458), (480, 422), (530, 398), (545, 392), (538, 372), (556, 342), (570, 322)])
k = .90; cx, dx, dy = 580, 1375, 372 - 292 * k; M = np.float32([[-k, 0, dx + k * cx], [0, k, dy]]); m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [P.astype(np.int32)], 255); m = cv2.GaussianBlur(m, (0, 0), 1.6); g = cv2.warpAffine(b, M, (w, h), flags=cv2.INTER_AREA).astype(np.float32); m = cv2.warpAffine(m, M, (w, h)).astype(np.float32) / 255
g = np.clip(16 + (g - 16) * 1.22, 0, 255); s = np.zeros((h, w), np.float32); cv2.ellipse(s, (1375, 795), (165, 16), 0, 0, 360, .55, -1); s = cv2.GaussianBlur(s, (0, 0), 7) * (1 - m)             # what she covers of the floor
mum = np.zeros((h, w), np.uint8); cv2.fillPoly(mum, [np.int32([(1040, 440), (1090, 448), (1150, 505), (1180, 580), (1200, 660), (1206, 740), (1238, 810), (1236, 838), (1210, 860), (1040, 880)])], 255); keep = 1 - cv2.GaussianBlur(mum, (0, 0), 1.2).astype(np.float32) / 255
m, s = m * keep, s * keep; clean = a.copy(); a = a * (1 - s[..., None]) + np.float32([18, 18, 20]) * s[..., None]; a = a * (1 - m[..., None]) + g * m[..., None]
cv2.imwrite('img/M13r.png', np.clip(a, 0, 255).astype(np.uint8)); cv2.imwrite('img/M13s.png', clean); cv2.imwrite('img/M13g.png', (np.maximum(m, s * .999) * 255).astype(np.uint8))
