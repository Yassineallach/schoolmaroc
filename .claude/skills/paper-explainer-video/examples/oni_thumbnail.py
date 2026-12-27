"""The YouTube thumbnail in the channel's style (Les Aïnous, Les Guerriers du Japon): black ground, one big blue watercolour
face bleeding off the right, white serif capitals on two lines.   python3 tools/thumbnail.py OUT.jpg [red]
The oni is the blue one of G03, cut from its paper; « red » gives him the red face of the film's Shuten-dôji."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as ndi

S = 2                                               # drawn at twice the size
W, H = 1280 * S, 720 * S
X0, Y0 = 520, 0                                     # the crop of G03 the polygons are measured in
A = np.asarray(Image.open('assets/aquarelle/src/G03.png').convert('RGB').crop((X0, Y0, 1536, 1010)), np.float32)
R, G, B = A[..., 0], A[..., 1], A[..., 2]
h, w = R.shape


def poly(*p):
    m = Image.new('L', (w, h), 0); ImageDraw.Draw(m).polygon(p, fill=255); return np.asarray(m) > 0


# what is surely the oni (horns, face, trunk): kept whole, its white tusks and eyes too; the rest by how dark the paint is
line = ndi.binary_closing(R < 165, iterations=1)
near = poly((300, 200), (328, 20), (384, 20), (402, 100), (520, 100), (556, 20), (604, 20), (610, 200), (640, 330), (650, 470), (790, 490), (860, 560), (860, 1009),
            (30, 1009), (70, 600), (120, 515), (200, 480), (290, 440), (300, 330))
body = ndi.binary_fill_holes(line) & near
lab, n = ndi.label(body); body = lab == (1 + np.argmax(ndi.sum(body, lab, range(1, n + 1))))
hair = np.clip((188 - ndi.gaussian_filter(R, .5)) / 62, 0, 1)
alpha = np.maximum(hair, ndi.gaussian_filter(ndi.binary_erosion(body, iterations=1).astype(np.float32), .7))
core = poly((352, 178), (345, 90), (352, 40), (366, 36), (385, 80), (408, 160), (440, 190), (520, 180), (522, 160), (553, 110), (566, 40), (580, 38), (588, 90), (580, 170),
            (600, 250), (600, 400), (620, 470), (860, 500), (860, 1009), (30, 1009), (70, 600), (125, 505), (330, 480), (338, 300))
core |= poly((335, 25), (380, 25), (384, 90), (408, 172), (350, 182), (332, 90)) | poly((600, 25), (558, 25), (508, 178), (592, 188), (606, 90))
alpha[~core & ~(R < 150)] = np.minimum(alpha, hair)[~core & ~(R < 150)]            # paper seen between the hairs is not the oni
redarm = ndi.binary_dilation((R > B + 10) & (R - G > 40), iterations=5)
alpha[ndi.binary_fill_holes(redarm)] = 0
club = poly((742, 0), (1015, 0), (1015, 1009), (740, 1009), (772, 470))
alpha[club & ~poly((640, 440), (830, 505), (860, 1009), (640, 1009))] = 0
lab, n = ndi.label(alpha > .25); big = lab == (1 + np.argmax(ndi.sum(alpha > .25, lab, range(1, n + 1))))
alpha *= ndi.binary_dilation(big, iterations=3)

# deeper shadows and white lights, as on the two other thumbnails
L = (A @ [.299, .587, .114]) / 255
L = L + .55 * (L - ndi.gaussian_filter(L, 22)) + .35 * (L - ndi.gaussian_filter(L, 2))
lo, hi = np.percentile(L[alpha > .9], (2, 97)); L = np.clip((L - lo) / (hi - lo), 0, 1)
ramp = lambda stops: np.stack([np.interp(L, [s for s, _ in stops], [c[i] for _, c in stops]) for i in range(3)], -1)
C = ramp([(0, (6, 18, 66)), (.25, (18, 60, 158)), (.5, (62, 118, 212)), (.74, (150, 190, 240)), (.92, (228, 238, 253)), (1, (255, 255, 255))])
C = np.where((~core & (alpha < .97))[..., None], np.minimum(C, (74, 130, 220)), C)      # no grey paper left between the hairs
if 'red' in sys.argv:
    F = ramp([(0, (52, 6, 14)), (.25, (142, 26, 30)), (.5, (205, 62, 54)), (.74, (238, 138, 118)), (.95, (255, 222, 208)), (1, (255, 240, 232))])
    face = poly((352, 215), (400, 178), (440, 205), (520, 205), (552, 180), (585, 215), (590, 300), (597, 380), (585, 420), (545, 452), (470, 470), (400, 455),
                (352, 420), (338, 380), (342, 300)).astype(np.float32)
    keep = np.zeros_like(face)                      # tusks and the whites of the eyes stay white; hair and beard stay blue
    for p in ([(366, 322), (380, 320), (412, 392), (375, 398), (362, 372)], [(545, 318), (556, 322), (566, 372), (552, 398), (520, 392)],
              [(384, 262), (440, 268), (428, 291), (396, 290)], [(490, 268), (545, 262), (532, 288), (500, 291)]):
        keep = np.maximum(keep, poly(*p) * 1.)
    dark = np.clip((ndi.gaussian_filter(R, 1.2) - 62) / 40, 0, 1)
    m = ndi.gaussian_filter(face, 5) * (1 - ndi.gaussian_filter(keep, 1.2)) * dark
    C = C * (1 - m[..., None]) + F * m[..., None]

Z = 1.27 * S; OX, OY = 1068 * S - 465 * Z, 8 * S - 30 * Z            # the face's middle, and the horns just under the top edge
im = Image.fromarray(np.dstack([C, alpha * 255]).clip(0, 255).astype(np.uint8), 'RGBA')
pre = np.asarray(im, np.float32); pre[..., :3] *= pre[..., 3:] / 255
big = np.stack([np.asarray(Image.fromarray(pre[..., i]).transform((W, H), Image.AFFINE, (1 / Z, 0, -OX / Z, 0, 1 / Z, -OY / Z), Image.BICUBIC)) for i in range(3)], -1)
Y, X = np.mgrid[:H, :W] / S
fade = np.clip((X - 590 - .9 * np.clip(Y - 470, 0, None)) / 150, 0, 1); fade = fade * fade * (3 - 2 * fade)       # into the dark at the lower left
out = Image.fromarray((big.clip(0, 255) * fade[..., None]).astype(np.uint8))


def line_of(text, width, x, y):
    """A line of capitals fitted to a width, a little narrower and heavier than the font, as on the others."""
    f = ImageFont.truetype('assets/fonts/CormorantGaramond-Bold.ttf', 400)
    m = Image.new('L', (4600, 700), 0); ImageDraw.Draw(m).text((60, 40), text, font=f, fill=255, stroke_width=4)
    m = m.crop(m.getbbox()); k = width * S / m.width
    m = m.resize((width * S, int(m.height * k * 1.16)), Image.LANCZOS)
    glow = Image.new('L', (W, H), 0); glow.paste(m, (x * S, y * S))
    out.paste((0, 0, 0), (0, 0), glow.filter(ImageFilter.GaussianBlur(9 * S)).point(lambda v: min(255, int(v * 1.5))))
    out.paste((255, 255, 255), (x * S, y * S), m); return m.height / S


a = line_of('LES DÉMONS', 640, 40, 200)
line_of('DU JAPON', 655, 38, int(200 + a + 26))
out.resize((1280, 720), Image.LANCZOS).save(sys.argv[1], quality=95, subsampling=0)
