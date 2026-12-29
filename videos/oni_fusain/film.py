"""What every act of the charcoal film shares: the frames, the chalk wipe between two pictures, the render.
Usage in an act: film.run(SC, CUTS, END, name)."""
import sys, os, subprocess, functools
from act1 import *                                             # the drawing tools (light, chalk strokes, fire, wind, sparks)
import act1 as _a1
_bend = _a1.bend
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
def chalk_word(txt, size, cx, cy, seed=23):
    m = word(txt, size); o = np.zeros((H, W), np.float32)
    if m is None: return o, 0, 1
    X, Y = int(cx * K - m.shape[1] / 2), int(cy * K - m.shape[0] / 2); o[Y:Y + m.shape[0], X:X + m.shape[1]] = m; return o * np.clip(.86 + .16 * noise(seed, 1.1), .35, 1), X, m.shape[1]
def write(a, w, n, k, gl=1.):
    m, x, wd = w; q = (m * sm(x - 20 + (wd + 60) * k - xx + 14 * n, 0, 40))[..., None] * .93; return a * (1 - q) + rgb(236, 222, 198) * gl * q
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
def clock(first, last):
    """When each clip starts: one after the other, as in the published film (so its music fits)."""
    import wave; a, t = {}, 0.
    for k in range(first, last + 1): a[k] = t; w = wave.open(f'{ONI}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
    return a, t + 1.2
