"""A film in hand-coloured engraving: black lines cut themselves into cream paper, then the colours soak in, each on its spoken word.
An act gives a list of Scene and calls run(). Coordinates are those of the pictures as sent (1346 x 758)."""
import sys, os, math, json, wave, hashlib, subprocess, functools, numpy as np, cv2
from multiprocessing import Pool
cv2.setNumThreads(1)
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/out'; CACHE = OUT + '/cache'; os.makedirs(CACHE, exist_ok=True)
sys.path.insert(0, HERE + '/../../.claude/skills/paper-explainer-video/scripts')
W, H, FPS = 1920, 1080, 30; K = W / 1346; INF = 1e4
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); ux, uy = xx / K, yy / K
def sm(x, a=0., b=1.): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def ramp(t, a, b): return float(sm(t, a, b))
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
def rgb(*c): return np.array(c, np.float32)
INK = rgb(38, 35, 34); RED = rgb(190, 58, 46)
def cached(f):
    """Results kept on disk, so each worker does not compute them again."""
    src = hashlib.md5(open(__file__, 'rb').read()).hexdigest()[:6]
    def g(*a, **k):
        p = f'{CACHE}/{f.__name__}_{hashlib.md5((repr(a) + repr(k) + src).encode()).hexdigest()[:14]}.npy'
        if os.path.exists(p): return np.load(p)
        r = f(*a, **k); np.save(f'{p}.{os.getpid()}.npy', r); os.replace(f'{p}.{os.getpid()}.npy', p); return r
    return g
