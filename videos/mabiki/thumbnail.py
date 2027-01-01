"""The thumbnail, in the channel's series (black ground, a large face from the film at the right, white serif capitals at the left).   python3 thumbnail.py OUT.jpg"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
S = 2; W, H = 1280 * S, 720 * S; Z, CX, CY = 1.62 * S, 950 * S, 335 * S
a = cv2.imread('img/M19.png').astype(np.float32); b = lambda q, s: cv2.GaussianBlur(q, (0, 0), s)
M = np.float32([[Z, 0, CX - 832 * Z], [0, Z, CY - 232 * Z]]); g = np.median(a[20:200, 40:400].reshape(-1, 3), 0); a = cv2.warpAffine(a, M, (W, H), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REFLECT)
a = a + .55 * (a - b(a, 2.2 * S)) + .32 * (a - b(a, 30 * S)); y = a.mean(2, keepdims=True); a = y + (a - y) * 1.22; a = np.clip(a, 0, 255) / 255; a = np.clip((a - .06) / .74, 0, 1) ** .84 * 255
x = np.arange(W, dtype=np.float32) / S; a *= np.clip((x - 400) / 200, 0, 1)[None, :, None] ** 1.3; out = Image.fromarray(np.clip(a, 0, 255)[..., ::-1].astype(np.uint8))
def line_of(text, width, x, y):
    f = ImageFont.truetype('../oni/assets/fonts/CormorantGaramond-Bold.ttf', 400); m = Image.new('L', (5200, 700), 0); ImageDraw.Draw(m).text((60, 40), text, font=f, fill=255, stroke_width=4); m = m.crop(m.getbbox()); k = width * S / m.width; m = m.resize((width * S, int(m.height * k * 1.16)), Image.LANCZOS)
    g = Image.new('L', (W, H), 0); g.paste(m, (x * S, y * S)); out.paste((0, 0, 0), (0, 0), g.filter(ImageFilter.GaussianBlur(10 * S)).point(lambda v: min(255, int(v * 1.7)))); out.paste((255, 255, 255), (x * S, y * S), m); return m.height / S
h = line_of('QUEL ENFANT', 590, 40, 222); line_of('GARDER ?', 600, 38, int(222 + h + 24)); out.resize((1280, 720), Image.LANCZOS).save(sys.argv[1], quality=95, subsampling=0)
