"""Cuts the pieces of the pop-up book out of the paintings, each with its white paper edge."""
import cv2, numpy as np
from multiprocessing import Pool
S = '../../oni/assets/aquarelle/src/'
T = dict(
 raiko=('G49', [(872,8),(884,24),(760,70),(640,150),(690,185),(722,225),(775,250),(778,340),(722,400),(752,480),(782,585),(760,625),(480,640),(505,560),(545,440),(520,395),(505,385),(520,300),(510,200),(560,120),(610,95),(640,95),(760,30)]),
 body=('G49', [(18,680),(120,625),(250,575),(350,590),(480,640),(700,600),(860,585),(1010,605),(1095,650),(1130,690),(1240,700),(1330,800),(1430,935),(1440,975),(1150,975),(1100,985),(960,985),(860,975),(700,1005),(540,975),(30,985)]),
 sleep=('G49', [(1075,600),(1130,530),(1150,490),(1185,480),(1200,500),(1260,480),(1310,470),(1355,415),(1372,425),(1365,470),(1450,460),(1468,475),(1430,540),(1490,640),(1505,800),(1500,890),(1400,900),(1300,770),(1240,700),(1130,690),(1085,650)]),
 men=('G49', [(45,470),(75,320),(130,305),(180,350),(230,335),(270,350),(310,350),(350,370),(400,350),(440,370),(480,440),(495,600),(470,640),(60,640)]),
 closed=('G50', [(120,810),(330,700),(430,560),(490,360),(560,330),(560,220),(610,230),(660,280),(760,240),(890,290),(930,230),(990,220),(980,340),(1050,370),(1110,560),(1200,700),(1410,800),(1200,850),(900,860),(780,875),(600,860),(330,850)]),
 opened=('G50b', [(120,810),(330,700),(430,560),(490,360),(560,330),(560,220),(610,230),(660,280),(760,240),(890,290),(930,230),(990,220),(980,340),(1050,370),(1110,560),(1200,700),(1410,800),(1200,850),(900,860),(780,875),(600,860),(330,850)]),
 bite=('G51', [(510,118),(540,120),(600,170),(690,110),(690,25),(715,20),(770,90),(900,20),(1100,5),(1520,50),(1535,200),(1450,330),(1250,420),(1180,520),(1000,620),(880,590),(700,585),(690,470),(600,420),(585,250),(520,190)]),
 kneel=('G51', [(15,870),(220,775),(270,680),(320,600),(400,540),(375,420),(440,405),(500,440),(530,490),(650,470),(720,450),(800,420),(830,440),(740,540),(650,590),(620,650),(760,670),(890,790),(1015,975),(1000,995),(840,985),(780,900),(640,960),(450,985),(350,960),(350,880),(420,830),(250,780),(30,885)]),
 scared=('G51', [(1020,870),(1090,740),(1140,590),(1170,520),(1230,515),(1290,560),(1350,560),(1395,485),(1440,520),(1500,500),(1530,600),(1536,900),(1300,900),(1200,925),(1130,860),(1040,900)]))
