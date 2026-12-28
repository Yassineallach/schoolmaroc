"""2. Living light: a quarter of a million grains of light that become each image in turn. Nothing is cut: everything transforms."""
import cv2
from PIL import Image
from scipy import ndimage as ndi
from common import *
N = 260000; rng = np.random.default_rng(7); K = W / 1536
def ramp(L, stops): return np.stack([np.interp(L, [s for s, _ in stops], [c[i] for _, c in stops]) for i in range(3)], -1)
BLUE = [(0, (2, 6, 26)), (.3, (12, 50, 150)), (.55, (50, 120, 235)), (.8, (160, 205, 255)), (1, (255, 255, 255))]; REDR = [(0, (30, 2, 6)), (.3, (190, 6, 8)), (.6, (255, 34, 18)), (.85, (255, 96, 60)), (1, (255, 245, 230))]
def load(n, masks, dy=0):
    a = np.asarray(Image.open(f'{SRC}/{n}.png').convert('RGB').resize((W, int(1024 * K)), Image.LANCZOS), np.float32)
    top = (a.shape[0] - H) // 2 + dy; a = a[top:top + H]; L = a @ np.float32([.299, .587, .114]) / 255; red = np.clip((a[..., 0] - a[..., 2] + 30) / 40, 0, 1)
    paper = ndi.binary_dilation(ndi.binary_opening(a.min(-1) > 236, iterations=3), iterations=2); lab, _ = ndi.label(paper); e = np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]]); pap = np.isin(lab, e[e > 0])
    D = L + .9 * (L - cv2.GaussianBlur(L, (0, 0), 5)) + .5 * (L - cv2.GaussianBlur(L, (0, 0), 24)); D = np.clip((D - .22) / .72, 0, 1) ** 1.35
    m = np.zeros((H, W), np.uint8)
    for p in masks: cv2.fillPoly(m, [np.int32([(x * K, y * K - top) for x, y in p])], 255)
    m = cv2.GaussianBlur(m, (0, 0), 9).astype(np.float32) / 255; col = ramp(D, BLUE) * (1 - red[..., None]) + ramp(D, REDR) * red[..., None]
    w = (.10 + D) * (.09 + m); w[pap] = 0; w[:14] = 0; w[-14:] = 0; return w, col, m
def grains(w, col, order, seed):
    r = np.random.default_rng(seed); q = r.choice(w.size, N, p=(w / w.sum()).ravel()); y, x = np.divmod(q, W); p = np.stack([x, y], 1) + r.random((N, 2)); c = col[y, x]
    i = np.argsort(order(p)); return p[i].astype(np.float32), c[i].astype(np.float32) / 255
swirl = lambda cx, cy: (lambda p: np.floor(np.hypot(p[:, 0] - cx, p[:, 1] - cy) / 26) * 10 + np.arctan2(p[:, 1] - cy, p[:, 0] - cx))
G49 = load('G49', [[(480, 10), (900, 10), (900, 110), (800, 560), (790, 700), (480, 700)], [(0, 600), (520, 540), (1060, 640), (1120, 470), (1480, 380), (1500, 960), (40, 980)]], -36)
G50, G51 = load('G50', [[(330, 740), (560, 200), (960, 200), (1220, 740), (900, 860), (600, 860)]], 0), load('G51', [[(500, 20), (1530, 0), (1530, 420), (1000, 640), (700, 600), (560, 300)], [(10, 900), (380, 400), (520, 380), (760, 500), (1010, 990), (300, 1000)]], -20)
_q = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1)
P1, C1 = grains(G49[0], G49[1], swirl(700, 400), 1); P2, C2 = grains(G50[0], G50[1], swirl(640, 420), 2); P4, C4 = grains(G51[0], G51[1], swirl(640, 420), 3)
HD = _q(P4[:, 0] + .35 * P4[:, 1], 520, 760) * _q(P4[:, 1], 600, 400)
b = load('G50b', [])[1]; q = P2.astype(int).clip(0, (W - 1, H - 1)); C3 = b[q[:, 1], q[:, 0]].astype(np.float32) / 255
EYE = np.exp(-(((P2 - np.float32([560, 392])) / (46, 24)) ** 2).sum(1)) + np.exp(-(((P2 - np.float32([722, 392])) / (46, 24)) ** 2).sum(1))
U = rng.random((N, 4)).astype(np.float32); G = rng.standard_normal((N, 2)).astype(np.float32)
a0 = U[:, 0] * 6.283; R0 = 190 + 430 * U[:, 1] ** .6
A, B = np.float32([1120, 20]), np.float32([690, 720]); LN = (B - A) / np.linalg.norm(B - A); NR = np.float32([-LN[1], LN[0]])       # the cut
SIDE = ((P1 - A) @ NR); SG = np.sign(SIDE)
HEAP = np.stack([640 + G[:, 0] * 250, H - 26 - np.abs(G[:, 1]) * 17 - 74 * np.exp(-(G[:, 0] * 250 / 210) ** 2) * U[:, 2]], 1).astype(np.float32); HEAP = HEAP[np.argsort(HEAP[:, 0])][np.argsort(np.argsort(P1[:, 0] + G[:, 1] * 60))]
def flow(p, t, s=1.):
    x, y = p[:, 0] * .0062 * s, p[:, 1] * .0062 * s
    return np.stack([np.cos(y * 1.3 + t * .7) + .6 * np.sin(y * 2.7 - x + t) + .4 * np.cos(x * 3.1 + y * 2 - t * 1.4), np.sin(x * 1.2 - t * .6) + .6 * np.cos(x * 2.5 + y - t * .9) + .4 * np.sin(y * 3.3 - x * 2 + t * 1.2)], 1).astype(np.float32)
