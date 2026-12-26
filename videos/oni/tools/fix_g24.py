"""G24: the painted labels made wider, so the names can be read on a telephone (the paper of each label is stretched)."""
import os
from PIL import Image, ImageFilter
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'aquarelle', 'src')
src = os.path.join(D, 'G24.png'); orig = os.path.join(D, 'G24.orig.png')
if not os.path.exists(orig): Image.open(src).save(orig)
a = Image.open(orig).convert('RGB')
# each label's middle and its top and bottom in the painting
LABELS = [(238, 176, 248), (459, 176, 248), (673, 176, 248), (897, 174, 246),
          (238, 369, 443), (458, 369, 443), (671, 366, 442), (238, 565, 641), (458, 565, 641), (671, 565, 641)]
OPEN = (914, 470, 552)




def widen(cx, y0, y1, w0, w1, up=0):
    """The two sides are stretched; the middle, with the ring's nail, stays as painted."""
    y0, y1, m = y0 - 3, y1 + 4, 9
    for x0, x1, n0, n1 in ((cx - w0 // 2, cx - m, cx - w1 // 2, cx - m), (cx - m, cx + m, cx - m, cx + m), (cx + m, cx + w0 // 2, cx + m, cx + w1 // 2)):
        c = src_im.crop((x0, y0, x1, y1)).resize((n1 - n0, y1 - y0), Image.LANCZOS)
        if up:                                   # taller too: the top edge moves up, the paper under it is stretched
            top, mid = c.crop((0, 0, c.width, 10)), c.crop((0, 10, c.width, 40)).resize((c.width, 30 + up), Image.LANCZOS)
            a.paste(top, (n0, y0 - up)); a.paste(mid, (n0, y0 - up + 10)); a.paste(c.crop((0, 40, c.width, c.height)), (n0, y0 + 40))
        else:
            a.paste(c, (n0, y0))


src_im = a.copy()
for l in LABELS:
    widen(*l, 42, 58)
widen(*OPEN, 50, 104, up=8)
a.save(src)
