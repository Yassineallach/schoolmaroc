"""The channel's own outro artwork (O01, O03-O06) turned into charcoal: the traveller on warm paper, the signs in chalk on the black ground.   python3 outro_art.py"""
import cv2, numpy as np
from act1 import *
O = os.path.dirname(os.path.abspath(__file__)) + '/../oni/assets/aquarelle/src/'
rd = lambda n: cv2.imread(O + n + '.png')[..., ::-1].astype(np.float32)
def tile(n, box, h=H, w=W, seed=9, p=112):
    """The grain of a clean piece of paper, sewn over any surface from pieces taken at random (no pattern repeats)."""
    x0, y0, x1, y1 = [int(v * K) for v in box]; a = load(n).mean(2); hp = (a / np.maximum(blur(a, 7), 1) - 1)[y0:y1, x0:x1]; r = np.random.default_rng(seed); win = np.outer(np.hanning(p), np.hanning(p)).astype(np.float32); T, V = np.zeros((h + p, w + p), np.float32), np.full((h + p, w + p), 1e-6, np.float32)
    for y in range(0, h, 28):
        for x in range(0, w, 28): u, v = r.integers(hp.shape[1] - p), r.integers(hp.shape[0] - p); T[y:y + p, x:x + p] += hp[v:v + p, u:u + p] * win; V[y:y + p, x:x + p] += win ** 2
    T = T / np.sqrt(V); T = T[p // 2:h + p // 2, p // 2:w + p // 2]; return 1 + T / T.std()
def ramp3(l, st): return np.stack([np.interp(l, [s for s, _ in st], [c[i] for _, c in st]) for i in range(3)], -1).astype(np.float32)
def save(n, a): cv2.imwrite(os.path.dirname(os.path.abspath(__file__)) + f'/img/{n}.png', a.clip(0, 255).astype(np.uint8)[..., ::-1])
if __name__ == '__main__':
    g = tile('C41', (1000, 20, 1240, 200)) 
    a = cv2.resize(rd('O01')[142:142 + 838, 22:22 + 1490], (W, H), interpolation=cv2.INTER_CUBIC); l = a @ np.float32([.45, .45, .10]); l = np.clip((l - np.percentile(l, .5)) / (np.percentile(l, 90) - np.percentile(l, .5)), 0, 1); l = np.clip(l + .5 * (l - blur(l, 1.6)) + .25 * (l - blur(l, 25)), 0, 1) ** 1.45
    l = np.clip(l * (1 + (g - 1) * .13), 0, 1.06); im = ramp3(l, [(0, (20, 19, 21)), (.3, (74, 70, 72)), (.6, (150, 137, 126)), (.85, (226, 190, 150)), (1, (250, 214, 170))])
    sky = np.clip(1 - yy / (330 * K), 0, 1); im *= (1 - .10 * sky * np.clip(noise(420, 60), 0, 1.5))[..., None]
    s = load('C28'); x0, y0, x1, y1 = [int(v * K) for v in (235, 120, 400, 262)]; sx, sy, r = 1210, 118, 66; d = np.hypot(xx / K - sx, yy / K - sy); m = sm(r - d, -1.5, 1.5) * sm(blur(l, 3), .70, .86); im = im * (1 - m[..., None]) + rgb(238, 128, 62) * (1 + .08 * (g - 1))[..., None] * m[..., None]; save('E42', im)
    dk = tile('C02', (4, 4, 190, 330)); save('E00', rgb(17, 16, 16) * (1 + .33 * (dk - 1).clip(-1.5, 4))[..., None])
    ch = tile('C41', (1000, 20, 1240, 200), 1024, 1536)
    for n, c in (('O03', (226, 104, 44)), ('O04', (238, 224, 204)), ('O05', (238, 224, 204)), ('O06', (238, 224, 204))):
        a = rd(n); l = a @ np.float32([.45, .45, .10]); e = np.clip((np.percentile(l, 98) - l) / (np.percentile(l, 98) - np.percentile(l, 1)), 0, 1); e = np.clip((e - .05) * 1.6, 0, 1) ** .75; e = e * np.clip(.86 + (ch - 1) * .20, .12, 1.15); np.save(os.path.dirname(os.path.abspath(__file__)) + f'/out/{n}.npy', np.dstack([np.clip(e, 0, 1.1).astype(np.float32)]))
