"""Cinematic 2D test (« a miniature illustrated world explored by a camera »), scene G17.

Separate layers (assets/layers/L17a-d.png, each on white) are cut out, placed in one world at
different depths, and animated: the town and the temple rise out of the ground in mechanical steps
with dust at their base, smoke rises from the roofs, Enlil settles on his couch, the crowd rushes in
and dances; the camera starts tight at the temple's foundation, tracks up as it rises, pulls out wide
with a slight turn, then pushes in on Enlil. Narration: clip 6, its first sentence.

  python tools/cinematic.py out/previews/cinematic_G17.mp4 [--fps 30] [--draft]
"""
import os, sys, math, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

OW, OH = 1920, 1080
W, H = 2112, 1188                 # composed with a margin, turned, then cropped to OW x OH
PAPER = np.array((224, 214, 190), np.float32)
INK = (52, 36, 24)
L = 'assets/layers/'


# ------------------------------------------------------------------ layers
def cutout(path, fill_holes_dark=False):
    """White paper -> transparent (only the white reached from the border); enclosed white openings
    (a doorway) become a dark interior when asked."""
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    mn = a.min(2)
    white = mn > 236
    lab, n = ndi.label(white)
    border = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])) - {0}
    outside = np.isin(lab, list(border))
    alpha = np.where(outside, 0.0, 1.0)
    soft = ndi.gaussian_filter(alpha, 0.8)
    alpha = np.where(outside, soft * np.clip((250 - mn) / 20, 0, 1), soft)
    rgb = a.copy()
    if fill_holes_dark:
        holes = white & ~outside
        hl, hn = ndi.label(holes)
        if hn:
            sizes = ndi.sum(np.ones_like(hl), hl, range(1, hn + 1))
            big = np.isin(hl, [i + 1 for i, s in enumerate(sizes) if s > 3000])
            depth = ndi.distance_transform_edt(big)
            shade = np.clip(depth / 60, 0, 1)[..., None]
            rgb[big] = (np.array((92, 64, 44)) * (1 - shade[big]) + np.array((50, 34, 24)) * shade[big])
    img = np.dstack([rgb, np.clip(alpha, 0, 1) * 255]).astype(np.uint8)
    im = Image.fromarray(img, 'RGBA')
    return im.crop(im.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox())


def ground_strip(w=9000, h=1100, seed=3):
    rng = np.random.default_rng(seed)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    top = [(x, 26 + 6 * math.sin(x / 210) + rng.normal(0, 1.2)) for x in range(0, w + 1, 12)]
    d.polygon(top + [(w, h), (0, h)], fill=(232, 208, 160, 255))
    d.line(top, fill=INK + (255,), width=5, joint='curve')
    for _ in range(900):                                          # pebbles and grit, sparser far away
        x, y = rng.uniform(0, w), 40 + rng.uniform(0, 1) ** 1.6 * (h - 60)
        r = rng.uniform(2, 5) * (0.6 + y / h)
        d.ellipse([x - r * 1.5, y - r, x + r * 1.5, y + r], outline=INK + (200,), width=2)
    for _ in range(140):                                          # tufts of dry grass
        x, y = rng.uniform(0, w), 60 + rng.uniform(0, h - 120)
        for k in range(4):
            a = math.radians(rng.uniform(-60, 60) - 90)
            ln = rng.uniform(10, 22) * (0.6 + y / h)
            d.line([(x, y), (x + ln * math.cos(a), y + ln * math.sin(a))], fill=INK + (230,), width=2)
    for _ in range(260):                                          # hatching where the ground dips
        x, y = rng.uniform(0, w), 70 + rng.uniform(0, h - 100)
        d.line([(x, y), (x + 16, y - 7)], fill=INK + (120,), width=2)
    return im


# ------------------------------------------------------------------ easing and keys
def ease(u):
    u = min(1.0, max(0.0, u))
    return u * u * (3 - 2 * u)


def steps(u, n, settle=0.35):
    """Mechanical progress: n deliberate ticks, each eased with a small overshoot, then a rest."""
    u = min(1.0, max(0.0, u))
    k = min(n - 1, int(u * n))
    f = u * n - k
    f = min(1.0, f / (1 - settle))
    e = 1 - (1 - f) ** 3
    over = 0.06 * math.sin(math.pi * min(1.0, f * 1.3)) * (1 - f)
    return (k + e + over) / n


KEYS = [  # t, cx, cy, zoom, rot(deg): eased between keys, zoom in log space
    (0.0, 80, -260, 1.55, -2.5),
    (2.9, 60, -560, 1.30, -1.2),
    (5.4, -150, -430, 0.60, 0.0),
    (7.0, -120, -440, 0.64, 0.4),
    (10.8, 40, -720, 1.30, 1.2),
]


