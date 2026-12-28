"""Cuts the actors and the scenery out of three public-domain prints (see SOURCES.md)."""
import cv2, json, numpy as np
from scipy import ndimage as ndi
A = {k: cv2.imread(f'src/{k}.jpg').astype(np.float32) for k in ('raiko', 'shuten', 'moon')}; K = dict(raiko=2436 / 843, shuten=2042 / 843, moon=1.5); OUT = {}
def mask(k, P): m = np.zeros(A[k].shape[:2], np.uint8); cv2.fillPoly(m, [np.int32(np.float32(P) * K[k])], 255); return m
def save(name, im, m, edge=5, scale=1., org=(0, 0), k=1.):
    """The piece with its thin paper edge; the origin and the scale are kept for the assembly."""
    m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.6) / 255; m = np.clip((m - .35) * 3.3, 0, 1); p = 12; im = cv2.copyMakeBorder(im, p, p, p, p, cv2.BORDER_REPLICATE); m = np.pad(m, p)
    e = cv2.GaussianBlur(cv2.dilate((m > .5).astype(np.uint8) * 255, cv2.getStructuringElement(2, (2 * edge + 1,) * 2)) if edge else (m * 255).astype(np.uint8), (0, 0), .9).astype(np.float32) / 255
    rgb = im * m[..., None] + np.float32([205, 226, 236]) * (1 - m[..., None]); y, x = np.where(e > .02); a, b, c, d = y.min(), y.max() + 1, x.min(), x.max() + 1
    o = np.dstack([rgb, e * 255])[a:b, c:d].clip(0, 255).astype(np.uint8); cv2.imwrite(f'parts/{name}.png', o); OUT[name] = [(c - p) / k, (a - p) / k, (d - c) / k, (b - a) / k]
# ---- Raikô (Hokkei): the sword is a piece of its own, the armour under it is mended
R = A['raiko']; k = K['raiko']
SW = [(530,488),(546,480),(560,488),(562,515),(552,530),(520,572),(494,608),(490,625),(470,645),(450,655),(446,675),(428,677),(396,702),(356,751),(301,801),(231,854),(150,909),(120,926),(95,943),(70,949),(48,949),(75,936),(92,921),(150,879),(200,837),(255,794),(300,757),(350,714),(404,656),(404,634),(420,625),(422,612),(436,596),(438,582),(455,574),(470,590),(500,545),(526,510)]
sw = mask('raiko', SW); hole = cv2.dilate(sw, np.ones((9, 9))); ix = ndi.distance_transform_edt(hole > 60, return_distances=False, return_indices=True); gy, gx = np.mgrid[0:R.shape[0], 0:R.shape[1]]
my, mx = (2 * ix[0] - gy).clip(0, R.shape[0] - 1), (2 * ix[1] - gx).clip(0, R.shape[1] - 1); fill = R[my, mx]; n = R - cv2.GaussianBlur(R, (0, 0), 4)      # the pattern on each side is folded under the blade
h = cv2.GaussianBlur((hole > 60).astype(np.float32), (0, 0), 1.2)[..., None]; mended = R * (1 - h) + fill * h
RK = [(35,565),(100,610),(172,632),(205,603),(300,573),(343,568),(338,552),(333,520),(355,478),(398,455),(398,440),(384,420),(394,402),(440,376),(488,352),(486,335),(508,328),(526,340),(525,358),(572,350),(600,362),(640,354),(664,356),(690,325),(705,290),(724,264),(730,285),(706,325),(686,350),(720,352),(745,385),(765,335),(790,308),(822,296),(815,308),(788,335),(768,378),(762,400),(778,425),(800,445),(832,522),(826,540),(820,560),(828,620),(812,690),(790,722),(768,752),(766,778),(740,788),(712,790),(718,872),(690,882),(655,893),(614,928),(580,905),(520,914),(494,885),(472,858),(462,836),(430,850),(396,872),(345,905),(268,938),(258,908),(222,904),(208,862),(150,890),(128,885),(98,936),(78,934),(20,805),(26,775),(50,760),(75,790),(108,832),(140,812),(156,775),(152,722),(132,704),(85,690),(40,620)]
save('raiko', mended, mask('raiko', RK), k=k); save('sword', R, sw, 3, k=k)
# ---- the demon's head (Hokkei): lost curls and horn at the print's edge are taken from the ones that are whole
HD = [(12,405),(12,228),(86,96),(150,8),(210,4),(300,3),(405,4),(440,40),(462,50),(490,56),(516,76),(480,98),(505,108),(520,135),(512,165),(520,205),(512,232),(484,240),(500,254),(488,285),(474,298),(470,322),(478,332),(456,340),(452,365),(420,384),(396,398),(342,430),(300,422),(256,388),(226,352),(206,324),(188,306),(166,303),(132,330),(106,425),(100,475),(60,486),(12,465)]
JW = [(96,330),(120,300),(150,288),(172,292),(184,335),(190,385),(197,432),(206,446),(222,462),(238,466),(246,446),(272,430),(304,438),(313,456),(311,480),(323,492),(320,512),(312,552),(276,580),(236,570),(214,555),(160,552),(128,500),(118,440)]
TH = [(150,290),(200,316),(232,352),(262,388),(302,420),(326,428),(306,440),(284,452),(262,474),(232,476),(200,455),(150,420)]
Hh, Ww = 660, 640; ox, oy = 90, 70                                             # a wider sheet, so that the curls can go past the print's edge
def sheet(a): b = np.zeros((int(Hh * k), int(Ww * k), a.shape[2]), np.float32); y, x = int(oy * k), int(ox * k); v = a[:b.shape[0] - y, :b.shape[1] - x]; b[y:y + v.shape[0], x:x + v.shape[1]] = v; return b
def patch(cx, cy, r): x, y, q = int(cx * k), int(cy * k), int(r * k); a = R[max(0, y - q):y + q, max(0, x - q):x + q].copy(); g = np.hypot(*np.mgrid[-q:q, -q:q])[:a.shape[0], :a.shape[1]]; return np.dstack([a, np.clip(q - g, 0, 1) * 255])
def paste(S, P, cx, cy, rot=0, s=1., flip=False):
    if flip: P = P[:, ::-1]
    h, w = P.shape[:2]; M = cv2.getRotationMatrix2D((w / 2, h / 2), rot, s); M[:, 2] += ((cx + ox) * k - w / 2, (cy + oy) * k - h / 2); q = cv2.warpAffine(P, M, S.shape[1::-1]); a = q[..., 3:] / 255; S[..., :3] = S[..., :3] * (1 - a) + q[..., :3] * a; S[..., 3:] = np.maximum(S[..., 3:], q[..., 3:])
