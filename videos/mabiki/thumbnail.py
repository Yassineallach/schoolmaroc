"""Two thumbnails from the film's strongest ideas: A four faces over the cradle, B a child among the seedlings (black ground, white serif capitals, as on the channel's others).   python3 thumbnail.py A|B|C|D OUT.jpg"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
S = 2; W, H = 1280 * S, 720 * S; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) / S
b = lambda q, s: cv2.GaussianBlur(q, (0, 0), s); rd = lambda n: cv2.imread(f'img/{n}.png').astype(np.float32)
def place(a, z, cx, cy, x, y, bm=cv2.BORDER_REFLECT): z *= S; return cv2.warpAffine(a, np.float32([[z, 0, x * S - cx * z], [0, z, y * S - cy * z]]), (W, H), flags=cv2.INTER_CUBIC, borderMode=bm)
def pop(a, lo=.055, hi=.78, g=.86, sat=1.22):
    a = a + .50 * (a - b(a, 2.2 * S)) + .30 * (a - b(a, 30 * S)); y = a.mean(2, keepdims=True); a = np.clip(y + (a - y) * sat, 0, 255) / 255; return np.clip((a - lo) / (hi - lo), 0, 1) ** g * 255
sm = lambda x, a, c: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (c - a), 0, 1))
def mask(p, soft=1.5, shape=(941, 1672)): m = np.zeros(shape, np.uint8); cv2.fillPoly(m, [np.int32(np.float32(p) * 16)], 255, cv2.LINE_AA, 4); return b(m.astype(np.float32) / 255, soft)
def line(out, text, width, x, y, col=(255, 255, 255), st=1.14):
    f = ImageFont.truetype('../oni/assets/fonts/CormorantGaramond-Bold.ttf', 400); m = Image.new('L', (6400, 720), 0); ImageDraw.Draw(m).text((60, 40), text, font=f, fill=255, stroke_width=6); m = m.crop(m.getbbox()); k = width * S / m.width; m = m.resize((int(width * S), int(m.height * k * st)), Image.LANCZOS)
    g = Image.new('L', (W, H), 0); g.paste(m, (int(x * S), int(y * S))); out.paste((0, 0, 0), (0, 0), g.filter(ImageFilter.GaussianBlur(9 * S)).point(lambda v: min(255, int(v * 1.9)))); out.paste(col, (int(x * S), int(y * S)), m); return m.height / S
def A():                                                       # from the cradle: four faces decide
    a = rd('M47'); up, lo = pop(place(a, .90, 836, 0, 640, -42)), pop(place(a, .90, 836, 941, 640, 790)); k = sm(yy, 318, 352)[..., None]; out = Image.fromarray((up * (1 - k) + lo * k).clip(0, 255)[..., ::-1].astype(np.uint8)); line(out, 'LE GARDER ?', 640, 320, 275); return out
BABY = [(622, 752), (626, 735), (640, 690), (662, 668), (690, 660), (715, 664), (740, 680), (757, 686), (775, 702), (783, 722), (812, 722), (813, 700), (800, 688), (796, 678), (806, 678), (804, 658), (814, 656), (822, 668), (826, 652), (836, 652), (838, 672), (848, 664), (853, 670), (846, 688), (846, 705), (853, 719), (880, 708), (915, 696), (950, 692), (990, 697), (1020, 716), (1050, 738), (1078, 744), (1094, 764), (1098, 790), (1080, 806), (1030, 822), (960, 828), (880, 820), (800, 814), (768, 818), (740, 810), (718, 790), (690, 782), (655, 776), (632, 768)]
def B():                                                       # among the seedlings, a child
    f = rd('M07'); a = place(f, 1.02, 800, 560, 772, 405); c = rd('M86'); m = mask(BABY, .8); w = 1.12; x0, y0 = 772, 606
    c2 = place(c * np.float32([.80, .84, .90]), w, 850, 740, x0, y0); m2 = place(m, w, 850, 740, x0, y0, cv2.BORDER_CONSTANT)[..., None]; sh = np.exp(-((xx - x0) / 300) ** 2 - ((yy - y0 - 70) / 30) ** 2)[..., None]; a = a * (1 - .85 * sh); a = a * (1 - m2) + c2 * m2
    g = np.exp(-((xx - x0) / 460) ** 2 - ((yy - 520) / 330) ** 2)[..., None]; a = pop(a * (.62 + .55 * g), sat=1.3); out = Image.fromarray(a.clip(0, 255)[..., ::-1].astype(np.uint8)); h = line(out, 'UN ENFANT', 520, 44, 46); line(out, 'DE TROP', 520, 44, 46 + h + 22); return out
def blood(a):                                                  # the blood of the birth: dark red stains soaked into the drawing (its lines and grain stay), no wound
    h, w = a.shape[:2]; k = w / 1346; r = np.random.default_rng(11); m = np.zeros((h, w), np.float32); Y, X = np.mgrid[0:h, 0:w].astype(np.float32) / k
    for x, y, rx, ry, ang, s in ((915, 318, 46, 17, -8, 1.), (1072, 352, 17, 50, -14, 1.), (890, 432, 15, 40, 18, .85), (1052, 455, 40, 17, -20, .8), (1000, 315, 40, 10, 5, .7), (812, 425, 40, 20, -20, 1.), (757, 490, 17, 44, 32, 1.), (880, 510, 62, 14, 4, 1.), (985, 508, 36, 9, 0, .7),
                              (770, 590, 92, 30, -6, 1.1), (900, 585, 66, 24, -18, 1.), (690, 560, 36, 24, 20, .9), (1122, 500, 17, 62, 6, 1.1), (1010, 590, 46, 17, -12, .9), (1010, 645, 44, 22, 18, .8), (835, 655, 60, 18, -24, .8)):
        c, q = np.cos(np.radians(ang)), np.sin(np.radians(ang)); u, v = (X - x) * c + (Y - y) * q, -(X - x) * q + (Y - y) * c; m = np.maximum(m, s * np.exp(-((u / rx) ** 2 + (v / ry) ** 2) * .9))
    nz = lambda s: (lambda n: n / n.std())(b(r.normal(0, 1, (h, w)).astype(np.float32), s * k)); e = m + .13 * nz(9) + .075 * nz(3) + .035 * nz(1)
    for _ in range(46):                                       # a few small drops around the stains
        x, y = r.uniform(700, 1130), r.uniform(290, 660); s = r.uniform(1.5, 4); e = np.maximum(e, np.exp(-((X - x) ** 2 + (Y - y) ** 2) / (s * s)) * .9) if m[int(y * k), int(x * k)] > .12 else e
    q = sm(e, .40, .56); rim = sm(e, .40, .50) * (1 - sm(e, .52, .74)); lum = a.mean(2) / 255; red = np.stack([lum * .10, lum * .085, lum * .90 + .03], 2) * 255 * (1 - .30 * rim)[..., None]; q = (q * .93)[..., None]; return a * (1 - q) + red * q
CLOTH = [(900, 292), (870, 299), (842, 308), (815, 317), (795, 332), (775, 350), (758, 367), (743, 382), (733, 400), (717, 425), (709, 445), (703, 455), (680, 464), (668, 480), (660, 500), (645, 519), (632, 537), (624, 555), (618, 571), (630, 588), (645, 603), (664, 618), (676, 633), (684, 641), (722, 641), (742, 657), (765, 657), (792, 654), (815, 662), (835, 671), (880, 674)]
def C(red=True):                                               # the newborn at the right, cut along the cloth on the drawing's own black paper: no fade
    f = rd('T01'); hh, ww = f.shape[:2]; f0 = f; f = blood(f) if red else f; p = f0[0:225, 0:290]; r = np.random.default_rng(7); num, den = np.zeros_like(f), np.zeros((hh, ww, 1), np.float32); g = np.minimum(np.arange(110) + 1, 110 - np.arange(110)).clip(0, 9) / 9.; k = (np.outer(g, g)[..., None] ** 6).astype(np.float32)
    low = b(p, 40)
    p = p - low + low.mean((0, 1))
    for y in range(-60, hh, 98):                              # the drawing's own black paper, laid in irregular pieces: nothing repeats
        for x in range(-60, ww, 98):
            u, v = r.integers(0, 225 - 110), r.integers(0, 290 - 110); y0, x0 = max(0, y), max(0, x); y1, x1 = min(hh, y + 110), min(ww, x + 110)
            if y1 > y0 and x1 > x0: s = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x)); num[y0:y1, x0:x1] += (p[u:u + 110, v:v + 110] * k)[s]; den[y0:y1, x0:x1] += k[s]
    paper = num / np.maximum(den, 1e-6)
    left = mask([(-50, -50), (900, -50)] + CLOTH + [(880, 800), (-50, 800)], .7, (hh, ww))[..., None]; f = f * (1 - left) + paper * left
    a = pop(place(f, 1.5, 990, 425, 1022, 375), .05, .80, .88, 1.15); out = Image.fromarray(a.clip(0, 255)[..., ::-1].astype(np.uint8)); h = line(out, 'CONTRACEPTION', 600, 40, 92); line(out, 'EXTRÊME', 600, 38, 92 + h + 26); return out
def D(): return C(False)
if __name__ == '__main__': globals()[sys.argv[1]]().resize((1280, 720), Image.LANCZOS).save(sys.argv[2], quality=95, subsampling=0)
