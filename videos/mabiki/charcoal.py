"""The charcoal film « Mabiki »: the drawing tools (light, chalk strokes, fire, wind), the frames, the wipes between pictures, the render.
From videos/oni_fusain (act1.py and film.py). Usage in an act: from charcoal import *; run(SC, CUTS, END, 'actN')."""
import os, sys, math, subprocess, functools
import numpy as np, cv2
from multiprocessing import Pool
cv2.setNumThreads(1)
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/out'; os.makedirs(OUT, exist_ok=True)
W, H, FPS = 1920, 1080, 30
def sm(x, a=0., b=1.): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def rgb(*c): return np.array(c, np.float32)
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); K = 1920 / 1672                # pictures are 1672 x 941: positions below are in picture pixels
def P(*v): return [q * K for q in v]
PAPER = rgb(13, 12, 12); CREAM = (236, 222, 198); INK = (34, 28, 26)
# ---------------------------------------------------------------- tools
def load(n):
    a = cv2.imread(f'{HERE}/img/{n}.png')[..., ::-1].astype(np.float32); s = max(W / a.shape[1], H / a.shape[0]); a = cv2.resize(a, (round(a.shape[1] * s), round(a.shape[0] * s)), interpolation=cv2.INTER_LANCZOS4)
    o = (a.shape[0] - H) // 2; a = a[o:o + H, :W]; return (a + .35 * (a - blur(a, 1.6))).clip(0, 255)
def noise(seed, s): n = blur(np.random.default_rng(seed).standard_normal((H, W)).astype(np.float32), s); return n / n.std()
def poly(p, soft=3, grow=0):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [(np.array(p) * K).astype(np.int32)], 255)
    if grow: m = cv2.dilate(m, cv2.getStructuringElement(2, (2 * grow + 1,) * 2))
    return blur(m.astype(np.float32) / 255, soft)
def ell(x, y, a, b, soft=.35): x, y, a, b = P(x, y, a, b); return sm(1 + soft - ((xx - x) / a) ** 2 - ((yy - y) / b) ** 2, 0, 2 * soft)
def dist(x, y, sx=1., sy=1.): x, y = P(x, y); return np.hypot((xx - x) / sx, (yy - y) / sy)
def blob(x, y, a, b): x, y, a, b = P(x, y, a, b); return np.exp(-((xx - x) / a) ** 2 - ((yy - y) / b) ** 2).astype(np.float32)
def angles(a): g = blur(a.mean(2), 6); gx, gy = cv2.Sobel(g, 5, 1, 0), cv2.Sobel(g, 5, 0, 1); j = [blur(q, 16) for q in (gx * gx, gy * gy, gx * gy)]; return .5 * np.arctan2(2 * j[2], j[0] - j[1]) + np.pi / 2
def strokes(when, ang, n=16000, L=66, wd=14, jit=.1, seed=1):
    """A map of the moment each point is drawn, by chalk strokes that follow the shapes."""
    q = np.random.default_rng(seed); m = np.full((H, W), 99., np.float32); px, py = q.uniform(0, W, n), q.uniform(0, H, n); T = when(px, py) + q.normal(0, jit, n)
    for i in np.argsort(-T):
        a = ang[int(py[i]), int(px[i])] + q.normal(0, .14); l = L * q.uniform(.5, 1.3); dx, dy = math.cos(a) * l / 2, math.sin(a) * l / 2; e = wd * q.uniform(.5, 1.2)
        for u in range(4): a0, a1 = -1 + .5 * u, -.5 + .5 * u; cv2.line(m, (int(px[i] + dx * a0), int(py[i] + dy * a0)), (int(px[i] + dx * a1), int(py[i] + dy * a1)), float(T[i] + .04 * u), max(1, int(e * (1 - .3 * abs(u - 1.5)))))
    bad = m > 90; m[bad] = blur(np.where(bad, 0, m), 9)[bad] / np.maximum(blur((~bad).astype(np.float32), 9)[bad], .02); return blur(m, .8)
