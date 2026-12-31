"""The second thumbnail, to test against the first: the monk whose mask has become his face (C25b).   python3 thumbnail_masque.py OUT.jpg"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
S = 2; W, H = 1280 * S, 720 * S; Z, CX = .90 * S, 985 * S
a = cv2.imread('img/C25b.png').astype(np.float32); b = lambda q, s: cv2.GaussianBlur(q, (0, 0), s)
M = np.float32([[Z, 0, CX - 834 * Z], [0, Z, -4 * S]]); a = cv2.warpAffine(a, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
l = a.mean(2, keepdims=True); a = a + .45 * (a - b(a, 2.2 * S)) + .35 * (a - b(a, 30 * S)); y = a.mean(2, keepdims=True); a = y + (a - y) * 1.28; a = np.clip(a, 0, 255) / 255; a = np.clip((a - .035) / .80, 0, 1) ** .86 * 255
x = np.arange(W, dtype=np.float32) / S; g = np.repeat((np.clip((x - 520) / 170, 0, 1) ** 1.2)[None], H, 0).astype(np.float32); m = np.zeros((H, W), np.float32)
cv2.fillPoly(m, [np.int32(np.float32([(664, 552), (600, 574), (545, 596), (522, 606), (497, 636), (474, 664), (460, 690), (452, 722), (1280, 722), (1280, 552)]) * S)], 1.); a *= np.maximum(g, b(m, 1.6 * S))[..., None]      # the sleeve keeps its own edge; behind it, black
a = np.clip(a, 0, 255)
out = Image.fromarray(a[..., ::-1].astype(np.uint8))
def line_of(text, width, x, y):
    f = ImageFont.truetype('../oni/assets/fonts/CormorantGaramond-Bold.ttf', 400); m = Image.new('L', (4600, 700), 0); ImageDraw.Draw(m).text((60, 40), text, font=f, fill=255, stroke_width=4); m = m.crop(m.getbbox()); k = width * S / m.width; m = m.resize((width * S, int(m.height * k * 1.16)), Image.LANCZOS)
    g = Image.new('L', (W, H), 0); g.paste(m, (x * S, y * S)); out.paste((0, 0, 0), (0, 0), g.filter(ImageFilter.GaussianBlur(10 * S)).point(lambda v: min(255, int(v * 1.7)))); out.paste((255, 255, 255), (x * S, y * S), m); return m.height / S
h = line_of('LE MASQUE', 590, 38, 205); line_of('MAUDIT', 590, 38, int(205 + h + 28)); out.resize((1280, 720), Image.LANCZOS).save(sys.argv[1], quality=95, subsampling=0)
