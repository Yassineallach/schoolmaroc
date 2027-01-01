"""Two thumbnails from the film's strongest ideas: A four faces over the cradle, B a child among the seedlings (black ground, white serif capitals, as on the channel's others).   python3 thumbnail.py A|B|C OUT.jpg"""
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
def C():                                                       # the channel's series: the newborn at the right, two lines at the left
    import os
    if os.path.exists('img/T01.png'): f = rd('T01'); z = 1280 / f.shape[1]; a = pop(place(f, z, f.shape[1] / 2, f.shape[0] / 2, 640, 360), sat=1.25)
    else: a = np.zeros((H, W, 3), np.float32)                  # the picture is not here yet: the words alone
    a = a * np.clip((xx - 430) / 200, 0, 1)[..., None] ** 1.3; out = Image.fromarray(a.clip(0, 255)[..., ::-1].astype(np.uint8)); h = line(out, 'CONTRACEPTION', 640, 38, 236); line(out, 'EXTRÊME', 640, 36, 236 + h + 26); return out
if __name__ == '__main__': globals()[sys.argv[1]]().resize((1280, 720), Image.LANCZOS).save(sys.argv[2], quality=95, subsampling=0)
