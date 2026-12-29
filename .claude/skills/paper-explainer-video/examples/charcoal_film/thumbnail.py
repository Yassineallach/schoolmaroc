"""The thumbnail: the same idea as before (a big demon's face on black, white capitals), in the film's charcoal.   python3 thumbnail.py OUT.jpg"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
S = 2; W, H = 1280 * S, 720 * S; Z, CX = .90 * S, 968 * S
a = cv2.imread('img/C02.png').astype(np.float32); b = lambda q, s: cv2.GaussianBlur(q, (0, 0), s)
M = np.float32([[Z, 0, CX - 794 * Z], [0, Z, -7 * S]]); a = cv2.warpAffine(a, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
l = a.mean(2, keepdims=True); a = a + .45 * (a - b(a, 2.2 * S)) + .35 * (a - b(a, 30 * S)); y = a.mean(2, keepdims=True); a = y + (a - y) * 1.28; a = np.clip(a, 0, 255) / 255; a = np.clip((a - .035) / .80, 0, 1) ** .86 * 255
x = np.arange(W, dtype=np.float32) / S; a *= np.clip((x - 330) / 230, 0, 1)[None, :, None] ** 1.2; a = np.clip(a, 0, 255)
out = Image.fromarray(a[..., ::-1].astype(np.uint8))
def line_of(text, width, x, y):
    f = ImageFont.truetype('../oni/assets/fonts/CormorantGaramond-Bold.ttf', 400); m = Image.new('L', (4600, 700), 0); ImageDraw.Draw(m).text((60, 40), text, font=f, fill=255, stroke_width=4); m = m.crop(m.getbbox()); k = width * S / m.width; m = m.resize((width * S, int(m.height * k * 1.16)), Image.LANCZOS)
    g = Image.new('L', (W, H), 0); g.paste(m, (x * S, y * S)); out.paste((0, 0, 0), (0, 0), g.filter(ImageFilter.GaussianBlur(10 * S)).point(lambda v: min(255, int(v * 1.7)))); out.paste((255, 255, 255), (x * S, y * S), m); return m.height / S
h = line_of('LES DÉMONS', 640, 38, 200); line_of('DU JAPON', 655, 36, int(200 + h + 26)); out.resize((1280, 720), Image.LANCZOS).save(sys.argv[1], quality=95, subsampling=0)
