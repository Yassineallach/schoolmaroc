"""The thumbnail: Aterui's engraved portrait cut out on black, two lines of white capitals at the left.
python3 tools/thumbnail.py OUT.jpg [rim] [scale] [shift]      rim = a thin edge of the picture's own paper, as if cut with scissors"""
import sys, os, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); S = 2; W, H = 1280 * S, 720 * S
rim = 'rim' in sys.argv; n = [float(v) for v in sys.argv[2:] if v != 'rim']; Z = (n[0] if n else 1.18) * S; CX = (n[1] if len(n) > 1 else 930) * S
a = cv2.imread(HERE + '/assets/gravure/aterui.png').astype(np.float32); h, w = a.shape[:2]
K = 3; a = cv2.resize(a, (w * K, h * K), interpolation=cv2.INTER_LANCZOS4)
paper = np.median(a[:, :300 * K].reshape(-1, 3), 0); L = a.mean(2); pl = paper.mean()
ink = np.clip((pl - 28 - cv2.GaussianBlur(L, (0, 0), .8)) / 95, 0, 1)                     # how much ink covers the paper
wall = cv2.morphologyEx((ink > .25).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (5, 5)))
free = np.pad(wall == 0, 1, constant_values=True); free[-1] = False                       # the paper outside, reached from the edges (not from below)
lab, _ = ndi.label(free); out = np.isin(lab, [lab[1, 1], lab[1, -2]])[1:-1, 1:-1]
solid = ~out; q, k = ndi.label(solid); solid = q == 1 + np.argmax(ndi.sum(solid, q, range(1, k + 1)))               # the man alone: no specks of the paper
if '--mask' in sys.argv: cv2.imwrite('/tmp/mask.png', solid.astype(np.uint8) * 255)
# loose strands: thin ink outside the body keeps only its ink; paper shut in between strands is opened
body = cv2.morphologyEx(solid.astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(2, (int(9 * K),) * 2)) > 0
yy, xx = np.mgrid[0:h * K, 0:w * K]; head = yy < 455 * K
pale = (L > pl - 45) & head & solid; pl_, k = ndi.label(pale); face = np.hypot((xx / K - 892) / 118, (yy / K - 270) / 150) < 1
inner = set(np.unique(pl_[face])) - {0}; pale &= ~np.isin(pl_, list(inner)) & ~face
skin = cv2.dilate(np.isin(pl_, list(inner)).astype(np.uint8), np.ones((9, 9))) > 0; pale = (cv2.dilate(pale.astype(np.uint8), cv2.getStructuringElement(2, (13, 13))) > 0) & (L > 88) & ~skin & ~face & head
keep = np.zeros(L.shape, np.uint8); cv2.fillPoly(keep, [(np.array([(800, 122), (985, 122), (1003, 150), (1008, 236), (1050, 236), (1050, 320), (1024, 352), (770, 352), (736, 320), (736, 240), (776, 236), (786, 150)]) * K).astype(np.int32)], 1)
pale &= (keep == 0) & (yy < 412 * K)                                                       # never the forehead, the ears or the collar
side = (np.abs(xx / K - 893) > 125) & (yy > 225 * K) & (yy < 425 * K); B = cv2.GaussianBlur(a[..., 0], (0, 0), 1.2)
bit = side & solid & (B > 172); pale |= (cv2.dilate(bit.astype(np.uint8), cv2.getStructuringElement(2, (11, 11))) > 0) & side & (L > 88) & (B > 108) & (a[..., 2] - a[..., 0] < 78)   # paper beside the ears: paler and less orange than skin
alpha = np.where(solid & (body | ~head) & ~pale, 1., ink * solid)
alpha = np.where(head, alpha, solid.astype(np.float32)); alpha = cv2.GaussianBlur(alpha.astype(np.float32), (0, 0), .9)
c = a.copy(); near = cv2.erode(solid.astype(np.uint8), np.ones((9, 9))) == 0                                  # the outline: no paper colour in its soft edge
if not rim:
    c[near & (L > 75)] = (38, 40, 44); c[pale] = (38, 40, 44); alpha[pale] = 0
    strand = head & ~body; c[strand] = (74, 82, 92)                                                             # loose hairs: one even tone, or they vanish on black
g = c + .35 * (c - cv2.GaussianBlur(c, (0, 0), 2.2 * K)); y = g.mean(2, keepdims=True); g = y + (g - y) * .98; g = np.clip((g - 128) * 1.12 + 134, 0, 255)
M = np.float32([[Z / K, 0, CX - 892 * Z], [0, Z / K, (n[2] if len(n) > 2 else 6) * S]])
warp = lambda q, f=cv2.INTER_AREA: cv2.warpAffine(cv2.GaussianBlur(q, (0, 0), max(.01, .35 * K / Z)) if K > Z else q, M, (W, H), flags=cv2.INTER_CUBIC)
A = np.clip(warp(alpha), 0, 1)[..., None]; G = warp(g); F = np.zeros((H, W, 3), np.float32)
if rim:
    s = cv2.morphologyEx(np.pad((A[..., 0] > .35).astype(np.uint8), 60, mode='edge'), cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (45, 45)))
    s = cv2.dilate(s, cv2.getStructuringElement(2, (17, 17))).astype(np.float32); s = cv2.GaussianBlur(s, (0, 0), 7); s = np.clip((s - .5) * 6 + .5, 0, 1)[60:-60, 60:-60, None]
    P = warp(np.broadcast_to(paper, a.shape).astype(np.float32).copy()); P = np.broadcast_to(paper, F.shape) * (1 + .03 * np.random.default_rng(3).standard_normal((H, W, 1))); F = P * s
F = F * (1 - A) + G * A; im = Image.fromarray(np.clip(F, 0, 255)[..., ::-1].astype(np.uint8))
def line(text, width, x, y):
    f = ImageFont.truetype(HERE + '/../oni/assets/fonts/CormorantGaramond-Bold.ttf', 400); m = Image.new('L', (4600, 700), 0); ImageDraw.Draw(m).text((60, 90), text, font=f, fill=255, stroke_width=4); m = m.crop(m.getbbox()); k = width * S / m.width
    m = m.resize((width * S, int(m.height * k * 1.16)), Image.LANCZOS); im.paste((255, 255, 255), (x * S, int(y * S)), m); return m.height / S
q = line('IL S’ÉTAIT', 590, 36, 175); line('RENDU', 590, 36, 175 + q + 32)
im.resize((1280, 720), Image.LANCZOS).save(sys.argv[1], quality=95, subsampling=0)
