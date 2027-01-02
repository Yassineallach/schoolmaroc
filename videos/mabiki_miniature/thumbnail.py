"""The thumbnail of the film on mabiki: a mother and an empty baby cloth.   python3 thumbnail.py OUT.jpg [enfant]   (enfant: the words « L'enfant de trop »)"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
S = 2; W, H = 1280 * S, 720 * S; X0, Y0, CW = 62, 0, 1500                  # the window on the picture: a closer face, the scribble at the bottom left out
a = cv2.imread('mere.png').astype(np.float32); Z = W / CW; b = lambda q, s: cv2.GaussianBlur(q, (0, 0), s)
a = cv2.warpAffine(a, np.float32([[Z, 0, -X0 * Z], [0, Z, -Y0 * Z]]), (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
a = a + .12 * (a - b(a, 2.2 * S)) + .30 * (a - b(a, 30 * S)); y = a.mean(2, keepdims=True); a = np.clip(y + (a - y) * 1.30, 0, 255) / 255; a = np.clip((a - .095) / .70, 0, 1) ** .88 * 255
out = Image.fromarray(a[..., ::-1].astype(np.uint8))
def line_of(text, width, x, y):
    f = ImageFont.truetype('../oni/assets/fonts/CormorantGaramond-Bold.ttf', 400); m = Image.new('L', (4600, 700), 0); ImageDraw.Draw(m).text((60, 40), text, font=f, fill=255, stroke_width=4); m = m.crop(m.getbbox()); k = width * S / m.width; m = m.resize((width * S, int(m.height * k * 1.16)), Image.LANCZOS)
    g = Image.new('L', (W, H), 0); g.paste(m, (x * S, y * S)); out.paste((0, 0, 0), (0, 0), g.filter(ImageFilter.GaussianBlur(6 * S)).point(lambda v: min(255, int(v * 1.5)))); out.paste((255, 255, 255), (x * S, y * S), m); return m.height / S
L1, L2, Y = ('L’ENFANT', 'DE TROP', 190) if 'enfant' in sys.argv[2:] else ('CONTRACEPTION', 'EXTRÊME', 200)
h = line_of(L1, 560, 38, Y); line_of(L2, 560, 38, int(Y + h + 24)); out.resize((1280, 720), Image.LANCZOS).save(sys.argv[1], quality=95, subsampling=0)
