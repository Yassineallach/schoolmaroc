"""Smoke as the drawing material (the user's reference: a scribe's hands and tablet made of blue smoke).

The picture is not moved as a whole and no smoke is laid over it: its own ink is carried by moving
air. Every frame, each pixel of the painting is fetched from upstream along a curl-noise velocity
field (divergence-free, so the smoke swirls and curls instead of spreading or shrinking), the way a
fluid carries dye.

* Three layers move independently, each with its own field:
    body     the painting blurred: the masses, moved gently, so the objects stay recognisable;
    strands  the painting minus the body: the fine strands and edges, moved more;
    wisps    the thin parts (low density), dragged out into long trails that curl along the flow.
  body + strands is exactly the painting when the air is still, so nothing is lost or added.
* Thin parts move more than dense ones (the cores hold their shape, the edges keep deforming).
* Flow-map animation: the fetch distance grows with time and is reset, in three phases a third of a
  period apart, cross-faded with weights that always sum to one, so the smoke streams continuously without drifting away from the drawing.
* The fields change with time (sums of travelling waves), so the currents themselves turn and curl.
* A slow wandering zone loosens one area at a time: its smoke frays into wisps and grows thin, then
  gathers again as the zone moves on.
* At the start the smoke gathers out of loose wisps into the picture.

    python smoke.py assets/smoke/G01.png out/smoke_G01.mp4 [seconds]
    SMOKE_LOOK=white python smoke.py ...      # white smoke on black
"""
import os
import subprocess
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

S = 1080                     # the picture's size in the frame (square)
W, H, FPS = 1920, 1080, 30
C = 4                        # the velocity fields are computed on a grid C times coarser
P = 3.2                      # flow-map period (s)
GATHER = 2.5                 # the smoke gathers into the picture over this long

_G = {}
WHITE = os.environ.get('SMOKE_LOOK', '') == 'white'     # white smoke on a black ground


def _waves(seed, n=22, lmin=70, lmax=520, speed=1.0):
    r = np.random.default_rng(seed)
    lam = np.exp(r.uniform(np.log(lmin), np.log(lmax), n))
    th = r.uniform(0, 2 * np.pi, n)
    k = 2 * np.pi / lam
    kx, ky = k * np.cos(th), k * np.sin(th)
    amp = lam / lam.sum()
    w = r.uniform(0.25, 0.9, n) * speed * r.choice([-1, 1], n)
    ph = r.uniform(0, 2 * np.pi, n)
    return kx, ky, amp, w, ph


def _field(wv, t, rise=0.25):
    """Velocity (vy, vx) on the coarse grid, RMS about 1, plus a slight rise."""
    kx, ky, amp, w, ph = wv
    g = S // C
    yy, xx = np.mgrid[0:g, 0:g].astype(np.float32) * C
    vx = np.zeros((g, g), np.float32)
    vy = np.zeros((g, g), np.float32)
    for i in range(len(kx)):
        c = amp[i] * np.cos(kx[i] * xx + ky[i] * yy + w[i] * t + ph[i])
        vx += c * ky[i]
        vy -= c * kx[i]
    s = np.sqrt((vx ** 2 + vy ** 2).mean()) + 1e-6
    return np.stack([vy / s - rise, vx / s])


def _scalar(wv, t):
    kx, ky, amp, w, ph = wv
    g = S // C
    yy, xx = np.mgrid[0:g, 0:g].astype(np.float32) * C
    f = np.zeros((g, g), np.float32)
    for i in range(len(kx)):
        f += amp[i] * np.sin(kx[i] * xx + ky[i] * yy + w[i] * t + ph[i])
    return f / (f.std() + 1e-6)


def _up(a):
    return np.asarray(Image.fromarray(a.astype(np.float32), 'F').resize((S, S), Image.BILINEAR))


def _trace(V, amp, dist, steps):
    """Backward trace from every pixel along V (2, g, g) for dist px (per-pixel scaled by amp)."""
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    py, px = yy.copy(), xx.copy()
    d = dist * amp / steps
    for _ in range(steps):
        cy, cx = py / C, px / C
        vy = ndi.map_coordinates(V[0], [cy, cx], order=1, mode='nearest')
        vx = ndi.map_coordinates(V[1], [cy, cx], order=1, mode='nearest')
        py -= vy * d
        px -= vx * d
    return py, px


def _fetch(img, py, px):
    if img.ndim == 2:
        return ndi.map_coordinates(img, [py, px], order=1, mode='constant', cval=0.0)
    return np.stack([ndi.map_coordinates(img[..., c], [py, px], order=1, mode='constant', cval=0.0)
                     for c in range(img.shape[2])], -1)


