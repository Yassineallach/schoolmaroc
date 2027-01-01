"""Mabiki, the spoken ending (clips 88-91, the channel's own recording) in charcoal; the end screen comes after it (film.py).   python3 act10.py [still t t ... | part numbers]
The signs (assets/signs) and E42, E00 come from videos/oni_fusain/outro_art.py."""
from charcoal import *
from act1 import glow
from act3 import ease
import act1, act8
A, _ = clock(88, 91); END = 31.7
def at(c, t): return A[c] + t
def icon(n, cx, cy, w):
    m = np.load(f'{HERE}/assets/signs/{n}.npy').astype(np.float32).reshape(1024, 1536); k = w * K / 1536; m = cv2.resize(m, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); M = np.float32([[1, 0, int(cx * K - m.shape[1] / 2)], [0, 1, int(cy * K - m.shape[0] / 2)]]); return cv2.warpAffine(m, M, (W, H))
class E1:                                                      # the traveller at sunrise
    on = 0.
    def __init__(s): s.a = load('E42'); s.m = moon(s.a, .60); s.n = noise(421, 34); s.d = dist(1210, 118); s.cape = blob(250, 480, 90, 110) + .5 * blob(270, 640, 90, 60); s.tree = blob(80, 380, 90, 90); s.gr = np.clip(sm(yy, 640 * K, 760 * K) * (1 - blob(360, 640, 160, 110)), 0, 1); s.ph = xx / K / 70; s.riv = poly([(1250, 690), (1672, 720), (1672, 800), (1400, 770)], 14)
    def __call__(s, t):
        q = sway(t, s.cape, 7, 2.2) + sway(t, s.tree, 3) + s.gr * 3 * np.sin(t * 1.9 + s.ph); r = s.riv * 1.4 * np.sin(yy * .3 + t * 3); a, m = bend(s.a, q + r, .3 * q), bend(s.m, q + r, .3 * q); w = sm(2300 * ramp(t, -.1, at(88, 3.2)) - s.d + 90 * s.n, 0, 520)[..., None]; g = 1 + .10 * ramp(t, 0, 2) * np.exp(-(s.d / 260) ** 2) * (1 + .3 * math.sin(t * 2)); return (m * (1 - w) + a * w) * g[..., None] * ramp(t, 0, .5)
class E2:                                                      # a scroll that opens: pass it on to those who love to learn
    on = 5.85
    def __init__(s): s.q = act8.S67(); s.q.w = (np.zeros((H, W), np.float32), 0, 1)
    def __call__(s, t): return s.q(act8.A[67] + .05 + (t - s.on) * .80 + 1.45)
class E3:                                                      # bell, bubble, arrow, in chalk
    on = at(89, 0) - .35
    def __init__(s): s.g = load('E00'); s.n = noise(431, 16); s.i = [(icon('O03', 318, 470, 560), rgb(232, 104, 40), at(89, .42), 318), (icon('O04', 836, 480, 560), rgb(238, 224, 202), at(89, 1.08), 836), (icon('O05', 1354, 470, 560), rgb(238, 176, 104), at(89, 1.84), 1354)]; s.hal = [np.exp(-(dist(c, 470) / 260) ** 2)[..., None] for *_, c in s.i]
    def __call__(s, t):
        a = s.g.copy()
        for j, ((m, col, t0, cx), h) in enumerate(zip(s.i, s.hal)):
            v = ramp(t, t0, t0 + .75); r = m
            if j == 0 and t < t0 + 3.2: u = max(0, t - t0 - .7); r = bend(m[..., None], (yy / K - 400) * .10 * math.sin(u * 13) * math.exp(-u * 1.6) * K * blob(318, 470, 88, 94), 0).reshape(H, W) if u > 0 else m
            elif j == 1: r = bend(m[..., None], 0, -(5 * np.abs(np.sin(t * 3 - np.floor(xx / K / 90) * .9)) * blob(836, 470, 200, 30)) * ramp(t, t0 + .7, t0 + 1.2)).reshape(H, W)
            elif j == 2: p = max(0, t - t0 - .75); r = bend(m[..., None], 10 * math.sin(p * 2.6) * math.exp(-p * .25) * np.ones_like(yy), 0).reshape(H, W) if p > 0 else m
            k = (r * sm((cx - 300) * K + 640 * K * v + 16 * s.n - xx, 0, 60 * K))[..., None] * (.94 + .06 * math.sin(t * 1.7 + j)); a = a * (1 + 1.1 * h * v); a = a * (1 - np.clip(k, 0, 1)) + col * k
        return a
class E4:                                                      # new films: the sun comes up over the plain once more
    on = at(89, 4.95)
    def __init__(s): s.q = act1.S2(); s.q.w = (np.zeros((H, W), np.float32), 0, 1)
    def __call__(s, t): return s.q(act1.at(2, .9) + (t - s.on) * 1.55)
class E5(E3): on = at(89, 8.95)
class E6:                                                      # so many of you
    on = at(90, 0) - .35
    def __init__(s):
        s.g = load('E00'); m = icon('O06', 836, 520, 1300); s.m = m; o = np.random.default_rng(5).permutation(24); s.t0 = np.zeros((H, W), np.float32); row = np.digitize(yy[:, 0] / K, [512, 655]); k = 0
        for q, (x0, st, n) in enumerate(((418, 139, 7), (360.5, 136.6, 8), (303, 133.6, 9))):
            c = np.clip(np.round((xx[0] / K - x0) / st), 0, n - 1).astype(int); s.t0[row == q] = np.float32(at(90, .15) + 4.5 * ((o[k:k + n]) / 23) ** .62)[c]; k += n
        s.w = chalk_word('Merci d’avoir regardé', 150, 836, 150, 451); s.n = noise(442, 14); s.h = np.exp(-(dist(836, 560, 1.5, 1) / 560) ** 2)[..., None]; s.c = np.stack([np.full((H, W), v, np.float32) for v in (240, 214, 178)], -1); s.ph = np.floor(xx / K / 95)
    def __call__(s, t):
        v = sm(np.float32(t) - s.t0, 0, .45); m = bend(s.m[..., None], 0, -3 * np.abs(np.sin(t * 2.2 + s.ph * 1.3)) * ramp(t, at(90, 5), at(90, 6))).reshape(H, W); k = (m * v)[..., None]; pop = (.5 * np.exp(-np.clip(np.float32(t) - s.t0, 0, 9) * 3) * (v > 0))[..., None]; a = s.g * (1 + 1.6 * s.h * ramp(t, at(90, 1.5), at(90, 5))); a = a * (1 - np.clip(k, 0, 1)) + s.c * k * (1 + pop * .3); a = write(a, s.w, s.n, ramp(t, at(91, -.1), at(91, 1.15)), 1); return a * (1 - ramp(t, END - .55, END - .05))
SC = [E1, E2, E3, E4, E5, E6]
CUTS = [(830, 460), (318, 470), (1130, 300), (836, 470), (836, 400)]
if __name__ == '__main__': run(SC, CUTS, END, 'act10')