C1, C2 = patch(486, 133, 33), patch(486, 204, 32); S = sheet(np.dstack([R, mask('raiko', HD).astype(np.float32)])); hp = [(418,58),(440,50),(492,56),(516,76),(482,96),(468,108),(452,118),(440,85)]; hm = mask('raiko', hp); y0, y1, x0, x1 = [int(v * k) for v in (46, 122, 412, 520)]; HORN = np.dstack([R, hm.astype(np.float32)])[y0:y1, x0:x1]
paste(S, HORN, 236, -10, 62, 1.35)
for i, (x, y, r, s, q) in enumerate(((432,28,20,1.05,0),(386,-6,90,1.15,1),(330,-18,200,1.1,0),(176,4,150,1.2,1),(120,42,40,1.2,0),(84,92,250,1.25,1),(48,146,10,1.3,0),(16,205,120,1.35,1),(-4,268,300,1.35,0),(-8,334,70,1.4,1),(4,398,190,1.4,0),(34,452,20,1.35,1),(80,478,140,1.05,0),(284,-6,30,1.0,1))): paste(S, (C1, C2)[q], x, y, r, s)
base = S.copy()
def eye(S, cx, cy, rx, ry, rot, close):
    """An eyelid: the brow's own skin comes down over the eye."""
    Y, X = np.mgrid[0:S.shape[0], 0:S.shape[1]].astype(np.float32); x, y = X / k - ox - cx, Y / k - oy - cy; c, s = np.cos(np.radians(rot)), np.sin(np.radians(rot)); u, v = (x * c + y * s) / rx, (-x * s + y * c) / ry; d = u * u + v * v; lid = -1.15 + 2.3 * close
    m = np.clip((1.12 - d) * 9, 0, 1) * np.clip((lid - v) * 9, 0, 1); sk = np.roll(S[..., :3], int(46 * k), 0) if 0 else cv2.resize(R[int(345 * k):int(385 * k), int(395 * k):int(440 * k)], S.shape[1::-1], interpolation=3); g = np.median(R[int(345 * k):int(385 * k), int(395 * k):int(440 * k)].reshape(-1, 3), 0) + np.roll(n_sheet, 0, 0) * .5 + NZ[..., None] - 22 * np.clip(v * .5 + .2, 0, 1)[..., None]
    o = S.copy(); o[..., :3] = S[..., :3] * (1 - m[..., None]) + g * m[..., None]; ln = np.clip(1 - np.abs(v - np.minimum(lid, .62 * np.sqrt(np.clip(1.1 - u * u, 0, 1)))) * ry / 2.2, 0, 1) * (np.abs(u) < 1.03); o[..., :3] = o[..., :3] * (1 - ln[..., None] * .9) + np.float32([22, 30, 60]) * ln[..., None] * .9; return o
