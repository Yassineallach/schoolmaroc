"""G06 and G08: ChatGPT put the club's ring on the thick end; on every other picture it is on the handle.
Takes the ring off (inpainting, with the wash's grain put back). Reads src/CODE.orig.png, writes src/CODE.png."""
import os, shutil
import cv2, numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'aquarelle', 'src')
def ring(shape, c, axes, ang, hole=None):
    m = np.zeros(shape[:2], np.uint8); cv2.ellipse(m, c, axes, ang, 0, 360, 255, -1); return m
def run(code, mask, keep=None, grain=.8):
    o, p = f'{D}/{code}.orig.png', f'{D}/{code}.png'
    if not os.path.exists(o): shutil.copy(p, o)
    a = cv2.imread(o); m = mask(a.shape)
    f = cv2.inpaint(a, m, 7, cv2.INPAINT_TELEA).astype(np.float32)
    b = a.astype(np.float32); g = b - cv2.GaussianBlur(b, (0, 0), 3)          # the paper's grain, from just beside
    dx = keep; g = np.roll(g, dx, (0, 1))
    w = cv2.GaussianBlur(m, (0, 0), 1.2).astype(np.float32)[..., None] / 255
    cv2.imwrite(p, np.clip(b * (1 - w) + (f + g * grain) * w, 0, 255).astype(np.uint8))
run('G08', lambda s: cv2.bitwise_or(ring(s, (1264, 704), (25, 27), 0), ring(s, (1257, 688), (10, 12), 0)), (0, 62))
run('G06', lambda s: ring(s, (262, 941), (43, 40), 0), (-20, 90), .15)
# G06: the end of the club was under the ring: close its outline again, a hand-drawn curve in the picture's own ink
p = f'{D}/G06.png'; a = cv2.imread(p).astype(np.float32); k = 8
u = np.linspace(0, 1, 90)[:, None]; P = np.array([(265, 893), (272, 921), (262, 957), (222, 963)], float)
c = (1-u)**3*P[0] + 3*(1-u)**2*u*P[1] + 3*(1-u)*u*u*P[2] + u**3*P[3]
c += cv2.GaussianBlur(np.random.default_rng(4).normal(0, 6, c.shape).astype(np.float32), (1, 0), 5, sigmaY=5) * .45
m = np.zeros((a.shape[0]*k//4, a.shape[1]*k//4), np.uint8)
cv2.polylines(m, [np.round(c * k / 4 * 16).astype(np.int32)], False, 255, 5, cv2.LINE_AA, 4)
w = cv2.resize(m, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255 * .9
cv2.imwrite(p, np.clip(a * (1 - w) + np.array([182, 98, 16], np.float32) * w, 0, 255).astype(np.uint8))
# G06: the filled patch is smoother than the wash around it: the same grain, measured beside it
a = cv2.imread(p).astype(np.float32); hp = a - cv2.GaussianBlur(a, (0, 0), 2.5)
sd = hp[830:925, 190:235].std()
n = cv2.GaussianBlur(np.random.default_rng(6).normal(0, 1, a.shape[:2]).astype(np.float32), (0, 0), 1.1); n *= sd / n.std()
w = cv2.GaussianBlur(ring(a.shape, (262, 941), (43, 40), 0), (0, 0), 2).astype(np.float32) / 255
w *= np.clip((250 - a.min(2)) / 90, 0, 1)                                    # none on bare paper
cv2.imwrite(p, np.clip(a + (n * w)[..., None] * np.array([.5, 1, 1.5], np.float32), 0, 255).astype(np.uint8))