def flick(t, s=0.): return 1 + .040 * math.sin(t * 7.1 + s) + .028 * math.sin(t * 11.3 + 1 + s) + .022 * math.sin(t * 17.9 + 2 + s)
FN = [noise(s, 9) for s in (11, 12)]
def bend(a, dx, dy): return cv2.remap(a, xx + dx, yy + dy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
def fire(t, m, amp=5.):
    """The flames: the picture's own fire, bent by a noise that climbs."""
    v = int(t * 210) % H; n1, n2 = np.roll(FN[0], -v, 0), np.roll(FN[1], -int(v * 1.6) % H, 0); return m * amp * n1, m * amp * .8 * n2
def sway(t, m, amp, sp=1.9, ph=0.): return m * amp * (np.sin(t * sp + ph + xx * .012 + yy * .007) + .4 * np.sin(t * sp * 1.7 + xx * .03))
GREY = rgb(.299, .587, .114)
def moon(a, k=.62): return (a @ GREY)[..., None] * rgb(.60, .67, .80) * k
def sparks(F, t, x, y, n=40, spread=150, rise=430, g=1.):
    ov = np.zeros((H, W), np.float32); x, y = P(x, y)
    for i in range(n):
        s = (i * .6180339) % 1; life = 1.8 + 2.2 * s; u = ((t + i * 1.37) % life) / life; q = x + spread * (math.sin(i * 2.4) * .5 + .5 * u * math.sin(i * 1.7) + .12 * math.sin(t * 2.2 + i)); r = y - rise * u ** .85 * (.45 + .55 * s); al = math.sin(math.pi * min(1, u * 1.15)) ** 1.3 if u < .87 else 0
        cv2.circle(ov, (int(q * 16), int(r * 16)), int((1. + 1.3 * s) * 16), float(al), -1, cv2.LINE_AA, 4)
    return F + blur(ov, .8)[..., None] * rgb(255, 160, 72) * (.9 * g)
def tint(a, m, ink, ref=225.):
    k = np.clip((a[..., 0] - 10) / (ref - 10), 0, 1.15)[..., None]; m = m[..., None]; return a * (1 - m) + m * (rgb(10, 10, 10) + k * (rgb(*ink) - 10))

_bend = bend
GR = [np.random.default_rng(s).standard_normal((H, W, 1)).astype(np.float32) for s in range(1, 3)]
def bend(a, dx, dy): z = np.zeros((H, W), np.float32); return _bend(np.asarray(a, np.float32), (z + dx).astype(np.float32), (z + dy).astype(np.float32))
SC, CUTS, END, NAME = [], [], 0., ''
def setup(sc, cuts, end, name): globals().update(SC=sc, CUTS=cuts, END=end, NAME=name)
def along(p0, p1): (a, b), (c, d) = P(*p0), P(*p1); return ((xx - a) * (c - a) + (yy - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2)
def shift(a, dx, dy=0): return cv2.warpAffine(a, np.float32([[1, 0, -dx * K], [0, 1, -dy * K]]), (W, H), borderMode=cv2.BORDER_REFLECT)     # what stands dx, dy further
class Grow:
    """A horn or a tusk that grows: until then the picture's own texture (what stands dx, dy further) covers it."""
    def __init__(s, pts, base, tip, dx, dy=0, src=None, soft=2.5, grow=5): s.m, s.al, s.d = poly(pts, soft, grow), along(base, tip), (dx, dy); s.f = shift(src, dx, dy)
    def __call__(s, a, v):
        if v > 1.3: return a
        o = (s.m * sm(s.al - (v * 1.35 - .25), 0, .10))[..., None]; return a * (1 - o) + s.f * o
def ramp(t, a, b): return float(sm(t, a, b))
def lamp_out(t, t0, d=.25): return ramp(t, t0, t0 + d)
def smoke(a, t, t0, x, y, g=.8):
    u = t - t0
    if u <= 0: return a
    X, Y = P(x, y); ov = np.zeros((H, W), np.float32); pts = [(X + (10 + .14 * j) * math.sin(j * .035 - t * 2.1) * min(1, j / 60), Y - j) for j in range(0, int(min(330, 210 * u)), 6)]
    if len(pts) > 1: cv2.polylines(ov, [np.int32(np.array(pts) * 16)], False, 1., 3, cv2.LINE_AA, 4)
    return a + blur(ov, 3.2)[..., None] * rgb(120, 128, 146) * g * sm(Y - yy, -10, 40)[..., None] * sm(yy, Y - 330, Y - 60)[..., None] * (1 - ramp(u, 1.2, 2.6))
def word(txt, size):
    """The film's lettering (Gingsul, its file is private): cleaned by videos/oni/brushfont.py."""
    sys.path.insert(0, HERE + '/../oni')
    try: import brushfont; brushfont.FILE = HERE + '/assets/fonts/private/Gingsul.ttf'; brushfont.TRACK = .02; a = np.asarray(brushfont.mask(txt, size), np.float32); return a / a.max()
    except Exception as e: print('no lettering:', e); return None
def chalk_word(txt, size, cx, cy, seed=23):
    m = word(txt, size); o = np.zeros((H, W), np.float32)
    if m is None: return o, 0, 1
    X, Y = int(cx * K - m.shape[1] / 2), int(cy * K - m.shape[0] / 2); o[Y:Y + m.shape[0], X:X + m.shape[1]] = m; return o * np.clip(.86 + .16 * noise(seed, 1.1), .35, 1), X, m.shape[1]
def write(a, w, n, k, gl=1., ink=CREAM):
    m, x, wd = w; q = (m * sm(x - 20 + (wd + 60) * k - xx + 14 * n, 0, 40))[..., None] * .93; return a * (1 - q) + rgb(*ink) * gl * q
def blank(a, quad, shade, src, clean, skip=0., n=96):
    """A pale wall or a sheet of paper before any shadow falls on it: its light, taken round the shadow, and its grain, sewn from clean pieces of src."""
    p = poly(quad, 1.5); w = ((poly(quad, 1, 0) > .99) & (shade < .02) & (np.asarray(skip) < .02)).astype(np.float32); q = 8; S = lambda m: cv2.resize(m, (W // q, H // q), interpolation=cv2.INTER_AREA)
    def fill(v):
        A, B = S(v), S(w); num, den = 0, 0
        for sg, g in ((40, 1.), (110, .03), (260, .001)): num = num + cv2.GaussianBlur(A, (0, 0), sg / q) * g; den = den + cv2.GaussianBlur(B, (0, 0), sg / q) * g
        den = np.maximum(den, 1e-9); return cv2.resize(num / (den[..., None] if v.ndim == 3 else den), (W, H), interpolation=cv2.INTER_CUBIC)
    hf = lambda c: c / np.maximum(blur(c, 7), 1) - 1; base = cv2.GaussianBlur(fill(a * w[..., None]), (0, 0), 6); hp = hf(src); amp = np.sqrt(np.maximum(fill((hf(a) ** 2).mean(2) * w), 0)); rng = np.random.default_rng(6); win = np.outer(np.hanning(n), np.hanning(n)).astype(np.float32)
    T, V = np.zeros((H, W, 3), np.float32), np.full((H, W), 1e-6, np.float32); x0, y0, x1, y1 = [int(v * K) for v in clean]; X0, X1 = [int(f(v[0] for v in quad) * K) for f in (min, max)]
    for y in range(0, H - n, 32):
        for x in range(max(0, X0 - 40), min(W - n, X1), 32): u, v = rng.integers(x0, x1 - n), rng.integers(y0, y1 - n); T[y:y + n, x:x + n] += hp[v:v + n, u:u + n] * win[..., None]; V[y:y + n, x:x + n] += win ** 2
    T = T / np.sqrt(V)[..., None]; k = p * blur((shade > .02).astype(np.float32), 9); T = T / np.sqrt((T[k > .9] ** 2).mean()); k = k[..., None]; return a * (1 - k) + base * (1 + T * amp[..., None]) * k
def fall(a, t, n, seed, size, speed, drift, ink, alpha, streak=0., box=None):
    """What falls through a scene: snow, rain, leaves; the same grains all along, wrapped at the edges."""
    r = np.random.default_rng(seed); x, y, z, ph = r.uniform(-60, W + 60, n), r.uniform(0, H + 80, n), r.uniform(.45, 1., n), r.uniform(0, 6.3, n); o = np.zeros((H, W), np.float32); y = (y + speed * z * t) % (H + 80) - 40; x = (x + drift * z * t + (0 if streak else 14 * np.sin(t * 1.1 + ph)) + 60) % (W + 120) - 60
    for i in range(n):
        p = (int(x[i] * 16), int(y[i] * 16))
        if streak: cv2.line(o, p, (int((x[i] - drift / speed * streak * z[i]) * 16), int((y[i] - streak * z[i]) * 16)), float(z[i]), 1 if z[i] < .8 else 2, cv2.LINE_AA, 4)
        else: cv2.circle(o, p, int(size * z[i] * 16), float(z[i]), -1, cv2.LINE_AA, 4)
    o = (blur(o, .9) * alpha * (1 if box is None else box))[..., None]; return a * (1 - o) + rgb(*ink) * o
def tps(P0, P1):
    """The bend that carries the points P1 onto P0 (thin plate), as two maps over the picture: a face that changes."""
    P0, P1 = np.float64(P0) * K, np.float64(P1) * K; n = len(P1); U = lambda d: d * np.log(d + 1e-9); D = ((P1[:, None] - P1[None]) ** 2).sum(-1); L = np.zeros((n + 3, n + 3)); L[:n, :n] = U(D) + np.eye(n) * 40; L[:n, n] = 1; L[:n, n + 1:] = P1; L[n, :n] = 1; L[n + 1:, :n] = P1.T
    c = np.linalg.solve(L, np.vstack([P0, np.zeros((3, 2))])); gy, gx = np.mgrid[0:H:16, 0:W:16].astype(np.float64); G = np.stack([gx.ravel(), gy.ravel()], 1); d = U(((G[:, None] - P1[None]) ** 2).sum(-1)); m = d @ c[:n] + c[n] + G @ c[n + 1:]; h, w = gx.shape
    M = np.float32([[1 / 16, 0, 0], [0, 1 / 16, 0]]); return [cv2.warpAffine(np.float32(m[:, i].reshape(h, w)), M, (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE) for i in (0, 1)]
@functools.lru_cache(maxsize=2)
def scene(i): return SC[i]()
@functools.lru_cache(maxsize=2)
def cut(i): x, y = CUTS[i - 1]; T = strokes(lambda px, py: np.hypot(px - x * K, py - y * K) / 1900 * .42, np.full((H, W), -.62, np.float32), n=7000, L=210, wd=34, jit=.03, seed=80 + i); return T - T.min()
def frame(t):
    i = max(j for j, s in enumerate(SC) if t >= s.on); F = scene(i)(t)
    if i and t - SC[i].on < .62: k = sm(t - SC[i].on - cut(i), 0, .06)[..., None]; F = scene(i - 1)(t) * (1 - k) + F * k if k.min() < 1 else F
    return (F + GR[0] * 1.6).clip(0, 255).astype(np.uint8)
def one(a):
    lo, hi, p = a; q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '16', '-preset', 'fast', '-pix_fmt', 'yuv420p', '-threads', '1', p + '.tmp.mp4'], stdin=subprocess.PIPE)
    for i in range(lo, hi): q.stdin.write(frame(i / FPS).tobytes())
    q.stdin.close(); q.wait(); os.replace(p + '.tmp.mp4', p); return p
def run(sc, cuts, end, name):
    """still t t ... : a sheet of moments; no argument: the whole act; numbers: these parts (2 s each) only."""
    setup(sc, cuts, end, name); av = sys.argv[1:]
    if av and av[0].startswith('still'):
        ts = sorted(float(x) for x in av[1:]); n = len(ts); c = 3
        with Pool(4) as p: fs = p.map(frame, ts, max(1, math.ceil(n / 4)))
        s = np.zeros((360 * ((n + c - 1) // c), 640 * c, 3), np.uint8)
        for i, f in enumerate(fs): s[i // c * 360:i // c * 360 + 360, i % c * 640:i % c * 640 + 640] = cv2.resize(f, (640, 360), interpolation=cv2.INTER_AREA)
        cv2.imwrite(f'{OUT}/{av[0]}_{name}.png', s[..., ::-1]); return
    n = round(end * FPS); st = 2 * FPS; jobs = [(a, min(n, a + st), f'{OUT}/{name}_{a // st:02d}.mp4') for a in range(0, n, st)]; only = [int(x) for x in av]; todo = [j for i, j in enumerate(jobs) if not only or i in only]
    for j in todo: os.path.exists(j[2]) and os.remove(j[2])
    with Pool(4) as p: p.map(one, todo, 1)
    open(f'{OUT}/{name}.txt', 'w').write(''.join(f"file '{j[2]}'\n" for j in jobs))
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{OUT}/{name}.txt', '-i', f'{OUT}/{name}.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-movflags', '+faststart', f'{OUT}/{name}.mp4'], check=True)
def clock(first, last, lead=0.):
    """When each clip starts: one after the other, as in the published film (so its music fits)."""
    import wave; a, t = {}, lead
    for k in range(first, last + 1): a[k] = t; w = wave.open(f'{HERE}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
    return a, t + 1.2
