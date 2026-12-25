"""The AX-Lab YouTube banner (2560x1440), made from the films' own paintings.   python make_banner.py
What each device shows: TV the whole picture; computer the middle band 2560x423; tablet 1855x423; phone 1546x423.
Everything that matters (logo, words, the two portraits) stays inside the phone's part."""
import io, os
import cairosvg
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__)); V = os.path.dirname(HERE)
BRAND = os.path.join(V, '..', '.claude/skills/paper-explainer-video/brand')
W, H = 2560, 1440
TOP, BAND = 508, 423
src = lambda film, c: Image.open(os.path.join(V, film, 'assets/aquarelle/src', c + '.png')).convert('RGB')


def paper():
    rng = np.random.default_rng(3)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    a = np.array((240, 230, 206), np.float32) - (6 * np.sin(x / 900 + 1.3) + 5 * np.sin(y / 640))[..., None] * np.array((.8, 1, 1.3), np.float32)
    a += ndi.gaussian_filter(rng.normal(0, 1, (H, W)).astype(np.float32), .8)[..., None] * 3.2
    vx, vy = (x / W * 2 - 1), (y / H * 2 - 1)
    return a * (1 - .10 * np.clip((vx ** 2 + vy ** 2) / 2, 0, 1) ** 1.4)[..., None]


def ramp(v, a, b):
    u = np.clip((v - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)


def lay(img, pap, im, x, y, h, fade, opaque=True, strength=1.0):
    """Paints one picture onto the scroll. fade = (left, right, top, bottom): how much of each edge melts into the paper, 0..1."""
    w = round(im.width * h / im.height)
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32)
    L = a.mean(2)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx / w, yy / h
    m = np.ones((h, w), np.float32)
    l, r, t, b = fade
    if l: m *= ramp(u, 0, l)
    if r: m *= ramp(1 - u, 0, r)
    if t: m *= ramp(v, 0, t)
    if b: m *= ramp(1 - v, 0, b)
    if opaque:                                  # the figure hides what is behind it; the empty white around it does not
        ink = ndi.binary_closing(np.pad(L < 246, 12), iterations=5)[12:-12, 12:-12]
        body = ndi.gaussian_filter(ndi.binary_fill_holes(ink).astype(np.float32), 1.3)
        m *= body
    x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
    s = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x)); d = (slice(y0, y1), slice(x0, x1))
    paint = np.clip(a[s] / 252, 0, 1)
    if opaque:
        img[d] += (pap[d] * paint - img[d]) * m[s][..., None]
    else:
        img[d] *= 1 - (1 - paint) * (m[s] * strength)[..., None]


def main():
    pap = paper(); img = pap.copy()
    # the land behind everyone: a pale valley under Mount Fuji, thin where the logo stands
    far = src('samurai', 'G370'); h = round(far.height * 2760 / far.width)
    a = np.zeros_like(img) + 252.0
    big = np.asarray(far.resize((2760, h), Image.LANCZOS)).astype(np.float32); oy = 215
    a[:] = big[oy:oy + H, 100:100 + W] if h - oy >= H else np.pad(big[oy:, 100:100 + W], ((0, H - h + oy), (0, 0), (0, 0)), mode='edge')
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    clear = np.exp(-(((x - W / 2) / 620) ** 4 + ((y - H / 2) / 290) ** 4))
    k = .62 * (1 - .97 * clear)
    band = ramp(y, 440, 560) * ramp(1000 - y, 0, 120)
    k *= 1 - .45 * band                          # quieter behind the portraits
    img *= 1 - (1 - np.clip(a / 252, 0, 1)) * k[..., None]
    lay(img, pap, src('samurai', 'C02'), -362, 410, 640, (.0, .22, 0, .16))
    lay(img, pap, src('samurai', 'C05'), 1700, 430, 640, (.5, 0, 0, .16))
    lay(img, pap, src('ainu', 'G21'), 352, 480, 560, (0, 0, 0, .22))
    lay(img, pap, src('samurai', 'G195'), 1290, 455, 590, (.42, .0, 0, .20))
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    # the logo on its dark plate, as in the films, and one line in the films' pen
    lw = 470
    logo = Image.open(io.BytesIO(cairosvg.svg2png(url=os.path.join(BRAND, 'logo.svg'), output_width=lw * 2))).convert('RGBA').resize((lw, round(lw * 212 / 1060)), Image.LANCZOS)
    px, py = 42, 34; pw, ph = lw + 2 * px, logo.height + 2 * py
    cx, ty = W // 2, 590
    plate = Image.new('L', (pw * 4, ph * 4), 0); ImageDraw.Draw(plate).rounded_rectangle([0, 0, pw * 4 - 1, ph * 4 - 1], 40, fill=255); plate = plate.resize((pw, ph), Image.LANCZOS)
    im.paste(Image.new('RGB', (pw, ph), '#2B2A2A'), (cx - pw // 2, ty), plate)
    im.paste(logo, (cx - lw // 2, ty + py), logo)
    # the line's visible ink is exactly as wide as the plate, so both edges line up (the font's own margins are ignored)
    big = Image.new('L', (3400, 900), 0)
    ImageDraw.Draw(big).text((400, 450), 'Derrière la légende', font=ImageFont.truetype(os.path.join(V, 'samurai/assets/fonts/GreatVibes-Regular.ttf'), 400), fill=255, anchor='lm')
    big = big.crop(big.getbbox()); line = big.resize((pw, round(big.height * pw / big.width)), Image.LANCZOS)
    im.paste(Image.new('RGB', line.size, (34, 26, 20)), (cx - pw // 2, ty + ph + 20), line)
    im.save(os.path.join(HERE, 'banner.jpg'), quality=94, subsampling=0)
    # what each device shows
    P = Image.new('RGB', (1700, 1700), '#1b1b1b'); d = ImageDraw.Draw(P); g = ImageFont.truetype(os.path.join(BRAND, '..', 'assets/fonts/Inter600.ttf') if os.path.exists(os.path.join(BRAND, '..', 'assets/fonts/Inter600.ttf')) else '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 26)
    yy = 20
    for name, w, hh, show in (('TV', W, H, 1300), ('Ordinateur', W, BAND, 1660), ('Tablette', 1855, BAND, 1100), ('Téléphone', 1546, BAND, 620)):
        c = im.crop(((W - w) // 2, (H - hh) // 2, (W + w) // 2, (H + hh) // 2)); c = c.resize((show, round(hh * show / w)), Image.LANCZOS)
        d.text((20, yy), name, fill='white', font=g); P.paste(c, (20, yy + 36)); yy += 36 + c.height + 18
    P.crop((0, 0, 1700, min(yy, P.height))).save(os.path.join(HERE, 'banner_devices.jpg'), quality=92)
    print(im.size, os.path.getsize(os.path.join(HERE, 'banner.jpg')) // 1024, 'KB')


main()
