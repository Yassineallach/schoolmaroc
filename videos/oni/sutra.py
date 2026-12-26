"""G21: the real text on the scroll, written column by column from right to left, 鬼 darker than the rest.

Lotus Sutra, chapter 25 (Kumarajiva's Chinese, the one read in Japan), checked against the whole chapter on
zh.wikisource.org; the Japanese printed forms 刹 脱 for 剎 脫. No punctuation, as in the old scrolls. Seven characters
a column instead of the usual seventeen, so 鬼 can be read on a telephone."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'fonts', 'OniKanji-subset.ttf')
TEXT = ('名者彼所執刀杖尋段段壞而得解脱若三千大千國土滿中夜叉羅刹欲來惱人聞其稱觀世音菩薩名者是諸惡鬼尚不能以惡眼視之況復加害'
        '設復有人若有罪若無罪杻械枷鎖檢繫其身稱觀世音菩薩名者皆悉斷壞即得解脱若三千大千國土滿中怨賊有一商主將諸商人齎持重寶經過')
ROWS = 7
# the painted column lines in G21.png (1536 x 1024): x at the top (y 383) and at the bottom (y 700)
TOP = [262, 324, 385, 443, 505, 565, 624, 685, 746, 808, 870, 931, 992, 1051, 1115, 1172, 1229, 1290, 1348]
BOT = [249, 315, 382, 441, 505, 565, 623, 687, 750, 814, 879, 941, 1004, 1067, 1131, 1196, 1260, 1324, 1387]
Y0, Y1 = 386, 698
INK, PALE = (26, 20, 16), (28, 84, 170)         # 鬼 in the film's ink, the rest in the painting's own blue


def _char(ch, px):
    f = ImageFont.truetype(FONT, px)
    im = Image.new('L', (2 * px, 2 * px), 0)
    if ch == '杻':                               # not in the font: its two halves, 木 and 丑
        for part, x in (('木', 0.50), ('丑', 0.93)):
            g = Image.new('L', (2 * px, 2 * px), 0)
            ImageDraw.Draw(g).text((px, px), part, font=f, fill=255, anchor='mm')
            g = g.resize((int(1.15 * px), 2 * px), Image.LANCZOS)
            im.paste(255, (int(x * px + px * 0.28 - g.width / 2), 0), g)
        return np.asarray(im)
    ImageDraw.Draw(im).text((px, px), ch, font=f, fill=255, anchor='mm')
    return np.asarray(im)


def layers():
    """(pale ink, dark ink, clock 0-1 of the writing), 1536 x 1024."""
    pale, dark, T = (np.zeros((1024, 1536), np.float32) for _ in range(3))
    n = len(TOP) - 1
    H = (Y1 - Y0) / ROWS
    for i, ch in enumerate(TEXT[:n * ROWS]):
        col, row = divmod(i, ROWS)
        c = n - 1 - col                          # the first column is the one on the right
        y = Y0 + H * (row + 0.5)
        v = (y - Y0) / (Y1 - Y0)
        x = sum(TOP[k] + (BOT[k] - TOP[k]) * v for k in (c, c + 1)) / 2
        px = 50 if ch == '鬼' else 38
        g = _char(ch, px).astype(np.float32) / 255
        ys, xs = int(round(y)) - px, int(round(x)) - px
        out = dark if ch == '鬼' else pale
        out[ys:ys + 2 * px, xs:xs + 2 * px] = np.maximum(out[ys:ys + 2 * px, xs:xs + 2 * px], g)
        yy = np.clip((np.arange(2 * px) - px / 2) / px, 0, 1)[:, None]
        w = g > 0
        T[ys:ys + 2 * px, xs:xs + 2 * px][w] = np.broadcast_to((col + (row + yy) / ROWS) / n, g.shape)[w]
    hide = Image.new('L', (1536, 1024), 0)       # what lies over the paper: the monk's head and ears, his stick and his hand
    d = ImageDraw.Draw(hide)
    d.ellipse((646, 619, 850, 850), fill=255)
    d.polygon([(950, 588), (960, 588), (1080, 692), (1064, 722)], fill=255)
    d.ellipse((1040, 690, 1140, 780), fill=255)
    keep = 1 - ndi.gaussian_filter(np.asarray(hide, np.float32) / 255, 0.8)
    return pale * keep, dark * keep, T


# G24: the drawers' labels (tools/fix_g24.py), each kind of spirit under its own name (the word 鬼 itself on none of them)
DRAWERS = [((238, 212), '幽靈'), ((459, 212), '河童'), ((673, 212), '天狗'), ((897, 210), '雪女'), ((238, 406), '山姥'),
           ((458, 406), '猫又'), ((671, 404), '妖狐'), ((238, 602), '木靈'), ((458, 602), '大蛇'), ((671, 602), '人魂')]


def drawers():
    """The names on the drawers, one label after another: (ink, nothing darker, clock)."""
    pale, dark, T = (np.zeros((1024, 1536), np.float32) for _ in range(3))
    px = 34
    for i, ((x, y), name) in enumerate(DRAWERS):
        for j, ch in enumerate(name):
            g = _char(ch, px).astype(np.float32) / 255
            ys, xs = int(y - 17 + 33 * j - 3) - px, int(x) - px
            pale[ys:ys + 2 * px, xs:xs + 2 * px] = np.maximum(pale[ys:ys + 2 * px, xs:xs + 2 * px], g)
            yy = np.clip((np.arange(2 * px) - px / 2) / px, 0, 1)[:, None]
            w = g > 0
            T[ys:ys + 2 * px, xs:xs + 2 * px][w] = np.broadcast_to((i + (j + yy) / 2) / len(DRAWERS), g.shape)[w]
    return pale, dark, T


def write(at, dur, dark_at, layers=layers, pale=PALE, strength=0.66):
    """The scroll's writing as a drawing's extra: starts at `at`, takes `dur`, 鬼 darkens at `dark_at`."""
    st = {}

    def fn(c, lt, e):
        t = lt + e.start
        if t < at:
            return
        if not st:
            bx, by, bw, bh = [int(round(v)) for v in e.d.box]
            r = lambda a, m: np.asarray(Image.fromarray(a.astype(np.float32), 'F').resize((bw, bh), m))
            P, K, T = layers()
            st.update(p=r(P, Image.LANCZOS).clip(0, 1), k=r(K, Image.LANCZOS).clip(0, 1), T=r(T, Image.NEAREST), xy=(bx, by))
        done = t > max(at + dur, dark_at + 0.6) + 0.1
        if done and 'final' in st:
            c.alpha_composite(st['final'], st['xy']); return
        s = np.clip(((t - at) / dur - st['T']) / 0.012, 0, 1)
        q = float(np.clip((t - dark_at) / 0.6, 0, 1)); q = q * q * (3 - 2 * q)
        k = st['k']
        alpha = np.maximum(st['p'] * strength, k * (0.66 + 0.34 * q)) * s
        rgb = np.empty(alpha.shape + (4,), np.uint8)
        dk = (k > st['p'])[..., None]
        rgb[..., :3] = np.where(dk, np.array(pale) * (1 - q) + np.array(INK) * q, pale)
        rgb[..., 3] = alpha * 255
        im = Image.fromarray(rgb, 'RGBA')
        if done:
            st['final'] = im
        c.alpha_composite(im, st['xy'])
    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    return fn