def setup(path):
    im = Image.open(path).convert('RGB').resize((S, S), Image.LANCZOS)
    ink = 1 - np.asarray(im, np.float32) / 255
    body = ndi.gaussian_filter(ink, (6, 6, 0))
    strands = ink - body
    d = ndi.gaussian_filter(ink.mean(2), 4)
    d = d / (np.percentile(d, 99.5) + 1e-6)
    amp = (0.3 + 0.7 * np.clip(1 - d, 0, 1) ** 1.6).astype(np.float32)
    thin = (ink.mean(2) * np.clip(1 - d / 0.55, 0, 1) * (d > 0.04)).astype(np.float32)
    blue = (ink.reshape(-1, 3)[ink.mean(2).ravel() > 0.25].mean(0) + 1e-3)
    blue = blue / blue.max()
    _G.update(peak=float(np.percentile(ink.mean(2), 99.7)) + 1e-6, body=body, strands=strands, amp=amp, thin=thin, blue=blue.astype(np.float32),
              wb=_waves(11, speed=0.5), ws=_waves(23, lmin=50, lmax=300, speed=0.8),
              ww=_waves(37, lmin=40, lmax=260, speed=1.1), wz=_waves(51, n=6, lmin=500, lmax=900, speed=0.35))


def _flowmap(img, wv, t, speed, amp, steps=3):
    out = 0
    V = _field(wv, t)
    for j in (0.0, 1 / 3, 2 / 3):                                   # three phases: sin^2 weights sum to 1.5,
        u = (t / P + j) % 1.0                                       # so the sharpness never pulses
        wgt = np.sin(np.pi * u) ** 2 / 1.5                          # 0 at the reset
        py, px = _trace(V, amp, (u - 0.5) * P * speed, steps)
        out = out + wgt * _fetch(img, py, px)
    return out


def render(t):
    g = _G
    e = float(np.clip(t / GATHER, 0, 1))
    e = e * e * (3 - 2 * e)
    loose = 1 + 5.0 * (1 - e)                                         # gathering: wild, then calm
    zone = np.clip((_up(_scalar(g['wz'], t)) - 0.7) / 0.6, 0, 1)     # the area fraying right now
    zone = zone * zone * (3 - 2 * zone)
    amp = g['amp'] * (1 + 1.8 * zone) * loose
    body = _flowmap(g['body'], g['wb'], t, 14, amp)
    strands = _flowmap(g['strands'], g['ws'], t + 7.0, 30, amp)
    # wisps: the thin parts dragged out along their own current into curling trails
    Vw = _field(g['ww'], t + 13.0, rise=0.45)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    py, px = yy.copy(), xx.copy()
    wisp = np.zeros((S, S), np.float32)
    step = 11.0 * g['amp'] * (1 + 1.5 * zone) * loose
    for k, wk in enumerate((0.0, 0.55, 0.42, 0.32, 0.24, 0.17, 0.11, 0.07)):
        if k:
            cy, cx = py / C, px / C
            py -= ndi.map_coordinates(Vw[0], [cy, cx], order=1, mode='nearest') * step
            px -= ndi.map_coordinates(Vw[1], [cy, cx], order=1, mode='nearest') * step
            wisp += wk * ndi.map_coordinates(g['thin'], [py, px], order=1, mode='constant')
    ink = (body + strands * (1 - 0.5 * zone[..., None])) * (1 - 0.35 * zone[..., None])
    ink = ink + (0.55 + 0.6 * zone)[..., None] * wisp[..., None] * g['blue'] * 0.6
    ink = np.clip(ink * (0.25 + 0.75 * e), 0, 1)
    if WHITE:                                                       # white smoke on black: light, not ink
        v = np.clip(ink.mean(2) / g['peak'], 0, 1) ** 0.9
        v = np.clip(v + 0.35 * ndi.gaussian_filter(v, 6), 0, 1)     # a faint glow, as smoke lit in the dark
        rgb = np.repeat((255 * v)[..., None], 3, 2).astype(np.uint8)
    else:
        rgb = (255 * (1 - ink)).astype(np.uint8)
    fr = np.full((H, W, 3), 0 if WHITE else 255, np.uint8)
    x0 = (W - S) // 2
    fr[:, x0:x0 + S] = rgb
    return fr.tobytes()


def _init(path):
    setup(path)


if __name__ == '__main__':
    src, out = sys.argv[1], sys.argv[2]
    secs = float(sys.argv[3]) if len(sys.argv) > 3 else 12
    ff = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                           '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '18', '-preset', 'medium',
                           '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out], stdin=subprocess.PIPE)
    ts = [f / FPS for f in range(int(secs * FPS))]
    with Pool(4, initializer=_init, initargs=(src,)) as pool:
        for i, fr in enumerate(pool.imap(render, ts, chunksize=2)):
            ff.stdin.write(fr)
            if i % 60 == 0:
                print('frame', i, flush=True)
    ff.stdin.close()
    ff.wait()
    print('done', out)