def sm(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def morph(p, q, t, a, b, spread, amp, seed=0):
    k = sm((t - a - spread * U[:, 3]) / (b - a - spread))[:, None]; return p + (q - p) * k + flow(p * (1 - k) + q * k, t + seed) * amp * np.sin(np.pi * k) * (.5 + U[:, 2:3]), k
def frame(t):
    if t < TRANCHA + .05:
        w = a0 + t * .55 + 1.8 / (1 + R0 / 200); cloud = np.stack([640 + R0 * np.cos(w) * 1.25, 380 + R0 * np.sin(w) * .72], 1).astype(np.float32)
        p, k = morph(cloud, P1, t, .15, 2.5, 1.1, 60); c = C1 * k + np.float32([.16, .34, .8]) * (1 - k)
        blade = np.exp(-((P1 - np.float32([610, 70])) @ np.float32([.33, .94]) / 26) ** 2) * (P1[:, 1] < 150) * (P1[:, 0] > 505); c = c * (1 + 2.6 * blade * ss(t, LEVA, SABRE + .3))[:, None]; g = 1.
    elif t < 6.62:
        u = t - TRANCHA - .05; f = np.exp(-np.abs(SIDE) / 190); d = 1 - math.exp(-u * 3.4)
        p = P1 + NR * (SG * (46 + 250 * f * U[:, 0]) * d)[:, None] + LN * ((U[:, 1] - .35) * 300 * f * d)[:, None] + flow(P1, t) * 26 * d
        h = sm((u - .42 - .55 * U[:, 2]) / 1.15) ** 1.6; p = p + (HEAP - p) * h[:, None]; c = C1 * (1 + 2.4 * f * math.exp(-u * 3.2))[:, None]; c = c * (1 - .35 * h[:, None]); g = 1.
    elif t < SATETE + .3:
        p, k = morph(HEAP, P2, t, 6.6, 8.5, .8, 74, 3); o = ss(t, 9.55, 9.75); c = (C1 * .65) * (1 - k) + (C2 * (1 - o) + C3 * o) * k; c = c * (1 + (5.5 * EYE * o * (.55 + .45 * math.exp(-(t - 9.6) * 2)))[:, None])
        hr = np.clip((np.hypot((p[:, 0] - 640) / 1.2, p[:, 1] - 400) - 130) / 220, 0, 1)[:, None] * k; wild = ss(t, PUISSANT - .2, TUER); p = p + flow(p, t * 2.4, 1.5) * hr * (3 + 40 * wild); g = 1 + .25 * wild
    else:
        p2 = P2 + flow(P2, t * 2.4, 1.5) * np.clip((np.hypot((P2[:, 0] - 640) / 1.2, P2[:, 1] - 400) - 130) / 220, 0, 1)[:, None] * 43
        p, k = morph(p2, P4, t, SATETE + .25, 12.25, .45, 90, 9); c = C3 * (1 - k) + C4 * k
        hr = np.clip((p[:, 0] - 760) / 420, 0, 1)[:, None] * np.clip((560 - p[:, 1:2]) / 160, 0, 1) * k; p = p + flow(p, t * 3.4, 1.4) * hr * 30
        hd = HD[:, None] * k; l = math.sin(math.pi * cl((t - MORDRE + .1) / .7)) if t < MORDRE + .6 else 0; p = p + np.float32([-62, 34]) * l * hd
        z = inn(t, 13.35, 14.3); ctr = np.float32([590, 300]); p = ctr + (p - ctr) * (1 + 9 * z * (.35 + U[:, 3:4])); g = 1.25 * (1 + 1.2 * z)
    p = p + G * (.35 + .25 * math.sin(t * 3)); x, y = np.round(p[:, 0]).astype(int), np.round(p[:, 1]).astype(int); ok = (x >= 0) & (x < W) & (y >= 0) & (y < H); i = y[ok] * W + x[ok]; tw = (.72 + .5 * np.sin(t * (3 + 5 * U[ok, 0]) + U[ok, 1] * 6.3)) * g
    im = np.stack([np.bincount(i, c[ok, j] * tw, W * H) for j in range(3)], -1).reshape(H, W, 3).astype(np.float32)
    im = im * .62 + cv2.GaussianBlur(im, (0, 0), 1.0) * .62; im = im + cv2.GaussianBlur(im, (0, 0), 7) * .34 + cv2.GaussianBlur(cv2.resize(im, (W // 4, H // 4), interpolation=3), (0, 0), 9).repeat(4, 0).repeat(4, 1) * .22
    if TRANCHA - .02 < t < TRANCHA + .5:                                         # the stroke
        s = np.zeros((H, W), np.float32); e = A + (B - A) * out(t, TRANCHA - .02, TRANCHA + .1); cv2.line(s, tuple(int(v) for v in A), tuple(int(v) for v in e), 1., 5, cv2.LINE_AA); f = math.exp(-max(0, t - TRANCHA - .08) * 7); im += (s * 3 + cv2.GaussianBlur(s, (0, 0), 14) * 9)[..., None] * np.float32([1, .93, .86]) * f
    im = 1 - np.exp(-im * 1.25); im = np.power(im, .92); im[..., 2] = np.maximum(im[..., 2], .035)
    return (im * 255 * ss(t, 0, .5) * (1 - ss(t, 14.0, 14.3))).clip(0, 255).astype(np.uint8)


if __name__ == '__main__': main(frame, 'light')