n_sheet = sheet(n) * 0; NZ = cv2.GaussianBlur(np.random.default_rng(1).standard_normal((int(Hh * k), int(Ww * k))).astype(np.float32), (0, 0), 1.1) * 26
for nm, c in (('open', 0), ('half', .5), ('closed', 1)):
    q = S if c == 0 else eye(eye(S, 325, 248, 56, 29, 4, c), 440, 306, 25, 34, -12, c); save('head_' + nm, q[..., :3], q[..., 3], k=k)
q = sheet(np.dstack([R, mask('raiko', JW).astype(np.float32)])); save('jaw', q[..., :3], q[..., 3], k=k)
tm = sheet(mask('raiko', TH).astype(np.float32)[..., None])[..., 0]; yy, xx = np.mgrid[0:tm.shape[0], 0:tm.shape[1]] / k; dk = np.float32([26, 22, 74]) * (1.15 - .8 * np.clip(np.hypot(xx - ox - 235, yy - oy - 400) / 130, 0, 1))[..., None] + NZ[..., None] * .35; save('throat', dk, tm, 0, k=k)
# ---- Shuten-dôji (Kôgyo): cut from the paper by its colour, then in two along the blow
T = A['shuten']; k2 = K['shuten']; bg = cv2.GaussianBlur(cv2.medianBlur(cv2.resize(T, None, fx=.125, fy=.125, interpolation=3).astype(np.uint8), 5), (0, 0), 3); ref = np.float32([np.median(T[int(y * k2), int(600 * k2):int(800 * k2)], 0) for y in range(0, 1230)]); ref = cv2.resize(ref[:, None], (1, T.shape[0]))
ref = cv2.GaussianBlur(ref.reshape(-1, 1, 3), (1, 81), 0).reshape(-1, 1, 3); d = np.abs(cv2.GaussianBlur(T, (0, 0), 1.2) - ref).max(-1); ink = (d > 26).astype(np.uint8) * 255
zone = mask('shuten', [(330,285),(560,285),(560,420),(600,560),(620,640),(700,700),(690,840),(680,1050),(500,1090),(240,1060),(180,1010),(90,1010),(122,905),(150,720),(230,500),(290,370)]); ink &= zone; ink = cv2.morphologyEx(ink, cv2.MORPH_CLOSE, np.ones((9, 9))); lab, c = ndi.label(ink > 0); st = np.bincount(lab.ravel()); st[0] = 0; ink = ((st > 900)[lab]).astype(np.uint8) * 255
holes = ndi.binary_fill_holes(ink > 0) & (ink == 0); lab, c = ndi.label(holes); st = np.bincount(lab.ravel()); keep = (np.arange(c + 1) > 0) & (st > 0); big = keep[lab] & holes; ink[big] = 255
up = mask('shuten', [(0,0),(843,0),(843,330),(560,418),(490,446),(420,470),(300,500),(0,590)]); save('sh_all', T, ink, 4, k=k2); save('sh_top', T, ink & up, 4, k=k2); save('sh_low', T, ink & ~up, 4, k=k2)
# ---- Yasumasa with his flute, the moon and the grasses (Yoshitoshi)
Y = A['moon']; YP = [(700,160),(738,155),(752,218),(790,216),(860,240),(905,262),(935,280),(980,292),(1025,290),(1022,245),(1034,215),(1010,150),(1055,155),(1078,185),(1092,228),(1104,250),(1100,278),(1158,310),(1190,360),(1190,418),(1160,440),(1145,505),(1140,535),(1175,530),(1185,555),(1165,590),(1140,600),(1130,640),(1118,740),(1105,820),(1080,880),(1060,890),(1085,950),(1080,975),(1050,982),(1030,940),(975,930),(1005,890),(1030,875),(960,835),(890,740),(905,705),(935,700),(855,650),(812,605),(820,560),(836,555),(832,480),(785,450),(792,435),(840,440),(870,430),(760,405),(748,330),(745,236)]
save('flute', Y, mask('moon', YP), 4, k=1.5)
yy, xx = np.mgrid[0:Y.shape[0], 0:Y.shape[1]]; save('moon', Y, (np.hypot(xx - 610, yy - 441) < 128).astype(np.uint8) * 255, 0, k=1.5)
from PIL import Image, ImageDraw
def tuft(name, seed, n, plumes):
    """A tuft of susuki grass in brush strokes, after Yoshitoshi's: every blade starts at the root and thins to its tip."""
    r = np.random.default_rng(seed); w, h = 1100, 1000; im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im)
    for i in range(n + plumes):
        pl = i >= n; x = w / 2 + r.normal(0, 85); L = r.uniform(.35, .8) * h if not pl else r.uniform(.78, .97) * h; lean = r.normal(.25, .42); bend = lean * r.uniform(.5, 1.5) + r.normal(0, .15); t = np.linspace(0, 1, 40); px = x + L * (lean * .35 * t + bend * .55 * t ** 2.6); py = h - L * (t - .16 * abs(bend) * t ** 3 - .25 * max(0, abs(bend) - .5) * t ** 4); wd = (r.uniform(5, 11) if not pl else 5) * (1 - t) ** .75 * np.minimum(1, .45 + t * 2) + .7; wt = int(r.uniform(150, 255)) if not pl else 235
        px = px.clip(12, w - 12)
        for j in range(39): d.line((px[j] * 2, py[j] * 2, px[j + 1] * 2, py[j + 1] * 2), fill=wt, width=max(1, int(round(wd[j] * 2)))); d.ellipse(((px[j] - wd[j] / 2) * 2, (py[j] - wd[j] / 2) * 2, (px[j] + wd[j] / 2) * 2, (py[j] + wd[j] / 2) * 2), fill=wt)
        if pl:
            sg = np.sign(bend) or 1
            for j in range(26, 40):
                for q in range(2):
                    l = r.uniform(26, 62) * (1.25 - (j - 26) / 18); a = r.uniform(-.25, .55); x0, y0 = px[j], py[j]; x1, y1 = x0 + sg * l * np.cos(a), y0 + l * np.sin(a) * (1 if q else -.4); d.line((x0 * 2, y0 * 2, (x0 + x1), (y0 + y1) - 8, x1 * 2, y1 * 2), fill=230, width=5, joint='curve')
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32); a *= np.clip((np.abs(np.arange(w) - w / 2)[::-1] - w / 2) / -14, 0, 1); cv2.imwrite(f'parts/{name}.png', np.dstack([np.full((h, w, 3), (24, 21, 20), np.float32), a]).astype(np.uint8))
for i, (n, p) in enumerate(((95, 7), (120, 3), (80, 11), (135, 0))): tuft(f'tuft{i}', 20 + i, n, p)
# the sky: the print's own gradient, its grain, and soft clouds
col = np.median(Y[80:1500, 90:440], 1); col = cv2.GaussianBlur(col.reshape(-1, 1, 3), (1, 151), 0).reshape(-1, 1, 3); gr = Y[90:570, 90:440]; gr = gr - cv2.GaussianBlur(gr, (0, 0), 14); gr = np.vstack([gr, gr[::-1], gr])[:1420] * .8; gr = np.hstack([gr, gr[:, ::-1]] * 6); W2 = gr.shape[1]; r = np.random.default_rng(5); cloud = sum(cv2.resize(r.standard_normal((2 ** i, 2 ** (i + 1))).astype(np.float32), (W2, 1420), interpolation=cv2.INTER_CUBIC) / 1.5 ** i for i in (2, 3, 4)); cloud = np.clip(cloud * 1.3, 0, 1) * np.clip(1.25 - np.arange(1420) / 480, 0, 1)[:, None]
sky = (col + gr) * (1 - .55 * cloud[..., None]); cv2.imwrite('parts/sky.jpg', sky.clip(0, 255)[:1000], [1, 93]); g = Y[1050:1480, 760:1010]; g = g - cv2.GaussianBlur(g, (0, 0), 20) * .9 + np.float32([44, 50, 56]); g = np.vstack([g, g[::-1]]); cv2.imwrite('parts/ground.jpg', np.hstack([g, g[:, ::-1]]).clip(0, 255) * 1.0)
json.dump(OUT, open('parts/parts.json', 'w'))
b = np.full((1400, 2100, 3), (120, 90, 40), np.uint8)
for i, nm in enumerate(('raiko', 'sword', 'head_open', 'head_closed', 'jaw', 'sh_top', 'sh_low', 'flute', 'moon', 'tuft0', 'tuft1', 'throat')):
    a = cv2.imread(f'parts/{nm}.png', -1); s = min(515 / a.shape[1], 455 / a.shape[0]); a = cv2.resize(a, None, fx=s, fy=s, interpolation=3); y, x = i // 4 * 465, i % 4 * 525; v = b[y:y + a.shape[0], x:x + a.shape[1]]; al = a[..., 3:] / 255; v[:] = v * (1 - al) + a[..., :3] * al
cv2.imwrite('../out/world_parts.png', b); print(OUT)
