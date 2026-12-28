"""Small repairs on ChatGPT's paintings: src/CODE.orig.png -> src/CODE.png.
G10, G11: the landowner's one mole is on his left cheek (G09): the extra one on his right cheek goes.
G14, G01: a shape cut straight by the edge of the picture ends in a ragged wash instead."""
import os, shutil
import cv2, numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'aquarelle', 'src')
def start(c):
    o = f'{D}/{c}.orig.png'
    if not os.path.exists(o): shutil.copy(f'{D}/{c}.png', o)
    return cv2.imread(o)
def cover(a, c, src, r):
    """Covers the spot c with the brushwork found at src."""
    m = np.zeros(a.shape[:2], np.uint8); cv2.circle(m, c, r, 255, -1)
    w = cv2.GaussianBlur(m, (0, 0), 1.4).astype(np.float32)[..., None] / 255
    sh = np.roll(a, (c[1] - src[1], c[0] - src[0]), (0, 1)).astype(np.float32)
    return np.clip(a * (1 - w) + sh * w, 0, 255).astype(np.uint8)
def ragged(a, side, depth=26, seed=3):
    """The wash stops at an uneven, slightly darker rim before the edge."""
    h, w = a.shape[:2]; rng = np.random.default_rng(seed)
    n = sum(k * (lambda v: v / np.abs(v).max())(cv2.GaussianBlur(rng.normal(0, 1, (h, 1)).astype(np.float32), (1, 0), 1, sigmaY=s)) for s, k in ((28, .5), (7, .32), (2, .18)))[:, 0]
    lim = depth * (0.55 + 0.45 * n)
    x = np.arange(w)[None, :]; d = (w - 1 - x if side == 'R' else x) - lim[:, None]
    keep = np.clip(d / 1.6 + .5, 0, 1)[..., None]; rim = (np.exp(-np.maximum(d, 0) / 2.2) * (d > 0))[..., None]
    b = a.astype(np.float32); b = b * (1 - .22 * rim * (b.min(2, keepdims=True) < 225))
    return np.clip(b * keep + 253 * (1 - keep), 0, 255).astype(np.uint8)
if __name__ == '__main__':
    cv2.imwrite(f'{D}/G10.png', cover(start('G10'), (404, 627), (404, 655), 9))
    cv2.imwrite(f'{D}/G11.png', cover(start('G11'), (690, 245), (694, 262), 7))
    cv2.imwrite(f'{D}/G14.png', ragged(start('G14'), 'R'))
    cv2.imwrite(f'{D}/G01.png', ragged(start('G01'), 'L'))
