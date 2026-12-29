"""Two details of the act 1 pictures: the shadows of M10 lose their Western hats, the newborns of M11 become the bundle of M01."""
import os, cv2, numpy as np
D = os.path.dirname(os.path.abspath(__file__)) + '/../img/'
rd = lambda n: cv2.imread(D + n + '.png').astype(np.float32); bl = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
def mask(shape, f, soft, up=4):
    h, w = shape[:2]; m = np.zeros((h * up, w * up), np.uint8); f(m, up); return bl(cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, soft)[..., None]
def pol(pts): return lambda m, u: cv2.fillPoly(m, [np.int32(np.float32(pts) * u)], 255)
rng = np.random.default_rng(5)
# ---- M10: points are read on a 4x enlargement of the piece that starts at 610, 380
a = rd('M10'); z = lambda x, y: (610 + x / 4, 380 + y / 4)
WIN = [([(146, 182), (160, 128), (200, 122), (236, 136), (246, 184), (226, 190), (228, 212), (166, 212), (162, 186)], (110, 215, 60, 60), 195, [(150, 86), (130, 335)], (197, 182, 27, 34), (190, 143, 12, 9)),
       ([(512, 190), (526, 150), (540, 136), (622, 140), (634, 204), (606, 208), (600, 215), (526, 215)], (650, 200, 40, 60), 570, [(105, 450, 695, 85), (188, 450, 695, 172)], (567, 205, 36, 44), (556, 153, 14, 11)),
       ([(938, 192), (946, 122), (1050, 118), (1068, 200), (1034, 200), (1030, 215), (950, 215)], (900, 180, 60, 60), 1000, [(155, 850, 1160, 128)], (996, 193, 38, 44), (976, 143, 14, 11))]
for pts, src, vx, hs, head, knot in WIN:
    m = mask(a.shape, pol([z(*p) for p in pts]), .8); sx, sy = z(src[0], src[1]); w, h = 12, 12; piece = a[int(sy):int(sy) + h, int(sx):int(sx) + w]; lum = piece.mean(2); col = np.median(piece[lum > np.median(lum)], 0)
    sil = np.median(a[int(z(0, 0)[1]) + 85:int(z(0, 0)[1]) + 105, int(z(head[0], 0)[0]) - 5:int(z(head[0], 0)[0]) + 6].reshape(-1, 3), 0); gr = bl(rng.standard_normal(a.shape[:2]).astype(np.float32), .8)[..., None]; a = a * (1 - m) + col * (1 + .10 * gr) * m
    def lines(q, u):
        cv2.line(q, tuple(int(v * u) for v in z(vx, 90)), tuple(int(v * u) for v in z(vx, head[1])), 255, u)
    a = a * (1 - .6 * m * mask(a.shape, lines, .4))
    def body(q, u):
        for x, y, rx, ry in (head, knot): c = z(x, y); cv2.ellipse(q, (int(c[0] * u), int(c[1] * u)), (int(rx / 4 * u), int(ry / 4 * u)), 0, 0, 360, 255, -1)
        c = z(knot[0] + 3, knot[1] + 12); cv2.circle(q, (int(c[0] * u), int(c[1] * u)), int(1.6 * u), 255, -1)
    k = mask(a.shape, body, .5); a = a * (1 - k) + sil * (1 + .22 * gr) * k
cv2.imwrite(D + 'M10r.png', a.clip(0, 255).astype(np.uint8))
# ---- M11
s = rd('M01'); g = np.exp(-((np.mgrid[0:s.shape[0], 0:s.shape[1]][1] - 882) / 17.) ** 2 - ((np.mgrid[0:s.shape[0], 0:s.shape[1]][0] - 741) / 19.) ** 2); red = np.clip(((s[..., 2] - s[..., 1]) / np.maximum(s[..., 2], 1) - .34) / .10, 0, 1); m = (np.clip(g * 1.6, 0, 1) * bl(red.astype(np.float32), 1.2))[..., None]
s = s * (1 - m) + s.mean(2, keepdims=True) * np.float32([.60, .92, 1.34]) * .95 * m; cv2.imwrite(D + 'M01r.png', s.clip(0, 255).astype(np.uint8))     # the red patch in the cloth's fold becomes cloth
b = rd('M11'); H, W = b.shape[:2]; o = b.copy()
def take(area, dx, dy, soft=5): global o; m = mask(b.shape, pol(area), soft); o = o * (1 - m) + cv2.warpAffine(b, np.float32([[1, 0, -dx], [0, 1, -dy]]), (W, H), borderMode=cv2.BORDER_REFLECT) * m
for cx in (718, 954):                                                   # the quilt, then the floor behind it, close over what goes away
    take([(cx - 102, 600), (cx + 102, 600), (cx + 102, 696), (cx - 102, 696)], 0, 70, 7)
    take([(cx - 98, 562), (cx + 98, 562), (cx + 98, 606), (cx - 98, 606)], 0, 130, 4)
    take([(cx - 88, 518), (cx + 88, 518), (cx + 88, 566), (cx - 88, 566)], 0, -34 if cx < 800 else -34, 3)
e = mask(b.shape, lambda m, u: cv2.polylines(m, [np.int32([[x * u, (566 + 3 * np.sin(x * .05) + 2 * np.sin(x * .13)) * u] for x in range(618, 1056, 4)])], False, 255, 4 * u), .8); o = o * (1 - .85 * e)
B = np.float32([(668, 795), (672, 776), (690, 757), (730, 740), (790, 731), (838, 722), (872, 716), (903, 722), (926, 741), (941, 765), (947, 788), (944, 806), (925, 815), (880, 819), (810, 823), (720, 823), (685, 818), (671, 808)])
x0, y0, x1, y1 = 650, 700, 965, 840; cut = s[y0:y1, x0:x1]; m = mask(cut.shape, pol(B - (x0, y0)), 1.0); f = .90; h, w = int(cut.shape[0] * f), int(cut.shape[1] * f)
c1, m1 = [cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA) for q in (cut, m)]
for cx, flip in ((703, False), (973, True)):
    c, q = (c1[:, ::-1], m1[:, ::-1]) if flip else (c1, m1); X, Y = int(cx - w / 2), 585; sh = np.zeros((H, W), np.float32); sh[Y:Y + h, X:X + w] = q; sh = bl(np.roll(sh, 7, 0), 9)[..., None]; o = o * (1 - .72 * sh); r = o[Y:Y + h, X:X + w]; q = q[..., None]; r[:] = r * (1 - q) + c * 1.12 * q
cv2.imwrite(D + 'M11r.png', o.clip(0, 255).astype(np.uint8))