def camera(t):
    if t <= KEYS[0][0]:
        return KEYS[0][1:]
    for a, b in zip(KEYS, KEYS[1:]):
        if t <= b[0]:
            u = ease((t - a[0]) / (b[0] - a[0]))
            x = a[1] + (b[1] - a[1]) * u
            y = a[2] + (b[2] - a[2]) * u
            z = math.exp(math.log(a[3]) + (math.log(b[3]) - math.log(a[3])) * u)
            r = a[4] + (b[4] - a[4]) * u
            return x, y, z, r
    return KEYS[-1][1:]


# ------------------------------------------------------------------ drawing
def paste(frame, img, wx, wy, scale, depth, cam, reveal=1.0, dy=0.0, rot=0.0):
    """img anchored at its bottom centre on world point (wx, wy). reveal < 1 shows only the top part,
    risen out of the ground (the base line stays put)."""
    cx, cy, z = cam
    s = z * depth
    sh = int(img.height * reveal)
    if sh < 2:
        return
    src = img.crop((0, 0, img.width, sh))
    if rot:
        src = src.rotate(rot, Image.BICUBIC, expand=True)
    tw, th = src.width * scale * s, src.height * scale * s
    bx = (wx - cx) * s + W / 2
    by = (wy + dy - cy) * s + H / 2
    x0, y0 = bx - tw / 2, by - th
    ix0, iy0, ix1, iy1 = max(0, x0), max(0, y0), min(W, x0 + tw), min(H, y0 + th)
    if ix1 <= ix0 or iy1 <= iy0:
        return
    k = src.width / tw
    crop = src.crop((int((ix0 - x0) * k), int((iy0 - y0) * k), int(math.ceil((ix1 - x0) * k)), int(math.ceil((iy1 - y0) * k))))
    crop = crop.resize((max(1, int(round(ix1 - ix0))), max(1, int(round(iy1 - iy0)))), Image.BILINEAR)
    frame.alpha_composite(crop, (int(ix0), int(iy0)))


def puffs(frame, pts, cam, depth, col, alpha):
    """Soft round puffs in world coordinates: (x, y, r, a) each."""
    cx, cy, z = cam
    s = z * depth
    lay = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(lay)
    for x, y, r, a in pts:
        sx, sy, sr = (x - cx) * s + W / 2, (y - cy) * s + H / 2, r * s
        if -sr < sx < W + sr and -sr < sy < H + sr:
            d.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=int(255 * a))
    lay = lay.filter(ImageFilter.GaussianBlur(max(2, 10 * s)))
    c = Image.new('RGBA', (W, H), col + (0,))
    c.putalpha(lay.point(lambda v: int(v * alpha)))
    frame.alpha_composite(c)


def smoke(t, x0, y0, seed, start):
    rng = np.random.default_rng(seed)
    pts = []
    if t < start:
        return pts
    for i in range(26):
        born = start + i * 0.32 + rng.uniform(0, 0.2)
        age = t - born
        if age < 0 or age > 7:
            continue
        rise = age * 55
        x = x0 + math.sin(age * 0.9 + seed) * 18 + age * 22
        pts.append((x, y0 - rise, 26 + age * 20, max(0.0, 0.75 * (1 - age / 7))))
    return pts


def dust(t, x0, x1, y, start, end, seed):
    rng = np.random.default_rng(seed)
    pts = []
    for i in range(70):
        born = start + (end - start) * i / 70 + rng.uniform(0, 0.1)
        age = t - born
        if age < 0 or age > 1.6:
            continue
        x = rng.uniform(x0, x1) + (rng.uniform(-1, 1)) * age * 90
        pts.append((x, y - age * 70 - rng.uniform(0, 30), 26 + age * 46, 0.7 * (1 - age / 1.6)))
    return pts


def build():
    temple = cutout(L + 'L17a.png', fill_holes_dark=True)
    enlil = cutout(L + 'L17b.png')
    town = cutout(L + 'L17c.png')
    crowd = cutout(L + 'L17d.png')
    return dict(temple=temple, enlil=enlil, town=town, town2=town.transpose(Image.FLIP_LEFT_RIGHT),
                crowd=crowd, ground=ground_strip())


def paper_texture(seed=1):
    rng = np.random.default_rng(seed)
    n = ndi.gaussian_filter(rng.normal(0, 1, (H, W)), 1.2) * 3.0 + ndi.gaussian_filter(rng.normal(0, 1, (H, W)), 30) * 9
    yy, xx = np.mgrid[0:H, 0:W]
    vig = ((xx - W / 2) / W) ** 2 + ((yy - H / 2) / H) ** 2
    img = PAPER[None, None] + n[..., None] - vig[..., None] * 38
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert('RGBA')


# world layout (world units = source pixels at zoom 1); the ground line is y = 0
TEMPLE_X, TEMPLE_BASE = 0, 30
TOWN = [(-1250, -6, 0.95, 0.82, 'town'), (1350, -6, 0.95, 0.82, 'town2')]
SPOKE = 3.0                                   # the narration starts here