del T['scared']
def one(k):
    f, P = T[k]; g0 = f; im = cv2.imread(S + ('G50' if k == 'opened' else f) + '.png')[:, :, :3]; im = cv2.resize(im, (1536, 1024)); poly = np.zeros((1024, 1536), np.uint8); cv2.fillPoly(poly, [np.int32(P)], 1)
    m = poly * 255
    if f != 'G49':
        s = 2; sm = cv2.resize(im, (768, 512), interpolation=3); pm = cv2.resize(poly, (768, 512), interpolation=0); g = np.where(pm, cv2.GC_PR_FGD, cv2.GC_BGD).astype(np.uint8); g[cv2.erode(pm, np.ones((37, 37))) > 0] = cv2.GC_FGD
        cv2.grabCut(sm, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); q = np.where((g == 1) | (g == 3), 255, 0).astype(np.uint8); q = cv2.morphologyEx(cv2.morphologyEx(q, cv2.MORPH_CLOSE, np.ones((13, 13))), cv2.MORPH_OPEN, np.ones((5, 5)))
        n, lab, st, _ = cv2.connectedComponentsWithStats(q); q = np.where(lab == 1 + st[1:, 4].argmax(), 255, 0).astype(np.uint8) if k != 'scared' else q
        for name, X in (('kneel', [(18,872),(24,882),(130,868),(225,815),(250,800),(300,790),(330,740),(275,690),(215,775),(120,835)]), ('kneel', [(700,455),(770,440),(812,452),(826,480),(812,512),(770,528),(700,548),(650,560)]), ('bite', [(512,116),(540,122),(602,168),(640,215),(600,260),(560,205)])):
            if name == k: cv2.fillPoly(q, [np.int32(X) // 2], 255)
        c, _ = cv2.findContours(q, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); q[:] = 0; cv2.drawContours(q, c, -1, 255, -1); m = cv2.resize(q, (1536, 1024), interpolation=3)
    if k == 'opened': im = cv2.resize(cv2.imread(S + 'G50b.png')[:, :, :3], (1536, 1024))
    m = cv2.GaussianBlur(m, (0, 0), 3).astype(float) / 255; m = np.clip((m - .4) * 5, 0, 1)
    pad = 14; im = cv2.copyMakeBorder(im, pad, pad, pad, pad, cv2.BORDER_REPLICATE); m = np.pad(m, pad); e = cv2.GaussianBlur(cv2.dilate((m > .5).astype(np.uint8) * 255, cv2.getStructuringElement(2, (15, 15))), (0, 0), 1.6).astype(float) / 255
    rgb = im * m[..., None] + np.float64([236, 244, 248]) * (1 - m[..., None]); y, x = np.where(e > .02); y0, y1, x0, x1 = y.min(), y.max() + 1, x.min(), x.max() + 1
    cv2.imwrite(f'parts/{k}.png', np.dstack([rgb, e * 255])[y0:y1, x0:x1].astype(np.uint8)); return k, x0 - pad, y0 - pad, x1 - x0, y1 - y0
with Pool(4) as p: R = p.map(one, T)
import json; json.dump({k: [int(v) for v in r] for k, *r in R}, open('parts/parts.json', 'w')); b = np.full((1200, 1800, 3), (60, 90, 150), np.uint8)
for i, k in enumerate(T):
    a = cv2.imread(f'parts/{k}.png', -1); s = min(590 / a.shape[1], 390 / a.shape[0]); a = cv2.resize(a, None, fx=s, fy=s, interpolation=3); y, x = i // 3 * 400, i % 3 * 600; v = b[y:y + a.shape[0], x:x + a.shape[1]]; al = a[..., 3:] / 255; v[:] = v * (1 - al) + a[..., :3] * al
cv2.imwrite('../out/parts.png', b)

# rocks and papers
g = cv2.resize(cv2.imread(S + 'G49.png')[:, :, :3], (1536, 1024)); r = g[70:420, 800:1090]; r = np.hstack([r, r[:, ::-1]]); r = np.vstack([r, r[::-1]]); cv2.imwrite('parts/rock.jpg', r); cv2.imwrite('parts/wall.jpg', cv2.resize(g[62:412, 800:1470], None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC))
R_ = np.random.default_rng(2); n = sum(cv2.resize(R_.standard_normal((2 ** k, 2 ** k)).astype(np.float32), (1024, 1024), interpolation=cv2.INTER_CUBIC) * 2.2 for k in (2, 3, 4, 6, 8, 10)); cv2.imwrite('parts/paper.jpg', (np.float32([196, 222, 236]) + n[..., None]).clip(0, 255))
from PIL import Image, ImageDraw, ImageFont
import sys
c = Image.new('RGB', (900, 1000), (150, 22, 20)); d = ImageDraw.Draw(c); d.rectangle((38, 38, 862, 962), outline=(226, 176, 84), width=8); d.rectangle((58, 58, 842, 942), outline=(226, 176, 84), width=2); d.text((450, 500), '鬼', font=ImageFont.truetype(sys.argv[1], 560), fill=(232, 186, 96), anchor='mm')
c = np.asarray(c).astype(np.float32) + cv2.resize(n, (900, 1000))[..., None]; Image.fromarray(c.clip(0, 255).astype(np.uint8)).save('parts/cover.jpg')