def noise(seed, s): n = blur(np.random.default_rng(seed).standard_normal((H // 2, W // 2)).astype(np.float32), s / 2); return cv2.resize(n / n.std(), (W, H), interpolation=cv2.INTER_LINEAR)

# ---- pictures
def pic(name): return cv2.imread(f'{HERE}/assets/gravure/{name}.png')[..., ::-1].astype(np.float32)
@cached
def load(name, like=None):
    """The picture at full screen; `like`: laid exactly on its twin (scale and shift measured)."""
    a = pic(name); z = W / a.shape[1]; M = np.float32([[z, 0, 0], [0, z, 0]])
    if like:
        g = [cv2.cvtColor(q.astype(np.uint8), cv2.COLOR_RGB2GRAY) for q in (pic(like), a)]; s = cv2.SIFT_create(6000); (ka, da), (kb, db) = [s.detectAndCompute(q, None) for q in g]
        m = [p for p, q in cv2.BFMatcher().knnMatch(db, da, k=2) if p.distance < .75 * q.distance]; cv2.setRNGSeed(1); R, ok = cv2.estimateAffinePartial2D(np.float32([kb[p.queryIdx].pt for p in m]), np.float32([ka[p.trainIdx].pt for p in m]), ransacReprojThreshold=3)
        if ok.sum() > 40: M = (R * W / g[0].shape[1]).astype(np.float32)
    a = cv2.warpAffine(a, M, (W, H), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE); return np.clip(a + .45 * (a - blur(a, 1.6)), 0, 255).astype(np.uint8)
@cached
def paper():
    """Blank paper without end: white noise given the grain of the empty side of Aterui's portrait."""
    p = pic('03')[20:740, 20:420]; m = p.reshape(-1, 3).mean(0); q = p - cv2.GaussianBlur(p, (0, 0), 30); w = np.outer(np.hanning(q.shape[0]), np.hanning(q.shape[1]))[..., None]; z = np.zeros((758, 1346, 3)); z[:q.shape[0], :q.shape[1]] = q * w
    n = np.fft.fft2(np.random.default_rng(1).standard_normal((758, 1346)))[..., None]; t = np.real(np.fft.ifft2(np.fft.fft2(z, axes=(0, 1)) * n, axes=(0, 1))); t *= q.std() / t.std()
    return np.clip(cv2.resize((t + m).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC), 0, 255).astype(np.uint8)
def plate_of(a):
    """The engraving before its colours: the black lines alone, on paper. A line is darker than the paint next to it."""
    l = a.astype(np.float32).mean(2); near = blur(cv2.morphologyEx(l, cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (15, 15))), 3); k = np.minimum(sm(l / np.maximum(near, 1), .42, .86), sm(l, 34, 84))[..., None]
    return paper() * k + INK * (1 - k)

# ---- when each point is drawn
def poly(p, soft=0., grow=0):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [(np.float32(p) * K).astype(np.int32)], 1)
    if grow: m = cv2.dilate(m, cv2.getStructuringElement(2, (2 * int(grow * K) + 1,) * 2))
    return blur(m.astype(np.float32), soft * K) if soft else m.astype(np.float32)
@cached
def grain_angle(name):
    g = blur(load(name).astype(np.float32).mean(2), 6); gx, gy = cv2.Sobel(g, 5, 1, 0), cv2.Sobel(g, 5, 0, 1); a, b, c = [blur(q, 16) for q in (gx * gx, gy * gy, gx * gy)]; return (.5 * np.arctan2(2 * c, a - b) + np.pi / 2).astype(np.float32)
@cached
def figure(name, p):
    """The exact silhouette of a figure, found inside a loose polygon around it."""
    a = cv2.resize(load(name), (W // 2, H // 2), interpolation=cv2.INTER_AREA); inside = cv2.resize(poly(p), (W // 2, H // 2)) > .5; core = cv2.erode(inside.astype(np.uint8), np.ones((61, 61))) > 0; m = np.where(core, 1, np.where(inside, 3, 0)).astype(np.uint8); cv2.setRNGSeed(1)
    cv2.grabCut(cv2.GaussianBlur(a, (0, 0), 1.5)[..., ::-1].copy(), m, None, np.zeros((1, 65)), np.zeros((1, 65)), 8, cv2.GC_INIT_WITH_MASK); m = ((m == 1) | (m == 3)).astype(np.uint8); m = cv2.morphologyEx(cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((13, 13))), cv2.MORPH_OPEN, np.ones((7, 7))); n, l, st, _ = cv2.connectedComponentsWithStats(m); m = (l == 1 + st[1:, 4].argmax()).astype(np.float32)
    return blur(cv2.resize(m, (W, H), interpolation=cv2.INTER_LINEAR), 1.2)
def strokes(key, f, name=None, n=15000, L=70, wd=17, jit=.07, seed=1):
    """A map of moments: thousands of tapered strokes that follow the shapes of the picture `name`. f(x, y): the moment of a place, in seconds."""
    src = hashlib.md5(open(__file__, 'rb').read()).hexdigest()[:6]; q = np.random.default_rng(seed); px, py = q.uniform(0, W, n), q.uniform(0, H, n); T = np.asarray(f(px / K, py / K), np.float64) + q.normal(0, jit, n)
    p = f'{CACHE}/st_{hashlib.md5(T.tobytes() + repr((name, L, wd, src)).encode()).hexdigest()[:14]}.npy'
    if os.path.exists(p): return np.load(p)
    A = grain_angle(name) if name else np.full((H, W), -.5, np.float32); m = np.full((H, W), 999., np.float32)
    for i in np.argsort(-T):
        a = A[int(py[i]), int(px[i])] + q.normal(0, .14); l = L * q.uniform(.5, 1.3); dx, dy = math.cos(a) * l / 2, math.sin(a) * l / 2; s = 1 if q.random() < .5 else -1; e = wd * q.uniform(.5, 1.2)
        for u in range(5): a0, a1 = -1 + .4 * u, -.6 + .4 * u; cv2.line(m, (int(px[i] + s * dx * a0), int(py[i] + s * dy * a0)), (int(px[i] + s * dx * a1), int(py[i] + s * dy * a1)), float(T[i] + .03 * u), max(1, int(e * (1 - .55 * abs(u - 2) / 2))))
    bad = m > 900; m[bad] = blur(np.where(bad, 0, m), 9)[bad] / np.maximum(blur((~bad).astype(np.float32), 9)[bad], .02); np.save(f'{p}.{os.getpid()}.npy', m); os.replace(f'{p}.{os.getpid()}.npy', p); return m
def spread(t0, d, *pts):
    """From these points outwards, over d seconds (the farthest corner is the end)."""
    def f(x, y): r = np.min([np.hypot(x - a, y - b) for a, b in pts], 0); return t0 + d * (r / 1000) ** .8
    return f

# ---- what is laid on the page
class Layer:
    """One state of the picture. T: the map of moments. lines=True: its lines first, then its colours `wait` seconds later; False: it grows straight out of what was there."""
    def __init__(s, col, T, lines=True, wait=.38, soak=.75, only=None, soft=.07):
        s.col, s.T, s.lines, s.wait, s.soak, s.soft = np.asarray(col, np.float32), T, lines, wait, soak, soft
        if lines: s.pl = plate_of(s.col); s.T2 = T + .16 * noise(31, 24) if only is None else None
        if lines and only is not None: s.col = s.pl * (1 - only[..., None]) + s.col * only[..., None]; s.T2 = T + .16 * noise(31, 24)
        s.a, s.b = float(T[T < INF / 2].min()) if (T < INF / 2).any() else INF, float(T[T < INF / 2].max()) if (T < INF / 2).any() else INF; s.full = not (T > INF / 2).any()
    def cover(s, t): return sm(t - s.T, 0, s.soft)
    def look(s, t):
        if not s.lines or t > s.b + s.wait + s.soak + .8: return s.col
        k = sm(t - s.T2 - s.wait, 0, s.soak)[..., None]; return s.pl * (1 - k) + s.col * k
class Scene:
    def __init__(s, *layers, moves=(), extras=(), slide=0): s.L, s.moves, s.extras, s.slide, s.on = layers, moves, extras, slide, layers[0].a
    def __call__(s, t):
        l = s.L[0]; a = l.look(t).copy(); c = l.cover(t) if t < l.b + .2 else None
        for l in s.L[1:]:
            if t < l.a: continue
            k = l.cover(t) if (t < l.b + .2 or not l.full) else None; a = l.look(t).copy() if k is None else a * (1 - k[..., None]) + l.look(t) * k[..., None]
        for e in s.extras:
            a = e(a, t)
            if c is not None and hasattr(e, 'ink'): c = np.maximum(c, e.ink(t))             # a word writes itself above the drawing, even where the drawing has not arrived
        if s.moves:
            dx, dy = 0., 0.
            for m in s.moves: u, v = m(t); dx, dy = dx + u, dy + v
            a = cv2.remap(a.astype(np.float32), xx + np.float32(dx), yy + np.float32(dy), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        return a, c

# ---- small life
def blob(x, y, rx, ry): return np.exp(-(((ux - x) / rx) ** 2 + ((uy - y) / ry) ** 2)).astype(np.float32)
def wind(spots, amp=2.6, sp=2.0, since=-9):
    m = sum(blob(*s[:4]) * (s[4] if len(s) > 4 else 1) for s in spots) * amp; p = ux * .024 + uy * .016
    def f(t): g = ramp(t, since, since + 1); q = np.sin(t * sp + p) + .4 * np.sin(1.7 * t * sp + ux * .06); return m * q * g, m * .4 * np.cos(.9 * t * sp + ux * .03) * g
    return f
def water(mask, amp=2.2):
    def f(t): return mask * amp * np.sin(uy * .22 + t * 2.3 + 1.2 * np.sin(ux * .012 + t * .7)), mask * .7 * amp * np.sin(ux * .05 - t * 1.9 + uy * .1)
    return f
def smoke(spots, amp=3.4):
    """spots: x, foot, height, half width."""
    m = sum(np.exp(-((ux - x) / w) ** 2) * sm(y - uy, 0, 24) * (1 - sm(y - uy, h, h + 20)) * (.35 + .65 * np.clip((y - uy) / h, 0, 1)) for x, y, h, w in spots).astype(np.float32) * amp
    return lambda t: (m * np.sin(uy * .07 + t * 2.0), 0.)
def flame(spots):
    """An open flame licks and its light breathes. spots: x, foot, height, reach of the light."""
    m = sum(blob(x, y - h * .55, h * .42, h * .62) * sm(y - uy, 2, h * .5) for x, y, h, _ in spots); g = sum(blob(x, y - h * .4, r, r * .8) for x, y, h, r in spots)
    move = lambda t: (m * (2.6 * math.sin(t * 9.1) + 1.8 * math.sin(t * 14.3 + 1)) * np.sin(uy * .05 + t * 7), m * 2.4 * math.sin(t * 11.7))
    def light(a, t): v = .045 * math.sin(t * 7.3) + .03 * math.sin(t * 12.1 + 2); return a * (1 + g * v)[..., None]
    return move, light

# ---- ink: words, seals, texts
def word(txt, size, x, y, at, dur=.75, ink=INK, center=False):
    """A name or a date, written from left to right in the film's brush (x, y: left end and middle of the word)."""
    import brushfont; m = np.asarray(brushfont.mask(txt, int(size * K)), np.float32) / 255; h, w = m.shape; X, Y = int(x * K - (w / 2 if center else 20)), int(y * K - h / 2); M = np.zeros((H, W), np.float32); assert 0 <= Y and Y + h <= H and 0 <= X and X + w <= W, f'{txt} leaves the page'; M[Y:Y + h, X:X + w] = m; n = noise(23, 5)
    def k_(t): return M * sm(X + (w + 60) * (t - at) / dur - xx + 9 * n, 0, 34) * .95 if t >= at else M * 0
    def f(a, t):
        if t < at: return a
        k = k_(t)[..., None]; return a * (1 - k) + ink * k
    f.ink = k_; return f
def cjk(size): from PIL import ImageFont; return ImageFont.truetype(HERE + '/assets/fonts/YujiBoku-subset.ttf', size)
def columns(cols, size, right, top, gap, at, dur, ink=INK, clip=None, step=1.03):
    """A text written by hand: column after column from the right, each from top to bottom."""
    from PIL import Image, ImageDraw; im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im); T = np.full((H, W), INF, np.float32); n = sum(map(len, cols)); s = size * K; i = 0
    for c, col in enumerate(cols):
        for j, ch in enumerate(col): x, y = (right - c * gap) * K, (top + j * size * step) * K; d.text((x, y), ch, font=cjk(int(s)), fill=255, anchor='mm'); t0 = at + dur * i / n; i += 1; b = (np.abs(xx - x) < gap * K / 2) & (np.abs(yy - y) <= s * step / 2); T[b] = t0 + (yy[b] - y + s / 2) / s * dur / n
    M = np.asarray(im, np.float32) / 255 * np.clip(.93 + .05 * noise(9, 2), .7, 1) * (1 if clip is None else clip)
    def f(a, t):
        if t < at: return a
        k = (M * sm(t - T, 0, .05))[..., None] * .92; return a * (1 - k) + ink * k
    return f
def seal(txt, size, x, y, at, rot=-2.):
    """A square red seal (txt: four characters), pressed at the moment `at`: it comes down, then the ink stays, uneven like real paste."""
    from PIL import Image, ImageDraw; n = int(size * K); q = Image.new('L', (n, n), 0); d = ImageDraw.Draw(q); b = max(3, n // 22); d.rectangle((0, 0, n - 1, n - 1), fill=255); d.rectangle((b, b, n - 1 - b, n - 1 - b), fill=0); c = (n - 3 * b) / 2
    for ch, (i, j) in zip(txt, ((1, 0), (1, 1), (0, 0), (0, 1))): d.text((1.5 * b + c * (i + .5), 1.5 * b + c * (j + .5)), ch, font=cjk(int(c * 1.02)), fill=255, anchor='mm', stroke_width=max(1, n // 130))
    q = q.rotate(rot, Image.BICUBIC, expand=True); m = np.asarray(q, np.float32) / 255; g = np.clip(.90 + .16 * noise(17, 2.2) + .10 * noise(18, 14), .25, 1)
    def f(a, t):
        u = t - at
        if u < -.10: return a
        z = 1 + 1.1 * max(0., -u / .10); al = .35 + .65 * ramp(u, -.10, 0); k = cv2.resize(m, None, fx=z, fy=z, interpolation=cv2.INTER_LINEAR); h, w = k.shape; X, Y = int(x * K - w / 2), int(y * K - h / 2); M = np.zeros((H, W), np.float32); x0, y0 = max(0, X), max(0, Y); e = k[y0 - Y:H - Y, x0 - X:W - X]; M[y0:y0 + e.shape[0], x0:x0 + e.shape[1]] = e
        if u < 0: M = blur(M, 1 + 30 * -u)
        k = (M * g * al)[..., None]; return a * (1 - k) + (RED * (.35 + .65 * a / 235)) * k
    return f

# ---- the act
SC, END, NAME = [], 0., ''
@functools.lru_cache(maxsize=3)
def scene(i): return SC[i][1]()
def frame(t):
    i = max((j for j, s in enumerate(SC) if t >= s[0]), default=0); F, c = scene(i)(t)
    if c is not None and c.min() < .999: P = scene(i - 1)(t)[0] if i else paper().astype(np.float32); F = P * (1 - c[..., None]) + F * c[..., None]
    return F.clip(0, 255).astype(np.uint8)
def one(a):
    lo, hi, p = a; q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-c:v', 'libx264', '-crf', '15', '-preset', 'fast', '-pix_fmt', 'yuv420p', '-threads', '1', p + '.tmp.mp4'], stdin=subprocess.PIPE)
    for i in range(lo, hi): q.stdin.write(frame(i / FPS).tobytes())
    q.stdin.close(); q.wait(); os.replace(p + '.tmp.mp4', p); return p
def sheet(ts, out, c=3, w=640):
    h = w * 9 // 16; ts = sorted(ts)
    with Pool(4) as p: fs = p.map(frame, ts, max(1, math.ceil(len(ts) / 8)))
    s = np.zeros((h * math.ceil(len(ts) / c), w * c, 3), np.uint8)
    for i, f in enumerate(fs): g = cv2.resize(f, (w, h), interpolation=cv2.INTER_AREA).copy(); cv2.putText(g, f'{ts[i]:.1f}', (6, 18), 0, .55, (200, 0, 0), 2); s[i // c * h:i // c * h + h, i % c * w:i % c * w + w] = g
    cv2.imwrite(out, s[..., ::-1])
def run(sc, end, name):
    """still t t ...: a sheet of moments; nothing: the whole act; numbers: only these parts of 2 s."""
    globals().update(SC=sc, END=end, NAME=name); av = sys.argv[1:]
    if av and av[0].startswith('still'): return sheet([float(x) for x in av[1:]], f'{OUT}/{av[0]}_{name}.png')
    n = round(end * FPS); st = 2 * FPS; jobs = [(a, min(n, a + st), f'{OUT}/{name}_{a // st:02d}.mp4') for a in range(0, n, st)]; only = [int(x) for x in av]; todo = [j for i, j in enumerate(jobs) if not only or i in only]
    for j in todo: os.path.exists(j[2]) and os.remove(j[2])
    with Pool(4) as p: p.map(one, todo, 1)
    if all(os.path.exists(j[2]) for j in jobs) and os.path.exists(f'{OUT}/{name}.wav'): join(jobs, name)
def join(jobs, name):
    open(f'{OUT}/{name}.txt', 'w').write(''.join(f"file '{j[2]}'\n" for j in jobs)); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{OUT}/{name}.txt', '-i', f'{OUT}/{name}.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', f'{OUT}/{name}.mp4'], check=True)
GAP = {}                                                         # silence after a clip (the clips themselves are never touched)
def clock(first, last, gap=.30):
    a, t = {}, 0.
    for k in range(first, last + 1): a[k] = t; w = wave.open(f'{HERE}/audio/{k}.wav'); t += w.getnframes() / w.getframerate() + GAP.get(k, gap)
    return a, t - GAP.get(last, gap)