def frame_at(t, A, bg):
    cx, cy, z, rot = camera(t)
    cam = (cx, cy, z)
    f = bg.copy()
    # far haze over the horizon: a pale band that moves slowly
    puffs(f, [(cx * 0.5 - 2600 + i * 900 + t * 25, -1500 + 160 * math.sin(i), 700, 0.35) for i in range(8)], cam, 0.35, (238, 230, 210), 0.5)
    paste(f, A['ground'], 0, 1044, 1.0, 0.82, cam)
    # the town behind: each house row rises in three ticks, then smoke from its roofs
    for i, (x, y, sc, dep, key) in enumerate(TOWN):
        u = (t - 0.0 - 0.45 * i) / 1.6
        paste(f, A[key], x, y, sc, dep, cam, reveal=steps(u, 3))
        if u >= 1:
            for j, fx in enumerate((-0.33, 0.08, 0.38)):
                puffs(f, smoke(t, x + fx * A[key].width * sc, y - A[key].height * sc * 0.62, 10 * i + j, 2.2 + 0.5 * i + 0.3 * j), cam, dep, (140, 128, 114), 0.7)
    f2 = f
    paste(f2, A['ground'], 0, 1100 - 26, 1.0, 1.0, cam)
    # the temple rises out of the ground in twelve deliberate courses, dust at its base
    u = (t - 0.25) / 2.7
    paste(f2, A['temple'], TEMPLE_X, TEMPLE_BASE, 1.0, 1.0, cam, reveal=steps(u, 12))
    tw = A['temple'].width
    puffs(f2, dust(t, TEMPLE_X - tw * 0.5, TEMPLE_X + tw * 0.5, TEMPLE_BASE, 0.25, 2.95, 5), cam, 1.0, (214, 192, 150), 0.8)
    # Enlil settles on his couch on « Enlil »
    te = SPOKE + 3.98 - 0.4
    if t >= te:
        e = ease((t - te) / 0.7)
        roof = TEMPLE_BASE - A['temple'].height * 0.80
        paste(f2, A['enlil'], TEMPLE_X + 10, roof + 8, 0.60, 1.0, cam, dy=-(1 - e) * 120)
    # the crowd rushes in on « multipliés » and dances from « vacarme »
    tc = SPOKE + 1.92 - 0.3
    if t >= tc:
        e = ease((t - tc) / 0.9)
        dance = 0.0 if t < SPOKE + 3.06 else 1.0
        bob = dance * 9 * math.sin((t - SPOKE) * 2 * math.pi * 2.0)
        sway = dance * 0.7 * math.sin((t - SPOKE) * 2 * math.pi * 1.0)
        paste(f2, A['crowd'], TEMPLE_X + 120, 210 + (1 - e) * 600 + bob, 0.70, 1.18, cam, rot=sway)
        puffs(f2, dust(t, TEMPLE_X - 500, TEMPLE_X + 700, 210, tc + 0.4, t + 0.01, 9) if t < tc + 2.5 else [], cam, 1.18, (214, 192, 150), 0.5)
    if abs(rot) > 0.01:
        f2 = f2.rotate(rot, Image.BICUBIC)
    x0, y0 = (W - OW) // 2, (H - OH) // 2
    return f2.crop((x0, y0, x0 + OW, y0 + OH)).convert('RGB')


def main():
    out = sys.argv[1]
    fps = 30
    T = 11.2
    A = build()
    bg = paper_texture()
    tmp = out + '.video.mp4'
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{OW}x{OH}', '-r', str(fps),
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-pix_fmt', 'yuv420p', tmp], stdin=subprocess.PIPE)
    for i in range(int(T * fps)):
        p.stdin.write(frame_at(i / fps, A, bg).tobytes())
        if i % 60 == 0:
            print(f'{i / fps:.1f}s', flush=True)
    p.stdin.close(); p.wait()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp, '-ss', '0', '-t', '5.3', '-i', 'audio/6.wav',
                    '-filter_complex', f'[1:a]afade=t=out:st=5.0:d=0.3,adelay={int(SPOKE * 1000)}|{int(SPOKE * 1000)},apad[a]',
                    '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-shortest', out], check=True)
    os.remove(tmp)


if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[2] == 'still':
        A, bg = build(), paper_texture()
        ims = [frame_at(float(x), A, bg) for x in sys.argv[3:]]
        sheet = Image.new('RGB', (OW, (OH // 2) * ((len(ims) + 1) // 2)), 'white')
        for k, im in enumerate(ims):
            sheet.paste(im.resize((OW // 2, OH // 2)), ((k % 2) * (OW // 2), (k // 2) * (OH // 2)))
        sheet.save(sys.argv[1])
    else:
        main()
